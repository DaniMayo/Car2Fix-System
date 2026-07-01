<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.Connection" %>
<%@ page import="java.sql.PreparedStatement" %>
<%@ page import="java.sql.ResultSet" %>
<%@ page import="java.sql.SQLException" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.HashMap" %>
<%@ page import="java.util.LinkedHashMap" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.Locale" %>
<%@ page import="java.util.Map" %>
<%@ page import="dao.JobOrderDAO" %>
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

    private String formatMoney(String value) {
        if (value == null || value.trim().isEmpty()) {
            return "0.00";
        }
        return value;
    }
%>
<%
    String statusFilter = request.getParameter("status");
    String mechanicFilter = request.getParameter("mechanicId");
    String bookingIdSearch = request.getParameter("bookingIdSearch");
    String jobDate = request.getParameter("jobDate");
    String customerVehicleSearch = request.getParameter("customerVehicleSearch");
    String focusJobId = request.getParameter("job");

    if (statusFilter == null || statusFilter.trim().isEmpty()) {
        statusFilter = "all";
    }

    List<Map<String, String>> jobs = new ArrayList<>();
    Map<String, List<Map<String, String>>> jobPartsMap = new LinkedHashMap<>();
    Map<String, List<Map<String, Object>>> jobMessagesMap = new LinkedHashMap<>();
    Map<String, List<Map<String, Object>>> partRequestsMap = new LinkedHashMap<>();
    Map<String, Map<String, Integer>> communicationCountsMap = new LinkedHashMap<>();
    List<Map<String, String>> mechanics = new ArrayList<>();
    List<Map<String, String>> partsCatalog = new ArrayList<>();
    List<String> partCategories = new ArrayList<>();

    int totalJobs = 0;
    int activeJobs = 0;
    int awaitingPartsCount = 0;
    int completedJobs = 0;

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;
    JobOrderDAO jobOrderDAO = new JobOrderDAO();

    try {
        conn = DBConnection.getConnection();

        String statsSql = "SELECT "
                + "COUNT(*) AS total_jobs, "
                + "SUM(CASE WHEN j.status IN ('Unassigned', 'Assigned', 'In Progress', 'Quality Check') THEN 1 ELSE 0 END) AS active_jobs, "
                + "SUM(CASE WHEN j.status = 'Awaiting Parts' THEN 1 ELSE 0 END) AS awaiting_parts_count, "
                + "SUM(CASE WHEN j.status = 'Completed' THEN 1 ELSE 0 END) AS completed_jobs "
                + "FROM job_orders j";
        ps = conn.prepareStatement(statsSql);
        rs = ps.executeQuery();
        if (rs.next()) {
            totalJobs = rs.getInt("total_jobs");
            activeJobs = rs.getInt("active_jobs");
            awaitingPartsCount = rs.getInt("awaiting_parts_count");
            completedJobs = rs.getInt("completed_jobs");
        }
        rs.close();
        ps.close();

        String mechanicsSql = "SELECT user_id, full_name, phone_number FROM users "
                + "WHERE role_id = 4 AND is_active = 1 AND deleted_at IS NULL ORDER BY full_name ASC";
        ps = conn.prepareStatement(mechanicsSql);
        rs = ps.executeQuery();
        while (rs.next()) {
            Map<String, String> item = new HashMap<>();
            item.put("id", rs.getString("user_id"));
            item.put("name", rs.getString("full_name"));
            item.put("phone", rs.getString("phone_number"));
            mechanics.add(item);
        }
        rs.close();
        ps.close();

        String partsSql = "SELECT part_id, part_name, unit_price, quantity_on_hand, category FROM parts ORDER BY part_name ASC";
        ps = conn.prepareStatement(partsSql);
        rs = ps.executeQuery();
        while (rs.next()) {
            Map<String, String> item = new HashMap<>();
            item.put("id", rs.getString("part_id"));
            item.put("name", rs.getString("part_name"));
            item.put("price", rs.getString("unit_price"));
            item.put("stock", rs.getString("quantity_on_hand"));
            item.put("category", rs.getString("category"));
            partsCatalog.add(item);
            String category = rs.getString("category");
            if (category != null && !category.trim().isEmpty() && !partCategories.contains(category)) {
                partCategories.add(category);
            }
        }
        rs.close();
        ps.close();

        StringBuilder jobsSql = new StringBuilder();
        jobsSql.append("SELECT j.job_order_id, j.booking_id, j.mechanic_id, j.status, j.start_date, j.start_time, ");
        jobsSql.append("j.labor_cost, j.service_notes, j.completed_at, ");
        jobsSql.append("COALESCE(booking_services.service_names, b.service_type) AS service_type, ");
        jobsSql.append("b.requested_date, b.requested_time, b.status AS booking_status, b.notes AS customer_notes, b.staff_notes, ");
        jobsSql.append("u.user_id, u.full_name AS customer_name, u.phone_number, u.address, ");
        jobsSql.append("v.vehicle_id, v.license_plate, v.brand_model, v.year_manufactured, v.color, ");
        jobsSql.append("m.full_name AS mechanic_name, ");
        jobsSql.append("COALESCE(parts_summary.parts_subtotal, 0) AS parts_subtotal, ");
        jobsSql.append("COALESCE(p.inv_id, '') AS invoice_id, COALESCE(p.payment_status, '') AS payment_status ");
        jobsSql.append("FROM job_orders j ");
        jobsSql.append("LEFT JOIN bookings b ON j.booking_id = b.booking_id ");
        jobsSql.append("LEFT JOIN vehicles v ON b.vehicle_id = v.vehicle_id ");
        jobsSql.append("LEFT JOIN users u ON v.user_id = u.user_id ");
        jobsSql.append("LEFT JOIN users m ON j.mechanic_id = m.user_id ");
        jobsSql.append("LEFT JOIN ( ");
        jobsSql.append("    SELECT jop.job_order_id, SUM(jop.qty_used * pt.unit_price) AS parts_subtotal ");
        jobsSql.append("    FROM job_order_parts jop ");
        jobsSql.append("    LEFT JOIN parts pt ON jop.part_id = pt.part_id ");
        jobsSql.append("    GROUP BY jop.job_order_id ");
        jobsSql.append(") parts_summary ON parts_summary.job_order_id = j.job_order_id ");
        jobsSql.append("LEFT JOIN ( ");
        jobsSql.append("    SELECT bs.booking_id, GROUP_CONCAT(st.service_name ORDER BY st.service_name SEPARATOR ', ') AS service_names ");
        jobsSql.append("    FROM booking_services bs ");
        jobsSql.append("    LEFT JOIN service_types st ON bs.service_type_id = st.service_id ");
        jobsSql.append("    GROUP BY bs.booking_id ");
        jobsSql.append(") booking_services ON booking_services.booking_id = b.booking_id ");
        jobsSql.append("LEFT JOIN payments p ON j.job_order_id = p.job_order_id ");
        jobsSql.append("WHERE 1 = 1 ");

        if (!"all".equals(statusFilter)) {
            jobsSql.append("AND j.status = ? ");
        }
        if (mechanicFilter != null && !mechanicFilter.trim().isEmpty()) {
            jobsSql.append("AND j.mechanic_id = ? ");
        }
        if (jobDate != null && !jobDate.trim().isEmpty()) {
            jobsSql.append("AND COALESCE(j.start_date, b.requested_date) = ? ");
        }
        if (bookingIdSearch != null && !bookingIdSearch.trim().isEmpty()) {
            jobsSql.append("AND j.booking_id LIKE ? ");
        }
        if (customerVehicleSearch != null && !customerVehicleSearch.trim().isEmpty()) {
            jobsSql.append("AND (u.full_name LIKE ? OR v.license_plate LIKE ?) ");
        }
        jobsSql.append("ORDER BY COALESCE(j.start_date, b.requested_date) DESC, COALESCE(j.start_time, b.requested_time) DESC, j.job_order_id DESC");

        ps = conn.prepareStatement(jobsSql.toString());
        int idx = 1;
        if (!"all".equals(statusFilter)) {
            ps.setString(idx++, statusFilter);
        }
        if (mechanicFilter != null && !mechanicFilter.trim().isEmpty()) {
            ps.setInt(idx++, Integer.parseInt(mechanicFilter.trim()));
        }
        if (jobDate != null && !jobDate.trim().isEmpty()) {
            ps.setDate(idx++, java.sql.Date.valueOf(jobDate));
        }
        if (bookingIdSearch != null && !bookingIdSearch.trim().isEmpty()) {
            ps.setString(idx++, "%" + bookingIdSearch.trim() + "%");
        }
        if (customerVehicleSearch != null && !customerVehicleSearch.trim().isEmpty()) {
            String searchPattern = "%" + customerVehicleSearch.trim() + "%";
            ps.setString(idx++, searchPattern);
            ps.setString(idx++, searchPattern);
        }

        rs = ps.executeQuery();
        while (rs.next()) {
            Map<String, String> job = new HashMap<>();
            String jobOrderId = rs.getString("job_order_id");
            job.put("jobOrderId", jobOrderId);
            job.put("bookingId", rs.getString("booking_id"));
            job.put("mechanicId", rs.getString("mechanic_id"));
            job.put("status", rs.getString("status"));
            job.put("startDate", rs.getString("start_date"));
            job.put("startTime", rs.getString("start_time"));
            job.put("laborCost", formatMoney(rs.getString("labor_cost")));
            job.put("serviceNotes", rs.getString("service_notes"));
            job.put("serviceType", rs.getString("service_type"));
            job.put("requestedDate", rs.getString("requested_date"));
            job.put("requestedTime", rs.getString("requested_time"));
            job.put("bookingStatus", rs.getString("booking_status"));
            job.put("customerNotes", rs.getString("customer_notes"));
            job.put("staffNotes", rs.getString("staff_notes"));
            job.put("completedAt", rs.getString("completed_at"));
            job.put("customerId", rs.getString("user_id"));
            job.put("customerName", rs.getString("customer_name"));
            job.put("phoneNumber", rs.getString("phone_number"));
            job.put("address", rs.getString("address"));
            job.put("vehicleId", rs.getString("vehicle_id"));
            job.put("licensePlate", rs.getString("license_plate"));
            job.put("brandModel", rs.getString("brand_model"));
            job.put("yearManufactured", rs.getString("year_manufactured"));
            job.put("color", rs.getString("color"));
            job.put("mechanicName", rs.getString("mechanic_name"));
            job.put("partsSubtotal", formatMoney(rs.getString("parts_subtotal")));
            job.put("invoiceId", rs.getString("invoice_id"));
            job.put("paymentStatus", rs.getString("payment_status"));

            double totalAmount = 0.0;
            try {
                totalAmount = Double.parseDouble(job.get("partsSubtotal")) + Double.parseDouble(job.get("laborCost"));
            } catch (NumberFormatException ignore) {
            }
            job.put("totalAmount", String.format(Locale.US, "%.2f", totalAmount));
            jobs.add(job);
            jobPartsMap.put(jobOrderId, new ArrayList<Map<String, String>>());
        }
        rs.close();
        ps.close();

        if (!jobs.isEmpty()) {
            List<String> jobOrderIds = new ArrayList<>();
            for (Map<String, String> job : jobs) {
                jobOrderIds.add(job.get("jobOrderId"));
            }

            jobMessagesMap = jobOrderDAO.getJobMessagesByJobIds(jobOrderIds);
            partRequestsMap = jobOrderDAO.getPartRequestsByJobIds(jobOrderIds);
            communicationCountsMap = jobOrderDAO.getCommunicationCountsByJobIds(jobOrderIds);

            StringBuilder partsByJobSql = new StringBuilder();
            partsByJobSql.append("SELECT jop.job_order_id, jop.part_id, jop.qty_used, pt.part_name, pt.unit_price, ");
            partsByJobSql.append("(jop.qty_used * pt.unit_price) AS subtotal ");
            partsByJobSql.append("FROM job_order_parts jop ");
            partsByJobSql.append("LEFT JOIN parts pt ON jop.part_id = pt.part_id ");
            partsByJobSql.append("ORDER BY jop.job_order_id, pt.part_name");

            ps = conn.prepareStatement(partsByJobSql.toString());
            rs = ps.executeQuery();
            while (rs.next()) {
                String jobOrderId = rs.getString("job_order_id");
                if (!jobPartsMap.containsKey(jobOrderId)) {
                    continue;
                }
                Map<String, String> part = new HashMap<>();
                part.put("partId", rs.getString("part_id"));
                part.put("partName", rs.getString("part_name"));
                part.put("quantity", rs.getString("qty_used"));
                part.put("unitPrice", formatMoney(rs.getString("unit_price")));
                part.put("subtotal", formatMoney(rs.getString("subtotal")));
                jobPartsMap.get(jobOrderId).add(part);
            }
        }
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Job Orders - Car2Fix</title>
        <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.0.0/css/all.min.css">
        <link rel="stylesheet" href="${pageContext.request.contextPath}/staff/css/frontdesk-style.css">
        <style>
            .filter-grid {
                display: grid;
                grid-template-columns: repeat(5, minmax(0, 1fr));
                gap: 12px;
                margin-bottom: 0;
            }
            .job-summary {
                display: grid;
                grid-template-columns: repeat(3, minmax(0, 1fr));
                gap: 12px;
                margin-top: 18px;
            }
            .summary-box {
                border: 1px solid #e5e7eb;
                border-radius: 8px;
                padding: 14px;
                background: #f8fafc;
            }
            .summary-box span {
                display: block;
                font-size: 12px;
                color: #6b7280;
                margin-bottom: 4px;
            }
            .summary-box strong {
                font-size: 16px;
                color: #111827;
            }
            .detail-grid {
                display: grid;
                grid-template-columns: 1.1fr 1fr;
                gap: 20px;
            }
            .detail-card {
                border: 1px solid #e5e7eb;
                border-radius: 8px;
                padding: 16px;
                background: #fff;
                margin-bottom: 16px;
            }
            .detail-card h4 {
                margin: 0 0 12px;
                font-size: 15px;
                color: #1f2937;
            }
            .detail-card p {
                margin-bottom: 8px;
                color: #374151;
            }
            .modal-wide {
                max-width: 1100px;
                width: 94%;
            }
            .parts-table {
                width: 100%;
                border-collapse: collapse;
                margin-top: 10px;
            }
            .parts-table th,
            .parts-table td {
                padding: 10px 8px;
                border-bottom: 1px solid #e5e7eb;
                text-align: left;
                vertical-align: top;
            }
            .inline-form {
                display: flex;
                gap: 10px;
                flex-wrap: wrap;
                align-items: end;
            }
            .inline-form .form-group {
                flex: 1 1 180px;
                margin-bottom: 0;
            }
            .stack-actions {
                display: flex;
                gap: 10px;
                flex-wrap: wrap;
            }
            .empty-note {
                color: #6b7280;
                font-size: 14px;
                padding: 12px 0;
            }
            .read-only {
                padding: 10px 12px;
                border: 1px solid #e5e7eb;
                border-radius: 8px;
                background: #f8fafc;
                min-height: 42px;
                color: #374151;
            }
            .muted-note {
                color: #6b7280;
                font-size: 12px;
                margin-top: 6px;
            }
            .parts-filter-grid {
                display: grid;
                grid-template-columns: 1.2fr 0.8fr;
                gap: 10px;
                margin-bottom: 10px;
            }
            .comm-summary {
                display: flex;
                flex-wrap: wrap;
                gap: 6px;
                align-items: center;
            }
            .comm-chip {
                display: inline-flex;
                align-items: center;
                gap: 6px;
                padding: 4px 9px;
                border-radius: 999px;
                font-size: 12px;
                font-weight: 600;
                background: #eef2ff;
                color: #3730a3;
            }
            .comm-chip.issue {
                background: #fef2f2;
                color: #b91c1c;
            }
            .comm-chip.parts {
                background: #fff7ed;
                color: #c2410c;
            }
            .comm-chip.general {
                background: #ecfeff;
                color: #0f766e;
            }
            .history-stack {
                display: grid;
                gap: 12px;
            }
            .history-item {
                border: 1px solid #e5e7eb;
                border-radius: 10px;
                padding: 12px 14px;
                background: #f8fafc;
            }
            .history-meta {
                margin-top: 4px;
                font-size: 12px;
                color: #6b7280;
            }
            @media (max-width: 1100px) {
                .filter-grid,
                .job-summary {
                    grid-template-columns: 1fr 1fr;
                }
                .detail-grid {
                    grid-template-columns: 1fr;
                }
            }
            @media (max-width: 700px) {
                .filter-grid,
                .job-summary,
                .parts-filter-grid {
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
                <li><a href="${pageContext.request.contextPath}/staff/joborders.jsp" class="active"><i class="fas fa-tools"></i><span>Job Orders</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/customers.jsp"><i class="fas fa-users"></i><span>Customers</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/payments.jsp"><i class="fas fa-credit-card"></i><span>Payments</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/profile"><i class="fas fa-user-gear"></i><span>Manage Profile</span></a></li>
            </ul>
            <%@ include file="includes/sidebar-footer.jspf" %>
        </div>

        <div class="main-content">
            <div class="content-header">
                <h1>Job Order Management</h1>
                <div class="header-actions">
                    <a class="btn btn-primary" href="${pageContext.request.contextPath}/staff/bookings.jsp">
                        <i class="fas fa-plus"></i> Create from Booking
                    </a>
                    <button class="btn btn-secondary" type="button" onclick="location.reload()">
                        <i class="fas fa-sync-alt"></i> Refresh
                    </button>
                </div>
            </div>

            <div class="stats-grid">
                <div class="stat-card">
                    <div class="stat-icon"><i class="fas fa-list"></i></div>
                    <div class="stat-info"><h3>Total Jobs</h3><div class="stat-number"><%= totalJobs %></div></div>
                </div>
                <div class="stat-card">
                    <div class="stat-icon"><i class="fas fa-tools"></i></div>
                    <div class="stat-info"><h3>Active</h3><div class="stat-number"><%= activeJobs %></div></div>
                </div>
                <div class="stat-card">
                    <div class="stat-icon"><i class="fas fa-box-open"></i></div>
                    <div class="stat-info"><h3>Awaiting Parts</h3><div class="stat-number"><%= awaitingPartsCount %></div></div>
                </div>
                <div class="stat-card">
                    <div class="stat-icon"><i class="fas fa-check-double"></i></div>
                    <div class="stat-info"><h3>Completed</h3><div class="stat-number"><%= completedJobs %></div></div>
                </div>
            </div>

            <div class="data-table-container">
                <div class="table-header">
                    <h3>Filters</h3>
                </div>
                <form method="get" action="${pageContext.request.contextPath}/staff/joborders.jsp">
                    <div class="filter-grid">
                        <select name="status" class="form-control">
                            <option value="all" <%= "all".equals(statusFilter) ? "selected" : "" %>>All Status</option>
                            <option value="Unassigned" <%= "Unassigned".equals(statusFilter) ? "selected" : "" %>>Unassigned</option>
                            <option value="Assigned" <%= "Assigned".equals(statusFilter) ? "selected" : "" %>>Assigned</option>
                            <option value="In Progress" <%= "In Progress".equals(statusFilter) ? "selected" : "" %>>In Progress</option>
                            <option value="Awaiting Parts" <%= "Awaiting Parts".equals(statusFilter) ? "selected" : "" %>>Awaiting Parts</option>
                            <option value="Quality Check" <%= "Quality Check".equals(statusFilter) ? "selected" : "" %>>Quality Check</option>
                            <option value="Completed" <%= "Completed".equals(statusFilter) ? "selected" : "" %>>Completed</option>
                            <option value="Cancelled" <%= "Cancelled".equals(statusFilter) ? "selected" : "" %>>Cancelled</option>
                        </select>
                        <input type="date" name="jobDate" class="form-control" value="<%= jobDate != null ? jobDate : "" %>">
                        <select name="mechanicId" class="form-control">
                            <option value="">All Mechanics</option>
                            <% for (Map<String, String> mechanic : mechanics) { %>
                                <option value="<%= esc(mechanic.get("id")) %>" <%= mechanic.get("id").equals(mechanicFilter) ? "selected" : "" %>>
                                    <%= esc(mechanic.get("name")) %>
                                </option>
                            <% } %>
                        </select>
                        <input type="text" name="bookingIdSearch" class="form-control" placeholder="Booking ID" value="<%= bookingIdSearch != null ? esc(bookingIdSearch) : "" %>">
                        <input type="text" name="customerVehicleSearch" class="form-control" placeholder="Customer / Vehicle plate" value="<%= customerVehicleSearch != null ? esc(customerVehicleSearch) : "" %>">
                    </div>
                    <div style="display: flex; gap: 10px; margin-top: 14px; flex-wrap: wrap;">
                        <button type="submit" class="btn btn-primary"><i class="fas fa-search"></i> Apply</button>
                        <a href="${pageContext.request.contextPath}/staff/joborders.jsp" class="btn btn-secondary"><i class="fas fa-times"></i> Clear</a>
                    </div>
                </form>
            </div>

            <div class="data-table-container">
                <div class="table-header">
                    <h3>Job Order List</h3>
                </div>
                <div style="overflow-x: auto;">
                    <table class="data-table" style="min-width: 1350px;">
                        <thead>
                            <tr>
                                <th>Job Order ID</th>
                                <th>Booking ID</th>
                                <th>Customer Name</th>
                                <th>Vehicle</th>
                                    <th>Mechanic Assigned</th>
                                    <th>Status</th>
                                    <th>Updates</th>
                                    <th>Start Date</th>
                                    <th>Labor Cost</th>
                                    <th>Action Buttons</th>
                            </tr>
                        </thead>
                        <tbody>
                            <% if (jobs.isEmpty()) { %>
                                <tr>
                                    <td colspan="10" class="text-muted">No job orders found for the selected filters.</td>
                                </tr>
                            <% } else { %>
                                <% for (Map<String, String> job : jobs) {
                                    String badgeClass = "badge-secondary";
                                    String statusValue = job.get("status");
                                    if ("Unassigned".equals(statusValue)) {
                                        badgeClass = "badge-warning";
                                    } else if ("Assigned".equals(statusValue)) {
                                        badgeClass = "badge-primary";
                                    } else if ("In Progress".equals(statusValue)) {
                                        badgeClass = "badge-info";
                                    } else if ("Awaiting Parts".equals(statusValue)) {
                                        badgeClass = "badge-warning";
                                    } else if ("Quality Check".equals(statusValue)) {
                                        badgeClass = "badge-secondary";
                                    } else if ("Completed".equals(statusValue)) {
                                        badgeClass = "badge-success";
                                    } else if ("Cancelled".equals(statusValue)) {
                                        badgeClass = "badge-danger";
                                    }
                                    String rowStartDate = job.get("startDate") != null ? job.get("startDate") : job.get("requestedDate");
                                    Map<String, Integer> communicationCounts = communicationCountsMap.get(job.get("jobOrderId"));
                                    int messageCount = communicationCounts != null && communicationCounts.get("messageCount") != null ? communicationCounts.get("messageCount") : 0;
                                    int issueCount = communicationCounts != null && communicationCounts.get("issueCount") != null ? communicationCounts.get("issueCount") : 0;
                                    int partRequestCount = communicationCounts != null && communicationCounts.get("partRequestCount") != null ? communicationCounts.get("partRequestCount") : 0;
                                    int pendingPartRequestCount = communicationCounts != null && communicationCounts.get("pendingPartRequestCount") != null ? communicationCounts.get("pendingPartRequestCount") : 0;
                                %>
                                    <tr>
                                        <td><strong><%= esc(job.get("jobOrderId")) %></strong></td>
                                        <td><%= esc(job.get("bookingId")) %></td>
                                        <td>
                                            <%= esc(job.get("customerName")) %><br>
                                            <small><%= esc(job.get("phoneNumber")) %></small>
                                        </td>
                                        <td>
                                            <%= esc(job.get("licensePlate")) %><br>
                                            <small><%= esc(job.get("brandModel")) %></small>
                                        </td>
                                        <td><%= job.get("mechanicName") != null && !job.get("mechanicName").trim().isEmpty() ? esc(job.get("mechanicName")) : "<span class='text-muted'>Unassigned</span>" %></td>
                                        <td><span class="badge <%= badgeClass %>"><%= esc(statusValue) %></span></td>
                                        <td>
                                            <div class="comm-summary">
                                                <% if (issueCount > 0) { %>
                                                    <span class="comm-chip issue"><i class="fas fa-triangle-exclamation"></i> <%= issueCount %> issue<%= issueCount == 1 ? "" : "s" %></span>
                                                <% } %>
                                                <% if (pendingPartRequestCount > 0) { %>
                                                    <span class="comm-chip parts"><i class="fas fa-box-open"></i> <%= pendingPartRequestCount %> pending part request<%= pendingPartRequestCount == 1 ? "" : "s" %></span>
                                                <% } %>
                                                <% if (messageCount > 0 && issueCount == 0) { %>
                                                    <span class="comm-chip general"><i class="fas fa-comments"></i> <%= messageCount %> message<%= messageCount == 1 ? "" : "s" %></span>
                                                <% } %>
                                                <% if (messageCount == 0 && partRequestCount == 0) { %>
                                                    <span class="text-muted">No updates</span>
                                                <% } %>
                                            </div>
                                        </td>
                                        <td><%= esc(nvl(rowStartDate)) %></td>
                                        <td>RM <%= esc(job.get("laborCost")) %></td>
                                        <td>
                                            <div class="action-group">
                                                <button class="btn btn-info btn-sm" type="button" onclick="openJobPanel('<%= esc(job.get("jobOrderId")) %>')">
                                                    <i class="fas fa-eye"></i> Details
                                                </button>
                                                <% if (job.get("invoiceId") == null || job.get("invoiceId").trim().isEmpty()) { %>
                                                    <button class="btn btn-warning btn-sm" type="button" onclick="submitSimpleAction('generateInvoice', '<%= esc(job.get("jobOrderId")) %>')">
                                                        <i class="fas fa-file-invoice"></i>
                                                    </button>
                                                <% } else { %>
                                                    <a class="btn btn-primary btn-sm" href="${pageContext.request.contextPath}/staff/payments.jsp?jobOrderId=<%= esc(job.get("jobOrderId")) %>">
                                                        <i class="fas fa-credit-card"></i>
                                                    </a>
                                                <% } %>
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

        <form id="simpleActionForm" method="post" action="${pageContext.request.contextPath}/frontdesk/jobs" style="display: none;">
            <input type="hidden" name="action" id="simpleAction">
            <input type="hidden" name="jobId" id="simpleActionJobId">
        </form>

        <% for (Map<String, String> job : jobs) { 
            String jobId = job.get("jobOrderId");
            List<Map<String, String>> partItems = jobPartsMap.get(jobId);
            List<Map<String, Object>> messageItems = jobMessagesMap.get(jobId);
            List<Map<String, Object>> requestItems = partRequestsMap.get(jobId);
        %>
            <div class="modal-overlay" id="panel-<%= esc(jobId) %>" style="display: none;">
                <div class="modal modal-wide">
                    <div class="modal-header">
                        <h3>Job Order <%= esc(jobId) %></h3>
                        <button class="modal-close" type="button" onclick="closeJobPanel('<%= esc(jobId) %>')">&times;</button>
                    </div>
                    <div class="modal-body">
                        <div class="detail-grid">
                            <div>
                                <div class="detail-card">
                                    <h4>Associated Booking Details</h4>
                                    <p><strong>Booking ID:</strong> <%= esc(job.get("bookingId")) %></p>
                                    <p><strong>Service:</strong> <%= esc(job.get("serviceType")) %></p>
                                    <p><strong>Requested Schedule:</strong> <%= esc(nvl(job.get("requestedDate"))) %> <%= job.get("requestedTime") != null && job.get("requestedTime").length() >= 5 ? esc(job.get("requestedTime").substring(0, 5)) : "-" %></p>
                                    <p><strong>Booking Status:</strong> <%= esc(nvl(job.get("bookingStatus"))) %></p>
                                    <p><strong>Customer Notes:</strong> <%= esc(nvl(job.get("customerNotes"))) %></p>
                                    <p><strong>Front Desk Notes:</strong> <%= esc(nvl(job.get("staffNotes"))) %></p>
                                </div>

                                <div class="detail-card">
                                    <h4>Customer Info</h4>
                                    <p><strong>Customer ID:</strong> <%= esc(nvl(job.get("customerId"))) %></p>
                                    <p><strong>Name:</strong> <%= esc(nvl(job.get("customerName"))) %></p>
                                    <p><strong>Contact Number:</strong> <%= esc(nvl(job.get("phoneNumber"))) %></p>
                                    <p><strong>Address:</strong> <%= esc(nvl(job.get("address"))) %></p>
                                </div>

                                <div class="detail-card">
                                    <h4>Vehicle Info</h4>
                                    <p><strong>Vehicle ID:</strong> <%= esc(nvl(job.get("vehicleId"))) %></p>
                                    <p><strong>License Plate:</strong> <%= esc(nvl(job.get("licensePlate"))) %></p>
                                    <p><strong>Vehicle:</strong> <%= esc(nvl(job.get("brandModel"))) %></p>
                                    <p><strong>Year:</strong> <%= esc(nvl(job.get("yearManufactured"))) %></p>
                                    <p><strong>Color:</strong> <%= esc(nvl(job.get("color"))) %></p>
                                </div>
                            </div>

                            <div>
                                <form id="jobForm-<%= esc(jobId) %>" method="post" action="${pageContext.request.contextPath}/frontdesk/jobs">
                                    <input type="hidden" name="jobId" value="<%= esc(jobId) %>">
                                    <input type="hidden" name="action" id="jobAction-<%= esc(jobId) %>" value="save">

                                    <div class="detail-card">
                                        <h4>Job Order Control</h4>
                                        <div class="form-group">
                                            <label>Mechanic Assigned</label>
                                            <select name="mechanicId" class="form-control">
                                                <option value="">Select mechanic</option>
                                                <% for (Map<String, String> mechanic : mechanics) { %>
                                                    <option value="<%= esc(mechanic.get("id")) %>" <%= mechanic.get("id").equals(job.get("mechanicId")) ? "selected" : "" %>>
                                                        <%= esc(mechanic.get("name")) %><%= mechanic.get("phone") != null && !mechanic.get("phone").trim().isEmpty() ? " - " + esc(mechanic.get("phone")) : "" %>
                                                    </option>
                                                <% } %>
                                            </select>
                                        </div>
                                        <div class="form-group">
                                            <label>Status</label>
                                            <select name="status" class="form-control">
                                                <option value="Unassigned" <%= "Unassigned".equals(job.get("status")) ? "selected" : "" %>>Unassigned</option>
                                                <option value="Assigned" <%= "Assigned".equals(job.get("status")) ? "selected" : "" %>>Assigned</option>
                                                <option value="In Progress" <%= "In Progress".equals(job.get("status")) ? "selected" : "" %>>In Progress</option>
                                                <option value="Awaiting Parts" <%= "Awaiting Parts".equals(job.get("status")) ? "selected" : "" %>>Awaiting Parts</option>
                                                <option value="Quality Check" <%= "Quality Check".equals(job.get("status")) ? "selected" : "" %>>Quality Check</option>
                                                <option value="Completed" <%= "Completed".equals(job.get("status")) ? "selected" : "" %>>Completed</option>
                                                <option value="Cancelled" <%= "Cancelled".equals(job.get("status")) ? "selected" : "" %>>Cancelled</option>
                                            </select>
                                        </div>
                                        <div class="form-group">
                                            <label>Start Date &amp; Time</label>
                                            <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 10px;">
                                                <input type="date" name="startDate" class="form-control" value="<%= job.get("startDate") != null ? esc(job.get("startDate")) : "" %>">
                                                <input type="time" name="startTime" class="form-control" value="<%= job.get("startTime") != null && job.get("startTime").length() >= 5 ? esc(job.get("startTime").substring(0, 5)) : "" %>">
                                            </div>
                                        </div>
                                        <div class="form-group">
                                            <label>Completion Date &amp; Time</label>
                                            <div class="read-only"><%= esc(nvl(job.get("completedAt"))) %></div>
                                            <div class="muted-note">This is auto-recorded when the job order is marked Completed.</div>
                                        </div>
                                        <div class="form-group">
                                            <label>Labor Cost</label>
                                            <input type="number" step="0.01" min="0" name="laborCost" class="form-control" value="<%= esc(job.get("laborCost")) %>" oninput="updateJobTotals('<%= esc(jobId) %>', this.value, '<%= esc(job.get("partsSubtotal")) %>')">
                                        </div>
                                        <div class="form-group">
                                            <label>Service Notes (staff only)</label>
                                            <textarea name="notes" class="form-control" rows="4" placeholder="Mechanic notes / service notes"><%= esc(job.get("serviceNotes")) %></textarea>
                                        </div>
                                    </div>

                                    <div class="detail-card">
                                        <h4>Totals</h4>
                                        <div class="job-summary">
                                            <div class="summary-box">
                                                <span>Parts subtotal</span>
                                                <strong id="partsSubtotalDisplay-<%= esc(jobId) %>">RM <%= esc(job.get("partsSubtotal")) %></strong>
                                            </div>
                                            <div class="summary-box">
                                                <span>Labor cost</span>
                                                <strong id="laborCostDisplay-<%= esc(jobId) %>">RM <%= esc(job.get("laborCost")) %></strong>
                                            </div>
                                            <div class="summary-box">
                                                <span>Total amount</span>
                                                <strong id="totalAmountDisplay-<%= esc(jobId) %>">RM <%= esc(job.get("totalAmount")) %></strong>
                                            </div>
                                        </div>
                                    </div>
                                </form>
                            </div>
                        </div>

                        <div class="detail-card">
                            <h4>Mechanic Communication</h4>
                            <% if (messageItems == null || messageItems.isEmpty()) { %>
                                <div class="empty-note">No mechanic messages or issue reports for this job yet.</div>
                            <% } else { %>
                                <div class="history-stack">
                                    <% for (Map<String, Object> message : messageItems) { %>
                                        <div class="history-item">
                                            <strong><%= esc(String.valueOf(message.get("message_type"))) %></strong>
                                            <div class="history-meta">
                                                <%= esc(String.valueOf(message.get("sender_name") != null ? message.get("sender_name") : "Unknown")) %>
                                                (<%= esc(String.valueOf(message.get("sender_role") != null ? message.get("sender_role") : "User")) %>)
                                                - <%= esc(String.valueOf(message.get("created_at"))) %>
                                            </div>
                                            <div style="margin-top:8px;"><%= esc(String.valueOf(message.get("message_text") != null ? message.get("message_text") : "")) %></div>
                                        </div>
                                    <% } %>
                                </div>
                            <% } %>
                        </div>

                        <div class="detail-card">
                            <h4>Requested Parts</h4>
                            <% if (requestItems == null || requestItems.isEmpty()) { %>
                                <div class="empty-note">No mechanic part requests have been sent for this job.</div>
                            <% } else { %>
                                <div class="history-stack">
                                    <% for (Map<String, Object> requestRow : requestItems) { %>
                                        <div class="history-item">
                                            <strong><%= esc(String.valueOf(requestRow.get("part_name"))) %></strong>
                                            <div class="history-meta">
                                                Qty <%= esc(String.valueOf(requestRow.get("quantity_requested"))) %>
                                                <% if (requestRow.get("category") != null && !String.valueOf(requestRow.get("category")).trim().isEmpty()) { %>
                                                    | <%= esc(String.valueOf(requestRow.get("category"))) %>
                                                <% } %>
                                                | Status: <%= esc(String.valueOf(requestRow.get("status") != null ? requestRow.get("status") : "Pending")) %>
                                            </div>
                                            <div style="margin-top:8px;"><strong>Reason:</strong> <%= esc(String.valueOf(requestRow.get("request_reason") != null ? requestRow.get("request_reason") : "No reason provided.")) %></div>
                                            <div class="history-meta">Requested by <%= esc(String.valueOf(requestRow.get("requested_by_name") != null ? requestRow.get("requested_by_name") : "Unknown")) %> on <%= esc(String.valueOf(requestRow.get("requested_at"))) %></div>
                                            <% if (requestRow.get("reviewed_at") != null || requestRow.get("review_notes") != null || requestRow.get("reviewed_by_name") != null) { %>
                                                <div class="history-meta">
                                                    Reviewed by <%= esc(String.valueOf(requestRow.get("reviewed_by_name") != null ? requestRow.get("reviewed_by_name") : "Front desk")) %>
                                                    <% if (requestRow.get("reviewed_at") != null) { %>
                                                        on <%= esc(String.valueOf(requestRow.get("reviewed_at"))) %>
                                                    <% } %>
                                                    <% if (requestRow.get("review_notes") != null && !String.valueOf(requestRow.get("review_notes")).trim().isEmpty()) { %>
                                                        | <%= esc(String.valueOf(requestRow.get("review_notes"))) %>
                                                    <% } %>
                                                </div>
                                            <% } %>
                                        </div>
                                    <% } %>
                                </div>
                            <% } %>
                        </div>

                        <div class="detail-card">
                            <h4>Parts Used</h4>
                            <form method="post" action="${pageContext.request.contextPath}/frontdesk/jobs" class="inline-form">
                                <input type="hidden" name="action" value="addPart">
                                <input type="hidden" name="jobId" value="<%= esc(jobId) %>">
                                <div class="form-group" style="flex: 1 1 100%;">
                                    <div class="parts-filter-grid">
                                        <div>
                                            <label>Search part</label>
                                            <input type="text" id="partSearchInput-<%= esc(jobId) %>" class="form-control" placeholder="Search by part name or part ID" oninput="filterPartOptions('<%= esc(jobId) %>', this.value, document.getElementById('categoryFilter-<%= esc(jobId) %>').value)">
                                        </div>
                                        <div>
                                            <label>Category</label>
                                            <select id="categoryFilter-<%= esc(jobId) %>" class="form-control" onchange="filterPartOptions('<%= esc(jobId) %>', document.getElementById('partSearchInput-<%= esc(jobId) %>') ? document.getElementById('partSearchInput-<%= esc(jobId) %>').value : '', this.value)">
                                                <option value="all">All parts</option>
                                                <% for (String category : partCategories) { %>
                                                    <option value="<%= esc(category) %>"><%= esc(category) %></option>
                                                <% } %>
                                            </select>
                                        </div>
                                    </div>
                                    <input type="hidden" id="partSearch-<%= esc(jobId) %>" value="">
                                </div>
                                <div class="form-group">
                                    <label>Part</label>
                                    <select name="partId" id="partSelect-<%= esc(jobId) %>" class="form-control" onchange="updatePartHelper(this, 'helper-<%= esc(jobId) %>')">
                                        <option value="">Select part</option>
                                        <% for (Map<String, String> part : partsCatalog) { %>
                                            <option value="<%= esc(part.get("id")) %>" data-price="<%= esc(part.get("price")) %>" data-stock="<%= esc(part.get("stock")) %>" data-name="<%= esc(part.get("name")) %>" data-id="<%= esc(part.get("id")) %>" data-category="<%= esc(part.get("category")) %>">
                                                <%= esc(part.get("name")) %> (<%= esc(part.get("id")) %>)
                                            </option>
                                        <% } %>
                                    </select>
                                    <div class="muted-note" id="helper-<%= esc(jobId) %>">Choose a part to view stock and unit price.</div>
                                </div>
                                <div class="form-group">
                                    <label>Quantity</label>
                                    <input type="number" name="quantity" class="form-control" min="1" value="1">
                                </div>
                                <div class="form-group" style="flex: 0 0 auto;">
                                    <button type="submit" class="btn btn-primary">
                                        <i class="fas fa-plus"></i> Add Part
                                    </button>
                                </div>
                            </form>

                            <% if (partItems == null || partItems.isEmpty()) { %>
                                <div class="empty-note">No parts have been added to this job order yet.</div>
                            <% } else { %>
                                <table class="parts-table">
                                    <thead>
                                        <tr>
                                            <th>Part Name</th>
                                            <th>Quantity</th>
                                            <th>Unit Price</th>
                                            <th>Subtotal</th>
                                            <th>Remove</th>
                                        </tr>
                                    </thead>
                                    <tbody>
                                        <% for (Map<String, String> part : partItems) { %>
                                            <tr>
                                                <td><%= esc(part.get("partName")) %><br><small><%= esc(part.get("partId")) %></small></td>
                                                <td><%= esc(part.get("quantity")) %></td>
                                                <td>RM <%= esc(part.get("unitPrice")) %></td>
                                                <td>RM <%= esc(part.get("subtotal")) %></td>
                                                <td>
                                                    <form method="post" action="${pageContext.request.contextPath}/frontdesk/jobs" onsubmit="return confirm('Remove this part from the job order?');">
                                                        <input type="hidden" name="action" value="removePart">
                                                        <input type="hidden" name="jobId" value="<%= esc(jobId) %>">
                                                        <input type="hidden" name="partId" value="<%= esc(part.get("partId")) %>">
                                                        <button type="submit" class="btn btn-danger btn-sm"><i class="fas fa-trash"></i></button>
                                                    </form>
                                                </td>
                                            </tr>
                                        <% } %>
                                    </tbody>
                                </table>
                            <% } %>
                        </div>
                    </div>
                    <div class="modal-footer">
                        <div class="stack-actions">
                            <button class="btn btn-primary" type="button" onclick="submitJobAction('<%= esc(jobId) %>', 'save')">
                                <i class="fas fa-save"></i> Save
                            </button>
                            <% if ("Completed".equals(job.get("status")) && (job.get("invoiceId") == null || job.get("invoiceId").trim().isEmpty())) { %>
                                <button class="btn btn-warning" type="button" onclick="submitSimpleAction('generateInvoice', '<%= esc(jobId) %>')">
                                    <i class="fas fa-file-invoice"></i> Generate Invoice
                                </button>
                            <% } else if (job.get("invoiceId") != null && !job.get("invoiceId").trim().isEmpty()) { %>
                                <a class="btn btn-warning" href="${pageContext.request.contextPath}/staff/payments.jsp?jobOrderId=<%= esc(jobId) %>">
                                    <i class="fas fa-credit-card"></i> View Payment
                                </a>
                            <% } %>
                            <button class="btn btn-secondary" type="button" onclick="closeJobPanel('<%= esc(jobId) %>')">
                                Cancel
                            </button>
                        </div>
                    </div>
                </div>
            </div>
        <% } %>

        <script>
            function openJobPanel(jobId) {
                const panel = document.getElementById('panel-' + jobId);
                if (panel) {
                    panel.style.display = 'flex';
                }
            }

            function closeJobPanel(jobId) {
                const panel = document.getElementById('panel-' + jobId);
                if (panel) {
                    panel.style.display = 'none';
                }
            }

            function submitJobAction(jobId, action) {
                const actionField = document.getElementById('jobAction-' + jobId);
                const form = document.getElementById('jobForm-' + jobId);
                if (!actionField || !form) {
                    return;
                }
                actionField.value = action;
                form.submit();
            }

            function submitSimpleAction(action, jobId) {
                document.getElementById('simpleAction').value = action;
                document.getElementById('simpleActionJobId').value = jobId;
                document.getElementById('simpleActionForm').submit();
            }

            function updateJobTotals(jobId, laborValue, partsValue) {
                const parts = parseFloat(partsValue || '0') || 0;
                const labor = parseFloat(laborValue || '0') || 0;
                const laborDisplay = document.getElementById('laborCostDisplay-' + jobId);
                const totalDisplay = document.getElementById('totalAmountDisplay-' + jobId);
                if (laborDisplay) {
                    laborDisplay.textContent = 'RM ' + labor.toFixed(2);
                }
                if (totalDisplay) {
                    totalDisplay.textContent = 'RM ' + (parts + labor).toFixed(2);
                }
            }

            function updatePartHelper(select, helperId) {
                const helper = document.getElementById(helperId);
                const selected = select.options[select.selectedIndex];
                if (!helper || !selected || !selected.value) {
                    if (helper) {
                        helper.textContent = 'Choose a part to view stock and unit price.';
                    }
                    return;
                }
                const price = selected.dataset.price || '0.00';
                const stock = selected.dataset.stock || '0';
                helper.textContent = 'Unit price: RM ' + price + ' | Stock on hand: ' + stock;
            }

            function filterPartOptions(jobId, term, categoryMode) {
                const searchStore = document.getElementById('partSearch-' + jobId);
                if (searchStore) {
                    searchStore.value = term || '';
                }
                const select = document.getElementById('partSelect-' + jobId);
                if (!select) {
                    return;
                }

                const normalizedTerm = (term || '').toLowerCase().trim();
                Array.from(select.options).forEach((option, index) => {
                    if (index === 0) {
                        option.hidden = false;
                        return;
                    }

                    const name = (option.dataset.name || '').toLowerCase();
                    const partId = (option.dataset.id || '').toLowerCase();
                    const category = option.dataset.category || '';
                    const matchesText = !normalizedTerm || name.includes(normalizedTerm) || partId.includes(normalizedTerm);
                    const matchesCategory = categoryMode === 'all' || !categoryMode
                            ? true
                            : category === categoryMode;

                    option.hidden = !(matchesText && matchesCategory);
                });

                if (select.selectedOptions.length && select.selectedOptions[0].hidden) {
                    select.value = '';
                    updatePartHelper(select, 'helper-' + jobId);
                }
            }

            window.onclick = function(event) {
                if (event.target && event.target.classList.contains('modal-overlay')) {
                    event.target.style.display = 'none';
                }
            };

            <% if (focusJobId != null && !focusJobId.trim().isEmpty()) { %>
            window.addEventListener('load', function() {
                openJobPanel('<%= esc(focusJobId) %>');
            });
            <% } %>
        </script>
    </body>
</html>
<%
    } catch (Exception e) {
        throw new javax.servlet.ServletException("Unable to load job orders page", e);
    } finally {
        try {
            if (rs != null) rs.close();
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        } catch (SQLException ignore) {
        }
    }
%>
