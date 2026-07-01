<%@page import="java.util.Collections"%>
<%@page import="java.util.List"%>
<%@page import="java.util.Map"%>
<%@page import="java.math.BigDecimal"%>
<%@page import="java.math.RoundingMode"%>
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

    private double doubleValue(Object value) {
        if (value == null) return 0;
        if (value instanceof Number) return ((Number) value).doubleValue();
        try {
            return Double.parseDouble(String.valueOf(value));
        } catch (NumberFormatException ex) {
            return 0;
        }
    }

    private int intValue(Object value) {
        if (value == null) return 0;
        if (value instanceof Number) return ((Number) value).intValue();
        try {
            return Integer.parseInt(String.valueOf(value));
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

    private String deltaClass(Object value) {
        return doubleValue(value) < 0 ? "negative" : "positive";
    }
%>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 1) {
        response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
        return;
    }
    if (request.getAttribute("overview") == null) {
        response.sendRedirect(request.getContextPath() + "/admin/dashboard");
        return;
    }

    Map<String, Object> overview = (Map<String, Object>) request.getAttribute("overview");
    Map<String, Object> financialSummary = (Map<String, Object>) request.getAttribute("financialSummary");
    List<Map<String, Object>> ownerRevenueTrend = (List<Map<String, Object>>) request.getAttribute("ownerRevenueTrend");
    List<Map<String, Object>> lowStockAlerts = (List<Map<String, Object>>) request.getAttribute("lowStockAlerts");
    List<Map<String, Object>> completedServices = (List<Map<String, Object>>) request.getAttribute("completedServices");
    List<Map<String, Object>> activities = (List<Map<String, Object>>) request.getAttribute("activities");

    if (overview == null) overview = Collections.emptyMap();
    if (financialSummary == null) financialSummary = Collections.emptyMap();
    if (ownerRevenueTrend == null) ownerRevenueTrend = Collections.emptyList();
    if (lowStockAlerts == null) lowStockAlerts = Collections.emptyList();
    if (completedServices == null) completedServices = Collections.emptyList();
    if (activities == null) activities = Collections.emptyList();

    double trendMax = maxValue(ownerRevenueTrend);
    String currentMonthLabel = java.time.LocalDate.now().getMonth()
            .getDisplayName(java.time.format.TextStyle.FULL, java.util.Locale.ENGLISH);
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Owner Dashboard - Car2Fix</title>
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
                        <li><a href="${pageContext.request.contextPath}/admin/dashboard" class="active"><i class="fas fa-gauge-high"></i><span>Dashboard</span></a></li>
                        <li><a href="${pageContext.request.contextPath}/admin/reports"><i class="fas fa-chart-pie"></i><span>Financial Reports</span></a></li>
                    </ul>
                </div>

                <div class="nav-group">
                    <div class="nav-label">Supply Chain</div>
                    <ul class="admin-nav">
                        <li><a href="${pageContext.request.contextPath}/admin/inventory"><i class="fas fa-boxes-stacked"></i><span>Master Inventory</span><span class="badge"><%= intValue(overview.get("lowStockParts")) + intValue(overview.get("outOfStockParts")) %></span></a></li>
                        <li><a href="${pageContext.request.contextPath}/admin/suppliers"><i class="fas fa-truck-field"></i><span>Suppliers</span></a></li>
                    </ul>
                </div>

                <div class="nav-group">
                    <div class="nav-label">Management</div>
                    <ul class="admin-nav">
                        <li><a href="${pageContext.request.contextPath}/admin/staff"><i class="fas fa-users-gear"></i><span>Staff Access</span></a></li>
                    </ul>
                </div>

                <div class="nav-group">
                    <div class="nav-label">Operations</div>
                    <ul class="admin-nav">
                        <li><a href="${pageContext.request.contextPath}/admin/bookings"><i class="fas fa-calendar-check"></i><span>Bookings</span></a></li>
                        <li><a href="${pageContext.request.contextPath}/admin/job-orders"><i class="fas fa-clipboard-list"></i><span>Job Orders</span></a></li>
                        <li><a href="${pageContext.request.contextPath}/admin/vehicles"><i class="fas fa-car-side"></i><span>Vehicles</span></a></li>
                        <li><a href="${pageContext.request.contextPath}/admin/services"><i class="fas fa-screwdriver-wrench"></i><span>Services</span></a></li>
                        <li><a href="${pageContext.request.contextPath}/admin/settings"><i class="fas fa-gear"></i><span>Settings</span></a></li>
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
                        <h1>Business Overview</h1>
                        <p>Live owner view of workshop revenue, throughput, stock pressure, and completed services.</p>
                    </div>
                    <div class="toolbar">
                        <span class="meta-pill"><i class="fas fa-calendar-day"></i> <span><%= java.time.LocalDate.now() %></span></span>
                        <a href="${pageContext.request.contextPath}/admin/reports" class="btn-primary"><i class="fas fa-chart-column"></i> Open reports</a>
                    </div>
                </section>

                <section class="cards-grid">
                    <article class="stat-card">
                        <div class="stat-icon"><i class="fas fa-sack-dollar"></i></div>
                        <span class="stat-label">Revenue This Month</span>
                        <strong class="stat-value">RM <%= money(overview.get("totalRevenueThisMonth")) %></strong>
                        <div class="trend-note <%= deltaClass(overview.get("revenueDeltaPercent")) %>">
                            <i class="fas fa-arrow-trend-<%= doubleValue(overview.get("revenueDeltaPercent")) < 0 ? "down" : "up" %>"></i>
                            <%= money(overview.get("revenueDeltaPercent")) %>% vs last month
                        </div>
                        <div class="stat-note">Paid revenue for <%= esc(currentMonthLabel) %></div>
                    </article>
                    <article class="stat-card success">
                        <div class="stat-icon"><i class="fas fa-check-double"></i></div>
                        <span class="stat-label">Job Throughput</span>
                        <strong class="stat-value"><%= intValue(overview.get("jobsCompletedThisMonth")) %></strong>
                        <div class="stat-note">Completed services this month</div>
                    </article>
                    <article class="stat-card">
                        <div class="stat-icon"><i class="fas fa-boxes-stacked"></i></div>
                        <span class="stat-label">Inventory Value</span>
                        <strong class="stat-value">RM <%= money(overview.get("inventoryValue")) %></strong>
                        <div class="stat-note">Current stocked parts value</div>
                    </article>
                    <article class="stat-card warn">
                        <div class="stat-icon"><i class="fas fa-triangle-exclamation"></i></div>
                        <span class="stat-label">Action Required</span>
                        <strong class="stat-value"><%= intValue(overview.get("outOfStockParts")) %></strong>
                        <div class="stat-note">Out of stock parts right now</div>
                    </article>
                </section>

                <div class="analytics-grid">
                    <section class="panel">
                        <div class="panel-head">
                            <div>
                                <h3>Revenue Analytics</h3>
                                <p>Paid revenue trend based on live invoices in the system.</p>
                            </div>
                            <a href="${pageContext.request.contextPath}/admin/reports" class="btn-link">View full report</a>
                        </div>
                        <div class="chart-area">
                            <% if (ownerRevenueTrend.isEmpty()) { %>
                            <div class="empty-state">No paid revenue data is available yet.</div>
                            <% } else {
                                   for (Map<String, Object> row : ownerRevenueTrend) {
                                       double height = (doubleValue(row.get("value")) / trendMax) * 200.0;
                            %>
                            <div class="chart-column">
                                <div class="chart-value">RM <%= money(row.get("value")) %></div>
                                <div class="chart-bar" style="height:<%= Math.max(height, 12) %>px;"></div>
                                <div class="chart-label"><%= esc(row.get("label")) %></div>
                            </div>
                            <%     }
                               } %>
                        </div>
                    </section>

                    <section class="panel">
                        <div class="panel-head">
                            <div>
                                <h3>Low Stock Alerts</h3>
                                <p>Items already at or below their reorder threshold.</p>
                            </div>
                            <span class="meta-pill"><%= intValue(overview.get("lowStockParts")) + intValue(overview.get("outOfStockParts")) %> Items</span>
                        </div>
                        <div class="insight-list">
                            <% if (lowStockAlerts.isEmpty()) { %>
                            <div class="empty-state">No low-stock parts right now.</div>
                            <% } else {
                                   for (Map<String, Object> row : lowStockAlerts) { %>
                            <article class="insight-card">
                                <strong><%= esc(row.get("part_name")) %></strong>
                                <div class="muted"><%= esc(text(row.get("part_id"), "-")) %> • <%= esc(text(row.get("supplier_name"), "No supplier linked")) %></div>
                                <div class="inline-actions" style="margin-top:10px;">
                                    <span class="status-pill <%= intValue(row.get("quantity_on_hand")) <= 0 ? "danger" : "warn" %>"><%= intValue(row.get("quantity_on_hand")) %> left</span>
                                    <span class="mini-pill">Min <%= esc(row.get("min_threshold")) %></span>
                                </div>
                            </article>
                            <%     }
                               } %>
                        </div>
                    </section>
                </div>

                <div class="dashboard-grid">
                    <section class="panel">
                        <div class="panel-head">
                            <div>
                                <h3>Recent Completed Services</h3>
                                <p>Latest finished bookings from the workshop floor.</p>
                            </div>
                            <a href="${pageContext.request.contextPath}/admin/job-orders" class="btn-link">Open job orders</a>
                        </div>
                        <div class="table-wrap">
                            <table>
                                <thead>
                                    <tr>
                                        <th>Booking</th>
                                        <th>Customer</th>
                                        <th>Vehicle</th>
                                        <th>Completed</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <% if (completedServices.isEmpty()) { %>
                                    <tr><td colspan="4" class="muted">No completed service records found yet.</td></tr>
                                    <% } else {
                                           for (Map<String, Object> row : completedServices) { %>
                                    <tr>
                                        <td><strong><%= esc(row.get("booking_id")) %></strong><div class="cell-sub"><%= esc(text(row.get("service_type"), "-")) %></div></td>
                                        <td><%= esc(text(row.get("customer_name"), "-")) %></td>
                                        <td><strong><%= esc(text(row.get("license_plate"), "-")) %></strong><div class="cell-sub"><%= esc(text(row.get("brand_model"), "-")) %></div></td>
                                        <td><%= esc(text(row.get("completed_at"), "-")) %></td>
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
                                <h3>Owner Snapshot</h3>
                                <p>Quick operational checkpoints from live records.</p>
                            </div>
                        </div>
                        <div class="owner-snapshot">
                            <article class="insight-card">
                                <strong>Net operating result</strong>
                                <div class="stat-value" style="font-size:28px; margin:10px 0 6px;">RM <%= money(financialSummary.get("netProfit")) %></div>
                                <div class="muted">Based on paid revenue minus parts cost in the current month.</div>
                            </article>
                            <article class="insight-card">
                                <strong>All-Time Paid Revenue</strong>
                                <div class="stat-value" style="font-size:28px; margin:10px 0 6px;">RM <%= money(overview.get("totalRevenueAllTime")) %></div>
                                <div class="muted">Total collected from all paid invoices in the system.</div>
                            </article>
                            <article class="insight-card">
                                <strong>Active mechanics on duty</strong>
                                <div class="stat-value" style="font-size:28px; margin:10px 0 6px;"><%= intValue(overview.get("activeMechanicsOnDuty")) %></div>
                                <div class="muted">Mechanics scheduled today or already in progress.</div>
                            </article>
                            <article class="insight-card">
                                <strong>Pending bookings</strong>
                                <div class="stat-value" style="font-size:28px; margin:10px 0 6px;"><%= intValue(overview.get("pendingBookings")) %></div>
                                <div class="muted">Customer requests still awaiting workshop action.</div>
                            </article>
                        </div>
                    </section>
                </div>

                <section class="panel">
                    <div class="panel-head">
                        <div>
                            <h3>Recent Activity</h3>
                            <p>Bookings, completed work, customer registrations, stock alerts, and payments.</p>
                        </div>
                    </div>
                    <div class="activity-list">
                        <% if (activities.isEmpty()) { %>
                        <div class="empty-state">No recent activity found.</div>
                        <% } else {
                               for (Map<String, Object> row : activities) { %>
                        <article class="activity-item">
                            <div class="activity-icon"><i class="fas fa-bolt"></i></div>
                            <div class="activity-body">
                                <strong><%= esc(row.get("activity_text")) %></strong>
                                <div class="muted"><%= esc(text(row.get("activity_meta"), "-")) %> • <%= esc(row.get("activity_time")) %></div>
                            </div>
                        </article>
                        <%     }
                           } %>
                    </div>
                </section>
            </main>
        </div>
    </body>
</html>
