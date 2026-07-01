<%-- 
    Document   : dashboard
    Created on : Apr 16, 2026, 9:07:27 AM
    Author     : Danish
--%>

<%@page import="java.math.BigDecimal"%>
<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.time.LocalDateTime, java.time.format.DateTimeFormatter" %>
<%@ page import="util.DBConnection" %>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Car2Fix - Front Desk Dashboard</title>
        <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.0.0/css/all.min.css">
        <link rel="stylesheet" href="${pageContext.request.contextPath}/staff/css/frontdesk-style.css">
    </head>
    <body>
        <%
            // Initialize database statistics
            int todayBookings = 0;
            int pendingReview = 0;
            int inProgressJobs = 0;
            int completedToday = 0;
            int pendingPayments = 0;
            double pendingPaymentsTotal = 0.0;

            Connection conn = null;
            PreparedStatement ps = null;
            ResultSet rs = null;
            String frontdeskBookingError = (String) session.getAttribute("frontdeskBookingError");
            session.removeAttribute("frontdeskBookingError");

            try {
                conn = DBConnection.getConnection();

                // 1. Today's Bookings Count
                String todayBookingsSQL = "SELECT COUNT(*) as count FROM bookings WHERE DATE(booked_at) = CURDATE()";
                ps = conn.prepareStatement(todayBookingsSQL);
                rs = ps.executeQuery();
                if (rs.next()) {
                    todayBookings = rs.getInt("count");
                }
                rs.close();
                ps.close();

                // 2. Pending Review Count
                String pendingReviewSQL = "SELECT COUNT(*) as count FROM bookings b "
                        + "LEFT JOIN job_orders j ON b.booking_id = j.booking_id "
                        + "WHERE b.status = 'Pending' AND j.job_order_id IS NULL AND b.is_active = 1";
                ps = conn.prepareStatement(pendingReviewSQL);
                rs = ps.executeQuery();
                if (rs.next()) {
                    pendingReview = rs.getInt("count");
                }
                rs.close();
                ps.close();

                // 3. In Progress Jobs Count
                String inProgressSQL = "SELECT COUNT(*) as count FROM job_orders WHERE status = 'In Progress'";
                ps = conn.prepareStatement(inProgressSQL);
                rs = ps.executeQuery();
                if (rs.next()) {
                    inProgressJobs = rs.getInt("count");
                }
                rs.close();
                ps.close();

                // 4. Completed Today Count
                String completedTodaySQL = "SELECT COUNT(*) as count FROM bookings WHERE status = 'Completed' AND DATE(completed_at) = CURDATE()";
                ps = conn.prepareStatement(completedTodaySQL);
                rs = ps.executeQuery();
                if (rs.next()) {
                    completedToday = rs.getInt("count");
                }
                rs.close();
                ps.close();

                // 5. Pending Payments Count and Total
                String pendingPaymentsSQL = "SELECT COUNT(*) as count, COALESCE(SUM(total_amount), 0) as total FROM payments WHERE payment_status = 'Pending'";
                ps = conn.prepareStatement(pendingPaymentsSQL);
                rs = ps.executeQuery();
                if (rs.next()) {
                    pendingPayments = rs.getInt("count");
                    pendingPaymentsTotal = rs.getDouble("total");
                }
                rs.close();
                ps.close();

            } catch (Exception e) {
                e.printStackTrace();
            }
        %>

        <!-- Sidebar -->
        <div class="sidebar">
            <div class="sidebar-header">
                <h2>Car2Fix</h2>
                <p>Front Desk</p>
            </div>

            <ul class="sidebar-nav">
                <li>
                    <a href="${pageContext.request.contextPath}/staff/dashboard.jsp" class="active">
                        <i class="fas fa-home"></i>
                        <span>Dashboard</span>
                    </a>
                </li>
                <li>
                    <a href="${pageContext.request.contextPath}/staff/bookings.jsp">
                        <i class="fas fa-calendar-check"></i>
                        <span>Bookings</span>
                    </a>
                </li>
                <li>
                    <a href="${pageContext.request.contextPath}/staff/joborders.jsp">
                        <i class="fas fa-tools"></i>
                        <span>Job Orders</span>
                    </a>
                </li>
                <li>
                    <a href="${pageContext.request.contextPath}/staff/customers.jsp">
                        <i class="fas fa-users"></i>
                        <span>Customers</span>
                    </a>
                </li>
                <li>
                    <a href="${pageContext.request.contextPath}/staff/payments.jsp">
                        <i class="fas fa-credit-card"></i>
                        <span>Payments</span>
                    </a>
                </li>
                <li>
                    <a href="${pageContext.request.contextPath}/staff/profile">
                        <i class="fas fa-user-gear"></i>
                        <span>Manage Profile</span>
                    </a>
                </li>
            </ul>

            <%@ include file="includes/sidebar-footer.jspf" %>
        </div>

        <!-- Main Content -->
        <div class="main-content">
            <div class="content-header">
                <h1>Dashboard Overview</h1>
                <div class="header-actions">
                    <div class="date-time">
                        <i class="far fa-calendar-alt"></i>
                        <%= LocalDateTime.now().format(DateTimeFormatter.ofPattern("EEEE, MMM d, yyyy"))%>
                    </div>
                    <div class="date-time">
                        <i class="far fa-clock"></i>
                        <span id="currentTime"><%= LocalDateTime.now().format(DateTimeFormatter.ofPattern("hh:mm a"))%></span>
                    </div>
                </div>
            </div>

            <% if (frontdeskBookingError != null) { %>
            <div style="margin-bottom: 18px; padding: 14px 16px; border-radius: 8px; border: 1px solid #fecaca; background: #fef2f2; color: #991b1b;">
                <%= frontdeskBookingError %>
            </div>
            <% } %>

            <!-- Quick Actions -->
            <div class="quick-actions">
                <a href="${pageContext.request.contextPath}/staff/walkin.jsp" class="btn btn-primary">
                    <i class="fas fa-user-plus"></i> Walk-in Customer
                </a>
                <a href="${pageContext.request.contextPath}/staff/bookings.jsp" class="btn btn-success">
                    <i class="fas fa-check-circle"></i> Manage Bookings
                </a>
                <a href="${pageContext.request.contextPath}/staff/joborders.jsp" class="btn btn-warning">
                    <i class="fas fa-play-circle"></i> Start Job
                </a>
            </div>

            <!-- Stats Cards with Real Data -->
            <div class="stats-grid">
                <div class="stat-card">
                    <div class="stat-icon">
                        <i class="fas fa-calendar-day"></i>
                    </div>
                    <div class="stat-info">
                        <h3>Today's Bookings</h3>
                        <div class="stat-number"><%= todayBookings%></div>
                        <div class="stat-trend">New today</div>
                    </div>
                </div>

                <div class="stat-card">
                    <div class="stat-icon">
                        <i class="fas fa-clock"></i>
                    </div>
                    <div class="stat-info">
                        <h3>Pending Review</h3>
                        <div class="stat-number"><%= pendingReview%></div>
                        <div class="stat-trend"><%= pendingReview > 0 ? "Needs attention" : "All caught up!"%></div>
                    </div>
                </div>

                <div class="stat-card">
                    <div class="stat-icon">
                        <i class="fas fa-tools"></i>
                    </div>
                    <div class="stat-info">
                        <h3>In Progress</h3>
                        <div class="stat-number"><%= inProgressJobs%></div>
                        <div class="stat-trend">Active jobs</div>
                    </div>
                </div>

                <div class="stat-card">
                    <div class="stat-icon">
                        <i class="fas fa-check-circle"></i>
                    </div>
                    <div class="stat-info">
                        <h3>Completed Today</h3>
                        <div class="stat-number"><%= completedToday%></div>
                        <div class="stat-trend">Finished jobs</div>
                    </div>
                </div>

                <div class="stat-card">
                    <div class="stat-icon">
                        <i class="fas fa-dollar-sign"></i>
                    </div>
                    <div class="stat-info">
                        <h3>Pending Payments</h3>
                        <div class="stat-number"><%= pendingPayments%></div>
                        <div class="stat-trend <%= pendingPaymentsTotal > 0 ? "negative" : ""%>">
                            $<%= String.format("%.2f", pendingPaymentsTotal)%> total
                        </div>
                    </div>
                </div>
            </div>

            <!-- Recent Bookings Table with Real Data -->
            <div class="data-table-container">
                <div class="table-header">
                    <h3>Recent Bookings</h3>
                    <a href="${pageContext.request.contextPath}/staff/bookings.jsp" class="btn btn-primary btn-sm">
                        View All <i class="fas fa-arrow-right"></i>
                    </a>
                </div>

                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Booking ID</th>
                            <th>Customer</th>
                            <th>Vehicle</th>
                            <th>Service</th>
                            <th>Date & Time</th>
                            <th>Status</th>
                            <th>Actions</th>
                        </tr>
                    </thead>
                    <tbody>
                        <%
                            // Fetch recent bookings (last 10)
                            String recentBookingsSQL
                                    = "SELECT b.booking_id, b.requested_date, b.requested_time, b.status, "
                                    + "u.full_name, u.phone_number, v.license_plate, v.brand_model, "
                                    + "COALESCE(st.service_name, b.service_type) as service_name, "
                                    + "j.job_order_id, j.status as job_order_status, j.mechanic_id "
                                    + "FROM bookings b "
                                    + "JOIN vehicles v ON b.vehicle_id = v.vehicle_id "
                                    + "JOIN users u ON v.user_id = u.user_id "
                                    + "LEFT JOIN service_types st ON b.service_type_id = st.service_id "
                                    + "LEFT JOIN job_orders j ON b.booking_id = j.booking_id "
                                    + "WHERE b.is_active = 1 "
                                    + "ORDER BY b.booked_at DESC LIMIT 10";

                            try {
                                ps = conn.prepareStatement(recentBookingsSQL);
                                rs = ps.executeQuery();

                                while (rs.next()) {
                                    String bookingId = rs.getString("booking_id");
                                    String customerName = rs.getString("full_name");
                                    String phone = rs.getString("phone_number");
                                    String licensePlate = rs.getString("license_plate");
                                    String brandModel = rs.getString("brand_model");
                                    String serviceName = rs.getString("service_name");
                                    Date requestedDate = rs.getDate("requested_date");
                                    Time requestedTime = rs.getTime("requested_time");
                                    String status = rs.getString("status");
                                    String jobOrderId = rs.getString("job_order_id");
                                    String jobOrderStatus = rs.getString("job_order_status");
                                    Integer mechanicId = (Integer) rs.getObject("mechanic_id");

                                    // Determine badge class based on booking + workshop flow
                                    String badgeClass = "badge-secondary";
                                    String statusText = status != null ? status : "Pending";

                                    if ("Pending".equals(status) && jobOrderId == null) {
                                        badgeClass = "badge-warning";
                                        statusText = "Pending Review";
                                    } else if (jobOrderId != null && mechanicId == null) {
                                        badgeClass = "badge-warning";
                                        statusText = "Awaiting Mechanic";
                                    } else if (jobOrderId != null && mechanicId != null && "Pending".equals(jobOrderStatus)) {
                                        badgeClass = "badge-success";
                                        statusText = "Mechanic Accepted";
                                    } else if ("Completed".equals(status)) {
                                        badgeClass = "badge-success";
                                        statusText = "Completed";
                                    } else if ("In Progress".equals(status) || "In Progress".equals(jobOrderStatus)) {
                                        badgeClass = "badge-info";
                                        statusText = "In Progress";
                                    } else if ("Confirmed".equals(status)) {
                                        badgeClass = "badge-primary";
                                        statusText = "Front Desk Accepted";
                                    } else if ("Rejected".equals(status) || "Cancelled".equals(status)) {
                                        badgeClass = "badge-danger";
                                        statusText = status;
                                    }

                                    // Format date and time
                                    String dateTimeStr = "-";
                                    if (requestedDate != null) {
                                        dateTimeStr = requestedDate.toString();
                                        if (requestedTime != null) {
                                            dateTimeStr += " " + requestedTime.toString().substring(0, 5);
                                        }
                                    }
                        %>
                        <tr>
                            <td><strong><%= bookingId%></strong></td>
                            <td><%= customerName%><br><small><%= phone%></small></td>
                            <td><%= licensePlate%><br><small><%= brandModel%></small></td>
                            <td><%= serviceName != null ? serviceName : "-"%></td>
                            <td><%= dateTimeStr%></td>
                            <td><span class="badge <%= badgeClass%>"><%= statusText%></span></td>
                            <td>
                                <div class="action-group">
                                    <% if ("Pending".equals(status) && jobOrderId == null) {%>
                                    <button class="btn btn-success btn-sm" onclick="acceptBooking('<%= bookingId%>')" title="Accept">
                                        <i class="fas fa-check"></i>
                                    </button>
                                    <button class="btn btn-danger btn-sm" onclick="rejectBooking('<%= bookingId%>')" title="Reject">
                                        <i class="fas fa-times"></i>
                                    </button>
                                    <% }%>
                                    <button class="btn btn-info btn-sm" onclick="viewDetails('<%= bookingId%>')" title="View">
                                        <i class="fas fa-eye"></i>
                                    </button>
                                </div>
                            </td>
                        </tr>
                        <%
                            }
                            rs.close();
                            ps.close();
                        } catch (Exception e) {
                            e.printStackTrace();
                        %>
                        <tr>
                            <td colspan="7" class="text-center">Error loading recent bookings</td>
                        </tr>
                        <%
                            }
                        %>
                    </tbody>
                </table>
            </div>

            <!-- Active Job Orders with Real Data (Updated Schema) -->
            <div class="data-table-container">
                <div class="table-header">
                    <h3>Active Job Orders</h3>
                    <a href="${pageContext.request.contextPath}/staff/joborders.jsp" class="btn btn-primary btn-sm">
                        View All <i class="fas fa-arrow-right"></i>
                    </a>
                </div>

                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Job ID</th>
                            <th>Booking ID</th>
                            <th>Customer</th>
                            <th>Service</th>
                            <th>Mechanic</th>
                            <th>Updates</th>
                            <th>Started</th>
                            <th>Labor Cost</th>
                            <th>Status</th>
                            <th>Actions</th>
                        </tr>
                    </thead>
                    <tbody>
                        <%
                            // Fetch active job orders (Pending or In Progress) with mechanic info
                            String activeJobsSQL
                                    = "SELECT j.job_order_id, j.booking_id, j.status, j.start_date, j.start_time, j.labor_cost, j.service_notes, "
                                    + "u.full_name as customer_name, u.phone_number, "
                                    + "v.license_plate, v.brand_model, "
                                    + "COALESCE(st.service_name, b.service_type) as service_name, "
                                    + "m.full_name as mechanic_name, m.user_id as mechanic_id, "
                                    + "COALESCE(msg.message_count, 0) as message_count, "
                                    + "COALESCE(msg.issue_count, 0) as issue_count, "
                                    + "COALESCE(req.request_count, 0) as request_count, "
                                    + "COALESCE(req.pending_request_count, 0) as pending_request_count "
                                    + "FROM job_orders j "
                                    + "JOIN bookings b ON j.booking_id = b.booking_id "
                                    + "JOIN vehicles v ON b.vehicle_id = v.vehicle_id "
                                    + "JOIN users u ON v.user_id = u.user_id "
                                    + "LEFT JOIN service_types st ON b.service_type_id = st.service_id "
                                    + "LEFT JOIN users m ON j.mechanic_id = m.user_id "
                                    + "LEFT JOIN ( "
                                    + "    SELECT job_order_id, COUNT(*) as message_count, "
                                    + "           SUM(CASE WHEN UPPER(COALESCE(message_type, '')) = 'ISSUE' THEN 1 ELSE 0 END) as issue_count "
                                    + "    FROM job_order_messages "
                                    + "    GROUP BY job_order_id "
                                    + ") msg ON msg.job_order_id = j.job_order_id "
                                    + "LEFT JOIN ( "
                                    + "    SELECT job_order_id, COUNT(*) as request_count, "
                                    + "           SUM(CASE WHEN UPPER(COALESCE(status, 'PENDING')) IN ('PENDING', 'OPEN', 'REQUESTED') THEN 1 ELSE 0 END) as pending_request_count "
                                    + "    FROM part_requests "
                                    + "    GROUP BY job_order_id "
                                    + ") req ON req.job_order_id = j.job_order_id "
                                    + "WHERE j.status IN ('Assigned', 'Pending', 'In Progress', 'Awaiting Parts', 'Quality Check') "
                                    + "ORDER BY "
                                    + "CASE j.status "
                                    + "  WHEN 'In Progress' THEN 1 "
                                    + "  WHEN 'Pending' THEN 2 "
                                    + "  WHEN 'Awaiting Parts' THEN 3 "
                                    + "  WHEN 'Assigned' THEN 4 "
                                    + "  WHEN 'Quality Check' THEN 5 "
                                    + "END, "
                                    + "j.start_date DESC, j.start_time DESC LIMIT 10";

                            try {
                                ps = conn.prepareStatement(activeJobsSQL);
                                rs = ps.executeQuery();

                                boolean hasActiveJobs = false;
                                while (rs.next()) {
                                    hasActiveJobs = true;
                                    String jobOrderId = rs.getString("job_order_id");
                                    String bookingId = rs.getString("booking_id");
                                    String jobStatus = rs.getString("status");
                                    String customerName = rs.getString("customer_name");
                                    String serviceName = rs.getString("service_name");
                                    String mechanicName = rs.getString("mechanic_name");
                                    Date startDate = rs.getDate("start_date");
                                    Time startTime = rs.getTime("start_time");
                                    BigDecimal laborCost = rs.getBigDecimal("labor_cost");
                                    String serviceNotes = rs.getString("service_notes");
                                    int messageCount = rs.getInt("message_count");
                                    int issueCount = rs.getInt("issue_count");
                                    int requestCount = rs.getInt("request_count");
                                    int pendingRequestCount = rs.getInt("pending_request_count");

                                    // Determine badge class and status text
                                    String badgeClass = "badge-info";
                                    String statusText = jobStatus != null ? jobStatus : "Assigned";
                                    if ("Pending".equals(jobStatus) || "Assigned".equals(jobStatus)) {
                                        badgeClass = "badge-warning";
                                    } else if ("Awaiting Parts".equals(jobStatus)) {
                                        badgeClass = "badge-warning";
                                    } else if ("Quality Check".equals(jobStatus)) {
                                        badgeClass = "badge-secondary";
                                    }

                                    // Format start time
                                    String startedStr = "-";
                                    if (startDate != null) {
                                        startedStr = startDate.toString();
                                        if (startTime != null) {
                                            startedStr += " " + startTime.toString().substring(0, 5);
                                        }
                                    }

                                    // Format labor cost
                                    String laborCostStr = laborCost != null ? "$" + String.format("%.2f", laborCost) : "-";

                                    // Format mechanic name
                                    String mechanicDisplay = mechanicName != null ? mechanicName : "<span class='badge badge-warning'>Unassigned</span>";
                        %>
                        <tr>
                            <td><strong><%= jobOrderId%></strong></td>
                            <td><%= bookingId%></td>
                            <td>
                                <%= customerName%><br>
                                <small><%= rs.getString("phone_number")%></small>
                            </td>
                            <td>
                                <%= serviceName != null ? serviceName : "-"%><br>
                                <small><%= rs.getString("license_plate")%></small>
                            </td>
                            <td><%= mechanicDisplay%></td>
                            <td>
                                <% if (issueCount > 0) { %>
                                    <span class="badge badge-danger"><%= issueCount%> issue<%= issueCount == 1 ? "" : "s"%></span><br>
                                <% } %>
                                <% if (pendingRequestCount > 0) { %>
                                    <span class="badge badge-warning"><%= pendingRequestCount%> part request<%= pendingRequestCount == 1 ? "" : "s"%></span><br>
                                <% } %>
                                <% if (issueCount == 0 && pendingRequestCount == 0 && messageCount > 0) { %>
                                    <span class="badge badge-info"><%= messageCount%> note<%= messageCount == 1 ? "" : "s"%></span><br>
                                <% } %>
                                <% if (messageCount == 0 && requestCount == 0) { %>
                                    <span class="text-muted">No updates</span>
                                <% } %>
                                <% if (serviceNotes != null && !serviceNotes.trim().isEmpty()) { %>
                                    <small>Service notes saved</small>
                                <% } %>
                            </td>
                            <td><%= startedStr%></td>
                            <td><strong><%= laborCostStr%></strong></td>
                            <td><span class="badge <%= badgeClass%>"><%= statusText%></span></td>
                            <td>
                                <div class="action-group">
                                    <% if ("Pending".equals(jobStatus) || "Assigned".equals(jobStatus)) {%>
                                    <button class="btn btn-primary btn-sm" onclick="assignMechanic('<%= jobOrderId%>')" title="Assign Mechanic">
                                        <i class="fas fa-user-plus"></i>
                                    </button>
                                    <button class="btn btn-success btn-sm" onclick="startJob('<%= jobOrderId%>')" title="Start Job">
                                        <i class="fas fa-play"></i>
                                    </button>
                                    <% } else if ("In Progress".equals(jobStatus) || "Awaiting Parts".equals(jobStatus) || "Quality Check".equals(jobStatus)) {%>
                                    <button class="btn btn-success btn-sm" onclick="completeJob('<%= jobOrderId%>')" title="Complete Job">
                                        <i class="fas fa-check-circle"></i> Complete
                                    </button>
                                    <button class="btn btn-warning btn-sm" onclick="addParts('<%= jobOrderId%>')" title="Add Parts">
                                        <i class="fas fa-box"></i>
                                    </button>
                                    <% }%>
                                    <button class="btn btn-info btn-sm" onclick="viewJobDetails('<%= jobOrderId%>')" title="View Details">
                                        <i class="fas fa-eye"></i>
                                    </button>
                                </div>
                            </td>
                        </tr>
                        <%
                            }

                            if (!hasActiveJobs) {
                        %>
                        <tr>
                            <td colspan="10" class="text-center">No active job orders</td>
                        </tr>
                        <%
                            }
                            rs.close();
                            ps.close();
                        } catch (Exception e) {
                            e.printStackTrace();
                        %>
                        <tr>
                            <td colspan="10" class="text-center text-danger">Error loading job orders: <%= e.getMessage()%></td>
                        </tr>
                        <%
                            }
                        %>
                    </tbody>
                </table>
            </div>
        </div>

        <div class="modal-overlay" id="mechanicModal" style="display: none;">
            <div class="modal">
                <div class="modal-header">
                    <h3>Assign Mechanic</h3>
                    <button class="modal-close" type="button" onclick="closeMechanicModal()">&times;</button>
                </div>
                <div class="modal-body">
                    <p class="text-muted mb-3">Choose a mechanic for job order <strong id="mechanicJobIdLabel"></strong>.</p>
                    <div class="form-group">
                        <label for="mechanicSelect">Available mechanics</label>
                        <select id="mechanicSelect" class="form-control">
                            <option value="">Loading mechanics...</option>
                        </select>
                    </div>
                    <div id="mechanicStatus" class="text-muted"></div>
                </div>
                <div class="modal-footer">
                    <button class="btn btn-secondary" type="button" onclick="closeMechanicModal()">Cancel</button>
                    <button class="btn btn-primary" type="button" onclick="submitMechanicAssignment()">Assign</button>
                </div>
            </div>
        </div>

        <script>
            const jobsBaseUrl = '${pageContext.request.contextPath}/frontdesk/jobs';
            let selectedJobId = null;

            function assignMechanic(jobId) {
                selectedJobId = jobId;
                document.getElementById('mechanicJobIdLabel').textContent = jobId;
                document.getElementById('mechanicStatus').textContent = 'Loading mechanics...';
                document.getElementById('mechanicSelect').innerHTML = '<option value="">Loading mechanics...</option>';
                document.getElementById('mechanicModal').style.display = 'flex';

                fetch(jobsBaseUrl + '?action=mechanics')
                        .then(response => response.json())
                        .then(mechanics => {
                            const select = document.getElementById('mechanicSelect');
                            select.innerHTML = '';

                            if (!mechanics.length) {
                                select.innerHTML = '<option value="">No active mechanics found</option>';
                                document.getElementById('mechanicStatus').textContent = 'No mechanic account with role "Mechanic" is active right now.';
                                return;
                            }

                            select.innerHTML = '<option value="">Select a mechanic</option>';
                            mechanics.forEach(mechanic => {
                                const option = document.createElement('option');
                                option.value = mechanic.user_id;
                                option.textContent = mechanic.full_name + (mechanic.phone_number ? ' - ' + mechanic.phone_number : '');
                                select.appendChild(option);
                            });
                            document.getElementById('mechanicStatus').textContent = 'Select a mechanic, then confirm the assignment.';
                        })
                        .catch(() => {
                            document.getElementById('mechanicStatus').textContent = 'Unable to load mechanics right now.';
                            document.getElementById('mechanicSelect').innerHTML = '<option value="">Unable to load mechanics</option>';
                        });
            }

            function closeMechanicModal() {
                document.getElementById('mechanicModal').style.display = 'none';
                selectedJobId = null;
            }

            function submitMechanicAssignment() {
                const mechanicId = document.getElementById('mechanicSelect').value;
                if (!selectedJobId || !mechanicId) {
                    alert('Please select a mechanic first.');
                    return;
                }

                window.location.href = jobsBaseUrl + '?action=assign&jobId=' + encodeURIComponent(selectedJobId)
                        + '&mechanicId=' + encodeURIComponent(mechanicId);
            }

            function startJob(jobId) {
                if (confirm('Start job order ' + jobId + '?')) {
                    window.location.href = jobsBaseUrl + '?action=start&jobId=' + encodeURIComponent(jobId);
                }
            }

            function completeJob(jobId) {
                if (confirm('Complete job ' + jobId + '? This will generate an invoice.')) {
                    const laborCost = prompt('Enter final labor cost ($):', '0.00');
                    const notes = prompt('Enter service notes (optional):');

                    if (laborCost) {
                        let url = jobsBaseUrl + '?action=complete&jobId=' + encodeURIComponent(jobId)
                                + '&laborCost=' + encodeURIComponent(laborCost);
                        if (notes) {
                            url += '&notes=' + encodeURIComponent(notes);
                        }
                        window.location.href = url;
                    }
                }
            }

            function addParts(jobId) {
                const partId = prompt('Enter Part ID (P001-P004):\n\nP001 - Synthetic Oil 5W-30 ($45.00)\nP002 - Oil Filter ($15.00)\nP003 - Brake Pads Set ($120.00)\nP004 - Tires Set ($400.00)');
                if (partId) {
                    const quantity = prompt('Enter quantity:');
                    if (quantity) {
                        window.location.href = jobsBaseUrl + '?action=addPart&jobId=' + encodeURIComponent(jobId)
                                + '&partId=' + encodeURIComponent(partId)
                                + '&quantity=' + encodeURIComponent(quantity);
                    }
                }
            }

            function viewJobDetails(jobId) {
                window.location.href = '${pageContext.request.contextPath}/staff/joborders.jsp?job=' + encodeURIComponent(jobId);
            }

            function updateTime() {
                const now = new Date();
                const timeStr = now.toLocaleTimeString('en-US', {
                    hour: '2-digit',
                    minute: '2-digit'
                });
                document.getElementById('currentTime').textContent = timeStr;
            }
            setInterval(updateTime, 1000);

            function acceptBooking(id) {
                if (confirm('Accept booking ' + id + '? This will create a job order.')) {
                    window.location.href = '${pageContext.request.contextPath}/frontdesk/bookings?action=accept&bookingId=' + id;
                }
            }

            function rejectBooking(id) {
                const reason = prompt('Enter rejection reason:');
                if (reason) {
                    window.location.href = '${pageContext.request.contextPath}/frontdesk/bookings?action=reject&bookingId=' + id + '&reason=' + encodeURIComponent(reason);
                }
            }

            function viewDetails(id) {
                window.location.href = '${pageContext.request.contextPath}/staff/bookings.jsp?booking=' + id;
            }

            function viewJob(id) {
                window.location.href = '${pageContext.request.contextPath}/staff/joborders.jsp?job=' + id;
            }

            window.onclick = function (event) {
                const modal = document.getElementById('mechanicModal');
                if (event.target === modal) {
                    closeMechanicModal();
                }
            };
        </script>
    </body>
</html>
