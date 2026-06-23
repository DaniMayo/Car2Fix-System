<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.HashMap" %>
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
%>
<%
    String statusFilter = request.getParameter("status");
    String customerSearch = request.getParameter("customerSearch");
    String bookingIdSearch = request.getParameter("bookingIdSearch");
    String startDate = request.getParameter("startDate");
    String endDate = request.getParameter("endDate");

    if (statusFilter == null || statusFilter.trim().isEmpty()) {
        statusFilter = "all";
    }

    List<Map<String, String>> serviceTypes = new ArrayList<>();
    int totalBookings = 0;
    int pendingCount = 0;
    int confirmedCount = 0;
    int inProgressCount = 0;
    int completedCount = 0;
    int cancelledCount = 0;
    int rejectedCount = 0;

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;
    String frontdeskBookingError = (String) session.getAttribute("frontdeskBookingError");
    session.removeAttribute("frontdeskBookingError");

    try {
        conn = DBConnection.getConnection();

        String statsSql = "SELECT "
                + "COUNT(*) as total, "
                + "SUM(CASE WHEN b.status = 'Pending' THEN 1 ELSE 0 END) as pending_count, "
                + "SUM(CASE WHEN b.status = 'Confirmed' THEN 1 ELSE 0 END) as confirmed_count, "
                + "SUM(CASE WHEN b.status = 'In Progress' OR j.status = 'In Progress' THEN 1 ELSE 0 END) as in_progress_count, "
                + "SUM(CASE WHEN b.status = 'Completed' THEN 1 ELSE 0 END) as completed_count, "
                + "SUM(CASE WHEN b.status = 'Cancelled' THEN 1 ELSE 0 END) as cancelled_count, "
                + "SUM(CASE WHEN b.status = 'Rejected' THEN 1 ELSE 0 END) as rejected_count "
                + "FROM bookings b "
                + "LEFT JOIN job_orders j ON b.booking_id = j.booking_id "
                + "WHERE b.is_active = 1";
        ps = conn.prepareStatement(statsSql);
        rs = ps.executeQuery();
        if (rs.next()) {
            totalBookings = rs.getInt("total");
            pendingCount = rs.getInt("pending_count");
            confirmedCount = rs.getInt("confirmed_count");
            inProgressCount = rs.getInt("in_progress_count");
            completedCount = rs.getInt("completed_count");
            cancelledCount = rs.getInt("cancelled_count");
            rejectedCount = rs.getInt("rejected_count");
        }
        rs.close();
        ps.close();

        String serviceSql = "SELECT service_id, service_name FROM service_types ORDER BY service_name";
        ps = conn.prepareStatement(serviceSql);
        rs = ps.executeQuery();
        while (rs.next()) {
            Map<String, String> item = new HashMap<>();
            item.put("id", rs.getString("service_id"));
            item.put("name", rs.getString("service_name"));
            serviceTypes.add(item);
        }
        rs.close();
        ps.close();
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Booking Management - Car2Fix</title>
        <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.0.0/css/all.min.css">
        <link rel="stylesheet" href="${pageContext.request.contextPath}/staff/css/frontdesk-style.css">
    </head>
    <body>
        <div class="sidebar">
            <div class="sidebar-header">
                <h2>Car2Fix</h2>
                <p>Front Desk</p>
            </div>

            <ul class="sidebar-nav">
                <li><a href="${pageContext.request.contextPath}/staff/dashboard.jsp"><i class="fas fa-home"></i><span>Dashboard</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/bookings.jsp" class="active"><i class="fas fa-calendar-check"></i><span>Bookings</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/joborders.jsp"><i class="fas fa-tools"></i><span>Job Orders</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/customers.jsp"><i class="fas fa-users"></i><span>Customers</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/payments.jsp"><i class="fas fa-credit-card"></i><span>Payments</span></a></li>
            </ul>
            <%@ include file="includes/sidebar-footer.jspf" %>
        </div>

        <div class="main-content">
            <div class="content-header">
                <h1>Booking Management</h1>
                <div class="header-actions">
                    <a href="${pageContext.request.contextPath}/staff/walkin.jsp" class="btn btn-primary">
                        <i class="fas fa-user-plus"></i> Create New Booking
                    </a>
                    <button class="btn btn-secondary" type="button" onclick="location.reload()">
                        <i class="fas fa-sync-alt"></i> Refresh
                    </button>
                </div>
            </div>

            <% if (frontdeskBookingError != null) { %>
                <div class="alert-box alert-error" style="margin-bottom: 18px;"><%= esc(frontdeskBookingError) %></div>
            <% } %>

            <div class="stats-grid">
                <div class="stat-card"><div class="stat-icon"><i class="fas fa-list"></i></div><div class="stat-info"><h3>Total</h3><div class="stat-number"><%= totalBookings %></div></div></div>
                <div class="stat-card"><div class="stat-icon"><i class="fas fa-hourglass-half"></i></div><div class="stat-info"><h3>Pending</h3><div class="stat-number"><%= pendingCount %></div></div></div>
                <div class="stat-card"><div class="stat-icon"><i class="fas fa-check-circle"></i></div><div class="stat-info"><h3>Confirmed</h3><div class="stat-number"><%= confirmedCount %></div></div></div>
                <div class="stat-card"><div class="stat-icon"><i class="fas fa-tools"></i></div><div class="stat-info"><h3>In Progress</h3><div class="stat-number"><%= inProgressCount %></div></div></div>
                <div class="stat-card"><div class="stat-icon"><i class="fas fa-check-double"></i></div><div class="stat-info"><h3>Completed</h3><div class="stat-number"><%= completedCount %></div></div></div>
                <div class="stat-card"><div class="stat-icon"><i class="fas fa-ban"></i></div><div class="stat-info"><h3>Cancelled / Rejected</h3><div class="stat-number"><%= cancelledCount + rejectedCount %></div></div></div>
            </div>

            <div class="data-table-container">
                <div class="table-header">
                    <h3>Filters</h3>
                </div>
                <form method="get" action="${pageContext.request.contextPath}/staff/bookings.jsp" class="search-bar" style="flex-wrap: wrap;">
                    <select name="status" class="form-control" style="max-width: 180px;">
                        <option value="all" <%= "all".equals(statusFilter) ? "selected" : "" %>>All Status</option>
                        <option value="Pending" <%= "Pending".equals(statusFilter) ? "selected" : "" %>>Pending</option>
                        <option value="Confirmed" <%= "Confirmed".equals(statusFilter) ? "selected" : "" %>>Confirmed</option>
                        <option value="In Progress" <%= "In Progress".equals(statusFilter) ? "selected" : "" %>>In Progress</option>
                        <option value="Completed" <%= "Completed".equals(statusFilter) ? "selected" : "" %>>Completed</option>
                        <option value="Cancelled" <%= "Cancelled".equals(statusFilter) ? "selected" : "" %>>Cancelled</option>
                        <option value="Rejected" <%= "Rejected".equals(statusFilter) ? "selected" : "" %>>Rejected</option>
                    </select>
                    <input type="date" name="startDate" class="form-control" style="max-width: 180px;" value="<%= startDate != null ? startDate : "" %>">
                    <input type="date" name="endDate" class="form-control" style="max-width: 180px;" value="<%= endDate != null ? endDate : "" %>">
                    <input type="text" name="customerSearch" class="form-control" style="min-width: 220px;" placeholder="Customer name / phone" value="<%= customerSearch != null ? customerSearch : "" %>">
                    <input type="text" name="bookingIdSearch" class="form-control" style="min-width: 180px;" placeholder="Booking ID" value="<%= bookingIdSearch != null ? bookingIdSearch : "" %>">
                    <button type="submit" class="btn btn-primary"><i class="fas fa-search"></i> Apply</button>
                    <a href="${pageContext.request.contextPath}/staff/bookings.jsp" class="btn btn-secondary"><i class="fas fa-times"></i> Clear</a>
                </form>
            </div>

            <div class="data-table-container">
                <div class="table-header">
                    <h3>Booking List</h3>
                </div>
                <div style="overflow-x: auto;">
                    <table class="data-table" style="min-width: 1400px;">
                        <thead>
                            <tr>
                                <th>Booking ID</th>
                                <th>Customer Name</th>
                                <th>Contact Number</th>
                                <th>Vehicle (License Plate + Model)</th>
                                <th>Service Type</th>
                                <th>Requested Date &amp; Time</th>
                                <th>Status</th>
                                <th>Customer Notes</th>
                                <th>Action Buttons</th>
                            </tr>
                        </thead>
                        <tbody>
                            <%
                                StringBuilder sql = new StringBuilder();
                                sql.append("SELECT b.booking_id, b.vehicle_id, b.service_type_id, b.service_type, b.requested_date, b.requested_time, ");
                                sql.append("b.status, b.notes, b.staff_notes, b.booked_at, b.confirmed_at, b.completed_at, ");
                                sql.append("u.user_id, u.full_name, u.phone_number, u.address, ");
                                sql.append("v.license_plate, v.brand_model, v.year_manufactured, v.color, ");
                                sql.append("COALESCE(st.service_name, b.service_type) as service_name, ");
                                sql.append("j.job_order_id, j.status as job_order_status, p.inv_id ");
                                sql.append("FROM bookings b ");
                                sql.append("LEFT JOIN vehicles v ON b.vehicle_id = v.vehicle_id ");
                                sql.append("LEFT JOIN users u ON v.user_id = u.user_id ");
                                sql.append("LEFT JOIN service_types st ON b.service_type_id = st.service_id ");
                                sql.append("LEFT JOIN job_orders j ON b.booking_id = j.booking_id ");
                                sql.append("LEFT JOIN payments p ON j.job_order_id = p.job_order_id ");
                                sql.append("WHERE b.is_active = 1 ");

                                if (!"all".equals(statusFilter)) {
                                    sql.append("AND (CASE WHEN j.status = 'In Progress' THEN 'In Progress' ELSE b.status END) = ? ");
                                }
                                if (startDate != null && !startDate.trim().isEmpty()) {
                                    sql.append("AND b.requested_date >= ? ");
                                }
                                if (endDate != null && !endDate.trim().isEmpty()) {
                                    sql.append("AND b.requested_date <= ? ");
                                }
                                if (customerSearch != null && !customerSearch.trim().isEmpty()) {
                                    sql.append("AND (u.full_name LIKE ? OR u.phone_number LIKE ?) ");
                                }
                                if (bookingIdSearch != null && !bookingIdSearch.trim().isEmpty()) {
                                    sql.append("AND b.booking_id LIKE ? ");
                                }

                                sql.append("ORDER BY b.requested_date DESC, b.requested_time DESC, b.booked_at DESC");

                                ps = conn.prepareStatement(sql.toString());
                                int idx = 1;
                                if (!"all".equals(statusFilter)) {
                                    ps.setString(idx++, statusFilter);
                                }
                                if (startDate != null && !startDate.trim().isEmpty()) {
                                    ps.setDate(idx++, java.sql.Date.valueOf(startDate));
                                }
                                if (endDate != null && !endDate.trim().isEmpty()) {
                                    ps.setDate(idx++, java.sql.Date.valueOf(endDate));
                                }
                                if (customerSearch != null && !customerSearch.trim().isEmpty()) {
                                    String searchPattern = "%" + customerSearch.trim() + "%";
                                    ps.setString(idx++, searchPattern);
                                    ps.setString(idx++, searchPattern);
                                }
                                if (bookingIdSearch != null && !bookingIdSearch.trim().isEmpty()) {
                                    ps.setString(idx++, "%" + bookingIdSearch.trim() + "%");
                                }

                                rs = ps.executeQuery();
                                int rowCount = 0;
                                while (rs.next()) {
                                    rowCount++;
                                    String bookingId = rs.getString("booking_id");
                                    String customerNameValue = rs.getString("full_name");
                                    String phoneValue = rs.getString("phone_number");
                                    String addressValue = rs.getString("address");
                                    String licensePlateValue = rs.getString("license_plate");
                                    String brandModelValue = rs.getString("brand_model");
                                    Integer yearValue = (Integer) rs.getObject("year_manufactured");
                                    String colorValue = rs.getString("color");
                                    String serviceNameValue = rs.getString("service_name");
                                    String bookingStatus = rs.getString("status");
                                    String jobStatus = rs.getString("job_order_status");
                                    String jobOrderIdValue = rs.getString("job_order_id");
                                    String invoiceIdValue = rs.getString("inv_id");
                                    String derivedStatus = "In Progress".equals(jobStatus) ? "In Progress" : bookingStatus;
                                    String badgeClass = "badge-secondary";
                                    if ("Pending".equals(derivedStatus)) {
                                        badgeClass = "badge-warning";
                                    } else if ("Confirmed".equals(derivedStatus)) {
                                        badgeClass = "badge-primary";
                                    } else if ("In Progress".equals(derivedStatus)) {
                                        badgeClass = "badge-info";
                                    } else if ("Completed".equals(derivedStatus)) {
                                        badgeClass = "badge-success";
                                    } else if ("Cancelled".equals(derivedStatus) || "Rejected".equals(derivedStatus)) {
                                        badgeClass = "badge-danger";
                                    }

                                    String requestDateTime = "-";
                                    if (rs.getDate("requested_date") != null) {
                                        requestDateTime = rs.getDate("requested_date").toString();
                                        if (rs.getTime("requested_time") != null) {
                                            requestDateTime += " " + rs.getTime("requested_time").toString().substring(0, 5);
                                        }
                                    }

                                    String vehicleDisplay = (licensePlateValue != null ? licensePlateValue : "No plate") + "<br><small>"
                                            + (brandModelValue != null ? brandModelValue : "Unknown vehicle")
                                            + (yearValue != null ? " (" + yearValue + ")" : "")
                                            + "</small>";
                            %>
                            <tr>
                                <td><strong><%= bookingId %></strong></td>
                                <td><%= customerNameValue != null ? customerNameValue : "Unknown customer" %></td>
                                <td><%= phoneValue != null ? phoneValue : "-" %></td>
                                <td><%= vehicleDisplay %></td>
                                <td><%= serviceNameValue != null ? serviceNameValue : "-" %></td>
                                <td><%= requestDateTime %></td>
                                <td><span class="badge <%= badgeClass %>"><%= derivedStatus != null ? derivedStatus : "Pending" %></span></td>
                                <td><%= rs.getString("notes") != null ? rs.getString("notes") : "-" %></td>
                                <td>
                                    <div class="action-group">
                                        <button class="btn btn-outline-primary btn-sm"
                                                type="button"
                                                title="Details"
                                                data-booking-id="<%= esc(bookingId) %>"
                                                data-customer-name="<%= esc(customerNameValue) %>"
                                                data-contact-number="<%= esc(phoneValue) %>"
                                                data-customer-address="<%= esc(addressValue) %>"
                                                data-customer-id="<%= rs.getString("user_id") != null ? rs.getString("user_id") : "" %>"
                                                data-vehicle-id="<%= esc(rs.getString("vehicle_id")) %>"
                                                data-license-plate="<%= esc(licensePlateValue) %>"
                                                data-brand-model="<%= esc(brandModelValue) %>"
                                                data-year-manufactured="<%= yearValue != null ? yearValue : "" %>"
                                                data-color="<%= esc(colorValue) %>"
                                                data-service-type-id="<%= rs.getString("service_type_id") != null ? rs.getString("service_type_id") : "" %>"
                                                data-service-type="<%= esc(serviceNameValue) %>"
                                                data-requested-date="<%= rs.getDate("requested_date") != null ? rs.getDate("requested_date").toString() : "" %>"
                                                data-requested-time="<%= rs.getTime("requested_time") != null ? rs.getTime("requested_time").toString().substring(0, 5) : "" %>"
                                                data-status="<%= esc(bookingStatus) %>"
                                                data-customer-notes="<%= esc(rs.getString("notes")) %>"
                                                data-staff-notes="<%= esc(rs.getString("staff_notes")) %>"
                                                data-job-order-id="<%= esc(jobOrderIdValue) %>"
                                                data-job-order-status="<%= esc(jobStatus) %>"
                                                data-payment-id="<%= esc(invoiceIdValue) %>"
                                                onclick="openBookingPanel(this)">
                                            <i class="fas fa-eye"></i>
                                        </button>
                                        <button class="btn btn-warning btn-sm" type="button" title="Edit" onclick="openBookingPanel(this.previousElementSibling)">
                                            <i class="fas fa-pen"></i>
                                        </button>
                                    </div>
                                </td>
                            </tr>
                            <%
                                }
                                if (rowCount == 0) {
                            %>
                            <tr>
                                <td colspan="9" class="text-center" style="padding: 40px;">
                                    <h4>No bookings found</h4>
                                    <p class="text-muted">Try adjusting the filters or create a new booking.</p>
                                </td>
                            </tr>
                            <%
                                }
                                rs.close();
                                ps.close();
                            %>
                        </tbody>
                    </table>
                </div>
            </div>
        </div>

        <div class="modal-overlay" id="bookingPanel" style="display: none;">
            <div class="modal" style="max-width: 760px;">
                <div class="modal-header">
                    <h3 id="panelTitle">Booking Details</h3>
                </div>
                <div class="modal-body">
                    <div class="booking-details">
                        <h4>Full Customer Details</h4>
                        <p><strong>Name:</strong> <span id="detailCustomerName"></span></p>
                        <p><strong>Contact:</strong> <span id="detailContactNumber"></span></p>
                        <p><strong>Customer ID:</strong> <span id="detailCustomerId"></span></p>
                        <p><strong>Address:</strong> <span id="detailCustomerAddress"></span></p>

                        <h4>Full Vehicle Details</h4>
                        <p><strong>Vehicle ID:</strong> <span id="detailVehicleId"></span></p>
                        <p><strong>License Plate:</strong> <span id="detailLicensePlate"></span></p>
                        <p><strong>Model:</strong> <span id="detailBrandModel"></span></p>
                        <p><strong>Color:</strong> <span id="detailColor"></span></p>

                        <h4>Payment / Job Order</h4>
                        <p><strong>Job Order:</strong> <span id="detailJobOrder"></span></p>
                        <p><strong>Payment:</strong> <span id="detailPayment"></span></p>
                    </div>

                    <form id="bookingActionForm" method="post" action="${pageContext.request.contextPath}/frontdesk/bookings" class="mt-3">
                        <input type="hidden" name="bookingId" id="formBookingId">
                        <input type="hidden" name="action" id="formAction">

                        <div class="form-group">
                            <label for="formServiceType">Service requested</label>
                            <select id="formServiceType" name="serviceTypeId" class="form-control"></select>
                            <input type="hidden" id="formServiceTypeName" name="serviceType">
                        </div>
                        <div class="form-group">
                            <label for="formRequestedDate">Requested schedule</label>
                            <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 10px;">
                                <input type="date" id="formRequestedDate" name="requestedDate" class="form-control">
                                <input type="time" id="formRequestedTime" name="requestedTime" class="form-control">
                            </div>
                        </div>
                        <div class="form-group">
                            <label for="formCustomerNotes">Customer notes</label>
                            <textarea id="formCustomerNotes" name="notes" class="form-control" rows="3"></textarea>
                        </div>
                        <div class="form-group">
                            <label for="formStaffNotes">Staff notes</label>
                            <textarea id="formStaffNotes" name="staffNotes" class="form-control" rows="3"></textarea>
                        </div>
                        <div class="form-group">
                            <label for="formStatus">Status</label>
                            <select id="formStatus" name="status" class="form-control">
                                <option value="Pending">Pending</option>
                                <option value="Confirmed">Confirmed</option>
                                <option value="In Progress">In Progress</option>
                                <option value="Completed">Completed</option>
                                <option value="Cancelled">Cancelled</option>
                                <option value="Rejected">Rejected</option>
                            </select>
                            <small style="display: block; margin-top: 6px; color: #6b7280;">
                                Front desk can change the booking status here, then press Confirm to save.
                            </small>
                        </div>
                    </form>
                </div>
                <div class="modal-footer" style="display: flex; justify-content: flex-end; gap: 10px;">
                    <button class="btn btn-primary" type="button" onclick="submitBookingAction('save')">Confirm</button>
                    <button class="btn btn-secondary" type="button" onclick="closeBookingPanel()">Cancel</button>
                </div>
            </div>
        </div>

        <script>
            const serviceOptions = [
            <% for (int i = 0; i < serviceTypes.size(); i++) { %>
                { id: '<%= esc(serviceTypes.get(i).get("id")) %>', name: '<%= esc(serviceTypes.get(i).get("name")) %>' }<%= i < serviceTypes.size() - 1 ? "," : "" %>
            <% } %>
            ];

            function openBookingPanel(button) {
                const data = button.dataset;
                document.getElementById('panelTitle').textContent = 'Booking ' + data.bookingId;
                document.getElementById('formBookingId').value = data.bookingId;
                document.getElementById('detailCustomerName').textContent = data.customerName || '-';
                document.getElementById('detailContactNumber').textContent = data.contactNumber || '-';
                document.getElementById('detailCustomerId').textContent = data.customerId || '-';
                document.getElementById('detailCustomerAddress').textContent = data.customerAddress || '-';
                document.getElementById('detailVehicleId').textContent = data.vehicleId || '-';
                document.getElementById('detailLicensePlate').textContent = data.licensePlate || '-';
                document.getElementById('detailBrandModel').textContent = (data.brandModel || '-') + (data.yearManufactured ? ' (' + data.yearManufactured + ')' : '');
                document.getElementById('detailColor').textContent = data.color || '-';
                document.getElementById('detailJobOrder').textContent = data.jobOrderId ? data.jobOrderId + (data.jobOrderStatus ? ' (' + data.jobOrderStatus + ')' : '') : 'Not created';
                document.getElementById('detailPayment').innerHTML = data.paymentId
                        ? '<a href="${pageContext.request.contextPath}/staff/payments.jsp?booking=' + encodeURIComponent(data.bookingId) + '">View Payment</a>'
                        : 'Not available';

                document.getElementById('formRequestedDate').value = data.requestedDate || '';
                document.getElementById('formRequestedTime').value = data.requestedTime || '';
                document.getElementById('formCustomerNotes').value = data.customerNotes || '';
                document.getElementById('formStaffNotes').value = data.staffNotes || '';
                document.getElementById('formStatus').value = data.status || 'Pending';
                buildServiceOptions(data.serviceTypeId, data.serviceType);

                document.getElementById('bookingPanel').style.display = 'flex';
            }

            function buildServiceOptions(selectedId, selectedName) {
                const select = document.getElementById('formServiceType');
                select.innerHTML = '';
                const placeholder = document.createElement('option');
                placeholder.value = '';
                placeholder.textContent = 'Select service type';
                select.appendChild(placeholder);

                serviceOptions.forEach(item => {
                    const option = document.createElement('option');
                    option.value = item.id;
                    option.textContent = item.name;
                    if (selectedId && selectedId === item.id) {
                        option.selected = true;
                    } else if (!selectedId && selectedName && selectedName === item.name) {
                        option.selected = true;
                    }
                    select.appendChild(option);
                });

                syncServiceTypeName();
            }

            function syncServiceTypeName() {
                const select = document.getElementById('formServiceType');
                const selectedOption = select.options[select.selectedIndex];
                document.getElementById('formServiceTypeName').value = selectedOption ? selectedOption.text : '';
            }

            document.addEventListener('DOMContentLoaded', () => {
                document.getElementById('formServiceType').addEventListener('change', syncServiceTypeName);
            });

            function submitBookingAction(action) {
                document.getElementById('formAction').value = action;
                document.getElementById('bookingActionForm').submit();
            }

            function closeBookingPanel() {
                document.getElementById('bookingPanel').style.display = 'none';
            }

            window.onclick = function (event) {
                const modal = document.getElementById('bookingPanel');
                if (event.target === modal) {
                    closeBookingPanel();
                }
            };
        </script>
    </body>
</html>
<%
    } catch (Exception e) {
        throw new ServletException("Unable to load bookings page", e);
    } finally {
        try {
            if (rs != null) rs.close();
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        } catch (SQLException e) {
            e.printStackTrace();
        }
    }
%>
