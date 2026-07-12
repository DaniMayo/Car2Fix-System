<%@page import="java.util.Collections"%>
<%@page import="java.util.List"%>
<%@page import="java.util.Map"%>
<%@page import="java.math.BigDecimal"%>
<%@page import="java.math.RoundingMode"%>
<%@page import="java.time.Month"%>
<%@page import="java.time.LocalDate"%>
<%@page import="java.time.YearMonth"%>
<%@page import="model.User"%>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%!
    private String esc(Object value) {
        if (value == null) return "";
        return String.valueOf(value)
                .replace("&", "&amp;")
                .replace("<", "&lt;")
                .replace(">", "&gt;")
                .replace("\"", "&quot;")
                .replace("'", "&#39;");
    }

    private String text(Object value, String fallback) {
        if (value == null) return fallback;
        String str = String.valueOf(value).trim();
        return str.isEmpty() ? fallback : str;
    }

    private String money(Object value) {
        if (value == null) return "0.00";
        if (value instanceof BigDecimal) {
            return ((BigDecimal) value).setScale(2, RoundingMode.HALF_UP).toPlainString();
        }
        if (value instanceof Number) {
            return BigDecimal.valueOf(((Number) value).doubleValue()).setScale(2, RoundingMode.HALF_UP).toPlainString();
        }
        return esc(value);
    }

    private int intValue(Object value) {
        if (value == null) return 0;
        if (value instanceof Number) return ((Number) value).intValue();
        if (value instanceof Boolean) return ((Boolean) value) ? 1 : 0;
        try {
            return Integer.parseInt(String.valueOf(value));
        } catch (NumberFormatException ex) {
            return 0;
        }
    }

    private double doubleValue(Object value) {
        if (value == null) return 0;
        if (value instanceof Number) return ((Number) value).doubleValue();
        try {
            return Double.parseDouble(String.valueOf(value));
        } catch (NumberFormatException ex) {
            return 0;
        }
    }

    private double maxValue(List<Map<String, Object>> rows) {
        double max = 1;
        if (rows == null) return max;
        for (Map<String, Object> row : rows) {
            max = Math.max(max, doubleValue(row.get("value")));
        }
        return max <= 0 ? 1 : max;
    }

    private boolean isCurrent(String currentPath, String expectedPath) {
        return expectedPath.equals(currentPath);
    }

    private String initials(String value) {
        if (value == null || value.trim().isEmpty()) return "NA";
        String[] parts = value.trim().split("\\s+");
        StringBuilder out = new StringBuilder();
        for (String part : parts) {
            if (!part.isEmpty()) out.append(Character.toUpperCase(part.charAt(0)));
            if (out.length() == 2) break;
        }
        return out.length() == 0 ? "NA" : out.toString();
    }
