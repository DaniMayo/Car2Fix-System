package controller;

import dao.UserDAO;
import model.User;
import java.io.IOException;
import java.security.SecureRandom;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet(urlPatterns = {
    "/admin/staff/new",
    "/admin/staff/edit",
    "/admin/staff/status",
    "/admin/staff/delete"
})
public class AdminStaffServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private static final String PASSWORD_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#$%";

    private UserDAO userDAO;

    @Override
    public void init() {
        userDAO = new UserDAO();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        User admin = requireAdmin(request, response);
        if (admin == null) {
            return;
        }

        String servletPath = request.getServletPath();
        if ("/admin/staff/edit".equals(servletPath)) {
            showEditForm(request, response);
            return;
        }

        prepareCreateForm(request);
        request.getRequestDispatcher("/admin/add-staff.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        User admin = requireAdmin(request, response);
        if (admin == null) {
            return;
        }

        String servletPath = request.getServletPath();
        switch (servletPath) {
            case "/admin/staff/new":
                handleCreate(request, response);
                break;
            case "/admin/staff/edit":
                handleUpdate(request, response);
                break;
            case "/admin/staff/status":
                handleStatusChange(request, response);
                break;
            case "/admin/staff/delete":
                handleDelete(request, response);
                break;
            default:
                response.sendRedirect(request.getContextPath() + "/admin/staff");
                break;
        }
    }

    private void showEditForm(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        Integer staffId = parseInteger(request.getParameter("id"));
        if (staffId == null) {
            request.getSession().setAttribute("adminFlashMessage", "Staff record could not be found.");
            response.sendRedirect(request.getContextPath() + "/admin/staff");
            return;
        }

        User staff = userDAO.getStaffUserById(staffId);
        if (staff == null) {
            request.getSession().setAttribute("adminFlashMessage", "Staff record could not be found.");
            response.sendRedirect(request.getContextPath() + "/admin/staff");
            return;
        }

        prepareEditForm(request, staff);
        request.getRequestDispatcher("/admin/add-staff.jsp").forward(request, response);
    }

    private void handleCreate(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String fullName = trim(request.getParameter("fullName"));
        String username = trim(request.getParameter("username"));
        String phoneNumber = trim(request.getParameter("phoneNumber"));
        String address = trim(request.getParameter("address"));
        String role = trim(request.getParameter("role"));
        String initialPassword = trim(request.getParameter("initialPassword"));

        prepareCreateForm(request);
        request.setAttribute("generatedPassword", initialPassword.isEmpty() ? generatePassword() : initialPassword);
        request.setAttribute("formFullName", fullName);
        request.setAttribute("formUsername", username);
        request.setAttribute("formPhoneNumber", phoneNumber);
        request.setAttribute("formAddress", address);
        request.setAttribute("formRole", role);

        if (fullName.isEmpty() || username.isEmpty() || role.isEmpty() || initialPassword.isEmpty()) {
            request.setAttribute("errorMessage", "Full name, login ID, role, and initial password are required.");
            request.getRequestDispatcher("/admin/add-staff.jsp").forward(request, response);
            return;
        }

        if (userDAO.isUsernameTaken(username)) {
            request.setAttribute("errorMessage", "That login ID is already in use.");
            request.getRequestDispatcher("/admin/add-staff.jsp").forward(request, response);
            return;
        }

        int roleId = toRoleId(role);
        if (roleId == -1) {
            request.setAttribute("errorMessage", "Selected role is not valid.");
            request.getRequestDispatcher("/admin/add-staff.jsp").forward(request, response);
            return;
        }

        User user = new User();
        user.setFullName(fullName);
        user.setUsername(username);
        user.setPhoneNumber(phoneNumber);
        user.setAddress(address);

        if (!userDAO.createStaffUser(user, roleId, initialPassword)) {
            request.setAttribute("errorMessage", "Unable to create the staff account right now.");
            request.getRequestDispatcher("/admin/add-staff.jsp").forward(request, response);
            return;
        }

        request.getSession().setAttribute("adminFlashMessage", "Staff account created successfully for " + fullName + ".");
        response.sendRedirect(request.getContextPath() + "/admin/staff");
    }

    private void handleUpdate(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        Integer staffId = parseInteger(request.getParameter("staffId"));
        if (staffId == null) {
            request.getSession().setAttribute("adminFlashMessage", "Staff record could not be found.");
            response.sendRedirect(request.getContextPath() + "/admin/staff");
            return;
        }

        User existing = userDAO.getStaffUserById(staffId);
        if (existing == null) {
            request.getSession().setAttribute("adminFlashMessage", "Staff record could not be found.");
            response.sendRedirect(request.getContextPath() + "/admin/staff");
            return;
        }

        String fullName = trim(request.getParameter("fullName"));
        String username = trim(request.getParameter("username"));
        String phoneNumber = trim(request.getParameter("phoneNumber"));
        String address = trim(request.getParameter("address"));
        String role = trim(request.getParameter("role"));
        String newPassword = trim(request.getParameter("initialPassword"));

        existing.setFullName(fullName);
        existing.setUsername(username);
        existing.setPhoneNumber(phoneNumber);
        existing.setAddress(address);
        prepareEditForm(request, existing);

        if (fullName.isEmpty() || username.isEmpty() || role.isEmpty()) {
            request.setAttribute("errorMessage", "Full name, login ID, and role are required.");
            request.getRequestDispatcher("/admin/add-staff.jsp").forward(request, response);
            return;
        }

        if (userDAO.isUsernameTakenByOthers(username, staffId)) {
            request.setAttribute("errorMessage", "That login ID is already in use by another account.");
            request.getRequestDispatcher("/admin/add-staff.jsp").forward(request, response);
            return;
        }

        int roleId = toRoleId(role);
        if (roleId == -1) {
            request.setAttribute("errorMessage", "Selected role is not valid.");
            request.getRequestDispatcher("/admin/add-staff.jsp").forward(request, response);
            return;
        }

        User user = new User();
        user.setUserId(staffId);
        user.setFullName(fullName);
        user.setUsername(username);
        user.setPhoneNumber(phoneNumber);
        user.setAddress(address);

        if (!userDAO.updateStaffUser(user, roleId, newPassword)) {
            request.setAttribute("errorMessage", "Unable to update the staff account right now.");
            request.getRequestDispatcher("/admin/add-staff.jsp").forward(request, response);
            return;
        }

        request.getSession().setAttribute("adminFlashMessage", "Staff account updated successfully for " + fullName + ".");
        response.sendRedirect(request.getContextPath() + "/admin/staff");
    }

    private void handleStatusChange(HttpServletRequest request, HttpServletResponse response)
            throws IOException {
        Integer staffId = parseInteger(request.getParameter("staffId"));
        String nextStatus = trim(request.getParameter("nextStatus"));

        if (staffId == null || nextStatus.isEmpty()) {
            request.getSession().setAttribute("adminFlashMessage", "Unable to change the staff status.");
            response.sendRedirect(request.getContextPath() + "/admin/staff");
            return;
        }

        boolean activate = "active".equalsIgnoreCase(nextStatus);
        if (userDAO.updateStaffStatus(staffId, activate)) {
            request.getSession().setAttribute("adminFlashMessage",
                    activate ? "Staff account activated successfully." : "Staff account set to inactive.");
        } else {
            request.getSession().setAttribute("adminFlashMessage", "Unable to change the staff status.");
        }
        response.sendRedirect(request.getContextPath() + "/admin/staff");
    }

    private void handleDelete(HttpServletRequest request, HttpServletResponse response)
            throws IOException {
        Integer staffId = parseInteger(request.getParameter("staffId"));
        if (staffId == null) {
            request.getSession().setAttribute("adminFlashMessage", "Unable to delete the staff account.");
            response.sendRedirect(request.getContextPath() + "/admin/staff");
            return;
        }

        User staff = userDAO.getStaffUserById(staffId);
        if (staff == null) {
            request.getSession().setAttribute("adminFlashMessage", "Staff record could not be found.");
            response.sendRedirect(request.getContextPath() + "/admin/staff");
            return;
        }

        if (userDAO.softDeleteStaffUser(staffId)) {
            request.getSession().setAttribute("adminFlashMessage", "Staff account deleted for " + staff.getFullName() + ".");
        } else {
            request.getSession().setAttribute("adminFlashMessage", "Unable to delete the staff account.");
        }
        response.sendRedirect(request.getContextPath() + "/admin/staff");
    }

    private void prepareCreateForm(HttpServletRequest request) {
        request.setAttribute("pageMode", "create");
        if (request.getAttribute("generatedPassword") == null) {
            request.setAttribute("generatedPassword", generatePassword());
        }
    }

    private void prepareEditForm(HttpServletRequest request, User staff) {
        request.setAttribute("pageMode", "edit");
        request.setAttribute("staffId", staff.getUserId());
        request.setAttribute("generatedPassword", "");
        request.setAttribute("formFullName", staff.getFullName());
        request.setAttribute("formUsername", staff.getUsername());
        request.setAttribute("formPhoneNumber", staff.getPhoneNumber());
        request.setAttribute("formAddress", staff.getAddress());
        request.setAttribute("formRole", fromRoleId(staff.getRoleId()));
        request.setAttribute("staffActive", staff.isActive());
    }

    private User requireAdmin(HttpServletRequest request, HttpServletResponse response) throws IOException {
        HttpSession session = request.getSession(false);
        if (session == null) {
            response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
            return null;
        }

        User user = (User) session.getAttribute("user");
        if (user == null || user.getRoleId() != 1) {
            response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
            return null;
        }
        return user;
    }

    private int toRoleId(String role) {
        if ("frontdesk".equalsIgnoreCase(role) || "staff".equalsIgnoreCase(role)) {
            return 2;
        }
        if ("mechanic".equalsIgnoreCase(role)) {
            return 4;
        }
        if ("admin".equalsIgnoreCase(role)) {
            return 1;
        }
        return -1;
    }

    private String fromRoleId(int roleId) {
        if (roleId == 2) {
            return "frontdesk";
        }
        if (roleId == 4) {
            return "mechanic";
        }
        return "admin";
    }

    private Integer parseInteger(String value) {
        try {
            return value == null || value.trim().isEmpty() ? null : Integer.valueOf(value.trim());
        } catch (NumberFormatException ex) {
            return null;
        }
    }

    private String trim(String value) {
        return value == null ? "" : value.trim();
    }

    private String generatePassword() {
        SecureRandom random = new SecureRandom();
        StringBuilder password = new StringBuilder();
        for (int i = 0; i < 12; i++) {
            password.append(PASSWORD_CHARS.charAt(random.nextInt(PASSWORD_CHARS.length())));
        }
        return password.toString();
    }
}
