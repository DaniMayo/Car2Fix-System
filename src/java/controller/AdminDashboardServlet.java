package controller;

import dao.AdminDashboardDAO;
import model.User;
import java.io.IOException;
import java.util.List;
import java.util.Map;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/admin/dashboard")
public class AdminDashboardServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private AdminDashboardDAO adminDashboardDAO;

    @Override
    public void init() {
        adminDashboardDAO = new AdminDashboardDAO();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        User admin = requireAdmin(request, response);
        if (admin == null) {
            return;
        }

        Map<String, Object> overview = adminDashboardDAO.getOverviewStats();
        Map<String, Object> financialSummary = adminDashboardDAO.getFinancialSummary();
        List<Map<String, Object>> activities = adminDashboardDAO.getRecentActivities();
        List<Map<String, Object>> bookingTrend = adminDashboardDAO.getBookingTrendLast30Days();
        List<Map<String, Object>> revenueTrend = adminDashboardDAO.getRevenueTrendLast30Days();
        List<Map<String, Object>> ownerRevenueTrend = adminDashboardDAO.getRevenueTrendByMonth(5);
        List<Map<String, Object>> topServices = adminDashboardDAO.getTopServices();
        List<Map<String, Object>> mechanicWorkload = adminDashboardDAO.getMechanicWorkload();
        List<Map<String, Object>> lowStockAlerts = adminDashboardDAO.getLowStockAlerts(5);
        List<Map<String, Object>> completedServices = adminDashboardDAO.getRecentCompletedServices(8);

        request.setAttribute("overview", overview);
        request.setAttribute("financialSummary", financialSummary);
        request.setAttribute("activities", activities);
        request.setAttribute("bookingTrend", bookingTrend);
        request.setAttribute("revenueTrend", revenueTrend);
        request.setAttribute("ownerRevenueTrend", ownerRevenueTrend);
        request.setAttribute("topServices", topServices);
        request.setAttribute("mechanicWorkload", mechanicWorkload);
        request.setAttribute("lowStockAlerts", lowStockAlerts);
        request.setAttribute("completedServices", completedServices);
        request.setAttribute("usersPreview", adminDashboardDAO.getUsersPreview());
        request.setAttribute("vehiclesPreview", adminDashboardDAO.getVehiclesPreview());
        request.setAttribute("servicesPreview", adminDashboardDAO.getServiceTypesPreview());
        request.setAttribute("partsPreview", adminDashboardDAO.getPartsPreview());
        request.setAttribute("suppliersPreview", adminDashboardDAO.getSuppliersPreview());
        request.setAttribute("bookingsPreview", adminDashboardDAO.getBookingsPreview());
        request.setAttribute("jobOrdersPreview", adminDashboardDAO.getJobOrdersPreview());
        request.setAttribute("paymentsPreview", adminDashboardDAO.getPaymentsPreview());
        request.setAttribute("rolesPreview", adminDashboardDAO.getRolesPreview());
        request.setAttribute("deletionReasonsPreview", adminDashboardDAO.getDeletionReasonsPreview());

        request.getRequestDispatcher("/admin/dashboard.jsp").forward(request, response);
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
}