%>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 1) {
        response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
        return;
    }

    String currentPath = (String) request.getAttribute("currentPath");
    String pageTitle = text(request.getAttribute("pageTitle"), "Owner Module");
    String pageDescription = text(request.getAttribute("pageDescription"), "");
    String searchQuery = text(request.getAttribute("searchQuery"), "");
    String selectedFilter = text(request.getAttribute("selectedFilter"), "all");
    int selectedMonth = intValue(request.getAttribute("selectedMonth"));
    int selectedYear = intValue(request.getAttribute("selectedYear"));
    LocalDate today = LocalDate.now();
    if (selectedMonth <= 0) selectedMonth = today.getMonthValue();
    if (selectedYear <= 0) selectedYear = today.getYear();
    YearMonth selectedPeriod = YearMonth.of(selectedYear, selectedMonth);
    String selectedMonthLabel = Month.of(selectedMonth).name().substring(0, 1) + Month.of(selectedMonth).name().substring(1).toLowerCase();
    String reportingPeriodLabel = "1 " + selectedMonthLabel + " " + selectedYear + " - " + selectedPeriod.atEndOfMonth().getDayOfMonth() + " " + selectedMonthLabel + " " + selectedYear;

    Map<String, Object> overview = (Map<String, Object>) request.getAttribute("overview");
    Map<String, Object> staffOverview = (Map<String, Object>) request.getAttribute("staffOverview");
    Map<String, Object> inventoryOverview = (Map<String, Object>) request.getAttribute("inventoryOverview");
    Map<String, Object> supplierOverview = (Map<String, Object>) request.getAttribute("supplierOverview");
    Map<String, Object> financialSummary = (Map<String, Object>) request.getAttribute("financialSummary");
    Map<String, Object> salesReportSummary = (Map<String, Object>) request.getAttribute("salesReportSummary");

    List<Map<String, Object>> usersPreview = (List<Map<String, Object>>) request.getAttribute("usersPreview");
    List<Map<String, Object>> vehiclesPreview = (List<Map<String, Object>>) request.getAttribute("vehiclesPreview");
    List<Map<String, Object>> servicesPreview = (List<Map<String, Object>>) request.getAttribute("servicesPreview");
    List<Map<String, Object>> partsPreview = (List<Map<String, Object>>) request.getAttribute("partsPreview");
    List<Map<String, Object>> suppliersPreview = (List<Map<String, Object>>) request.getAttribute("suppliersPreview");
    List<Map<String, Object>> bookingsPreview = (List<Map<String, Object>>) request.getAttribute("bookingsPreview");
    List<Map<String, Object>> jobOrdersPreview = (List<Map<String, Object>>) request.getAttribute("jobOrdersPreview");
    List<Map<String, Object>> paymentsPreview = (List<Map<String, Object>>) request.getAttribute("paymentsPreview");
    List<Map<String, Object>> rolesPreview = (List<Map<String, Object>>) request.getAttribute("rolesPreview");
    List<Map<String, Object>> deletionReasonsPreview = (List<Map<String, Object>>) request.getAttribute("deletionReasonsPreview");
    List<Map<String, Object>> activities = (List<Map<String, Object>>) request.getAttribute("activities");
    List<Map<String, Object>> bookingTrend = (List<Map<String, Object>>) request.getAttribute("bookingTrend");
    List<Map<String, Object>> revenueTrend = (List<Map<String, Object>>) request.getAttribute("revenueTrend");
    List<Map<String, Object>> expenseTrend = (List<Map<String, Object>>) request.getAttribute("expenseTrend");
    List<Map<String, Object>> serviceRevenueBreakdown = (List<Map<String, Object>>) request.getAttribute("serviceRevenueBreakdown");
    List<Map<String, Object>> mechanicWorkload = (List<Map<String, Object>>) request.getAttribute("mechanicWorkload");
    List<Map<String, Object>> mechanicProductivityReport = (List<Map<String, Object>>) request.getAttribute("mechanicProductivityReport");
    List<Map<String, Object>> partUsageReport = (List<Map<String, Object>>) request.getAttribute("partUsageReport");
    List<Map<String, Object>> salesByServiceReport = (List<Map<String, Object>>) request.getAttribute("salesByServiceReport");
    String flashMessage = (String) request.getAttribute("flashMessage");

    if (overview == null) overview = Collections.emptyMap();
    if (staffOverview == null) staffOverview = Collections.emptyMap();
    if (inventoryOverview == null) inventoryOverview = Collections.emptyMap();
    if (supplierOverview == null) supplierOverview = Collections.emptyMap();
    if (financialSummary == null) financialSummary = Collections.emptyMap();
    if (salesReportSummary == null) salesReportSummary = Collections.emptyMap();
    if (usersPreview == null) usersPreview = Collections.emptyList();
    if (vehiclesPreview == null) vehiclesPreview = Collections.emptyList();
    if (servicesPreview == null) servicesPreview = Collections.emptyList();
    if (partsPreview == null) partsPreview = Collections.emptyList();
    if (suppliersPreview == null) suppliersPreview = Collections.emptyList();
    if (bookingsPreview == null) bookingsPreview = Collections.emptyList();
    if (jobOrdersPreview == null) jobOrdersPreview = Collections.emptyList();
    if (paymentsPreview == null) paymentsPreview = Collections.emptyList();
    if (rolesPreview == null) rolesPreview = Collections.emptyList();
    if (deletionReasonsPreview == null) deletionReasonsPreview = Collections.emptyList();
    if (activities == null) activities = Collections.emptyList();
    if (bookingTrend == null) bookingTrend = Collections.emptyList();
    if (revenueTrend == null) revenueTrend = Collections.emptyList();
    if (expenseTrend == null) expenseTrend = Collections.emptyList();
    if (serviceRevenueBreakdown == null) serviceRevenueBreakdown = Collections.emptyList();
    if (mechanicWorkload == null) mechanicWorkload = Collections.emptyList();
    if (mechanicProductivityReport == null) mechanicProductivityReport = Collections.emptyList();
    if (partUsageReport == null) partUsageReport = Collections.emptyList();
    if (salesByServiceReport == null) salesByServiceReport = Collections.emptyList();

    double revenueMax = maxValue(revenueTrend);
    double expenseMax = maxValue(expenseTrend);
    double serviceBreakdownMax = maxValue(serviceRevenueBreakdown);
    double workloadMax = maxValue(mechanicWorkload);
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title><%= esc(pageTitle) %> - Car2Fix</title>
        <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
        <link rel="stylesheet" href="${pageContext.request.contextPath}/admin/admin-ui.css">
    </head>
    <body>
        <div class="admin-layout">
            <aside class="admin-sidebar">
                <div class="brand">
                    <h1><i class="fas fa-chart-line"></i> Car2Fix</h1>
                    <p>Owner business portal</p>
                </div>

                <div class="nav-group">
                    <div class="nav-label">Business</div>
                    <ul class="admin-nav">
                        <li><a href="${pageContext.request.contextPath}/admin/dashboard" class="<%= isCurrent(currentPath, "/admin/dashboard") ? "active" : "" %>"><i class="fas fa-gauge-high"></i><span>Dashboard</span></a></li>
                        <li><a href="${pageContext.request.contextPath}/admin/reports" class="<%= isCurrent(currentPath, "/admin/reports") ? "active" : "" %>"><i class="fas fa-chart-pie"></i><span>Financial Reports</span></a></li>
                    </ul>
                </div>

                <div class="nav-group">
                    <div class="nav-label">Supply Chain</div>
                    <ul class="admin-nav">
                        <li><a href="${pageContext.request.contextPath}/admin/inventory" class="<%= isCurrent(currentPath, "/admin/inventory") ? "active" : "" %>"><i class="fas fa-boxes-stacked"></i><span>Master Inventory</span><span class="badge"><%= intValue(overview.get("lowStockParts")) + intValue(overview.get("outOfStockParts")) %></span></a></li>
                        <li><a href="${pageContext.request.contextPath}/admin/suppliers" class="<%= isCurrent(currentPath, "/admin/suppliers") ? "active" : "" %>"><i class="fas fa-truck-field"></i><span>Suppliers</span></a></li>
                    </ul>
                </div>

                <div class="nav-group">
                    <div class="nav-label">Management</div>
                    <ul class="admin-nav">
                        <li><a href="${pageContext.request.contextPath}/admin/staff" class="<%= isCurrent(currentPath, "/admin/staff") ? "active" : "" %>"><i class="fas fa-users-gear"></i><span>Staff Access</span></a></li>
                    </ul>
                </div>

                <div class="nav-group">
                    <div class="nav-label">Operations</div>
                    <ul class="admin-nav">
                        <li><a href="${pageContext.request.contextPath}/admin/bookings" class="<%= isCurrent(currentPath, "/admin/bookings") ? "active" : "" %>"><i class="fas fa-calendar-check"></i><span>Bookings</span></a></li>
                        <li><a href="${pageContext.request.contextPath}/admin/job-orders" class="<%= isCurrent(currentPath, "/admin/job-orders") ? "active" : "" %>"><i class="fas fa-clipboard-list"></i><span>Job Orders</span></a></li>
                        <li><a href="${pageContext.request.contextPath}/admin/vehicles" class="<%= isCurrent(currentPath, "/admin/vehicles") ? "active" : "" %>"><i class="fas fa-car-side"></i><span>Vehicles</span></a></li>
                        <li><a href="${pageContext.request.contextPath}/admin/services" class="<%= isCurrent(currentPath, "/admin/services") ? "active" : "" %>"><i class="fas fa-screwdriver-wrench"></i><span>Services</span></a></li>
                        <li><a href="${pageContext.request.contextPath}/admin/settings" class="<%= isCurrent(currentPath, "/admin/settings") ? "active" : "" %>"><i class="fas fa-gear"></i><span>Settings</span></a></li>
                    </ul>
                </div>

                <div class="sidebar-foot">
                    <div class="admin-label">Logged In As</div>
                    <div class="admin-name"><%= esc(user.getFullName()) %></div>
                    <div class="admin-role">Workshop Owner</div>
                    <form method="post" action="${pageContext.request.contextPath}/auth">
                        <input type="hidden" name="action" value="logout">
                        <button type="submit" class="logout-btn"><i class="fas fa-sign-out-alt"></i> Logout</button>
                    </form>
                </div>
            </aside>

            <main class="admin-main">
                <section class="topbar">
                    <div>
                        <h1><%= esc(pageTitle) %></h1>
                        <p><%= esc(pageDescription) %></p>
                    </div>
                    <div class="toolbar">
                        <span class="meta-pill"><i class="fas fa-calendar-day"></i> <span><%= java.time.LocalDate.now() %></span></span>
                        <a href="${pageContext.request.contextPath}/admin/dashboard" class="btn-ghost"><i class="fas fa-arrow-left"></i> Dashboard</a>
                    </div>
                </section>

                <% if (flashMessage != null && !flashMessage.trim().isEmpty()) { %>
                <div class="flash success" style="margin-bottom:18px;"><%= esc(flashMessage) %></div>
                <% } %>

                <% if (isCurrent(currentPath, "/admin/staff")) { %>
                <section class="panel">
                    <div class="summary-grid">
                        <article class="stat-card">
                            <div class="stat-icon"><i class="fas fa-users"></i></div>
                            <span class="stat-label">Total Staff</span>
                            <strong class="stat-value"><%= intValue(staffOverview.get("totalStaff")) %></strong>
                        </article>
                        <article class="stat-card">
                            <div class="stat-icon"><i class="fas fa-screwdriver-wrench"></i></div>
                            <span class="stat-label">Mechanics</span>
                            <strong class="stat-value"><%= intValue(staffOverview.get("totalMechanics")) %></strong>
                        </article>
                        <article class="stat-card">
                            <div class="stat-icon"><i class="fas fa-headset"></i></div>
                            <span class="stat-label">Front Desk</span>
                            <strong class="stat-value"><%= intValue(staffOverview.get("totalFrontDesk")) %></strong>
                        </article>
                        <article class="stat-card warn">
                            <div class="stat-icon"><i class="fas fa-user-slash"></i></div>
                            <span class="stat-label">Inactive</span>
                            <strong class="stat-value"><%= intValue(staffOverview.get("inactiveStaff")) %></strong>
                        </article>
                    </div>
                </section>
                <section class="panel">
                    <div class="panel-head">
                        <div>
                            <h3>Staff Directory</h3>
                            <p>Owner, front desk, and mechanics only. Customer accounts are excluded from this view.</p>
                        </div>
                        <a href="${pageContext.request.contextPath}/admin/staff/new" class="btn-primary"><i class="fas fa-user-plus"></i> Add New Staff</a>
                    </div>
                    <form method="get" action="${pageContext.request.contextPath}/admin/staff" class="search-form">
                        <div class="input-shell">
                            <i class="fas fa-search"></i>
                            <input type="text" name="q" value="<%= esc(searchQuery) %>" placeholder="Search by name or login ID">
                        </div>
                        <button type="submit" class="btn-secondary">Search</button>
                    </form>
                    <div class="filter-pills">
                        <a href="${pageContext.request.contextPath}/admin/staff" class="filter-pill <%= "all".equalsIgnoreCase(selectedFilter) || selectedFilter.isEmpty() ? "active" : "" %>">All Staff</a>
                        <a href="${pageContext.request.contextPath}/admin/staff?filter=mechanic" class="filter-pill <%= "mechanic".equalsIgnoreCase(selectedFilter) ? "active" : "" %>">Mechanics</a>
                        <a href="${pageContext.request.contextPath}/admin/staff?filter=staff" class="filter-pill <%= "staff".equalsIgnoreCase(selectedFilter) ? "active" : "" %>">Front Desk</a>
                        <a href="${pageContext.request.contextPath}/admin/staff?filter=admin" class="filter-pill <%= "admin".equalsIgnoreCase(selectedFilter) ? "active" : "" %>">Admins</a>
                    </div>
                    <div class="table-wrap">
                        <table>
                            <thead>
                                <tr>
                                    <th>Employee</th>
                                    <th>Role</th>
                                    <th>Contact</th>
                                    <th>Status</th>
                                    <th>Created</th>
                                    <th>Actions</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% if (usersPreview.isEmpty()) { %>
                                <tr><td colspan="6" class="muted">No staff records matched your search.</td></tr>
                                <% } else {
                                       for (Map<String, Object> row : usersPreview) { %>
                                <tr>
                                    <td><strong><%= esc(row.get("full_name")) %></strong><div class="cell-sub"><%= esc(row.get("employee_code")) %> • <%= esc(row.get("username")) %></div></td>
                                    <td><span class="status-pill"><%= esc(row.get("role_name")) %></span></td>
                                    <td><%= esc(text(row.get("phone_number"), "-")) %><div class="cell-sub"><%= esc(text(row.get("address"), "-")) %></div></td>
                                    <td><span class="status-pill <%= intValue(row.get("is_active")) == 1 ? "ok" : "danger" %>"><%= intValue(row.get("is_active")) == 1 ? "Active" : "Inactive" %></span></td>
                                    <td><%= esc(text(row.get("created_at"), "-")) %></td>
                                    <td>
                                        <div class="inline-actions">
                                            <a href="${pageContext.request.contextPath}/admin/staff/edit?id=<%= esc(row.get("user_id")) %>" class="btn-secondary"><i class="fas fa-pen"></i> Edit</a>
                                            <form method="post" action="${pageContext.request.contextPath}/admin/staff/status" onsubmit="return confirm('Change this staff account status?');" style="display:inline-flex;">
                                                <input type="hidden" name="staffId" value="<%= esc(row.get("user_id")) %>">
                                                <input type="hidden" name="nextStatus" value="<%= intValue(row.get("is_active")) == 1 ? "inactive" : "active" %>">
                                                <button type="submit" class="btn-ghost">
                                                    <i class="fas <%= intValue(row.get("is_active")) == 1 ? "fa-user-slash" : "fa-user-check" %>"></i>
                                                    <%= intValue(row.get("is_active")) == 1 ? "Deactivate" : "Activate" %>
                                                </button>
                                            </form>
                                            <form method="post" action="${pageContext.request.contextPath}/admin/staff/delete" onsubmit="return confirm('Delete this staff account? This will hide it from the staff directory.');" style="display:inline-flex;">
                                                <input type="hidden" name="staffId" value="<%= esc(row.get("user_id")) %>">
                                                <button type="submit" class="btn-ghost"><i class="fas fa-trash"></i> Delete</button>
                                            </form>
                                        </div>
                                    </td>
                                </tr>
                                <%     }
                                   } %>
                            </tbody>
                        </table>
                    </div>
                </section>
                <% } %>

                <% if (isCurrent(currentPath, "/admin/inventory")) { %>
                <section class="panel">
                    <div class="summary-grid">
                        <article class="stat-card">
                            <div class="stat-icon"><i class="fas fa-cubes"></i></div>
                            <span class="stat-label">Total SKUs</span>
                            <strong class="stat-value"><%= intValue(inventoryOverview.get("totalSkus")) %></strong>
                        </article>
                        <article class="stat-card warn">
                            <div class="stat-icon"><i class="fas fa-triangle-exclamation"></i></div>
                            <span class="stat-label">Low Stock</span>
                            <strong class="stat-value"><%= intValue(inventoryOverview.get("lowStockCount")) %></strong>
                        </article>
                        <article class="stat-card">
                            <div class="stat-icon"><i class="fas fa-dollar-sign"></i></div>
                            <span class="stat-label">Total Value</span>
                            <strong class="stat-value">RM <%= money(inventoryOverview.get("inventoryValue")) %></strong>
                        </article>
                        <article class="stat-card">
                            <div class="stat-icon"><i class="fas fa-truck-fast"></i></div>
                            <span class="stat-label">Suppliers Linked</span>
                            <strong class="stat-value"><%= intValue(inventoryOverview.get("activeSuppliers")) %></strong>
                        </article>
                    </div>
                </section>
                <section class="panel">
                    <div class="panel-head">
                        <div>
                            <h3>Inventory Register</h3>
                            <p>Real parts, stock levels, supplier links, and current stock value.</p>
                        </div>
                        <a href="${pageContext.request.contextPath}/admin/inventory/new" class="btn-primary"><i class="fas fa-plus"></i> Add Part</a>
                    </div>
                    <form method="get" action="${pageContext.request.contextPath}/admin/inventory" class="search-form">
                        <div class="input-shell">
                            <i class="fas fa-search"></i>
                            <input type="text" name="q" value="<%= esc(searchQuery) %>" placeholder="Search part name, ID, or supplier">
                        </div>
                        <button type="submit" class="btn-secondary">Search</button>
                    </form>
                    <div class="filter-pills">
                        <a href="${pageContext.request.contextPath}/admin/inventory" class="filter-pill <%= "all".equalsIgnoreCase(selectedFilter) || selectedFilter.isEmpty() ? "active" : "" %>">All Parts</a>
                        <a href="${pageContext.request.contextPath}/admin/inventory?filter=low" class="filter-pill <%= "low".equalsIgnoreCase(selectedFilter) ? "active" : "" %>">Low Stock</a>
                        <a href="${pageContext.request.contextPath}/admin/inventory?filter=out" class="filter-pill <%= "out".equalsIgnoreCase(selectedFilter) ? "active" : "" %>">Out of Stock</a>
                    </div>
                    <div class="table-wrap">
                        <table>
                            <thead>
                                <tr>
                                    <th>Part</th>
                                    <th>Category</th>
                                    <th>Supplier</th>
                                    <th>Stock Level</th>
                                    <th class="align-right">Unit Price</th>
                                    <th>Actions</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% if (partsPreview.isEmpty()) { %>
                                <tr><td colspan="6" class="muted">No inventory items matched your search.</td></tr>
                                <% } else {
                                       for (Map<String, Object> row : partsPreview) { %>
                                <tr>
                                    <td><strong><%= esc(row.get("part_name")) %></strong><div class="cell-sub"><%= esc(row.get("part_id")) %></div></td>
                                    <td><%= esc(text(row.get("category"), "Uncategorized")) %></td>
                                    <td><%= esc(text(row.get("supplier_name"), "No supplier linked")) %></td>
                                    <td>
                                        <span class="status-pill <%= intValue(row.get("quantity_on_hand")) <= 0 ? "danger" : (intValue(row.get("quantity_on_hand")) <= intValue(row.get("min_threshold")) ? "warn" : "ok") %>"><%= esc(row.get("quantity_on_hand")) %> in stock</span>
                                        <div class="cell-sub">Min threshold: <%= esc(row.get("min_threshold")) %></div>
                                    </td>
                                    <td class="align-right">RM <%= money(row.get("unit_price")) %></td>
                                    <td>
                                        <div class="inline-actions">
                                            <a href="${pageContext.request.contextPath}/admin/inventory/edit?id=<%= esc(row.get("part_id")) %>" class="btn-secondary"><i class="fas fa-pen"></i> Edit</a>
                                            <form method="post" action="${pageContext.request.contextPath}/admin/inventory/delete" onsubmit="return confirm('Delete this inventory item? This cannot be deleted if it is already used in job orders.');" style="display:inline-flex;">
                                                <input type="hidden" name="partId" value="<%= esc(row.get("part_id")) %>">
                                                <button type="submit" class="btn-ghost"><i class="fas fa-trash"></i> Delete</button>
                                            </form>
                                        </div>
                                    </td>
                                </tr>
                                <%     }
                                   } %>
                            </tbody>
                        </table>
                    </div>
                </section>
                <% } %>

                <% if (isCurrent(currentPath, "/admin/suppliers")) { %>
                <section class="panel">
                    <div class="summary-grid">
                        <article class="stat-card">
                            <div class="stat-icon"><i class="fas fa-handshake"></i></div>
                            <span class="stat-label">Total Suppliers</span>
                            <strong class="stat-value"><%= intValue(supplierOverview.get("totalSuppliers")) %></strong>
                        </article>
                        <article class="stat-card">
                            <div class="stat-icon"><i class="fas fa-link"></i></div>
                            <span class="stat-label">Linked Suppliers</span>
                            <strong class="stat-value"><%= intValue(supplierOverview.get("linkedSuppliers")) %></strong>
                        </article>
                        <article class="stat-card">
                            <div class="stat-icon"><i class="fas fa-file-invoice-dollar"></i></div>
                            <span class="stat-label">Supplied Stock Value</span>
                            <strong class="stat-value">RM <%= money(supplierOverview.get("suppliedInventoryValue")) %></strong>
                        </article>
                        <article class="stat-card">
                            <div class="stat-icon"><i class="fas fa-boxes-stacked"></i></div>
                            <span class="stat-label">Low Stock Impact</span>
                            <strong class="stat-value"><%= intValue(overview.get("lowStockParts")) + intValue(overview.get("outOfStockParts")) %></strong>
                        </article>
                    </div>
                </section>
                <section class="panel">
                    <div class="panel-head">
                        <div>
                            <h3>Supplier Directory</h3>
                            <p>Built from supplier records already linked to your parts inventory.</p>
                        </div>
                        <a href="${pageContext.request.contextPath}/admin/suppliers/new" class="btn-primary"><i class="fas fa-plus"></i> Add Supplier</a>
                    </div>
                    <form method="get" action="${pageContext.request.contextPath}/admin/suppliers" class="search-form">
                        <div class="input-shell">
                            <i class="fas fa-search"></i>
                            <input type="text" name="q" value="<%= esc(searchQuery) %>" placeholder="Search supplier name or contact info">
                        </div>
                        <button type="submit" class="btn-secondary">Search</button>
                    </form>
                    <div class="supplier-grid">
                        <% if (suppliersPreview.isEmpty()) { %>
                        <div class="empty-state">No suppliers matched your search.</div>
                        <% } else {
                               for (Map<String, Object> row : suppliersPreview) { %>
                        <article class="supplier-card">
                            <div class="supplier-top">
                                <div class="inline-actions">
                                    <div class="supplier-monogram"><%= esc(initials(text(row.get("supplier_name"), "NA"))) %></div>
                                    <div>
                                        <strong><%= esc(row.get("supplier_name")) %></strong>
                                        <div class="cell-sub">ID <%= esc(row.get("supplier_id")) %></div>
                                    </div>
                                </div>
                                <span class="status-pill <%= intValue(row.get("linked_parts")) > 0 ? "ok" : "warn" %>"><%= intValue(row.get("linked_parts")) > 0 ? "Active" : "No linked parts" %></span>
                            </div>
                            <div class="supplier-meta">
                                <div class="muted"><i class="fas fa-address-card"></i> <%= esc(text(row.get("supplier_contact_info"), "No contact info saved")) %></div>
                            </div>
                            <div class="tag-list" style="margin-bottom:16px;">
                                <% String categories = text(row.get("categories"), "Uncategorized");
                                   for (String part : categories.split(",\\s*")) { %>
                                <span class="tag"><%= esc(part) %></span>
                                <% } %>
                            </div>
                            <div class="supplier-foot">
                                <div>
                                    <div class="cell-sub">Linked parts</div>
                                    <strong><%= esc(row.get("linked_parts")) %></strong>
                                </div>
                                <div>
                                    <div class="cell-sub">Stock value</div>
                                    <strong>RM <%= money(row.get("inventory_value")) %></strong>
                                </div>
                            </div>
                            <div class="inline-actions" style="margin-top:16px;">
                                <a href="${pageContext.request.contextPath}/admin/suppliers/edit?id=<%= esc(row.get("supplier_id")) %>" class="btn-secondary"><i class="fas fa-pen"></i> Edit</a>
                                <form method="post" action="${pageContext.request.contextPath}/admin/suppliers/delete" onsubmit="return confirm('Delete this supplier? This cannot be deleted while parts are still linked to it.');" style="display:inline-flex;">
                                    <input type="hidden" name="supplierId" value="<%= esc(row.get("supplier_id")) %>">
                                    <button type="submit" class="btn-ghost"><i class="fas fa-trash"></i> Delete</button>
                                </form>
                            </div>
                        </article>
                        <%     }
                           } %>
                    </div>
                </section>
                <% } %>

                <% if (isCurrent(currentPath, "/admin/reports")) { %>
                <section class="panel sales-report-hero">
                    <div class="sales-report-hero-copy">
                        <div class="eyebrow"><i class="fas fa-chart-column"></i> Monthly Sales Report</div>
                        <h3>Sales Performance Snapshot</h3>
                        <p>A cleaner owner-ready summary of paid revenue, margins, service mix, mechanic output, and transaction flow for the selected reporting month.</p>
                    </div>
                    <div class="sales-report-hero-actions">
                        <form method="get" action="<%= request.getContextPath() %>/admin/reports" class="toolbar-form report-filter-form" id="ownerReportFilterForm">
                            <div class="select-shell">
                                <i class="fas fa-calendar"></i>
                                <select name="month" id="ownerReportMonth">
                                    <% for (int month = 1; month <= 12; month++) { %>
                                    <option value="<%= month %>" <%= month == selectedMonth ? "selected" : "" %>><%= Month.of(month).name().substring(0, 1) + Month.of(month).name().substring(1).toLowerCase() %></option>
                                    <% } %>
                                </select>
                            </div>
                            <div class="select-shell">
                                <i class="fas fa-clock"></i>
                                <select name="year" id="ownerReportYear">
                                    <% for (int year = today.getYear() + 1; year >= today.getYear() - 3; year--) { %>
                                    <option value="<%= year %>" <%= year == selectedYear ? "selected" : "" %>><%= year %></option>
                                    <% } %>
                                </select>
                            </div>
                            <button type="submit" class="btn-secondary"><i class="fas fa-filter"></i> Apply</button>
                        </form>
                        <span class="meta-pill"><i class="fas fa-calendar"></i> <%= selectedMonthLabel %> <%= selectedYear %></span>
                        <span class="meta-pill"><i class="fas fa-calendar-week"></i> Period: <%= reportingPeriodLabel %></span>
                        <span class="meta-pill"><i class="fas fa-clock"></i> Generated on <%= java.time.LocalDate.now() %></span>
                        <a class="btn-primary" href="<%= request.getContextPath() %>/admin/reports/print?month=<%= selectedMonth %>&year=<%= selectedYear %>" target="_blank" rel="noopener" id="ownerPrintReportLink"><i class="fas fa-file-lines"></i> Print Report</a>
                    </div>
                </section>
                <section class="panel sales-metrics-panel">
                    <div class="panel-head">
                        <div>
                            <h3>Executive Summary</h3>
                            <p>Top-line financial performance from paid invoices and recorded parts usage.</p>
                        </div>
                    </div>
                    <div class="summary-grid sales-summary-grid">
                        <article class="stat-card">
                            <div class="stat-icon"><i class="fas fa-wallet"></i></div>
                            <span class="stat-label">Gross Revenue</span>
                            <strong class="stat-value">RM <%= money(financialSummary.get("grossRevenue")) %></strong>
                        </article>
                        <article class="stat-card warn">
                            <div class="stat-icon"><i class="fas fa-box-open"></i></div>
                            <span class="stat-label">COGS (Parts Cost)</span>
                            <strong class="stat-value">RM <%= money(financialSummary.get("partsCost")) %></strong>
                        </article>
                        <article class="stat-card">
                            <div class="stat-icon"><i class="fas fa-briefcase"></i></div>
                            <span class="stat-label">Labor Revenue</span>
                            <strong class="stat-value">RM <%= money(financialSummary.get("laborRevenue")) %></strong>
                        </article>
                        <article class="stat-card success">
                            <div class="stat-icon"><i class="fas fa-chart-line"></i></div>
                            <span class="stat-label">Net Profit</span>
                            <strong class="stat-value">RM <%= money(financialSummary.get("netProfit")) %></strong>
                            <div class="stat-note">Margin <%= money(financialSummary.get("profitMargin")) %>%</div>
                        </article>
                    </div>
                    <div class="report-kpi-stack">
                        <article class="report-kpi-row">
                            <div class="report-kpi-icon"><i class="fas fa-sack-dollar"></i></div>
                            <div class="report-kpi-copy">
                                <div class="report-kpi-label">Total Sales</div>
                                <div class="report-kpi-note">Collected from paid invoices for the selected period</div>
                            </div>
                            <div class="report-kpi-value">RM <%= money(salesReportSummary.get("totalSales")) %></div>
                        </article>
                        <article class="report-kpi-row">
                            <div class="report-kpi-icon"><i class="fas fa-file-invoice-dollar"></i></div>
                            <div class="report-kpi-copy">
                                <div class="report-kpi-label">Paid Invoices</div>
                                <div class="report-kpi-note">Closed transactions recorded as paid</div>
                            </div>
                            <div class="report-kpi-value"><%= intValue(salesReportSummary.get("paidInvoices")) %></div>
                        </article>
                        <article class="report-kpi-row">
                            <div class="report-kpi-icon"><i class="fas fa-chart-simple"></i></div>
                            <div class="report-kpi-copy">
                                <div class="report-kpi-label">Average Sale</div>
                                <div class="report-kpi-note">Mean revenue per paid invoice</div>
                            </div>
                            <div class="report-kpi-value">RM <%= money(salesReportSummary.get("averageSale")) %></div>
                        </article>
                        <article class="report-kpi-row">
                            <div class="report-kpi-icon"><i class="fas fa-boxes-stacked"></i></div>
                            <div class="report-kpi-copy">
                                <div class="report-kpi-label">Parts Units Used</div>
                                <div class="report-kpi-note">Consumed across paid jobs in the selected period</div>
                            </div>
                            <div class="report-kpi-value"><%= intValue(salesReportSummary.get("partsUnitsUsed")) %></div>
                        </article>
                    </div>
                    <div class="report-highlight-grid sales-highlight-grid">
                        <article class="insight-card report-insight-card">
                            <span class="mini-pill">Top Mechanic</span>
                            <strong><%= esc(text(salesReportSummary.get("topMechanic"), "No data")) %></strong>
                            <div class="trend-note positive"><%= intValue(salesReportSummary.get("topMechanicJobs")) %> paid jobs completed in the selected period</div>
                        </article>
                        <article class="insight-card report-insight-card">
                            <span class="mini-pill">Best-Selling Service</span>
                            <strong><%= esc(text(salesReportSummary.get("topService"), "No data")) %></strong>
                            <div class="trend-note positive">RM <%= money(salesReportSummary.get("topServiceRevenue")) %> in paid sales</div>
                        </article>
                        <article class="insight-card report-insight-card">
                            <span class="mini-pill">Completed Jobs</span>
                            <strong><%= intValue(salesReportSummary.get("completedJobs")) %> jobs</strong>
                            <div class="muted">Paid and closed work orders in the selected period.</div>
                        </article>
                    </div>
                </section>
                <div class="sales-report-grid">
                    <section class="panel sales-chart-panel">
                        <div class="panel-head">
                            <div>
                                <h3>Revenue vs Parts Cost</h3>
                                <p>Monthly comparison using paid invoices and actual parts used on those jobs.</p>
                            </div>
                        </div>
                        <div class="chart-area">
                            <% if (revenueTrend.isEmpty() && expenseTrend.isEmpty()) { %>
                            <div class="empty-state">No financial trend data is available yet.</div>
                            <% } else {
                                   int count = Math.max(revenueTrend.size(), expenseTrend.size());
                                   for (int i = 0; i < count; i++) {
                                       Map<String, Object> revenueRow = i < revenueTrend.size() ? revenueTrend.get(i) : Collections.<String, Object>emptyMap();
                                       Map<String, Object> expenseRow = i < expenseTrend.size() ? expenseTrend.get(i) : Collections.<String, Object>emptyMap();
                                       double revenueHeight = (doubleValue(revenueRow.get("value")) / revenueMax) * 190.0;
                                       double expenseHeight = (doubleValue(expenseRow.get("value")) / expenseMax) * 190.0;
                            %>
                            <div class="chart-column">
                                <div class="inline-actions" style="width:100%; align-items:flex-end; justify-content:center; min-height:200px; gap:6px;">
                                    <div class="chart-bar" style="width:42%; height:<%= Math.max(revenueHeight, 12) %>px;"></div>
                                    <div class="chart-bar expense" style="width:42%; height:<%= Math.max(expenseHeight, 12) %>px;"></div>
                                </div>
                                <div class="chart-label"><%= esc(text(revenueRow.get("label"), text(expenseRow.get("label"), "-"))) %></div>
                            </div>
                            <%     }
                               } %>
                        </div>
                    </section>
                    <section class="panel sales-chart-panel">
                        <div class="panel-head">
                            <div>
                                <h3>Revenue Breakdown</h3>
                                <p>Top services by paid revenue in the selected period.</p>
                            </div>
                        </div>
                        <div class="mini-chart">
                            <% if (serviceRevenueBreakdown.isEmpty()) { %>
                            <div class="empty-state">No service revenue has been recorded for the selected period yet.</div>
                            <% } else {
                                   for (Map<String, Object> row : serviceRevenueBreakdown) {
                                       double width = (doubleValue(row.get("value")) / serviceBreakdownMax) * 100.0;
                            %>
                            <div class="bar-row">
                                <span><%= esc(row.get("label")) %></span>
                                <div class="bar-track"><div class="bar-fill bar-orange" style="width:<%= width %>%"></div></div>
                                <span>RM <%= money(row.get("value")) %></span>
                            </div>
                            <%     }
                               } %>
                        </div>
                    </section>
                </div>
                <div class="sales-report-grid">
                    <section class="panel">
                        <div class="panel-head">
                            <div>
                                <h3>Sales By Service</h3>
                                <p>Which service lines are driving paid sales and average invoice size in the selected period.</p>
                            </div>
                        </div>
                        <div class="table-wrap">
                            <table>
                                <thead>
                                    <tr>
                                        <th>Service</th>
                                        <th>Paid Invoices</th>
                                        <th class="align-right">Average Sale</th>
                                        <th class="align-right">Total Sales</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <% if (salesByServiceReport.isEmpty()) { %>
                                    <tr><td colspan="4" class="muted">No sales-by-service data is available yet.</td></tr>
                                    <% } else {
                                           for (Map<String, Object> row : salesByServiceReport) { %>
                                    <tr>
                                        <td><strong><%= esc(text(row.get("service_name"), "-")) %></strong></td>
                                        <td><%= esc(row.get("invoice_count")) %></td>
                                        <td class="align-right">RM <%= money(row.get("average_sale")) %></td>
                                        <td class="align-right">RM <%= money(row.get("total_sales")) %></td>
                                    </tr>
                                    <%     }
                                       } %>
                                </tbody>
                            </table>
                        </div>
                    </section>
                    <section class="panel">
                        <div class="panel-head">
                            <div>
                                <h3>Part Usage Report</h3>
                                <p>Most-used parts from paid jobs, helping the owner understand fast-moving stock and service consumption.</p>
                            </div>
                        </div>
                        <div class="table-wrap">
                            <table>
                                <thead>
                                    <tr>
                                        <th>Part</th>
                                        <th>Category</th>
                                        <th>Jobs Used</th>
                                        <th class="align-right">Qty Used</th>
                                        <th class="align-right">Usage Value</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <% if (partUsageReport.isEmpty()) { %>
                                    <tr><td colspan="5" class="muted">No part-usage data is available yet.</td></tr>
                                    <% } else {
                                           for (Map<String, Object> row : partUsageReport) { %>
                                    <tr>
                                        <td><strong><%= esc(text(row.get("part_name"), "-")) %></strong></td>
                                        <td><%= esc(text(row.get("category"), "-")) %></td>
                                        <td><%= esc(row.get("jobs_touched")) %></td>
                                        <td class="align-right"><%= esc(row.get("total_qty_used")) %></td>
                                        <td class="align-right">RM <%= money(row.get("usage_value")) %></td>
                                    </tr>
                                    <%     }
                                       } %>
                                </tbody>
                            </table>
                        </div>
                    </section>
                </div>
                <div class="sales-report-grid sales-report-grid-wide">
                <section class="panel">
                    <div class="panel-head">
                        <div>
                            <h3>Mechanic Productivity Report</h3>
                            <p>Compare workshop output by mechanic using completed jobs, open load, paid sales handled, and average completion time.</p>
                        </div>
                    </div>
                    <div class="table-wrap compact-table">
                        <table>
                            <thead>
                                <tr>
                                    <th>Mechanic</th>
                                    <th>Completed Jobs</th>
                                    <th>Open Jobs</th>
                                    <th class="align-right">Sales Handled</th>
                                    <th class="align-right">Avg Completion Time</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% if (mechanicProductivityReport.isEmpty()) { %>
                                <tr><td colspan="5" class="muted">No mechanic productivity data is available yet.</td></tr>
                                <% } else {
                                       for (Map<String, Object> row : mechanicProductivityReport) {
                                           int avgMinutes = intValue(row.get("avg_completion_minutes"));
                                           String avgTime = avgMinutes > 0 ? (avgMinutes / 60) + "h " + (avgMinutes % 60) + "m" : "No completed jobs";
                                %>
                                <tr>
                                    <td><strong><%= esc(text(row.get("mechanic_name"), "-")) %></strong></td>
                                    <td><%= esc(row.get("completed_jobs")) %></td>
                                    <td><%= esc(row.get("open_jobs")) %></td>
                                    <td class="align-right">RM <%= money(row.get("sales_generated")) %></td>
                                    <td class="align-right"><%= esc(avgTime) %></td>
                                </tr>
                                <%     }
                                   } %>
                            </tbody>
                        </table>
                    </div>
                </section>
                <section class="panel">
                    <div class="panel-head">
                        <div>
                            <h3>Monthly Transaction Log</h3>
                            <p>Live payment records joined with service and customer information.</p>
                        </div>
                    </div>
                    <div class="table-wrap compact-table">
                        <table>
                            <thead>
                                <tr>
                                    <th>Invoice</th>
                                    <th>Customer</th>
                                    <th>Service</th>
                                    <th>Method</th>
                                    <th>Status</th>
                                    <th class="align-right">Amount</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% if (paymentsPreview.isEmpty()) { %>
                                <tr><td colspan="6" class="muted">No payment records found.</td></tr>
                                <% } else {
                                       for (Map<String, Object> row : paymentsPreview) { %>
                                <tr>
                                    <td><strong><%= esc(row.get("inv_id")) %></strong><div class="cell-sub"><%= esc(text(row.get("payment_date"), text(row.get("gen_date"), "-"))) %></div></td>
                                    <td><%= esc(text(row.get("customer_name"), "-")) %></td>
                                    <td><%= esc(text(row.get("service_type"), "-")) %></td>
                                    <td><%= esc(text(row.get("payment_method"), "Not recorded")) %></td>
                                    <td><span class="status-pill <%= "Paid".equals(String.valueOf(row.get("payment_status"))) ? "ok" : "warn" %>"><%= esc(row.get("payment_status")) %></span></td>
                                    <td class="align-right">RM <%= money(row.get("total_amount")) %></td>
                                </tr>
                                <%     }
                                   } %>
                            </tbody>
                        </table>
                    </div>
                </section>
                </div>
                <% } %>

                <% if (isCurrent(currentPath, "/admin/bookings")) { %>
                <section class="panel">
                    <div class="panel-head">
                        <div>
                            <h3>Bookings Overview</h3>
                            <p>All booking statuses with customer, vehicle, and service visibility.</p>
                        </div>
                    </div>
                    <div class="table-wrap">
                        <table>
                            <thead><tr><th>Booking</th><th>Customer</th><th>Vehicle</th><th>Requested</th><th>Status</th></tr></thead>
                            <tbody>
                                <% if (bookingsPreview.isEmpty()) { %>
                                <tr><td colspan="5" class="muted">No bookings found.</td></tr>
                                <% } else {
                                       for (Map<String, Object> row : bookingsPreview) { %>
                                <tr>
                                    <td><strong><%= esc(row.get("booking_id")) %></strong><div class="cell-sub"><%= esc(text(row.get("service_type"), "-")) %></div></td>
                                    <td><%= esc(text(row.get("customer_name"), "-")) %></td>
                                    <td><%= esc(text(row.get("license_plate"), "-")) %></td>
                                    <td><%= esc(text(row.get("requested_date"), "-")) %> <%= esc(text(row.get("requested_time"), "")) %></td>
                                    <td><span class="status-pill"><%= esc(row.get("status")) %></span></td>
                                </tr>
                                <%     }
                                   } %>
                            </tbody>
                        </table>
                    </div>
                </section>
                <section class="panel">
                    <div class="panel-head">
                        <div>
                            <h3>Recent Booking Activity</h3>
                            <p>Latest workshop events from bookings, stock alerts, and payments.</p>
                        </div>
                    </div>
                    <div class="activity-list">
                        <% if (activities.isEmpty()) { %>
                        <div class="empty-state">No recent activity found.</div>
                        <% } else {
                               for (Map<String, Object> row : activities) { %>
                        <article class="activity-item">
                            <div class="activity-icon"><i class="fas fa-bolt"></i></div>
                            <div>
                                <strong><%= esc(row.get("activity_text")) %></strong>
                                <div class="muted"><%= esc(text(row.get("activity_meta"), "-")) %> • <%= esc(row.get("activity_time")) %></div>
                            </div>
                        </article>
                        <%     }
                           } %>
                    </div>
                </section>
                <% } %>

                <% if (isCurrent(currentPath, "/admin/job-orders")) { %>
                <section class="panel">
                    <div class="panel-head">
                        <div>
                            <h3>Job Orders</h3>
                            <p>Mechanic assignments, open work, and service execution visibility.</p>
                        </div>
                    </div>
                    <div class="table-wrap">
                        <table>
                            <thead><tr><th>Job Order</th><th>Service</th><th>Vehicle</th><th>Mechanic</th><th>Status</th></tr></thead>
                            <tbody>
                                <% if (jobOrdersPreview.isEmpty()) { %>
                                <tr><td colspan="5" class="muted">No job orders found.</td></tr>
                                <% } else {
                                       for (Map<String, Object> row : jobOrdersPreview) { %>
                                <tr>
                                    <td><strong><%= esc(row.get("job_order_id")) %></strong><div class="cell-sub">Booking <%= esc(text(row.get("booking_id"), "-")) %></div></td>
                                    <td><%= esc(text(row.get("service_type"), "-")) %></td>
                                    <td><%= esc(text(row.get("license_plate"), "-")) %></td>
                                    <td><%= esc(text(row.get("mechanic_name"), "Unassigned")) %></td>
                                    <td><span class="status-pill"><%= esc(text(row.get("status"), "-")) %></span></td>
                                </tr>
                                <%     }
                                   } %>
                            </tbody>
                        </table>
                    </div>
                </section>
                <section class="panel">
                    <div class="panel-head">
                        <div>
                            <h3>Mechanic Workload</h3>
                            <p>Open assigned work by mechanic from current job-order statuses.</p>
                        </div>
                    </div>
                    <div class="mini-chart">
                        <% if (mechanicWorkload.isEmpty()) { %>
                        <div class="empty-state">No mechanic workload data available.</div>
                        <% } else {
                               for (Map<String, Object> row : mechanicWorkload) {
                                   double width = (doubleValue(row.get("value")) / workloadMax) * 100.0;
                        %>
                        <div class="bar-row">
                            <span><%= esc(row.get("label")) %></span>
                            <div class="bar-track"><div class="bar-fill bar-purple" style="width:<%= width %>%"></div></div>
                            <span><%= esc(row.get("value")) %></span>
                        </div>
                        <%     }
                           } %>
                    </div>
                </section>
                <% } %>

                <% if (isCurrent(currentPath, "/admin/vehicles")) { %>
                <section class="panel">
                    <div class="panel-head">
                        <div>
                            <h3>Vehicle Records</h3>
                            <p>Customer vehicles, deleted records, and deletion reason visibility.</p>
                        </div>
                    </div>
                    <div class="table-wrap">
                        <table>
                            <thead><tr><th>Vehicle</th><th>Customer</th><th>Status</th><th>Deleted At</th><th>Reason</th></tr></thead>
                            <tbody>
                                <% if (vehiclesPreview.isEmpty()) { %>
                                <tr><td colspan="5" class="muted">No vehicle records found.</td></tr>
                                <% } else {
                                       for (Map<String, Object> row : vehiclesPreview) { %>
                                <tr>
                                    <td><strong><%= esc(text(row.get("license_plate"), "-")) %></strong><div class="cell-sub"><%= esc(text(row.get("brand_model"), "-")) %></div></td>
                                    <td><%= esc(text(row.get("customer_name"), "-")) %></td>
                                    <td><span class="status-pill <%= intValue(row.get("is_active")) == 1 ? "ok" : "warn" %>"><%= intValue(row.get("is_active")) == 1 ? "Active" : "Inactive" %></span></td>
                                    <td><%= esc(text(row.get("deleted_at"), "-")) %></td>
                                    <td><%= esc(text(row.get("deletion_reason"), "-")) %></td>
                                </tr>
                                <%     }
                                   } %>
                            </tbody>
                        </table>
                    </div>
                </section>
                <% } %>

                <% if (isCurrent(currentPath, "/admin/services")) { %>
                <section class="panel">
                    <div class="panel-head">
                        <div>
                            <h3>Service Catalog</h3>
                            <p>Current service types available for booking and workshop operations.</p>
                        </div>
                        <a href="${pageContext.request.contextPath}/admin/services/new" class="btn-primary"><i class="fas fa-plus"></i> Add Service</a>
                    </div>
                    <div class="table-wrap">
                        <table>
                            <thead><tr><th>Service</th><th>Category</th><th>Base Price</th><th>Description</th><th>Actions</th></tr></thead>
                            <tbody>
                                <% if (servicesPreview.isEmpty()) { %>
                                <tr><td colspan="5" class="muted">No service types found.</td></tr>
                                <% } else {
                                       for (Map<String, Object> row : servicesPreview) { %>
                                <tr>
                                    <td><strong><%= esc(row.get("service_name")) %></strong><div class="cell-sub">ID <%= esc(row.get("service_id")) %></div></td>
                                    <td><%= esc(text(row.get("category"), "Uncategorized")) %></td>
                                    <td>RM <%= money(row.get("base_price")) %></td>
                                    <td><%= esc(text(row.get("description"), "-")) %></td>
                                    <td>
                                        <div class="inline-actions">
                                            <a href="${pageContext.request.contextPath}/admin/services/edit?id=<%= esc(row.get("service_id")) %>" class="btn-secondary"><i class="fas fa-pen"></i> Edit</a>
                                            <form method="post" action="${pageContext.request.contextPath}/admin/services/delete" onsubmit="return confirm('Delete this service type? This cannot be deleted if it is already used by bookings.');" style="display:inline-flex;">
                                                <input type="hidden" name="serviceId" value="<%= esc(row.get("service_id")) %>">
                                                <button type="submit" class="btn-ghost"><i class="fas fa-trash"></i> Delete</button>
                                            </form>
                                        </div>
                                    </td>
                                </tr>
                                <%     }
                                   } %>
                            </tbody>
                        </table>
                    </div>
                </section>
                <% } %>

                <% if (isCurrent(currentPath, "/admin/settings")) { %>
                <section class="panel settings-hero">
                    <div class="settings-hero-copy">
                        <div class="eyebrow"><i class="fas fa-gear"></i> Owner Settings</div>
                        <h3>System configuration overview</h3>
                    </div>
                    <div class="settings-hero-meta">
                        <div class="settings-hero-stat">
                            <span>Active Roles</span>
                            <strong><%= rolesPreview.size() %></strong>
                        </div>
                        <div class="settings-hero-stat">
                            <span>Reason Codes</span>
                            <strong><%= deletionReasonsPreview.size() %></strong>
                        </div>
                    </div>
                </section>

                <section class="panel settings-actions-panel">
                    <div class="panel-head">
                        <div><h3>Administrative Controls</h3></div>
                    </div>
                    <div class="settings-action-grid">
                        <a href="${pageContext.request.contextPath}/admin/staff" class="settings-action-card">
                            <div class="settings-action-icon"><i class="fas fa-user-shield"></i></div>
                            <strong>Manage Staff Access</strong>
                        </a>
                        <a href="${pageContext.request.contextPath}/admin/services" class="settings-action-card">
                            <div class="settings-action-icon"><i class="fas fa-screwdriver-wrench"></i></div>
                            <strong>Manage Service Catalog</strong>
                        </a>
                        <a href="${pageContext.request.contextPath}/admin/inventory" class="settings-action-card">
                            <div class="settings-action-icon"><i class="fas fa-boxes-stacked"></i></div>
                            <strong>Manage Inventory Rules</strong>
                        </a>
                    </div>
                </section>

                <div class="settings-layout">
                    <section class="panel settings-panel">
                        <div class="panel-head">
                            <div>
                                <h3>Role Configuration</h3>
                            </div>
                            <a href="${pageContext.request.contextPath}/admin/staff" class="btn-secondary"><i class="fas fa-pen"></i> Edit Access</a>
                        </div>
                        <div class="settings-role-grid">
                            <% if (rolesPreview.isEmpty()) { %>
                            <div class="empty-state">No role configuration records are available.</div>
                            <% } else {
                                   for (Map<String, Object> row : rolesPreview) {
                                       String roleName = text(row.get("role_name"), "Role");
                                       String roleTone = "ok";
                                       String roleIcon = "fa-user";
                                       if ("Admin".equalsIgnoreCase(roleName) || "Owner".equalsIgnoreCase(roleName)) {
                                           roleTone = "danger";
                                           roleIcon = "fa-crown";
                                       } else if ("Front Desk".equalsIgnoreCase(roleName) || "Staff".equalsIgnoreCase(roleName)) {
                                           roleTone = "ok";
                                           roleIcon = "fa-desktop";
                                       } else if ("Mechanic".equalsIgnoreCase(roleName)) {
                                           roleTone = "warn";
                                           roleIcon = "fa-wrench";
                                       }
                            %>
                            <article class="settings-role-card">
                                <div class="settings-role-top">
                                    <div class="settings-role-icon"><i class="fas <%= roleIcon %>"></i></div>
                                    <span class="status-pill <%= roleTone %>"><%= esc(row.get("user_count")) %></span>
                                </div>
                                <strong><%= esc(roleName) %></strong>
                                <span class="settings-role-meta">Access role</span>
                            </article>
                            <%     }
                               } %>
                        </div>
                    </section>

                    <section class="panel settings-panel">
                        <div class="panel-head">
                            <div>
                                <h3>Deletion Reason Library</h3>
                            </div>
                        </div>
                        <div class="table-wrap compact-table">
                            <table>
                                <thead><tr><th>Code</th><th>Category</th><th>Description</th></tr></thead>
                                <tbody>
                                    <% if (deletionReasonsPreview.isEmpty()) { %>
                                    <tr><td colspan="3" class="muted">No deletion reason codes are available.</td></tr>
                                    <% } else {
                                           for (Map<String, Object> row : deletionReasonsPreview) { %>
                                    <tr>
                                        <td><strong><%= esc(row.get("reason_code")) %></strong></td>
                                        <td><span class="tag"><%= esc(text(row.get("category"), "-")) %></span></td>
                                        <td><%= esc(row.get("reason_description")) %></td>
                                    </tr>
                                    <%     }
                                       } %>
                                </tbody>
                            </table>
                        </div>
                    </section>
                </div>

                <section class="panel settings-panel">
                    <div class="panel-head">
                        <div><h3>Settings Scope</h3></div>
                    </div>
                    <div class="settings-scope-grid">
                        <article class="settings-scope-card live">
                            <span class="mini-pill">Editable Now</span>
                            <strong>Staff access, services, inventory, and suppliers</strong>
                        </article>
                        <article class="settings-scope-card pending">
                            <span class="mini-pill">Future Setup</span>
                            <strong>Workshop profile, notifications, backups, and audit rules</strong>
                        </article>
                    </div>
                </section>
                <% } %>
            </main>
        </div>
    </body>
    <script>
        (function () {
            const monthSelect = document.getElementById('ownerReportMonth');
            const yearSelect = document.getElementById('ownerReportYear');
            const printLink = document.getElementById('ownerPrintReportLink');

            if (!monthSelect || !yearSelect || !printLink) {
                return;
            }

            function updatePrintLink() {
                const baseUrl = '<%= request.getContextPath() %>/admin/reports/print';
                const params = new URLSearchParams({
                    month: monthSelect.value,
                    year: yearSelect.value
                });
                printLink.href = baseUrl + '?' + params.toString();
            }

            monthSelect.addEventListener('change', updatePrintLink);
            yearSelect.addEventListener('change', updatePrintLink);
            printLink.addEventListener('click', updatePrintLink);
            updatePrintLink();
        })();
    </script>
</html>
