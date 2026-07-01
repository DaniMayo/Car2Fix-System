<%@page import="java.util.Collections"%>
<%@page import="java.util.Map"%>
<%@page import="java.util.List"%>
<%@page import="model.User"%>
<%@ page contentType="text/html" pageEncoding="UTF-8" %>
<%!
    private String esc(Object value) {
        if (value == null) {
            return "";
        }
        return String.valueOf(value)
                .replace("&", "&amp;")
                .replace("<", "&lt;")
                .replace(">", "&gt;")
                .replace("\"", "&quot;")
                .replace("'", "&#39;");
    }

    private String text(Object value, String fallback) {
        if (value == null) {
            return fallback;
        }
        String str = String.valueOf(value).trim();
        return str.isEmpty() ? fallback : str;
    }

    private String statusClass(Object value) {
        String status = value == null ? "" : String.valueOf(value).trim();
        if ("In Progress".equals(status)) {
            return "status-in-progress";
        }
        if ("Awaiting Parts".equals(status)) {
            return "status-awaiting-parts";
        }
        if ("Quality Check".equals(status)) {
            return "status-quality-check";
        }
        if ("Completed".equals(status)) {
            return "status-completed";
        }
        return "status-assigned";
    }
%>
<%
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 4) {
        response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
        return;
    }

    List<Map<String, Object>> allJobs = (List<Map<String, Object>>) request.getAttribute("allJobs");
    List<Map<String, Object>> selectedVehicleHistory = (List<Map<String, Object>>) request.getAttribute("selectedVehicleHistory");
    Map<String, Integer> stats = (Map<String, Integer>) request.getAttribute("stats");
    Map<String, Object> selectedJob = (Map<String, Object>) request.getAttribute("selectedJob");

    if (allJobs == null) allJobs = Collections.emptyList();
    if (selectedVehicleHistory == null) selectedVehicleHistory = Collections.emptyList();

    String selectedJobId = (String) request.getAttribute("selectedJobId");
    String successMessage = (String) request.getAttribute("successMessage");
    String errorMessage = (String) request.getAttribute("errorMessage");
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Vehicle History - Car2Fix Mechanic</title>
        <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
        <link rel="stylesheet" href="${pageContext.request.contextPath}/mechanic/mechanic-ui.css">
    </head>
    <body>
        <div class="layout">
            <aside class="sidebar">
                <div class="brand">
                    <h1><i class="fas fa-tools"></i> Car2Fix</h1>
                </div>

                <ul class="nav-list">
                    <li><a href="${pageContext.request.contextPath}/mechanic/dashboard" class="nav-link"><i class="fas fa-gauge-high"></i><span>Dashboard</span></a></li>
                    <li><a href="${pageContext.request.contextPath}/mechanic/jobs" class="nav-link"><i class="fas fa-clipboard-list"></i><span>My Jobs</span></a></li>
                    <li><a href="${pageContext.request.contextPath}/mechanic/inventory<%= selectedJobId != null ? "?jobOrderId=" + esc(selectedJobId) : "" %>" class="nav-link"><i class="fas fa-box-open"></i><span>Inventory</span></a></li>
                    <li><a href="${pageContext.request.contextPath}/mechanic/vehicle-history<%= selectedJobId != null ? "?jobOrderId=" + esc(selectedJobId) : "" %>" class="nav-link active"><i class="fas fa-clock-rotate-left"></i><span>Vehicle History</span></a></li>
                    <li><a href="${pageContext.request.contextPath}/staff/profile" class="nav-link"><i class="fas fa-user-gear"></i><span>Manage Profile</span></a></li>
                </ul>

                <div class="sidebar-foot">
                    <div class="role">Logged In As</div>
                    <div class="name"><%= esc(user.getFullName()) %></div>
                    <form method="post" action="${pageContext.request.contextPath}/auth">
                        <input type="hidden" name="action" value="logout">
                        <button type="submit" class="logout-btn">
                            <i class="fas fa-sign-out-alt"></i>
                            Logout
                        </button>
                    </form>
                </div>
            </aside>

            <main class="main">
                <div class="topbar">
                    <div>
                        <h2>Vehicle History</h2>
                        <p>Review the selected vehicle's recent service trail before continuing the repair.</p>
                    </div>
                    <div class="topbar-meta">
                        <div class="pill"><i class="fas fa-clock-rotate-left"></i> <span><%= selectedVehicleHistory.size() %> records</span></div>
                        <div class="pill"><i class="fas fa-wrench"></i> <span><%= stats != null ? stats.get("inProgress") : 0 %> jobs in progress</span></div>
                    </div>
                </div>

                <% if (successMessage != null) { %>
                <div class="alert alert-success"><i class="fas fa-circle-check"></i> <%= esc(successMessage) %></div>
                <% } %>
                <% if (errorMessage != null) { %>
                <div class="alert alert-error"><i class="fas fa-circle-exclamation"></i> <%= esc(errorMessage) %></div>
                <% } %>

                <section class="card panel">
                    <div class="panel-header">
                        <div>
                            <h3>Select Job / Vehicle</h3>
                            <p>Choose one of your assigned jobs to load the correct vehicle history.</p>
                        </div>
                    </div>
                    <form method="get" action="${pageContext.request.contextPath}/mechanic/vehicle-history" class="inventory-toolbar">
                        <select class="select" name="jobOrderId">
                            <option value="">Select job order</option>
                            <% for (Map<String, Object> job : allJobs) {
                                   String jobId = String.valueOf(job.get("job_order_id"));
                                   String selected = jobId.equals(selectedJobId) ? "selected" : "";
                            %>
                            <option value="<%= esc(jobId) %>" <%= selected %>><%= esc(jobId) %> - <%= esc(job.get("license_plate")) %> - <%= esc(job.get("service_type")) %></option>
                            <% } %>
                        </select>
                        <button type="submit" class="btn btn-secondary"><i class="fas fa-search"></i> Load History</button>
                    </form>
                </section>

                <div class="inventory-page-grid">
                    <div>
                        <section class="card panel">
                            <div class="panel-header">
                                <div>
                                    <h3>Vehicle Snapshot</h3>
                                    <p>Current job and vehicle details for the history you're reviewing.</p>
                                </div>
                                <% if (selectedJob != null) { %>
                                <div class="status-chip <%= statusClass(selectedJob.get("status")) %>"><%= esc(selectedJob.get("status")) %></div>
                                <% } %>
                            </div>

                            <% if (selectedJob == null) { %>
                            <div class="empty-state">Choose a job order above to view vehicle history.</div>
                            <% } else { %>
                            <div class="info-grid">
                                <div class="info-box">
                                    <h4>Job</h4>
                                    <div class="info-list">
                                        <div><strong>Job Order:</strong> <%= esc(selectedJob.get("job_order_id")) %></div>
                                        <div><strong>Booking:</strong> <%= esc(selectedJob.get("booking_id")) %></div>
                                        <div><strong>Service:</strong> <%= esc(selectedJob.get("service_type")) %></div>
                                        <div><strong>Requested:</strong> <%= esc(selectedJob.get("requested_date")) %> <%= esc(selectedJob.get("requested_time")) %></div>
                                    </div>
                                </div>
                                <div class="info-box">
                                    <h4>Vehicle</h4>
                                    <div class="info-list">
                                        <div><strong>Customer:</strong> <%= esc(selectedJob.get("customer_name")) %></div>
                                        <div><strong>Vehicle:</strong> <%= esc(selectedJob.get("brand_model")) %></div>
                                        <div><strong>Plate:</strong> <%= esc(selectedJob.get("license_plate")) %></div>
                                        <div><strong>Color:</strong> <%= esc(text(selectedJob.get("color"), "-")) %></div>
                                    </div>
                                </div>
                            </div>
                            <div style="height: 14px;"></div>
                            <div class="button-row">
                                <a href="${pageContext.request.contextPath}/mechanic/job-details?jobOrderId=<%= esc(selectedJob.get("job_order_id")) %>" class="btn btn-primary"><i class="fas fa-file-lines"></i> Open Job Details</a>
                                <a href="${pageContext.request.contextPath}/mechanic/inventory?jobOrderId=<%= esc(selectedJob.get("job_order_id")) %>" class="btn btn-secondary"><i class="fas fa-box-open"></i> Open Inventory</a>
                            </div>
                            <% } %>
                        </section>
                    </div>

                    <div>
                        <section class="card panel">
                            <div class="panel-header">
                                <div>
                                    <h3>Service History</h3>
                                    <p>Recent bookings and mechanic notes for this same vehicle.</p>
                                </div>
                            </div>
                            <div class="history-list">
                                <% if (selectedVehicleHistory.isEmpty()) { %>
                                <div class="empty-state">No vehicle history is available yet.</div>
                                <% } else {
                                       for (Map<String, Object> row : selectedVehicleHistory) { %>
                                <div class="history-item">
                                    <div class="part-head">
                                        <div>
                                            <strong><%= esc(row.get("service_type")) %></strong>
                                            <div class="subtle">Booking <%= esc(row.get("booking_id")) %> - Job <%= esc(text(row.get("job_order_id"), "-")) %></div>
                                        </div>
                                        <div class="status-chip <%= statusClass(row.get("status")) %>"><%= esc(row.get("status")) %></div>
                                    </div>
                                    <div class="job-meta">
                                        <span>Date: <%= esc(row.get("requested_date")) %></span>
                                    </div>
                                    <div style="margin-top: 10px;"><strong>Notes:</strong> <%= esc(text(row.get("service_notes"), "No mechanic notes recorded.")) %></div>
                                    <div class="small-note" style="margin-top: 8px;"><strong>Parts used:</strong> <%= esc(text(row.get("parts_used_summary"), "No parts recorded.")) %></div>
                                    <% if (row.get("job_order_id") != null) { %>
                                    <div style="margin-top: 12px;">
                                        <a href="${pageContext.request.contextPath}/mechanic/job-details?jobOrderId=<%= esc(row.get("job_order_id")) %>" class="btn btn-secondary"><i class="fas fa-file-lines"></i> Open Past Job</a>
                                    </div>
                                    <% } %>
                                </div>
                                <%     }
                                   } %>
                            </div>
                        </section>
                    </div>
                </div>
            </main>
        </div>
    </body>
</html>
