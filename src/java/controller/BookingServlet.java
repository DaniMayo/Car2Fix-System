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
import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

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
            String serviceTypeIdsParam = trim(request.getParameter("serviceTypeIds"));
            String serviceTypeNamesParam = trim(request.getParameter("serviceTypeNames"));
            String serviceTypeIdParam = trim(request.getParameter("serviceTypeId"));
            String legacyServiceTypeParam = trim(request.getParameter("serviceType"));
            String requestedDateParam = trim(request.getParameter("requestedDate"));
            String requestedTimeParam = trim(request.getParameter("requestedTime"));

            if (vehicleId == null || vehicleId.trim().isEmpty()
                    || isBlank(serviceTypeIdsParam) && isBlank(serviceTypeIdParam) && isBlank(legacyServiceTypeParam)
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

            List<Integer> serviceTypeIds = parseServiceTypeIds(serviceTypeIdsParam, serviceTypeIdParam, legacyServiceTypeParam);
            Date requestedDate = Date.valueOf(requestedDateParam);
            Time requestedTime = Time.valueOf(requestedTimeParam + ":00");
            String notes = trim(request.getParameter("notes"));

            if (requestedDate.toLocalDate().isBefore(LocalDate.now())) {
                session.setAttribute("errorMessage", "Please select a valid booking date.");
                response.sendRedirect(request.getContextPath() + "/customer/booking?vehicleId=" + vehicleId);
                return;
            }

            List<ServiceType> selectedServices = new ArrayList<>();
            int estimatedDuration = 0;
            for (Integer serviceTypeId : serviceTypeIds) {
                ServiceType serviceType = serviceTypeDAO.getServiceTypeById(serviceTypeId);
                if (serviceType == null) {
                    session.setAttribute("errorMessage", "Invalid service type selected.");
                    response.sendRedirect(request.getContextPath() + "/customer/booking?vehicleId=" + vehicleId);
                    return;
                }
                selectedServices.add(serviceType);
                estimatedDuration += resolveEstimatedDuration(serviceType);
            }

            if (estimatedDuration <= 0) {
                estimatedDuration = 60;
            }

            String combinedServiceNames = buildCombinedServiceNames(selectedServices, serviceTypeNamesParam);
            if (combinedServiceNames.length() > 100) {
                session.setAttribute("errorMessage", "The selected services are too long to save in one booking. Please select fewer services.");
                response.sendRedirect(request.getContextPath() + "/customer/booking?vehicleId=" + vehicleId);
                return;
            }
            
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
            booking.setServiceTypeId(serviceTypeIds.size() == 1 ? serviceTypeIds.get(0) : null);
            booking.setServiceType(combinedServiceNames);
            booking.setServiceTypeIds(serviceTypeIds);
            List<String> selectedServiceNames = new ArrayList<>();
            for (ServiceType selectedService : selectedServices) {
                selectedServiceNames.add(selectedService.getServiceName());
            }
            booking.setServiceTypeNames(selectedServiceNames);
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

    private boolean isBlank(String value) {
        return value == null || value.trim().isEmpty();
    }

    private List<Integer> parseServiceTypeIds(String multiValueParam, String serviceTypeIdParam, String legacyServiceTypeParam) {
        Set<Integer> ids = new LinkedHashSet<>();
        String source = !isBlank(multiValueParam) ? multiValueParam : serviceTypeIdParam;
        if (isBlank(source)) {
            source = legacyServiceTypeParam;
        }

        if (isBlank(source)) {
            throw new IllegalArgumentException("No service selected.");
        }

        String[] parts = source.split(",");
        for (String part : parts) {
            String trimmed = trim(part);
            if (!isBlank(trimmed)) {
                ids.add(Integer.parseInt(trimmed));
            }
        }

        if (ids.isEmpty()) {
            throw new IllegalArgumentException("No service selected.");
        }

        return new ArrayList<>(ids);
    }

    private String buildCombinedServiceNames(List<ServiceType> selectedServices, String fallbackNames) {
        List<String> names = new ArrayList<>();
        if (selectedServices != null) {
            for (ServiceType service : selectedServices) {
                if (service != null && !isBlank(service.getServiceName())) {
                    names.add(service.getServiceName().trim());
                }
            }
        }

        if (!names.isEmpty()) {
            return String.join(", ", names);
        }

        return fallbackNames != null ? fallbackNames.trim() : "";
    }

    private int resolveEstimatedDuration(ServiceType serviceType) {
        if (serviceType != null && serviceType.getEstimatedDuration() != null
                && serviceType.getEstimatedDuration() > 0) {
            return serviceType.getEstimatedDuration();
        }
        return 60;
    }
}
