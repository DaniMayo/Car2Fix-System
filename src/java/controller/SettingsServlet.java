package controller;

import dao.BookingDAO;
import dao.UserDAO;
import dao.VehicleDAO;
import model.User;
import javax.servlet.*;
import javax.servlet.http.*;
import javax.servlet.annotation.*;
import java.io.IOException;
import java.util.Map;

@WebServlet("/customer/settings")
public class SettingsServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private UserDAO userDAO;
    private VehicleDAO vehicleDAO;
    private BookingDAO bookingDAO;
    
    public void init() {
        userDAO = new UserDAO();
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
        
        showSettingsPage(request, response, user);
    }
    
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
        
        String action = request.getParameter("action");
        
        try {
            if ("updateProfile".equals(action)) {
                updateProfile(request, response, user, session);
            } else if ("changePassword".equals(action)) {
                changePassword(request, response, user, session);
            } else {
                request.setAttribute("errorMessage", "Invalid action.");
                showSettingsPage(request, response, user);
            }
            
        } catch (Exception e) {
            e.printStackTrace();
            request.setAttribute("errorMessage", "An error occurred. Please try again.");
            showSettingsPage(request, response, user);
        }
    }
    
    private void updateProfile(HttpServletRequest request, HttpServletResponse response, 
                               User user, HttpSession session) throws IOException, ServletException {
        
        String fullName = request.getParameter("fullName") != null ? request.getParameter("fullName").trim() : "";
        String phoneNumber = request.getParameter("phoneNumber") != null ? request.getParameter("phoneNumber").trim() : "";
        String address = request.getParameter("address") != null ? request.getParameter("address").trim() : "";
        
        request.setAttribute("fullNameValue", fullName);
        request.setAttribute("phoneNumberValue", phoneNumber);
        request.setAttribute("addressValue", address);
        
        // Validate inputs
        if (fullName.isEmpty()) {
            request.setAttribute("errorMessage", "Full name is required.");
            showSettingsPage(request, response, user);
            return;
        }
        
        if (fullName.length() > 100) {
            request.setAttribute("errorMessage", "Full name must be 100 characters or fewer.");
            showSettingsPage(request, response, user);
            return;
        }
        
        if (!phoneNumber.isEmpty() && !phoneNumber.matches("[0-9+\\-\\s]{8,20}")) {
            request.setAttribute("errorMessage", "Phone number must be 8-20 characters and contain only numbers, spaces, + or -.");
            showSettingsPage(request, response, user);
            return;
        }
        
        // Update user object
        user.setFullName(fullName);
        user.setPhoneNumber(phoneNumber.isEmpty() ? null : phoneNumber);
        user.setAddress(address.isEmpty() ? null : address);
        
        // Update in database
        boolean success = userDAO.updateUserProfile(user);
        
        if (success) {
            // Update session
            session.setAttribute("user", user);
            session.setAttribute("fullName", user.getFullName());
            session.setAttribute("successMessage", "Profile updated successfully!");
        } else {
            session.setAttribute("errorMessage", "Failed to update profile. Please try again.");
        }
        
        response.sendRedirect(request.getContextPath() + "/customer/settings");
    }
    
    private void changePassword(HttpServletRequest request, HttpServletResponse response, 
                                User user, HttpSession session) throws IOException, ServletException {
        
        String currentPassword = request.getParameter("currentPassword");
        String newPassword = request.getParameter("newPassword");
        String confirmPassword = request.getParameter("confirmPassword");
        
        // Validate inputs
        if (currentPassword == null || currentPassword.trim().isEmpty() ||
            newPassword == null || newPassword.trim().isEmpty() ||
            confirmPassword == null || confirmPassword.trim().isEmpty()) {
            request.setAttribute("passwordError", "All password fields are required.");
            showSettingsPage(request, response, user);
            return;
        }
        
        // Verify current password
        if (!userDAO.verifyPassword(user.getUserId(), currentPassword)) {
            request.setAttribute("passwordError", "Current password is incorrect.");
            showSettingsPage(request, response, user);
            return;
        }
        
        // Check if new password matches confirmation
        if (!newPassword.equals(confirmPassword)) {
            request.setAttribute("passwordError", "New passwords do not match.");
            showSettingsPage(request, response, user);
            return;
        }
        
        // Check password strength (optional)
        if (newPassword.length() < 6) {
            request.setAttribute("passwordError", "Password must be at least 6 characters long.");
            showSettingsPage(request, response, user);
            return;
        }
        
        if (newPassword.equals(currentPassword)) {
            request.setAttribute("passwordError", "New password must be different from your current password.");
            showSettingsPage(request, response, user);
            return;
        }
        
        // Update password
        boolean success = userDAO.updatePassword(user.getUserId(), newPassword);
        
        if (success) {
            // Update user object in session
            user.setPassword(newPassword);
            session.setAttribute("user", user);
            session.setAttribute("passwordSuccess", "Password changed successfully!");
        } else {
            session.setAttribute("passwordError", "Failed to change password. Please try again.");
        }
        
        response.sendRedirect(request.getContextPath() + "/customer/settings");
    }
    
    private void showSettingsPage(HttpServletRequest request, HttpServletResponse response, User user)
            throws ServletException, IOException {
        int vehicleCount = vehicleDAO.getAllActiveVehiclesByUserId(user.getUserId()).size();
        Map<String, Integer> bookingStats = bookingDAO.getBookingStatistics(user.getUserId());
        
        request.setAttribute("vehicleCount", vehicleCount);
        request.setAttribute("bookingCount", getStatValue(bookingStats, "total"));
        request.setAttribute("completedCount", getStatValue(bookingStats, "completed"));
        request.setAttribute("pendingCount",
                getStatValue(bookingStats, "pending")
                + getStatValue(bookingStats, "confirmed")
                + getStatValue(bookingStats, "in_progress"));
        
        RequestDispatcher dispatcher = request.getRequestDispatcher("/customer/settings.jsp");
        dispatcher.forward(request, response);
    }
    
    private int getStatValue(Map<String, Integer> stats, String key) {
        Integer value = stats != null ? stats.get(key) : null;
        return value != null ? value : 0;
    }
}
