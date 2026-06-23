package controller;

import dao.AdminDashboardDAO;
import model.User;
import java.io.IOException;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet(urlPatterns = {
    "/admin/staff",
    "/admin/users",
    "/admin/vehicles",
    "/admin/services",
    "/admin/inventory",
    "/admin/suppliers",
    "/admin/bookings",
    "/admin/job-orders",
    "/admin/reports",
    "/admin/payments",
    "/admin/settings"
})
public class AdminSectionServlet extends HttpServlet {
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

        String servletPath = request.getServletPath();
        if ("/admin/users".equals(servletPath)) {
            response.sendRedirect(request.getContextPath() + "/admin/staff");
            return;
        }
        if ("/admin/payments".equals(servletPath)) {
            response.sendRedirect(request.getContextPath() + "/admin/reports");
            return;
        }

        String searchQuery = trim(request.getParameter("q"));
        String filter = trim(request.getParameter("filter"));

        request.setAttribute("overview", adminDashboardDAO.getOverviewStats());
        request.setAttribute("currentPath", servletPath);
        request.setAttribute("searchQuery", searchQuery);
        request.setAttribute("selectedFilter", filter);

        HttpSession session = request.getSession(false);
        if (session != null) {
            Object flashMessage = session.getAttribute("adminFlashMessage");
            if (flashMessage != null) {
                request.setAttribute("flashMessage", flashMessage);
                session.removeAttribute("adminFlashMessage");
            }
        }

        switch (servletPath) {
            case "/admin/staff":
                request.setAttribute("pageTitle", "Staff Access");
                request.setAttribute("pageDescription", "Manage workshop owner, front desk, and mechanic accounts with live role and status data.");
                request.setAttribute("staffOverview", adminDashboardDAO.getStaffOverview());
                request.setAttribute("usersPreview", adminDashboardDAO.getStaffMembers(filter, searchQuery));
                break;
            case "/admin/vehicles":
                request.setAttribute("pageTitle", "Vehicle Management");
                request.setAttribute("pageDescription", "Review customer vehicles, soft-deleted records, and deletion reasons.");
                request.setAttribute("vehiclesPreview", adminDashboardDAO.getVehiclesPreview());
                request.setAttribute("deletionReasonsPreview", adminDashboardDAO.getDeletionReasonsPreview());
                break;
            case "/admin/services":
                request.setAttribute("pageTitle", "Service Types");
                request.setAttribute("pageDescription", "Maintain the workshop service catalog, categories, and pricing.");
                request.setAttribute("servicesPreview", adminDashboardDAO.getServiceTypesPreview());
                break;
            case "/admin/inventory":
                request.setAttribute("pageTitle", "Master Inventory");
                request.setAttribute("pageDescription", "Track part stock, current value, supplier linkage, and low-stock pressure.");
                request.setAttribute("inventoryOverview", adminDashboardDAO.getInventoryOverview());
                request.setAttribute("partsPreview", adminDashboardDAO.getInventoryItems(filter, searchQuery));
                break;
            case "/admin/suppliers":
                request.setAttribute("pageTitle", "Suppliers");
                request.setAttribute("pageDescription", "View real supplier relationships based on linked parts and current stocked value.");
                request.setAttribute("supplierOverview", adminDashboardDAO.getSupplierOverview());
                request.setAttribute("suppliersPreview", adminDashboardDAO.getSuppliers(searchQuery));
                break;
            case "/admin/bookings":
                request.setAttribute("pageTitle", "Bookings");
                request.setAttribute("pageDescription", "Review current booking demand, statuses, and latest customer activity.");
                request.setAttribute("bookingsPreview", adminDashboardDAO.getBookingsPreview());
                request.setAttribute("activities", adminDashboardDAO.getRecentActivities());
                break;
            case "/admin/job-orders":
                request.setAttribute("pageTitle", "Job Orders");
                request.setAttribute("pageDescription", "Track mechanic allocation, open jobs, and live workshop workload.");
                request.setAttribute("jobOrdersPreview", adminDashboardDAO.getJobOrdersPreview());
                request.setAttribute("mechanicWorkload", adminDashboardDAO.getMechanicWorkload());
                break;
            case "/admin/reports":
                request.setAttribute("pageTitle", "Financial Reports");
                request.setAttribute("pageDescription", "Monitor paid revenue, parts cost, margin, service mix, and payment activity from live records.");
                request.setAttribute("financialSummary", adminDashboardDAO.getFinancialSummary());
                request.setAttribute("salesReportSummary", adminDashboardDAO.getSalesReportSummary());
                request.setAttribute("paymentsPreview", adminDashboardDAO.getTransactionLog(16));
                request.setAttribute("bookingTrend", adminDashboardDAO.getBookingTrendLast30Days());
                request.setAttribute("revenueTrend", adminDashboardDAO.getRevenueTrendByMonth(5));
                request.setAttribute("expenseTrend", adminDashboardDAO.getExpenseTrendByMonth(5));
                request.setAttribute("serviceRevenueBreakdown", adminDashboardDAO.getServiceRevenueBreakdown());
                request.setAttribute("mechanicWorkload", adminDashboardDAO.getMechanicWorkload());
                request.setAttribute("mechanicProductivityReport", adminDashboardDAO.getMechanicProductivityReport());
                request.setAttribute("partUsageReport", adminDashboardDAO.getPartUsageReport());
                request.setAttribute("salesByServiceReport", adminDashboardDAO.getSalesByServiceReport());
                break;
            case "/admin/settings":
                request.setAttribute("pageTitle", "System Settings");
                request.setAttribute("pageDescription", "Role setup, deletion reasons, and owner-level admin controls.");
                request.setAttribute("rolesPreview", adminDashboardDAO.getRolesPreview());
                request.setAttribute("deletionReasonsPreview", adminDashboardDAO.getDeletionReasonsPreview());
                break;
            default:
                response.sendRedirect(request.getContextPath() + "/admin/dashboard");
                return;
        }

        request.getRequestDispatcher("/admin/section.jsp").forward(request, response);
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

    private String trim(String value) {
        return value == null ? "" : value.trim();
    }
}
