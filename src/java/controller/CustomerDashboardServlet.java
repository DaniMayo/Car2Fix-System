package controller;

import dao.VehicleDAO;
import dao.BookingDAO;
import model.User;
import model.Vehicle;
import model.Booking;
import javax.servlet.*;
import javax.servlet.http.*;
import javax.servlet.annotation.*;
import java.io.IOException;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@WebServlet("/customer/dashboard")
public class CustomerDashboardServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;
    private VehicleDAO vehicleDAO;
    private BookingDAO bookingDAO;

    public void init() {
        vehicleDAO = new VehicleDAO();
        bookingDAO = new BookingDAO();
    }

    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (session == null) {
            response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
            return;
        }

        User user = (User) session.getAttribute("user");
        if (user == null || user.getRoleId() != 3) {
            response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
            return;
        }

        try {
            // Get user's ACTIVE vehicles only (exclude deleted)
            List<Vehicle> vehicles = vehicleDAO.getAllActiveVehiclesByUserId(user.getUserId());
            request.setAttribute("vehicles", vehicles);

            // Get recent bookings (only for active vehicles)
            List<Booking> recentBookings = bookingDAO.getRecentBookingsByUserId(user.getUserId(), 5);
            request.setAttribute("recentBookings", recentBookings);

            // Get vehicle statuses and booking counts (only for active vehicles)
            Map<String, String> vehicleStatuses = new HashMap<>();
            Map<String, Integer> vehicleBookingCounts = new HashMap<>();
            Map<String, List<Booking>> vehicleUpcomingBookings = new HashMap<>();

            for (Vehicle vehicle : vehicles) {
                // Get upcoming bookings for this vehicle
                List<Booking> upcoming = bookingDAO.getUpcomingBookingsByVehicleId(vehicle.getVehicleId());
                vehicleUpcomingBookings.put(vehicle.getVehicleId(), upcoming);

                // Calculate booking count (only active/pending bookings)
                int activeCount = 0;
                for (Booking booking : upcoming) {
                    if ("Pending".equals(booking.getStatus())
                            || "In Progress".equals(booking.getStatus())
                            || "In Progress".equals(booking.getJobStatus())) {
                        activeCount++;
                    }
                }
                vehicleBookingCounts.put(vehicle.getVehicleId(), activeCount);

                // Determine status
                String status = "Available";
                if (activeCount > 0) {
                    // Check if any is in progress
                    boolean inProgress = false;
                    for (Booking booking : upcoming) {
                        if ("In Progress".equals(booking.getJobStatus())
                                || "In Progress".equals(booking.getStatus())) {
                            inProgress = true;
                            break;
                        }
                    }

                    if (inProgress) {
                        status = "In Service";
                    } else {
                        status = "Scheduled";
                    }
                }
                vehicleStatuses.put(vehicle.getVehicleId(), status);
            }

            request.setAttribute("vehicleStatuses", vehicleStatuses);
            request.setAttribute("vehicleBookingCounts", vehicleBookingCounts);
            request.setAttribute("vehicleUpcomingBookings", vehicleUpcomingBookings);

            // Forward to dashboard
            RequestDispatcher dispatcher = request.getRequestDispatcher("/customer/dashboard.jsp");
            dispatcher.forward(request, response);

        } catch (Exception e) {
            e.printStackTrace();
            response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
        }
    }
}
