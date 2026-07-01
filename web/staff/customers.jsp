<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.HashMap" %>
<%@ page import="java.util.LinkedHashMap" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.Map" %>
<%@ page import="javax.servlet.ServletException" %>
<%@ page import="util.DBConnection" %>
<%!
    private String esc(String value) {
        if (value == null) {
            return "";
        }
        return value.replace("&", "&amp;")
                .replace("\"", "&quot;")
                .replace("<", "&lt;")
                .replace(">", "&gt;")
                .replace("'", "&#39;");
    }

    private String nvl(String value) {
        return value == null || value.trim().isEmpty() ? "-" : value;
    }

    private boolean columnExists(Connection conn, String tableName, String columnName) {
        ResultSet columns = null;
        try {
            DatabaseMetaData metaData = conn.getMetaData();
            columns = metaData.getColumns(conn.getCatalog(), null, tableName, columnName);
            return columns.next();
        } catch (SQLException e) {
            return false;
        } finally {
            try {
                if (columns != null) columns.close();
            } catch (SQLException ignore) {
            }
        }
    }
%>
<%
    String action = request.getParameter("action");
    String search = request.getParameter("search");
    String statusFilter = request.getParameter("status");
    String joinedFrom = request.getParameter("joinedFrom");
    String joinedTo = request.getParameter("joinedTo");
    boolean withBookingsOnly = request.getParameter("withBookingsOnly") != null;
    boolean withVehiclesOnly = request.getParameter("withVehiclesOnly") != null;

    if (statusFilter == null || statusFilter.trim().isEmpty()) {
        statusFilter = "all";
    }

    String pageSuccess = null;
    String pageError = null;

    List<Map<String, String>> customers = new ArrayList<>();
    Map<String, List<Map<String, String>>> vehiclesByCustomer = new LinkedHashMap<>();
    Map<String, List<Map<String, String>>> bookingsByCustomer = new LinkedHashMap<>();
    Map<String, List<Map<String, String>>> paymentsByCustomer = new LinkedHashMap<>();

    int totalCustomers = 0;
    int activeCustomers = 0;
    int newCustomersThisMonth = 0;
    int customersWithVehicles = 0;

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;

    try {
        conn = DBConnection.getConnection();

        boolean hasEmail = columnExists(conn, "users", "email");
        boolean hasDeletedBy = columnExists(conn, "users", "deleted_by");
        boolean hasDeletionReason = columnExists(conn, "users", "deletion_reason");

        if (action != null && !action.trim().isEmpty()) {
            pageError = "Front desk can only view customer profiles and help create bookings.";
        }

        String statsSql = "SELECT "
                + "COUNT(*) AS total_customers, "
                + "SUM(CASE WHEN u.is_active = 1 THEN 1 ELSE 0 END) AS active_customers, "
                + "SUM(CASE WHEN YEAR(u.created_at) = YEAR(CURDATE()) AND MONTH(u.created_at) = MONTH(CURDATE()) THEN 1 ELSE 0 END) AS new_customers_this_month, "
                + "SUM(CASE WHEN EXISTS (SELECT 1 FROM vehicles v WHERE v.user_id = u.user_id AND v.deleted_at IS NULL AND (v.is_active = 1 OR v.is_active IS NULL)) THEN 1 ELSE 0 END) AS customers_with_vehicles "
                + "FROM users u WHERE u.role_id = 3";
        ps = conn.prepareStatement(statsSql);
        rs = ps.executeQuery();
        if (rs.next()) {
            totalCustomers = rs.getInt("total_customers");
            activeCustomers = rs.getInt("active_customers");
            newCustomersThisMonth = rs.getInt("new_customers_this_month");
            customersWithVehicles = rs.getInt("customers_with_vehicles");
        }
        rs.close();
        ps.close();

        StringBuilder customerSql = new StringBuilder();
        customerSql.append("SELECT u.user_id, u.username, u.full_name, u.phone_number, u.address, u.created_at, u.is_active, u.deleted_at");
        if (hasEmail) {
            customerSql.append(", u.email");
        }
        if (hasDeletedBy) {
            customerSql.append(", u.deleted_by");
        }
        customerSql.append(", ");
        customerSql.append("(SELECT COUNT(*) FROM vehicles v WHERE v.user_id = u.user_id AND v.deleted_at IS NULL AND (v.is_active = 1 OR v.is_active IS NULL)) AS total_vehicles, ");
        customerSql.append("(SELECT COUNT(*) FROM bookings b JOIN vehicles v2 ON b.vehicle_id = v2.vehicle_id WHERE v2.user_id = u.user_id AND b.is_active = 1) AS total_bookings, ");
        customerSql.append("(SELECT COALESCE(SUM(p.total_amount), 0) FROM payments p ");
        customerSql.append(" JOIN job_orders j ON p.job_order_id = j.job_order_id ");
        customerSql.append(" JOIN bookings b2 ON j.booking_id = b2.booking_id ");
        customerSql.append(" JOIN vehicles v3 ON b2.vehicle_id = v3.vehicle_id ");
        customerSql.append(" WHERE v3.user_id = u.user_id) AS total_spent ");
        customerSql.append("FROM users u WHERE u.role_id = 3 ");

        if (search != null && !search.trim().isEmpty()) {
            customerSql.append("AND (u.full_name LIKE ? OR u.phone_number LIKE ? OR u.username LIKE ?) ");
        }
        if ("active".equals(statusFilter)) {
            customerSql.append("AND u.is_active = 1 ");
        } else if ("inactive".equals(statusFilter)) {
            customerSql.append("AND u.is_active = 0 ");
        }
        if (joinedFrom != null && !joinedFrom.trim().isEmpty()) {
            customerSql.append("AND DATE(u.created_at) >= ? ");
        }
        if (joinedTo != null && !joinedTo.trim().isEmpty()) {
            customerSql.append("AND DATE(u.created_at) <= ? ");
        }
        if (withBookingsOnly) {
            customerSql.append("AND EXISTS (SELECT 1 FROM bookings b JOIN vehicles v4 ON b.vehicle_id = v4.vehicle_id WHERE v4.user_id = u.user_id AND b.is_active = 1) ");
        }
        if (withVehiclesOnly) {
            customerSql.append("AND EXISTS (SELECT 1 FROM vehicles v5 WHERE v5.user_id = u.user_id AND v5.deleted_at IS NULL AND (v5.is_active = 1 OR v5.is_active IS NULL)) ");
        }
        customerSql.append("ORDER BY u.created_at DESC, u.user_id DESC");

        ps = conn.prepareStatement(customerSql.toString());
        int idx = 1;
        if (search != null && !search.trim().isEmpty()) {
            String pattern = "%" + search.trim() + "%";
            ps.setString(idx++, pattern);
            ps.setString(idx++, pattern);
            ps.setString(idx++, pattern);
        }
        if (joinedFrom != null && !joinedFrom.trim().isEmpty()) {
            ps.setDate(idx++, java.sql.Date.valueOf(joinedFrom));
        }
        if (joinedTo != null && !joinedTo.trim().isEmpty()) {
            ps.setDate(idx++, java.sql.Date.valueOf(joinedTo));
        }

        rs = ps.executeQuery();
        List<String> customerIds = new ArrayList<>();
        while (rs.next()) {
            Map<String, String> customer = new HashMap<>();
            String customerId = rs.getString("user_id");
            customer.put("userId", customerId);
            customer.put("username", rs.getString("username"));
            customer.put("fullName", rs.getString("full_name"));
            customer.put("phoneNumber", rs.getString("phone_number"));
            customer.put("address", rs.getString("address"));
            customer.put("createdAt", rs.getString("created_at"));
            customer.put("isActive", rs.getString("is_active"));
            customer.put("deletedAt", rs.getString("deleted_at"));
            customer.put("email", hasEmail ? rs.getString("email") : null);
            customer.put("deletedBy", hasDeletedBy ? rs.getString("deleted_by") : null);
            customer.put("totalVehicles", rs.getString("total_vehicles"));
            customer.put("totalBookings", rs.getString("total_bookings"));
            customer.put("totalSpent", rs.getString("total_spent"));
            customers.add(customer);
            customerIds.add(customerId);
            vehiclesByCustomer.put(customerId, new ArrayList<Map<String, String>>());
            bookingsByCustomer.put(customerId, new ArrayList<Map<String, String>>());
            paymentsByCustomer.put(customerId, new ArrayList<Map<String, String>>());
        }
        rs.close();
        ps.close();

        if (!customerIds.isEmpty()) {
            String placeholders = String.join(",", java.util.Collections.nCopies(customerIds.size(), "?"));

            String vehiclesSql = "SELECT v.vehicle_id, v.user_id, v.license_plate, v.brand_model, v.year_manufactured, v.color, "
                    + "v.is_active, v.deleted_at, v.deletion_reason "
                    + "FROM vehicles v WHERE v.user_id IN (" + placeholders + ") "
                    + "ORDER BY v.user_id, v.license_plate";
            ps = conn.prepareStatement(vehiclesSql);
            for (int i = 0; i < customerIds.size(); i++) {
                ps.setInt(i + 1, Integer.parseInt(customerIds.get(i)));
            }
            rs = ps.executeQuery();
            while (rs.next()) {
                String customerId = rs.getString("user_id");
                Map<String, String> vehicle = new HashMap<>();
                vehicle.put("vehicleId", rs.getString("vehicle_id"));
                vehicle.put("licensePlate", rs.getString("license_plate"));
                vehicle.put("brandModel", rs.getString("brand_model"));
                vehicle.put("yearManufactured", rs.getString("year_manufactured"));
                vehicle.put("color", rs.getString("color"));
                vehicle.put("isActive", rs.getString("is_active"));
                vehicle.put("deletedAt", rs.getString("deleted_at"));
                vehicle.put("deletionReason", rs.getString("deletion_reason"));
                vehiclesByCustomer.get(customerId).add(vehicle);
            }
            rs.close();
            ps.close();

            String bookingsSql = "SELECT u.user_id, b.booking_id, b.booked_at, b.requested_date, b.service_type, b.status, "
                    + "v.license_plate, v.brand_model, COALESCE(p.payment_status, 'Not Generated') AS payment_status "
                    + "FROM users u "
                    + "LEFT JOIN vehicles v ON v.user_id = u.user_id "
                    + "LEFT JOIN bookings b ON b.vehicle_id = v.vehicle_id "
                    + "LEFT JOIN job_orders j ON j.booking_id = b.booking_id "
                    + "LEFT JOIN payments p ON p.job_order_id = j.job_order_id "
                    + "WHERE u.user_id IN (" + placeholders + ") AND b.booking_id IS NOT NULL "
                    + "ORDER BY u.user_id, b.booked_at DESC";
            ps = conn.prepareStatement(bookingsSql);
            for (int i = 0; i < customerIds.size(); i++) {
                ps.setInt(i + 1, Integer.parseInt(customerIds.get(i)));
            }
            rs = ps.executeQuery();
            while (rs.next()) {
                String customerId = rs.getString("user_id");
                Map<String, String> booking = new HashMap<>();
                booking.put("bookingId", rs.getString("booking_id"));
                booking.put("bookedAt", rs.getString("booked_at"));
                booking.put("requestedDate", rs.getString("requested_date"));
                booking.put("serviceType", rs.getString("service_type"));
                booking.put("vehicle", rs.getString("license_plate") + " - " + rs.getString("brand_model"));
                booking.put("status", rs.getString("status"));
                booking.put("paymentStatus", rs.getString("payment_status"));
                bookingsByCustomer.get(customerId).add(booking);
            }
            rs.close();
            ps.close();

            String paymentsSql = "SELECT u.user_id, p.inv_id, p.job_order_id, p.total_amount, p.payment_status, p.payment_date, p.payment_method "
                    + "FROM users u "
                    + "LEFT JOIN vehicles v ON v.user_id = u.user_id "
                    + "LEFT JOIN bookings b ON b.vehicle_id = v.vehicle_id "
                    + "LEFT JOIN job_orders j ON j.booking_id = b.booking_id "
                    + "LEFT JOIN payments p ON p.job_order_id = j.job_order_id "
                    + "WHERE u.user_id IN (" + placeholders + ") AND p.inv_id IS NOT NULL "
                    + "ORDER BY u.user_id, p.gen_date DESC, p.gen_time DESC";
            ps = conn.prepareStatement(paymentsSql);
            for (int i = 0; i < customerIds.size(); i++) {
                ps.setInt(i + 1, Integer.parseInt(customerIds.get(i)));
            }
            rs = ps.executeQuery();
            while (rs.next()) {
                String customerId = rs.getString("user_id");
                Map<String, String> payment = new HashMap<>();
                payment.put("invoiceId", rs.getString("inv_id"));
                payment.put("jobOrderId", rs.getString("job_order_id"));
                payment.put("amount", rs.getString("total_amount"));
                payment.put("paymentStatus", rs.getString("payment_status"));
                payment.put("paymentDate", rs.getString("payment_date"));
                payment.put("paymentMethod", rs.getString("payment_method"));
                paymentsByCustomer.get(customerId).add(payment);
            }
            rs.close();
            ps.close();
        }
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Customer Directory - Car2Fix</title>
        <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.0.0/css/all.min.css">
        <link rel="stylesheet" href="${pageContext.request.contextPath}/staff/css/frontdesk-style.css">
        <style>
            .filter-grid {
                display: grid;
                grid-template-columns: 1.4fr 0.8fr 0.9fr 0.9fr;
                gap: 12px;
            }
            .flag-row {
                display: flex;
                gap: 18px;
                align-items: center;
                flex-wrap: wrap;
                margin-top: 14px;
            }
            .flag-row label {
                display: flex;
                gap: 8px;
                align-items: center;
                color: #374151;
                font-size: 14px;
            }
            .profile-layout {
                display: grid;
                grid-template-columns: 360px minmax(0, 1fr);
                gap: 18px;
            }
            .profile-card {
                border: 1px solid #e5e7eb;
                border-radius: 8px;
                padding: 16px;
                background: #fff;
                margin-bottom: 16px;
            }
            .profile-card h4 {
                margin: 0 0 12px;
                font-size: 16px;
                color: #1f2937;
            }
            .profile-card p {
                margin-bottom: 8px;
                color: #374151;
            }
            .tab-row {
                display: flex;
                gap: 10px;
                flex-wrap: wrap;
                margin-bottom: 14px;
            }
            .tab-btn {
                padding: 8px 14px;
                border: 1px solid #d1d5db;
                border-radius: 8px;
                background: #fff;
                color: #374151;
                cursor: pointer;
                font-size: 14px;
            }
            .tab-btn.active {
                background: #4361ee;
                color: #fff;
                border-color: #4361ee;
            }
            .tab-panel {
                display: none;
            }
            .tab-panel.active {
                display: block;
            }
            .mini-table {
                width: 100%;
                border-collapse: collapse;
            }
            .mini-table th,
            .mini-table td {
                padding: 10px 8px;
                border-bottom: 1px solid #e5e7eb;
                text-align: left;
                vertical-align: top;
            }
            .mini-table th {
                color: #374151;
                font-size: 13px;
            }
            .notice {
                padding: 14px 16px;
                border-radius: 8px;
                margin-bottom: 18px;
            }
            .notice-success {
                background: #ecfdf5;
                color: #166534;
                border: 1px solid #bbf7d0;
            }
            .notice-error {
                background: #fef2f2;
                color: #991b1b;
                border: 1px solid #fecaca;
            }
            .form-grid {
                display: grid;
                grid-template-columns: 1fr 1fr;
                gap: 12px;
            }
            .stack-actions {
                display: flex;
                gap: 10px;
                flex-wrap: wrap;
            }
            .full-span {
                grid-column: 1 / -1;
            }
            .link-btn {
                background: none;
                border: none;
                color: #4361ee;
                cursor: pointer;
                padding: 0;
                font-size: 13px;
            }
            @media (max-width: 1100px) {
                .filter-grid,
                .profile-layout,
                .form-grid {
                    grid-template-columns: 1fr;
                }
            }
        </style>
    </head>
    <body>
        <div class="sidebar">
            <div class="sidebar-header">
                <h2>Car2Fix</h2>
                <p>Front Desk</p>
            </div>

            <ul class="sidebar-nav">
                <li><a href="${pageContext.request.contextPath}/staff/dashboard.jsp"><i class="fas fa-home"></i><span>Dashboard</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/bookings.jsp"><i class="fas fa-calendar-check"></i><span>Bookings</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/joborders.jsp"><i class="fas fa-tools"></i><span>Job Orders</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/customers.jsp" class="active"><i class="fas fa-users"></i><span>Customers</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/payments.jsp"><i class="fas fa-credit-card"></i><span>Payments</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/profile"><i class="fas fa-user-gear"></i><span>Manage Profile</span></a></li>
            </ul>
            <%@ include file="includes/sidebar-footer.jspf" %>
        </div>

        <div class="main-content">
            <div class="content-header">
                <h1>Customer Directory</h1>
            </div>

            <% if (pageSuccess != null) { %>
                <div class="notice notice-success"><%= esc(pageSuccess) %></div>
            <% } %>
            <% if (pageError != null) { %>
                <div class="notice notice-error"><%= esc(pageError) %></div>
            <% } %>

            <div class="stats-grid">
                <div class="stat-card"><div class="stat-icon"><i class="fas fa-users"></i></div><div class="stat-info"><h3>Total Customers</h3><div class="stat-number"><%= totalCustomers %></div></div></div>
                <div class="stat-card"><div class="stat-icon"><i class="fas fa-user-check"></i></div><div class="stat-info"><h3>Active Customers</h3><div class="stat-number"><%= activeCustomers %></div></div></div>
                <div class="stat-card"><div class="stat-icon"><i class="fas fa-calendar-day"></i></div><div class="stat-info"><h3>New This Month</h3><div class="stat-number"><%= newCustomersThisMonth %></div></div></div>
                <div class="stat-card"><div class="stat-icon"><i class="fas fa-car-side"></i></div><div class="stat-info"><h3>Customers With Vehicles</h3><div class="stat-number"><%= customersWithVehicles %></div></div></div>
            </div>

            <div class="data-table-container">
                <div class="table-header">
                    <h3>Filters</h3>
                </div>
                <form method="get" action="${pageContext.request.contextPath}/staff/customers.jsp">
                    <div class="filter-grid">
                        <input type="text" name="search" class="form-control" placeholder="Search by name / phone / username" value="<%= search != null ? esc(search) : "" %>">
                        <select name="status" class="form-control">
                            <option value="all" <%= "all".equals(statusFilter) ? "selected" : "" %>>All Status</option>
                            <option value="active" <%= "active".equals(statusFilter) ? "selected" : "" %>>Active</option>
                            <option value="inactive" <%= "inactive".equals(statusFilter) ? "selected" : "" %>>Inactive</option>
                        </select>
                        <input type="date" name="joinedFrom" class="form-control" value="<%= joinedFrom != null ? joinedFrom : "" %>">
                        <input type="date" name="joinedTo" class="form-control" value="<%= joinedTo != null ? joinedTo : "" %>">
                    </div>
                    <div class="flag-row">
                        <label><input type="checkbox" name="withBookingsOnly" <%= withBookingsOnly ? "checked" : "" %>> With bookings only</label>
                        <label><input type="checkbox" name="withVehiclesOnly" <%= withVehiclesOnly ? "checked" : "" %>> With vehicles only</label>
                        <button type="submit" class="btn btn-primary"><i class="fas fa-search"></i> Apply</button>
                        <a href="${pageContext.request.contextPath}/staff/customers.jsp" class="btn btn-secondary"><i class="fas fa-times"></i> Clear</a>
                    </div>
                </form>
            </div>

            <div class="data-table-container">
                <div class="table-header">
                    <h3>Customer List</h3>
                </div>
                <div style="overflow-x: auto;">
                    <table class="data-table" style="min-width: 1500px;">
                        <thead>
                            <tr>
                                <th>Customer ID</th>
                                <th>Full Name</th>
                                <th>Username</th>
                                <th>Phone Number</th>
                                <th>Email / Address</th>
                                <th>Total Vehicles Owned</th>
                                <th>Total Bookings</th>
                                <th>Total Spent</th>
                                <th>Status</th>
                                <th>Join Date</th>
                                <th>Action Buttons</th>
                            </tr>
                        </thead>
                        <tbody>
                            <% if (customers.isEmpty()) { %>
                                <tr>
                                    <td colspan="11" class="text-muted">No customers found for the selected filters.</td>
                                </tr>
                            <% } else { %>
                                <% for (Map<String, String> customer : customers) { 
                                    boolean isActive = "1".equals(customer.get("isActive")) || "true".equalsIgnoreCase(customer.get("isActive"));
                                    String displayContact = customer.get("email") != null && !customer.get("email").trim().isEmpty()
                                            ? customer.get("email")
                                            : customer.get("address");
                                %>
                                    <tr>
                                        <td><strong><%= esc(customer.get("userId")) %></strong></td>
                                        <td><%= esc(customer.get("fullName")) %></td>
                                        <td><%= esc(customer.get("username")) %></td>
                                        <td><%= esc(nvl(customer.get("phoneNumber"))) %></td>
                                        <td><%= esc(nvl(displayContact)) %></td>
                                        <td><%= esc(nvl(customer.get("totalVehicles"))) %></td>
                                        <td><%= esc(nvl(customer.get("totalBookings"))) %></td>
                                        <td>RM <%= esc(nvl(customer.get("totalSpent"))) %></td>
                                        <td><span class="badge <%= isActive ? "badge-success" : "badge-secondary" %>"><%= isActive ? "Active" : "Inactive" %></span></td>
                                        <td><%= customer.get("createdAt") != null && customer.get("createdAt").length() >= 10 ? esc(customer.get("createdAt").substring(0, 10)) : "-" %></td>
                                        <td>
                                            <div class="action-group">
                                                <button class="btn btn-info btn-sm" type="button" onclick="openCustomerProfile('<%= esc(customer.get("userId")) %>')">
                                                    <i class="fas fa-eye"></i> Profile
                                                </button>
                                                <a class="btn btn-primary btn-sm" href="${pageContext.request.contextPath}/staff/walkin.jsp?userId=<%= esc(customer.get("userId")) %>">
                                                    <i class="fas fa-calendar-plus"></i>
                                                </a>
                                            </div>
                                        </td>
                                    </tr>
                                <% } %>
                            <% } %>
                        </tbody>
                    </table>
                </div>
            </div>
        </div>

        <% for (Map<String, String> customer : customers) {
            String customerId = customer.get("userId");
            List<Map<String, String>> vehicleRows = vehiclesByCustomer.get(customerId);
            List<Map<String, String>> bookingRows = bookingsByCustomer.get(customerId);
            List<Map<String, String>> paymentRows = paymentsByCustomer.get(customerId);
            boolean isActive = "1".equals(customer.get("isActive")) || "true".equalsIgnoreCase(customer.get("isActive"));
        %>
            <div class="modal-overlay" id="customerProfile-<%= esc(customerId) %>" style="display: none;">
                <div class="modal" style="max-width: 1180px; width: 95%;">
                    <div class="modal-header">
                        <h3>Customer Profile - <%= esc(customer.get("fullName")) %></h3>
                        <button class="modal-close" type="button" onclick="closeCustomerProfile('<%= esc(customerId) %>')">&times;</button>
                    </div>
                    <div class="modal-body">
                        <div class="profile-layout">
                            <div>
                                <div class="profile-card">
                                    <h4>Customer Profile</h4>
                                    <div class="form-group">
                                        <label>Customer ID</label>
                                        <div class="form-control" style="background: #f8fafc;"><%= esc(customerId) %></div>
                                    </div>
                                    <div class="form-group">
                                        <label>Full Name</label>
                                        <div class="form-control" style="background: #f8fafc;"><%= esc(nvl(customer.get("fullName"))) %></div>
                                    </div>
                                    <div class="form-group">
                                        <label>Username</label>
                                        <div class="form-control" style="background: #f8fafc;"><%= esc(nvl(customer.get("username"))) %></div>
                                    </div>
                                    <div class="form-group">
                                        <label>Phone Number</label>
                                        <div class="form-control" style="background: #f8fafc;"><%= esc(nvl(customer.get("phoneNumber"))) %></div>
                                    </div>
                                    <% if (columnExists(conn, "users", "email")) { %>
                                        <div class="form-group">
                                            <label>Email</label>
                                            <div class="form-control" style="background: #f8fafc;"><%= esc(nvl(customer.get("email"))) %></div>
                                        </div>
                                    <% } %>
                                    <div class="form-group">
                                        <label>Address</label>
                                        <div class="form-control" style="background: #f8fafc; min-height: 72px;"><%= esc(nvl(customer.get("address"))) %></div>
                                    </div>
                                    <div class="form-group">
                                        <label>Join Date</label>
                                        <div class="form-control" style="background: #f8fafc;"><%= customer.get("createdAt") != null ? esc(customer.get("createdAt")) : "-" %></div>
                                    </div>
                                    <div class="form-group">
                                        <label>Status</label>
                                        <div class="form-control" style="background: #f8fafc;"><%= isActive ? "Active" : "Inactive" %></div>
                                    </div>
                                    <div class="form-group">
                                        <label>Deleted At</label>
                                        <div class="form-control" style="background: #f8fafc;"><%= esc(nvl(customer.get("deletedAt"))) %></div>
                                    </div>
                                    <div class="form-group">
                                        <label>Deleted By</label>
                                        <div class="form-control" style="background: #f8fafc;"><%= esc(nvl(customer.get("deletedBy"))) %></div>
                                    </div>
                                </div>

                                <div class="profile-card">
                                    <h4>Front Desk Actions</h4>
                                    <div class="stack-actions">
                                        <a class="btn btn-primary" href="${pageContext.request.contextPath}/staff/walkin.jsp?userId=<%= esc(customerId) %>"><i class="fas fa-calendar-plus"></i> Create Booking</a>
                                    </div>
                                </div>
                            </div>

                            <div>
                                <div class="profile-card">
                                    <div class="tab-row">
                                        <button class="tab-btn active" data-tab="vehicles" type="button" onclick="switchCustomerTab('<%= esc(customerId) %>', 'vehicles')">Vehicles</button>
                                        <button class="tab-btn" data-tab="bookings" type="button" onclick="switchCustomerTab('<%= esc(customerId) %>', 'bookings')">Booking History</button>
                                        <button class="tab-btn" data-tab="payments" type="button" onclick="switchCustomerTab('<%= esc(customerId) %>', 'payments')">Payment History</button>
                                    </div>

                                    <div class="tab-panel active" id="vehicles-tab-<%= esc(customerId) %>">
                                        <table class="mini-table">
                                            <thead>
                                                <tr>
                                                    <th>License Plate</th>
                                                    <th>Brand &amp; Model</th>
                                                    <th>Year</th>
                                                    <th>Color</th>
                                                    <th>Actions</th>
                                                </tr>
                                            </thead>
                                            <tbody>
                                                <% if (vehicleRows == null || vehicleRows.isEmpty()) { %>
                                                    <tr><td colspan="5" class="text-muted">No vehicles registered.</td></tr>
                                                <% } else { %>
                                                    <% for (Map<String, String> vehicle : vehicleRows) { %>
                                                        <tr>
                                                            <td><%= esc(nvl(vehicle.get("licensePlate"))) %></td>
                                                            <td><%= esc(nvl(vehicle.get("brandModel"))) %></td>
                                                            <td><%= esc(nvl(vehicle.get("yearManufactured"))) %></td>
                                                            <td><%= esc(nvl(vehicle.get("color"))) %></td>
                                                            <td>
                                                                <a class="link-btn" href="${pageContext.request.contextPath}/customer/edit-vehicle.jsp?vehicleId=<%= esc(vehicle.get("vehicleId")) %>">Edit</a>
                                                                <% if (vehicle.get("deletedAt") == null || vehicle.get("deletedAt").trim().isEmpty()) { %>
                                                                    <span class="text-muted"> / </span>
                                                                    <a class="link-btn" href="${pageContext.request.contextPath}/customer/edit-vehicle.jsp?vehicleId=<%= esc(vehicle.get("vehicleId")) %>">Delete</a>
                                                                <% } %>
                                                            </td>
                                                        </tr>
                                                    <% } %>
                                                <% } %>
                                            </tbody>
                                        </table>
                                    </div>

                                    <div class="tab-panel" id="bookings-tab-<%= esc(customerId) %>">
                                        <table class="mini-table">
                                            <thead>
                                                <tr>
                                                    <th>Booking ID</th>
                                                    <th>Date Booked</th>
                                                    <th>Service Type</th>
                                                    <th>Vehicle</th>
                                                    <th>Status</th>
                                                    <th>Payment Status</th>
                                                    <th>View Details</th>
                                                </tr>
                                            </thead>
                                            <tbody>
                                                <% if (bookingRows == null || bookingRows.isEmpty()) { %>
                                                    <tr><td colspan="7" class="text-muted">No booking history yet.</td></tr>
                                                <% } else { %>
                                                    <% for (Map<String, String> booking : bookingRows) { %>
                                                        <tr>
                                                            <td><%= esc(booking.get("bookingId")) %></td>
                                                            <td><%= booking.get("bookedAt") != null ? esc(booking.get("bookedAt")) : esc(nvl(booking.get("requestedDate"))) %></td>
                                                            <td><%= esc(nvl(booking.get("serviceType"))) %></td>
                                                            <td><%= esc(nvl(booking.get("vehicle"))) %></td>
                                                            <td><%= esc(nvl(booking.get("status"))) %></td>
                                                            <td><%= esc(nvl(booking.get("paymentStatus"))) %></td>
                                                            <td><a class="link-btn" href="${pageContext.request.contextPath}/staff/bookings.jsp?bookingIdSearch=<%= esc(booking.get("bookingId")) %>">View</a></td>
                                                        </tr>
                                                    <% } %>
                                                <% } %>
                                            </tbody>
                                        </table>
                                    </div>

                                    <div class="tab-panel" id="payments-tab-<%= esc(customerId) %>">
                                        <table class="mini-table">
                                            <thead>
                                                <tr>
                                                    <th>Invoice ID</th>
                                                    <th>Job Order ID</th>
                                                    <th>Amount</th>
                                                    <th>Payment Status</th>
                                                    <th>Payment Date</th>
                                                    <th>Payment Method</th>
                                                </tr>
                                            </thead>
                                            <tbody>
                                                <% if (paymentRows == null || paymentRows.isEmpty()) { %>
                                                    <tr><td colspan="6" class="text-muted">No payment history yet.</td></tr>
                                                <% } else { %>
                                                    <% for (Map<String, String> payment : paymentRows) { %>
                                                        <tr>
                                                            <td><%= esc(payment.get("invoiceId")) %></td>
                                                            <td><%= esc(nvl(payment.get("jobOrderId"))) %></td>
                                                            <td>RM <%= esc(nvl(payment.get("amount"))) %></td>
                                                            <td><%= esc(nvl(payment.get("paymentStatus"))) %></td>
                                                            <td><%= esc(nvl(payment.get("paymentDate"))) %></td>
                                                            <td><%= esc(nvl(payment.get("paymentMethod"))) %></td>
                                                        </tr>
                                                    <% } %>
                                                <% } %>
                                            </tbody>
                                        </table>
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>
                    <div class="modal-footer">
                        <button class="btn btn-secondary" type="button" onclick="closeCustomerProfile('<%= esc(customerId) %>')">Close</button>
                    </div>
                </div>
            </div>
        <% } %>

        <script>
            function openCustomerProfile(customerId) {
                document.getElementById('customerProfile-' + customerId).style.display = 'flex';
            }

            function closeCustomerProfile(customerId) {
                document.getElementById('customerProfile-' + customerId).style.display = 'none';
            }

            function switchCustomerTab(customerId, tabName) {
                const panel = document.getElementById('customerProfile-' + customerId);
                if (!panel) {
                    return;
                }

                panel.querySelectorAll('.tab-btn').forEach(btn => btn.classList.remove('active'));
                panel.querySelectorAll('.tab-panel').forEach(tab => tab.classList.remove('active'));

                const nextTab = document.getElementById(tabName + '-tab-' + customerId);
                if (nextTab) {
                    nextTab.classList.add('active');
                }

                const clicked = panel.querySelector('.tab-btn[data-tab="' + tabName + '"]');
                if (clicked) {
                    clicked.classList.add('active');
                }
            }

            window.onclick = function(event) {
                if (event.target && event.target.classList.contains('modal-overlay')) {
                    event.target.style.display = 'none';
                }
            };
        </script>
    </body>
</html>
<%
    } catch (Exception e) {
        throw new ServletException("Unable to load customer directory", e);
    } finally {
        try {
            if (rs != null) rs.close();
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        } catch (SQLException ignore) {
        }
    }
%>
