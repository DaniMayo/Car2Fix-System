package controller;

import dao.UserDAO;
import model.User;
import java.io.IOException;
import javax.servlet.RequestDispatcher;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/staff/profile")
public class StaffProfileServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private UserDAO userDAO;

    @Override
    public void init() {
        userDAO = new UserDAO();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        User user = requireStaffUser(request, response);
        if (user == null) {
            return;
        }

        showProfilePage(request, response, user);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        HttpSession session = request.getSession(false);
        User user = requireStaffUser(request, response);
        if (user == null || session == null) {
            return;
        }

        String action = request.getParameter("action");

        try {
            if ("updatePhone".equals(action)) {
                updatePhoneNumber(request, response, user, session);
                return;
            }
            if ("changePassword".equals(action)) {
                changePassword(request, response, user, session);
                return;
            }

            request.setAttribute("errorMessage", "Invalid action.");
            showProfilePage(request, response, user);
        } catch (Exception e) {
            e.printStackTrace();
            request.setAttribute("errorMessage", "An error occurred. Please try again.");
            showProfilePage(request, response, user);
        }
    }

    private User requireStaffUser(HttpServletRequest request, HttpServletResponse response)
            throws IOException {
        HttpSession session = request.getSession(false);
        if (session == null) {
            response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
            return null;
        }

        User user = (User) session.getAttribute("user");
        if (user == null || (user.getRoleId() != 2 && user.getRoleId() != 4)) {
            response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
            return null;
        }

        return user;
    }

    private void updatePhoneNumber(HttpServletRequest request, HttpServletResponse response,
            User user, HttpSession session) throws IOException, ServletException {
        String phoneNumber = request.getParameter("phoneNumber") != null
                ? request.getParameter("phoneNumber").trim() : "";

        request.setAttribute("phoneNumberValue", phoneNumber);

        if (!phoneNumber.isEmpty() && !phoneNumber.matches("[0-9+\\-\\s]{8,20}")) {
            request.setAttribute("errorMessage",
                    "Phone number must be 8-20 characters and contain only numbers, spaces, + or -.");
            showProfilePage(request, response, user);
            return;
        }

        boolean success = userDAO.updateStaffPhoneNumber(user.getUserId(), phoneNumber.isEmpty() ? null : phoneNumber);
        if (success) {
            user.setPhoneNumber(phoneNumber.isEmpty() ? null : phoneNumber);
            session.setAttribute("user", user);
            session.setAttribute("successMessage", "Phone number updated successfully.");
        } else {
            session.setAttribute("errorMessage", "Failed to update phone number. Please try again.");
        }

        response.sendRedirect(request.getContextPath() + "/staff/profile");
    }

    private void changePassword(HttpServletRequest request, HttpServletResponse response,
            User user, HttpSession session) throws IOException, ServletException {
        String currentPassword = request.getParameter("currentPassword");
        String newPassword = request.getParameter("newPassword");
        String confirmPassword = request.getParameter("confirmPassword");

        if (currentPassword == null || currentPassword.trim().isEmpty()
                || newPassword == null || newPassword.trim().isEmpty()
                || confirmPassword == null || confirmPassword.trim().isEmpty()) {
            request.setAttribute("passwordError", "All password fields are required.");
            showProfilePage(request, response, user);
            return;
        }

        if (!userDAO.verifyPassword(user.getUserId(), currentPassword)) {
            request.setAttribute("passwordError", "Current password is incorrect.");
            showProfilePage(request, response, user);
            return;
        }

        if (!newPassword.equals(confirmPassword)) {
            request.setAttribute("passwordError", "New passwords do not match.");
            showProfilePage(request, response, user);
            return;
        }

        if (newPassword.length() < 6) {
            request.setAttribute("passwordError", "Password must be at least 6 characters long.");
            showProfilePage(request, response, user);
            return;
        }

        if (newPassword.equals(currentPassword)) {
            request.setAttribute("passwordError", "New password must be different from your current password.");
            showProfilePage(request, response, user);
            return;
        }

        boolean success = userDAO.updatePassword(user.getUserId(), newPassword);
        if (success) {
            user.setPassword(null);
            session.setAttribute("user", user);
            session.setAttribute("passwordSuccess", "Password changed successfully.");
        } else {
            session.setAttribute("passwordError", "Failed to change password. Please try again.");
        }

        response.sendRedirect(request.getContextPath() + "/staff/profile");
    }

    private void showProfilePage(HttpServletRequest request, HttpServletResponse response, User sessionUser)
            throws ServletException, IOException {
        User currentUser = userDAO.getStaffUserById(sessionUser.getUserId());
        if (currentUser == null) {
            currentUser = sessionUser;
        }

        request.setAttribute("profileUser", currentUser);
        RequestDispatcher dispatcher = request.getRequestDispatcher("/staff/profile.jsp");
        dispatcher.forward(request, response);
    }
}
