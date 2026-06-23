<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.Connection" %>
<%@ page import="java.sql.PreparedStatement" %>
<%@ page import="java.sql.ResultSet" %>
<%@ page import="java.sql.SQLException" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.HashMap" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.Map" %>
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
    List<Map<String, String>> serviceTypes = new ArrayList<>();
    List<Map<String, String>> recentBookings = new ArrayList<>();
    List<Map<String, String>> existingVehicles = new ArrayList<>();
    String loadError = null;
    String selectedUserId = request.getParameter("userId");
    Map<String, String> selectedCustomer = null;

    String walkinSuccess = (String) session.getAttribute("walkinSuccess");
    String walkinError = (String) session.getAttribute("walkinError");
    session.removeAttribute("walkinSuccess");
    session.removeAttribute("walkinError");

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;

    try {
        conn = DBConnection.getConnection();

        ps = conn.prepareStatement("SELECT service_id, service_name, category, base_price FROM service_types ORDER BY service_name ASC");
        rs = ps.executeQuery();
        while (rs.next()) {
            Map<String, String> item = new HashMap<>();
            item.put("id", rs.getString("service_id"));
            item.put("name", rs.getString("service_name"));
            item.put("category", rs.getString("category"));
            item.put("price", rs.getString("base_price"));
            serviceTypes.add(item);
        }
        rs.close();
        ps.close();

        if (selectedUserId != null && !selectedUserId.trim().isEmpty()) {
            String customerSql = "SELECT user_id, full_name, phone_number, address "
                    + "FROM users WHERE user_id = ? AND role_id = 3";
            ps = conn.prepareStatement(customerSql);
            ps.setInt(1, Integer.parseInt(selectedUserId));
            rs = ps.executeQuery();
            if (rs.next()) {
                selectedCustomer = new HashMap<>();
                selectedCustomer.put("userId", rs.getString("user_id"));
                selectedCustomer.put("fullName", rs.getString("full_name"));
                selectedCustomer.put("phoneNumber", rs.getString("phone_number"));
                selectedCustomer.put("address", rs.getString("address"));
            }
            rs.close();
            ps.close();

            if (selectedCustomer != null) {
                String vehiclesSql = "SELECT vehicle_id, license_plate, brand_model, year_manufactured, color "
                        + "FROM vehicles WHERE user_id = ? AND deleted_at IS NULL AND (is_active = 1 OR is_active IS NULL) "
                        + "ORDER BY license_plate ASC";
                ps = conn.prepareStatement(vehiclesSql);
                ps.setInt(1, Integer.parseInt(selectedUserId));
                rs = ps.executeQuery();
                while (rs.next()) {
                    Map<String, String> vehicle = new HashMap<>();
                    vehicle.put("vehicleId", rs.getString("vehicle_id"));
                    vehicle.put("licensePlate", rs.getString("license_plate"));
                    vehicle.put("brandModel", rs.getString("brand_model"));
                    vehicle.put("yearManufactured", rs.getString("year_manufactured"));
                    vehicle.put("color", rs.getString("color"));
                    existingVehicles.add(vehicle);
                }
                rs.close();
                ps.close();
            }
        }

        String recentSql = "SELECT b.booking_id, b.status, b.requested_date, b.requested_time, "
                + "u.full_name, u.phone_number, v.license_plate, v.brand_model, b.service_type "
                + "FROM bookings b "
                + "LEFT JOIN vehicles v ON b.vehicle_id = v.vehicle_id "
                + "LEFT JOIN users u ON v.user_id = u.user_id "
                + "WHERE b.is_active = 1 "
                + "ORDER BY b.booked_at DESC LIMIT 6";
        ps = conn.prepareStatement(recentSql);
        rs = ps.executeQuery();
        while (rs.next()) {
            Map<String, String> item = new HashMap<>();
            item.put("bookingId", rs.getString("booking_id"));
            item.put("status", rs.getString("status"));
            item.put("requestedDate", rs.getString("requested_date"));
            item.put("requestedTime", rs.getString("requested_time"));
            item.put("customerName", rs.getString("full_name"));
            item.put("phoneNumber", rs.getString("phone_number"));
            item.put("licensePlate", rs.getString("license_plate"));
            item.put("brandModel", rs.getString("brand_model"));
            item.put("serviceType", rs.getString("service_type"));
            recentBookings.add(item);
        }
    } catch (SQLException e) {
        e.printStackTrace();
        loadError = "Unable to load walk-in booking data.";
    } finally {
        try {
            if (rs != null) rs.close();
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        } catch (SQLException ignore) {
        }
    }

    String defaultDate = java.time.LocalDate.now().toString();
    String defaultTime = java.time.LocalTime.now().withSecond(0).withNano(0).toString();
    if (defaultTime.length() > 5) {
        defaultTime = defaultTime.substring(0, 5);
    }
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Walk-In Booking - Car2Fix</title>
        <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.0.0/css/all.min.css">
        <link rel="stylesheet" href="${pageContext.request.contextPath}/staff/css/frontdesk-style.css">
        <style>
            .page-grid {
                display: grid;
                grid-template-columns: minmax(0, 1.6fr) minmax(300px, 0.9fr);
                gap: 24px;
                align-items: start;
            }
            .panel-block {
                background: #fff;
                border-radius: 8px;
                box-shadow: 0 2px 10px rgba(15, 23, 42, 0.08);
                padding: 24px;
                margin-bottom: 24px;
            }
            .panel-title {
                margin: 0 0 8px;
                font-size: 20px;
                color: #1f2937;
            }
            .panel-subtitle {
                margin: 0 0 18px;
                color: #6b7280;
                line-height: 1.5;
            }
            .section-title {
                margin: 0 0 14px;
                font-size: 16px;
                color: #111827;
            }
            .form-grid {
                display: grid;
                grid-template-columns: repeat(2, minmax(0, 1fr));
                gap: 16px;
            }
            .form-group.full-width {
                grid-column: 1 / -1;
            }
            .hint-box {
                display: grid;
                gap: 12px;
            }
            .hint-item {
                display: flex;
                gap: 12px;
                align-items: flex-start;
                padding: 14px 16px;
                border: 1px solid #e5e7eb;
                border-radius: 8px;
                background: #f9fafb;
            }
            .hint-item i {
                color: #2563eb;
                margin-top: 2px;
            }
            .alert-box {
                padding: 14px 16px;
                border-radius: 8px;
                margin-bottom: 18px;
            }
            .alert-success {
                background: #ecfdf5;
                color: #166534;
                border: 1px solid #bbf7d0;
            }
            .alert-error {
                background: #fef2f2;
                color: #991b1b;
                border: 1px solid #fecaca;
            }
            .price-note {
                display: block;
                margin-top: 6px;
                color: #6b7280;
                font-size: 12px;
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
                font-size: 14px;
            }
            .mini-table th {
                color: #374151;
                font-weight: 600;
            }
            .pill {
                display: inline-flex;
                align-items: center;
                padding: 4px 10px;
                border-radius: 999px;
                font-size: 12px;
                font-weight: 600;
                background: #e0e7ff;
                color: #3730a3;
            }
            .summary-card {
                display: grid;
                grid-template-columns: repeat(3, minmax(0, 1fr));
                gap: 12px;
                margin-bottom: 18px;
            }
            .summary-item {
                background: #f8fafc;
                border: 1px solid #e5e7eb;
                border-radius: 8px;
                padding: 14px;
            }
            .summary-item span {
                display: block;
                color: #6b7280;
                font-size: 12px;
                margin-bottom: 4px;
            }
            .summary-item strong {
                color: #111827;
                font-size: 15px;
            }
            @media (max-width: 1100px) {
                .page-grid {
                    grid-template-columns: 1fr;
                }
            }
            @media (max-width: 700px) {
                .form-grid,
                .summary-card {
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
                <li><a href="${pageContext.request.contextPath}/staff/bookings.jsp" class="active"><i class="fas fa-calendar-check"></i><span>Bookings</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/joborders.jsp"><i class="fas fa-tools"></i><span>Job Orders</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/customers.jsp"><i class="fas fa-users"></i><span>Customers</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/payments.jsp"><i class="fas fa-credit-card"></i><span>Payments</span></a></li>
            </ul>
            <%@ include file="includes/sidebar-footer.jspf" %>
        </div>

        <div class="main-content">
            <div class="content-header">
                <div>
                    <h1>Walk-In Booking</h1>
                    <p style="margin: 6px 0 0; color: #6b7280;">Create a front desk booking for customers who arrive without using the online portal.</p>
                </div>
                <div class="header-actions">
                    <a href="${pageContext.request.contextPath}/staff/bookings.jsp" class="btn btn-secondary">
                        <i class="fas fa-arrow-left"></i> Back to Bookings
                    </a>
                </div>
            </div>

            <% if (walkinSuccess != null) { %>
                <div class="alert-box alert-success"><%= esc(walkinSuccess) %></div>
            <% } %>
            <% if (walkinError != null) { %>
                <div class="alert-box alert-error"><%= esc(walkinError) %></div>
            <% } %>
            <% if (loadError != null) { %>
                <div class="alert-box alert-error"><%= esc(loadError) %></div>
            <% } %>
            <% if (selectedCustomer != null) { %>
                <div class="alert-box alert-success">Customer details were prefilled from the customer directory. Front desk can continue the booking without editing the customer profile.</div>
            <% } %>

            <div class="page-grid">
                <div>
                    <div class="panel-block">
                        <h2 class="panel-title">Create Booking</h2>
                        <p class="panel-subtitle">If the phone number already belongs to an existing customer, the system will reuse that customer record. If the license plate already exists under that same customer, it will reuse the existing vehicle too.</p>

                        <div class="summary-card">
                            <div class="summary-item">
                                <span>Booking source</span>
                                <strong>Walk-In Front Desk</strong>
                            </div>
                            <div class="summary-item">
                                <span>Default schedule</span>
                                <strong>Today / Now</strong>
                            </div>
                            <div class="summary-item">
                                <span>Saved into</span>
                                <strong>Bookings table</strong>
                            </div>
                        </div>

                        <form method="post" action="${pageContext.request.contextPath}/frontdesk/walkin-booking">
                            <% if (selectedCustomer != null) { %>
                                <input type="hidden" name="existingUserId" value="<%= esc(selectedCustomer.get("userId")) %>">
                            <% } %>
                            <h3 class="section-title">Customer Details</h3>
                            <div class="form-grid">
                                <div class="form-group">
                                    <label for="customerName">Customer Name</label>
                                    <input type="text" id="customerName" name="customerName" class="form-control" value="<%= selectedCustomer != null ? esc(selectedCustomer.get("fullName")) : "" %>" <%= selectedCustomer != null ? "readonly" : "" %> required>
                                </div>
                                <div class="form-group">
                                    <label for="phoneNumber">Contact Number</label>
                                    <input type="text" id="phoneNumber" name="phoneNumber" class="form-control" value="<%= selectedCustomer != null ? esc(selectedCustomer.get("phoneNumber")) : "" %>" <%= selectedCustomer != null ? "readonly" : "" %> required>
                                </div>
                                <div class="form-group full-width">
                                    <label for="address">Address</label>
                                    <textarea id="address" name="address" class="form-control" rows="3" <%= selectedCustomer != null ? "readonly" : "" %>><%= selectedCustomer != null ? esc(selectedCustomer.get("address")) : "" %></textarea>
                                </div>
                            </div>

                            <h3 class="section-title" style="margin-top: 24px;">Vehicle Details</h3>
                            <div class="form-grid">
                                <% if (!existingVehicles.isEmpty()) { %>
                                    <div class="form-group full-width">
                                        <label for="existingVehicleSelect">Existing Vehicle</label>
                                        <select id="existingVehicleSelect" class="form-control" onchange="applyExistingVehicle(this)">
                                            <option value="">Enter vehicle manually</option>
                                            <% for (Map<String, String> vehicle : existingVehicles) { %>
                                                <option value="<%= esc(vehicle.get("vehicleId")) %>"
                                                        data-license="<%= esc(vehicle.get("licensePlate")) %>"
                                                        data-model="<%= esc(vehicle.get("brandModel")) %>"
                                                        data-year="<%= esc(vehicle.get("yearManufactured")) %>"
                                                        data-color="<%= esc(vehicle.get("color")) %>">
                                                    <%= esc(vehicle.get("licensePlate")) %> - <%= esc(vehicle.get("brandModel")) %>
                                                </option>
                                            <% } %>
                                        </select>
                                        <small class="price-note">Selecting an existing vehicle will fill the vehicle details below.</small>
                                    </div>
                                <% } %>
                                <div class="form-group">
                                    <label for="licensePlate">License Plate</label>
                                    <input type="text" id="licensePlate" name="licensePlate" class="form-control" required>
                                </div>
                                <div class="form-group">
                                    <label for="brandModel">Model</label>
                                    <input type="text" id="brandModel" name="brandModel" class="form-control" placeholder="e.g. Proton Saga" required>
                                </div>
                                <div class="form-group">
                                    <label for="yearManufactured">Manufactured Year</label>
                                    <input type="number" id="yearManufactured" name="yearManufactured" class="form-control" min="1950" max="2100" placeholder="Optional">
                                </div>
                                <div class="form-group">
                                    <label for="color">Color</label>
                                    <input type="text" id="color" name="color" class="form-control" placeholder="Optional">
                                </div>
                            </div>

                            <h3 class="section-title" style="margin-top: 24px;">Booking Details</h3>
                            <div class="form-grid">
                                <div class="form-group">
                                    <label for="serviceTypeId">Service Type</label>
                                    <select id="serviceTypeId" name="serviceTypeId" class="form-control" required>
                                        <option value="">Select service type</option>
                                        <% for (Map<String, String> item : serviceTypes) { %>
                                            <option value="<%= esc(item.get("id")) %>" data-price="<%= esc(item.get("price")) %>" data-category="<%= esc(item.get("category")) %>">
                                                <%= esc(item.get("name")) %>
                                            </option>
                                        <% } %>
                                    </select>
                                    <small id="serviceMeta" class="price-note">Choose a service to show category and base price.</small>
                                </div>
                                <div class="form-group">
                                    <label for="status">Initial Status</label>
                                    <select id="status" name="status" class="form-control">
                                        <option value="Confirmed" selected>Confirmed</option>
                                        <option value="Pending">Pending</option>
                                        <option value="In Progress">In Progress</option>
                                    </select>
                                </div>
                                <div class="form-group">
                                    <label for="requestedDate">Requested Date</label>
                                    <input type="date" id="requestedDate" name="requestedDate" class="form-control" value="<%= defaultDate %>" required>
                                </div>
                                <div class="form-group">
                                    <label for="requestedTime">Requested Time</label>
                                    <input type="time" id="requestedTime" name="requestedTime" class="form-control" value="<%= defaultTime %>" required>
                                </div>
                                <div class="form-group full-width">
                                    <label for="notes">Customer Notes</label>
                                    <textarea id="notes" name="notes" class="form-control" rows="3" placeholder="Complaint, symptoms, or requested checks"></textarea>
                                </div>
                                <div class="form-group full-width">
                                    <label for="staffNotes">Staff Notes</label>
                                    <textarea id="staffNotes" name="staffNotes" class="form-control" rows="3" placeholder="Internal notes for front desk or workshop"></textarea>
                                </div>
                            </div>

                            <div style="display: flex; justify-content: flex-end; gap: 10px; margin-top: 24px; flex-wrap: wrap;">
                                <button type="reset" class="btn btn-secondary">
                                    <i class="fas fa-undo"></i> Reset
                                </button>
                                <button type="submit" class="btn btn-primary">
                                    <i class="fas fa-save"></i> Create Walk-In Booking
                                </button>
                            </div>
                        </form>
                    </div>
                </div>

                <div>
                    <div class="panel-block">
                        <h2 class="panel-title">Front Desk Notes</h2>
                        <p class="panel-subtitle">A small guardrail panel so staff know how the page behaves before they hit save.</p>
                        <div class="hint-box">
                            <div class="hint-item">
                                <i class="fas fa-user-check"></i>
                                <div>
                                    <strong>Customer reuse</strong>
                                    <div style="color: #6b7280; margin-top: 4px;">Matching phone number will reuse the existing customer instead of creating a duplicate.</div>
                                </div>
                            </div>
                            <div class="hint-item">
                                <i class="fas fa-car-side"></i>
                                <div>
                                    <strong>Vehicle reuse</strong>
                                    <div style="color: #6b7280; margin-top: 4px;">Matching license plate under the same customer will reuse the vehicle record.</div>
                                </div>
                            </div>
                            <div class="hint-item">
                                <i class="fas fa-calendar-day"></i>
                                <div>
                                    <strong>Conflict check</strong>
                                    <div style="color: #6b7280; margin-top: 4px;">The page blocks overlapping active bookings for the same vehicle based on the service duration.</div>
                                </div>
                            </div>
                        </div>
                    </div>

                    <div class="panel-block">
                        <h2 class="panel-title">Recent Bookings</h2>
                        <p class="panel-subtitle">Quick context for the front desk while creating a new walk-in entry.</p>
                        <div style="overflow-x: auto;">
                            <table class="mini-table">
                                <thead>
                                    <tr>
                                        <th>Booking</th>
                                        <th>Customer</th>
                                        <th>Vehicle</th>
                                        <th>Status</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <% if (recentBookings.isEmpty()) { %>
                                        <tr>
                                            <td colspan="4" style="color: #6b7280;">No bookings found yet.</td>
                                        </tr>
                                    <% } else { %>
                                        <% for (Map<String, String> item : recentBookings) { %>
                                            <tr>
                                                <td>
                                                    <strong><%= esc(item.get("bookingId")) %></strong><br>
                                                    <span style="color: #6b7280;"><%= esc(item.get("requestedDate")) %> <%= esc(item.get("requestedTime")) != null && item.get("requestedTime").length() >= 5 ? esc(item.get("requestedTime").substring(0, 5)) : "-" %></span>
                                                </td>
                                                <td>
                                                    <%= esc(item.get("customerName")) %><br>
                                                    <span style="color: #6b7280;"><%= esc(item.get("phoneNumber")) %></span>
                                                </td>
                                                <td>
                                                    <%= esc(item.get("licensePlate")) %><br>
                                                    <span style="color: #6b7280;"><%= esc(item.get("brandModel")) %></span>
                                                </td>
                                                <td>
                                                    <span class="pill"><%= esc(item.get("status")) %></span><br>
                                                    <span style="color: #6b7280;"><%= esc(item.get("serviceType")) %></span>
                                                </td>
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

        <script>
            const serviceSelect = document.getElementById('serviceTypeId');
            const serviceMeta = document.getElementById('serviceMeta');

            function updateServiceMeta() {
                const selected = serviceSelect.options[serviceSelect.selectedIndex];
                if (!selected || !selected.value) {
                    serviceMeta.textContent = 'Choose a service to show category and base price.';
                    return;
                }

                const category = selected.dataset.category || 'General';
                const price = selected.dataset.price ? 'RM ' + selected.dataset.price : 'Price not set';
                serviceMeta.textContent = category + ' | Base price: ' + price;
            }

            serviceSelect.addEventListener('change', updateServiceMeta);
            updateServiceMeta();

            function applyExistingVehicle(select) {
                const option = select.options[select.selectedIndex];
                if (!option || !option.value) {
                    document.getElementById('licensePlate').value = '';
                    document.getElementById('brandModel').value = '';
                    document.getElementById('yearManufactured').value = '';
                    document.getElementById('color').value = '';
                    return;
                }

                document.getElementById('licensePlate').value = option.dataset.license || '';
                document.getElementById('brandModel').value = option.dataset.model || '';
                document.getElementById('yearManufactured').value = option.dataset.year || '';
                document.getElementById('color').value = option.dataset.color || '';
            }
        </script>
    </body>
</html>
