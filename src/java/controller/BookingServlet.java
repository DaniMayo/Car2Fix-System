package controller;

import dao.BookingDAO;
import dao.ServiceTypeDAO;
import dao.VehicleDAO;
import model.Booking;
import model.ServiceType;
import model.User;
import model.Vehicle;
import javax.servlet.*;
import javax.servlet.http.*;
import javax.servlet.annotation.*;
import java.io.IOException;
import java.sql.Date;
import java.sql.Time;
import java.time.LocalDate;
import java.util.List;

@WebServlet("/customer/booking")
public class BookingServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private BookingDAO bookingDAO;
    private VehicleDAO vehicleDAO;
    private ServiceTypeDAO serviceTypeDAO;
    
    public void init() {
        bookingDAO = new BookingDAO();
        vehicleDAO = new VehicleDAO();
        serviceTypeDAO = new ServiceTypeDAO();
    }
    
    // Handle GET request (display booking form or booking details)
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
            String action = request.getParameter("action");
            String vehicleId = request.getParameter("vehicleId");
            String bookingId = request.getParameter("bookingId");
            
            if ("view".equals(action) && bookingId != null) {
                // View booking details
                Booking booking = bookingDAO.getBookingByIdAndUserId(bookingId, user.getUserId());
                if (booking != null) {
                    request.setAttribute("booking", booking);
                    RequestDispatcher dispatcher = request.getRequestDispatcher("/customer/booking-details.jsp");
                    dispatcher.forward(request, response);
                } else {
                    session.setAttribute("errorMessage", "Booking not found.");
                    response.sendRedirect(request.getContextPath() + "/customer/appointments.jsp");
                }
            } else if (vehicleId != null) {
                // Show booking form for specific vehicle
                Vehicle vehicle = vehicleDAO.getVehicleByIdAndUserId(vehicleId, user.getUserId());
                if (vehicle == null) {
                    session.setAttribute("errorMessage", "Vehicle not found.");
                    response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
                    return;
                }
                
                List<ServiceType> serviceTypes = serviceTypeDAO.getAllServiceTypes();
                List<String> categories = serviceTypeDAO.getServiceCategories();
                
                request.setAttribute("vehicle", vehicle);
                request.setAttribute("serviceTypes", serviceTypes);
                request.setAttribute("categories", categories);
                
                RequestDispatcher dispatcher = request.getRequestDispatcher("/customer/booking-form.jsp");
                dispatcher.forward(request, response);
            } else {
                // Redirect to appointments page if no vehicle specified
                response.sendRedirect(request.getContextPath() + "/customer/appointments.jsp");
            }
            
        } catch (Exception e) {
            e.printStackTrace();
            session.setAttribute("errorMessage", "Error loading booking page.");
            response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
        }
    }
    
    // Handle POST request (create new booking)
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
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
            String vehicleId = trim(request.getParameter("vehicleId"));
            String serviceTypeIdParam = trim(request.getParameter("serviceTypeId"));
            String legacyServiceTypeParam = trim(request.getParameter("serviceType"));
            String requestedDateParam = trim(request.getParameter("requestedDate"));
            String requestedTimeParam = trim(request.getParameter("requestedTime"));

            if (vehicleId == null || vehicleId.trim().isEmpty()
                    || (serviceTypeIdParam == null || serviceTypeIdParam.trim().isEmpty())
                    && (legacyServiceTypeParam == null || legacyServiceTypeParam.trim().isEmpty())
                    || requestedDateParam == null || requestedDateParam.trim().isEmpty()
                    || requestedTimeParam == null || requestedTimeParam.trim().isEmpty()) {
                session.setAttribute("errorMessage", "Please complete all booking details.");
                response.sendRedirect(request.getContextPath() + "/customer/booking?vehicleId=" + vehicleId);
                return;
            }

            Vehicle vehicle = vehicleDAO.getVehicleByIdAndUserId(vehicleId, user.getUserId());
            if (vehicle == null) {
                session.setAttribute("errorMessage", "Vehicle not found.");
                response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
                return;
            }

            int serviceTypeId = parseServiceTypeId(serviceTypeIdParam, legacyServiceTypeParam);
            Date requestedDate = Date.valueOf(requestedDateParam);
            Time requestedTime = Time.valueOf(requestedTimeParam + ":00");
            String notes = trim(request.getParameter("notes"));

            if (requestedDate.toLocalDate().isBefore(LocalDate.now())) {
                session.setAttribute("errorMessage", "Please select a valid booking date.");
                response.sendRedirect(request.getContextPath() + "/customer/booking?vehicleId=" + vehicleId);
                return;
            }

            ServiceType serviceType = serviceTypeDAO.getServiceTypeById(serviceTypeId);
            
            if (serviceType == null) {
                session.setAttribute("errorMessage", "Invalid service type selected.");
                response.sendRedirect(request.getContextPath() + "/customer/booking?vehicleId=" + vehicleId);
                return;
            }

            int estimatedDuration = resolveEstimatedDuration(serviceType);
            
            // Check for booking conflicts
            boolean hasConflict = bookingDAO.hasBookingConflict(vehicleId, requestedDate, requestedTime, estimatedDuration);
                                                               
            
            if (hasConflict) {
                session.setAttribute("errorMessage", "This time slot conflicts with an existing booking. Please choose a different time.");
                response.sendRedirect(request.getContextPath() + "/customer/booking?vehicleId=" + vehicleId);
                return;
            }
            
            // Create booking
            Booking booking = new Booking();
            booking.setVehicleId(vehicleId);
            booking.setServiceTypeId(serviceTypeId);
            booking.setServiceType(serviceType.getServiceName());
            booking.setRequestedDate(requestedDate);
            booking.setRequestedTime(requestedTime);
            booking.setEstimatedDuration(estimatedDuration);
            booking.setNotes(notes);
            
            boolean success = bookingDAO.createBooking(booking);
            
            if (success) {
                session.setAttribute("successMessage", "Booking created successfully! Status: Pending. Staff will confirm soon.");
                response.sendRedirect(request.getContextPath() + "/customer/appointments.jsp");
            } else {
                session.setAttribute("errorMessage", "Failed to create booking. Please try again.");
                response.sendRedirect(request.getContextPath() + "/customer/booking?vehicleId=" + vehicleId);
            }
            
        } catch (Exception e) {
            e.printStackTrace();
            session.setAttribute("errorMessage", "Invalid input. Please check your data.");
            response.sendRedirect(request.getContextPath() + "/customer/booking?vehicleId=" + 
                                 request.getParameter("vehicleId"));
        }
    }

    private String trim(String value) {
        return value == null ? null : value.trim();
    }

    private int parseServiceTypeId(String serviceTypeIdParam, String legacyServiceTypeParam) {
        String value = serviceTypeIdParam;
        if (value == null || value.isEmpty()) {
            value = legacyServiceTypeParam;
        }
        return Integer.parseInt(value);
    }

    private int resolveEstimatedDuration(ServiceType serviceType) {
        if (serviceType != null && serviceType.getEstimatedDuration() != null
                && serviceType.getEstimatedDuration() > 0) {
            return serviceType.getEstimatedDuration();
        }
        return 60;
    }
}
