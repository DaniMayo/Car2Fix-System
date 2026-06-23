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

    private String money(Object value) {
        if (value == null) {
            return "0.00";
        }
        if (value instanceof java.math.BigDecimal) {
            return ((java.math.BigDecimal) value).setScale(2, java.math.RoundingMode.HALF_UP).toPlainString();
        }
        return esc(value);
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

    private boolean sameJob(Object selectedJobId, Object rowJobId) {
        return selectedJobId != null && rowJobId != null && String.valueOf(selectedJobId).equals(String.valueOf(rowJobId));
    }
%>
<%
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 4) {
        response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
        return;
    }

    List<Map<String, Object>> todayJobs = (List<Map<String, Object>>) request.getAttribute("todayJobs");
    List<Map<String, Object>> allJobs = (List<Map<String, Object>>) request.getAttribute("allJobs");
    List<Map<String, Object>> schedule = (List<Map<String, Object>>) request.getAttribute("schedule");
    List<Map<String, Object>> lowInventory = (List<Map<String, Object>>) request.getAttribute("lowInventory");
    List<Map<String, Object>> selectedJobParts = (List<Map<String, Object>>) request.getAttribute("selectedJobParts");
    List<Map<String, Object>> selectedVehicleHistory = (List<Map<String, Object>>) request.getAttribute("selectedVehicleHistory");
    List<Map<String, Object>> partResults = (List<Map<String, Object>>) request.getAttribute("partResults");
    Map<String, Integer> stats = (Map<String, Integer>) request.getAttribute("stats");
    Map<String, Integer> performance = (Map<String, Integer>) request.getAttribute("performance");
    Map<String, Object> selectedJob = (Map<String, Object>) request.getAttribute("selectedJob");

    if (todayJobs == null) todayJobs = Collections.emptyList();
    if (allJobs == null) allJobs = Collections.emptyList();
    if (schedule == null) schedule = Collections.emptyList();
    if (lowInventory == null) lowInventory = Collections.emptyList();
    if (selectedJobParts == null) selectedJobParts = Collections.emptyList();
    if (selectedVehicleHistory == null) selectedVehicleHistory = Collections.emptyList();
    if (partResults == null) partResults = Collections.emptyList();

    String selectedJobId = (String) request.getAttribute("selectedJobId");
    String statusFilter = (String) request.getAttribute("statusFilter");
    String searchQuery = (String) request.getAttribute("searchQuery");
    String partSearch = (String) request.getAttribute("partSearch");
    String successMessage = (String) request.getAttribute("successMessage");
    String errorMessage = (String) request.getAttribute("errorMessage");
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Mechanic Dashboard - Car2Fix</title>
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
                    <li><a href="${pageContext.request.contextPath}/mechanic/dashboard" class="nav-link active"><i class="fas fa-gauge-high"></i><span>Dashboard</span></a></li>
                    <li><a href="${pageContext.request.contextPath}/mechanic/jobs" class="nav-link"><i class="fas fa-clipboard-list"></i><span>My Jobs</span></a></li>
                    <li><a href="${pageContext.request.contextPath}/mechanic/inventory<%= selectedJobId != null ? "?jobOrderId=" + esc(selectedJobId) : "" %>" class="nav-link"><i class="fas fa-box-open"></i><span>Inventory</span></a></li>
                    <li><a href="${pageContext.request.contextPath}/mechanic/vehicle-history<%= selectedJobId != null ? "?jobOrderId=" + esc(selectedJobId) : "" %>" class="nav-link"><i class="fas fa-clock-rotate-left"></i><span>Vehicle History</span></a></li>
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

            <main class="main" id="overview">
                <div class="topbar">
                    <div>
                        <h2>Mechanic Dashboard</h2>
                        <p>Track assigned work, update progress, manage parts usage, and keep front desk informed.</p>
                    </div>
                    <div class="topbar-meta">
                        <div class="pill"><i class="fas fa-user-hard-hat"></i> <span><%= esc(user.getRoleName()) %></span></div>
                        <div class="pill"><i class="fas fa-calendar-day"></i> <span><%= java.time.LocalDate.now() %></span></div>
                    </div>
                </div>

                <% if (successMessage != null) { %>
                <div class="alert alert-success"><i class="fas fa-circle-check"></i> <%= esc(successMessage) %></div>
                <% } %>
                <% if (errorMessage != null) { %>
                <div class="alert alert-error"><i class="fas fa-circle-exclamation"></i> <%= esc(errorMessage) %></div>
                <% } %>

                <div class="stats-grid">
                    <section class="card stat-card">
                        <div class="stat-label">Assigned Jobs Today</div>
                        <div class="stat-value"><%= stats != null ? stats.get("assignedToday") : 0 %></div>
                        <div class="stat-foot"><span>Jobs scheduled for today</span><i class="fas fa-calendar-check"></i></div>
                    </section>
                    <section class="card stat-card">
                        <div class="stat-label">In Progress</div>
                        <div class="stat-value"><%= stats != null ? stats.get("inProgress") : 0 %></div>
                        <div class="stat-foot"><span>Live workshop activity</span><i class="fas fa-wrench"></i></div>
                    </section>
                    <section class="card stat-card">
                        <div class="stat-label">Completed Today</div>
                        <div class="stat-value"><%= stats != null ? stats.get("completedToday") : 0 %></div>
                        <div class="stat-foot"><span>Closed jobs for today</span><i class="fas fa-flag-checkered"></i></div>
                    </section>
                    <section class="card stat-card">
                        <div class="stat-label">Awaiting Parts</div>
                        <div class="stat-value"><%= stats != null ? stats.get("awaitingParts") : 0 %></div>
                        <div class="stat-foot"><span>Jobs blocked by inventory</span><i class="fas fa-box"></i></div>
                    </section>
                </div>

                <div class="content-grid">
                    <section>
                        <div class="card panel">
                            <div class="panel-header">
                                <div>
                                    <h3>Today's Assigned Jobs</h3>
                                    <p>Start work quickly from your current schedule.</p>
                                </div>
                                <span class="mini-badge"><i class="fas fa-list-check"></i> <%= todayJobs.size() %> scheduled</span>
                            </div>

                            <div class="today-grid">
                                <% if (todayJobs.isEmpty()) { %>
                                <div class="empty-state">
                                    <i class="fas fa-calendar-xmark"></i>
                                    <p>No jobs are assigned to you for today yet.</p>
                                </div>
                                <% } else {
                                       for (Map<String, Object> job : todayJobs) { %>
                                <article class="job-card">
                                    <div class="job-card-top">
                                        <div>
                                            <div class="job-code"><%= esc(job.get("job_order_id")) %> <span class="subtle">for booking <%= esc(job.get("booking_id")) %></span></div>
                                            <div class="job-meta" style="margin-top: 10px;">
                                                <span><i class="fas fa-user"></i> <%= esc(job.get("customer_name")) %></span>
                                                <span><i class="fas fa-car-side"></i> <%= esc(job.get("license_plate")) %> • <%= esc(job.get("brand_model")) %></span>
                                                <span><i class="fas fa-screwdriver-wrench"></i> <%= esc(job.get("service_type")) %></span>
                                                <span><i class="fas fa-clock"></i> <%= esc(job.get("requested_time")) %></span>
                                            </div>
                                        </div>
                                        <span class="status-chip <%= statusClass(job.get("status")) %>"><%= esc(job.get("status")) %></span>
                                    </div>
                                    <div class="button-row">
                                        <form method="post" action="${pageContext.request.contextPath}/mechanic/dashboard">
                                            <input type="hidden" name="action" value="startJob">
                                            <input type="hidden" name="jobOrderId" value="<%= esc(job.get("job_order_id")) %>">
                                            <button type="submit" class="btn btn-primary"><i class="fas fa-play"></i> Start Job</button>
                                        </form>
                                        <a class="btn btn-secondary" href="${pageContext.request.contextPath}/mechanic/job-details?jobOrderId=<%= esc(job.get("job_order_id")) %>">
                                            <i class="fas fa-eye"></i> Open Details
                                        </a>
                                    </div>
                                </article>
                                <%     }
                                   } %>
                            </div>
                        </div>

                        <div class="card panel" id="my-jobs">
                            <div class="panel-header">
                                <div>
                                    <h3>My Jobs List</h3>
                                    <p>All assigned jobs with filter and search controls.</p>
                                </div>
                            </div>

                            <form method="get" action="${pageContext.request.contextPath}/mechanic/dashboard" class="filter-bar">
                                <input class="control" type="text" name="search" value="<%= esc(searchQuery) %>" placeholder="Search by job ID, booking ID, or customer name">
                                <select class="select" name="status">
                                    <option value="">All statuses</option>
                                    <option value="Assigned" <%= "Assigned".equals(statusFilter) ? "selected" : "" %>>Assigned</option>
                                    <option value="In Progress" <%= "In Progress".equals(statusFilter) ? "selected" : "" %>>In Progress</option>
                                    <option value="Awaiting Parts" <%= "Awaiting Parts".equals(statusFilter) ? "selected" : "" %>>Awaiting Parts</option>
                                    <option value="Quality Check" <%= "Quality Check".equals(statusFilter) ? "selected" : "" %>>Quality Check</option>
                                    <option value="Completed" <%= "Completed".equals(statusFilter) ? "selected" : "" %>>Completed</option>
                                </select>
                                <button type="submit" class="btn btn-primary"><i class="fas fa-filter"></i> Apply</button>
                            </form>

                            <% if (allJobs.isEmpty()) { %>
                            <div class="empty-state">
                                <p>No jobs matched your current filter.</p>
                            </div>
                            <% } else { %>
                            <div style="overflow-x: auto;">
                                <table class="jobs-table">
                                    <thead>
                                        <tr>
                                            <th>Job Order</th>
                                            <th>Booking</th>
                                            <th>Vehicle</th>
                                            <th>Service Type</th>
                                            <th>Status</th>
                                            <th>Assigned Date</th>
                                            <th>Due Date / Time</th>
                                            <th></th>
                                        </tr>
                                    </thead>
                                    <tbody>
                                        <% for (Map<String, Object> job : allJobs) { %>
                                        <tr style="<%= sameJob(selectedJobId, job.get("job_order_id")) ? "background:#f6f9ff;" : "" %>">
                                            <td><strong><%= esc(job.get("job_order_id")) %></strong></td>
                                            <td><%= esc(job.get("booking_id")) %></td>
                                            <td>
                                                <strong><%= esc(job.get("license_plate")) %></strong><br>
                                                <span class="subtle"><%= esc(job.get("brand_model")) %></span>
                                            </td>
                                            <td><%= esc(job.get("service_type")) %></td>
                                            <td><span class="status-chip <%= statusClass(job.get("status")) %>"><%= esc(job.get("status")) %></span></td>
                                            <td><%= esc(job.get("assigned_date")) %></td>
                                            <td><%= esc(job.get("due_datetime")) %></td>
                                            <td><a class="view-link" href="${pageContext.request.contextPath}/mechanic/job-details?jobOrderId=<%= esc(job.get("job_order_id")) %>">View</a></td>
                                        </tr>
                                        <% } %>
                                    </tbody>
                                </table>
                            </div>
                            <% } %>
                        </div>
                    </section>

                    <aside id="job-detail">
                        <% if (selectedJob == null) { %>
                        <div class="card panel">
                            <div class="empty-state">
                                <i class="fas fa-screwdriver-wrench"></i>
                                <p>Select a job to view the full mechanic workspace.</p>
                            </div>
                        </div>
                        <% } else { %>
                        <div class="detail-grid">
                            <section class="detail-hero">
                                <div class="status-chip <%= statusClass(selectedJob.get("status")) %>" style="background: rgba(255,255,255,0.16); color:#fff;"><%= esc(selectedJob.get("status")) %></div>
                                <h3><%= esc(selectedJob.get("job_order_id")) %></h3>
                                <p>Booking <%= esc(selectedJob.get("booking_id")) %> • <%= esc(selectedJob.get("service_type")) %> • <%= esc(selectedJob.get("license_plate")) %></p>
                                <div class="detail-facts">
                                    <div class="fact">
                                        <div class="fact-label">Customer</div>
                                        <div class="fact-value"><%= esc(selectedJob.get("customer_name")) %></div>
                                    </div>
                                    <div class="fact">
                                        <div class="fact-label">Requested Time</div>
                                        <div class="fact-value"><%= esc(selectedJob.get("requested_date")) %> <%= esc(selectedJob.get("requested_time")) %></div>
                                    </div>
                                    <div class="fact">
                                        <div class="fact-label">Vehicle</div>
                                        <div class="fact-value"><%= esc(selectedJob.get("brand_model")) %> • <%= esc(selectedJob.get("license_plate")) %></div>
                                    </div>
                                    <div class="fact">
                                        <div class="fact-label">Clock In</div>
                                        <div class="fact-value"><%= esc(selectedJob.get("start_date")) %> <%= esc(selectedJob.get("start_time")) %></div>
                                    </div>
                                </div>
                            </section>

                            <section class="card panel">
                                <div class="panel-header">
                                    <div>
                                        <h3>Quick Actions</h3>
                                        <p>Start work, update status, complete the job, or escalate issues.</p>
                                    </div>
                                </div>
                                <div class="button-row">
                                    <form method="post" action="${pageContext.request.contextPath}/mechanic/dashboard">
                                        <input type="hidden" name="action" value="startJob">
                                        <input type="hidden" name="jobOrderId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                                        <button type="submit" class="btn btn-primary"><i class="fas fa-play"></i> Start Job</button>
                                    </form>
                                    <form method="post" action="${pageContext.request.contextPath}/mechanic/dashboard">
                                        <input type="hidden" name="action" value="completeJob">
                                        <input type="hidden" name="jobOrderId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                                        <input type="hidden" name="serviceNotes" value="<%= esc(selectedJob.get("service_notes")) %>">
                                        <input type="hidden" name="laborCost" value="<%= esc(selectedJob.get("labor_cost")) %>">
                                        <button type="submit" class="btn btn-primary"><i class="fas fa-flag-checkered"></i> Complete Job</button>
                                    </form>
                                    <a class="btn btn-secondary" href="${pageContext.request.contextPath}/mechanic/vehicle-history?jobOrderId=<%= esc(selectedJobId) %>"><i class="fas fa-clock-rotate-left"></i> View Vehicle History</a>
                                </div>

                                <div style="height: 14px;"></div>

                                <form method="post" action="${pageContext.request.contextPath}/mechanic/dashboard" class="inline-form">
                                    <input type="hidden" name="action" value="updateStatus">
                                    <input type="hidden" name="jobOrderId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                                    <select class="select" name="status">
                                        <option value="Assigned" <%= "Assigned".equals(selectedJob.get("status")) ? "selected" : "" %>>Assigned</option>
                                        <option value="In Progress" <%= "In Progress".equals(selectedJob.get("status")) ? "selected" : "" %>>In Progress</option>
                                        <option value="Awaiting Parts" <%= "Awaiting Parts".equals(selectedJob.get("status")) ? "selected" : "" %>>Awaiting Parts</option>
                                        <option value="Quality Check" <%= "Quality Check".equals(selectedJob.get("status")) ? "selected" : "" %>>Quality Check</option>
                                        <option value="Completed" <%= "Completed".equals(selectedJob.get("status")) ? "selected" : "" %>>Completed</option>
                                    </select>
                                    <button type="submit" class="btn btn-secondary"><i class="fas fa-arrows-rotate"></i> Update Status</button>
                                </form>
                            </section>

                            <section class="metric-strip">
                                <div class="metric">
                                    <span class="label">Estimated Duration</span>
                                    <span class="value"><%= esc(selectedJob.get("estimated_duration")) %></span>
                                </div>
                                <div class="metric">
                                    <span class="label">Actual Duration</span>
                                    <span class="value"><%= esc(selectedJob.get("actual_duration")) %></span>
                                </div>
                                <div class="metric">
                                    <span class="label">Labor Cost</span>
                                    <span class="value">RM <%= money(selectedJob.get("labor_cost")) %></span>
                                </div>
                            </section>

                            <section class="card panel">
                                <div class="info-grid">
                                    <div class="info-box">
                                        <h4>Customer & Vehicle</h4>
                                        <div class="info-list">
                                            <div><strong>Customer:</strong> <%= esc(selectedJob.get("customer_name")) %></div>
                                            <div><strong>Phone:</strong> <%= esc(text(selectedJob.get("phone_number"), "-")) %></div>
                                            <div><strong>Vehicle:</strong> <%= esc(selectedJob.get("brand_model")) %> (<%= esc(selectedJob.get("license_plate")) %>)</div>
                                            <div><strong>Year:</strong> <%= esc(text(selectedJob.get("year_manufactured"), "-")) %></div>
                                            <div><strong>Color:</strong> <%= esc(text(selectedJob.get("color"), "-")) %></div>
                                        </div>
                                    </div>
                                    <div class="info-box">
                                        <h4>Notes</h4>
                                        <div class="info-list">
                                            <div><strong>Customer Notes:</strong> <%= esc(text(selectedJob.get("customer_notes"), "No customer notes.")) %></div>
                                            <div><strong>Front Desk Notes:</strong> <%= esc(text(selectedJob.get("staff_notes"), "No staff notes.")) %></div>
                                            <div><strong>Workshop Thread:</strong> <%= esc(text(selectedJob.get("workshop_notes"), "No workshop messages yet.")) %></div>
                                        </div>
                                    </div>
                                </div>
                            </section>

                            <section class="card panel">
                                <div class="panel-header">
                                    <div>
                                        <h3>Service Notes & Time Tracking</h3>
                                        <p>Update your observations, labor amount, and completion notes.</p>
                                    </div>
                                </div>
                                <form method="post" action="${pageContext.request.contextPath}/mechanic/dashboard">
                                    <input type="hidden" name="action" value="saveNotes">
                                    <input type="hidden" name="jobOrderId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                                    <div class="split-grid">
                                        <div>
                                            <label class="small-note">Mechanic observations / service notes</label>
                                            <textarea class="textarea" name="serviceNotes" placeholder="Record findings, work completed, and anything the front desk should know."><%= esc(text(selectedJob.get("service_notes"), "")) %></textarea>
                                        </div>
                                        <div>
                                            <label class="small-note">Labor cost (RM)</label>
                                            <input class="control" type="number" step="0.01" min="0" name="laborCost" value="<%= esc(text(selectedJob.get("labor_cost"), "")) %>" placeholder="0.00">
                                            <div style="height: 12px;"></div>
                                            <label class="small-note">Clock-in time</label>
                                            <input class="control" type="text" value="<%= esc(text(selectedJob.get("start_date"), "-")) %> <%= esc(text(selectedJob.get("start_time"), "")) %>" disabled>
                                            <div style="height: 12px;"></div>
                                            <label class="small-note">Clock-out time</label>
                                            <input class="control" type="text" value="<%= esc(text(selectedJob.get("completed_at"), "Not completed")) %>" disabled>
                                        </div>
                                    </div>
                                    <div style="height: 14px;"></div>
                                    <div class="button-row">
                                        <button type="submit" class="btn btn-primary"><i class="fas fa-floppy-disk"></i> Add Service Notes</button>
                                    </div>
                                </form>
                            </section>

                            <section class="card panel" id="parts-used">
                                <div class="panel-header">
                                    <div>
                                        <h3>Inventory</h3>
                                        <p>Add parts by inventory search, or request missing stock from front desk.</p>
                                    </div>
                                </div>

                                <div class="parts-grid">
                                    <% if (selectedJobParts.isEmpty()) { %>
                                    <div class="empty-state">No parts have been recorded for this job yet.</div>
                                    <% } else {
                                           for (Map<String, Object> part : selectedJobParts) { %>
                                    <div class="part-item">
                                        <div class="part-head">
                                            <div>
                                                <strong><%= esc(part.get("part_name")) %></strong>
                                                <div class="subtle"><%= esc(text(part.get("category"), "General")) %> • Part ID: <%= esc(part.get("part_id")) %></div>
                                            </div>
                                            <div style="text-align:right;">
                                                <strong>RM <%= money(part.get("subtotal")) %></strong>
                                                <div class="subtle">Qty <%= esc(part.get("qty_used")) %> @ RM <%= money(part.get("unit_price")) %></div>
                                            </div>
                                        </div>
                                    </div>
                                    <%     }
                                       } %>
                                </div>

                                <div style="height: 18px;"></div>

                                <form method="get" action="${pageContext.request.contextPath}/mechanic/dashboard" class="inline-form">
                                    <input type="hidden" name="selectedJobId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                                    <input class="control" type="text" name="partSearch" value="<%= esc(partSearch) %>" placeholder="Search part by name or category">
                                    <button type="submit" class="btn btn-secondary"><i class="fas fa-search"></i> Search Inventory</button>
                                </form>

                                <div style="height: 14px;"></div>

                                <div class="parts-grid">
                                    <% if (partResults.isEmpty()) { %>
                                    <div class="empty-state">Search results for parts will appear here.</div>
                                    <% } else {
                                           for (Map<String, Object> part : partResults) { %>
                                    <div class="part-item">
                                        <div class="part-head">
                                            <div>
                                                <strong><%= esc(part.get("part_name")) %></strong>
                                                <div class="subtle"><%= esc(text(part.get("category"), "General")) %> • Stock on hand: <%= esc(part.get("quantity_on_hand")) %></div>
                                            </div>
                                            <div><strong>RM <%= money(part.get("unit_price")) %></strong></div>
                                        </div>
                                        <form method="post" action="${pageContext.request.contextPath}/mechanic/dashboard" class="inline-form">
                                            <input type="hidden" name="action" value="addPart">
                                            <input type="hidden" name="jobOrderId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                                            <input type="hidden" name="partId" value="<%= esc(part.get("part_id")) %>">
                                            <input class="control" type="number" name="quantity" min="1" value="1">
                                            <button type="submit" class="btn btn-primary"><i class="fas fa-plus"></i> Add Part</button>
                                        </form>
                                    </div>
                                    <%     }
                                       } %>
                                </div>

                                <div style="height: 18px;"></div>

                                <form method="post" action="${pageContext.request.contextPath}/mechanic/dashboard">
                                    <input type="hidden" name="action" value="requestPart">
                                    <input type="hidden" name="jobOrderId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                                    <div class="split-grid">
                                        <input class="control" type="text" name="requestPartName" placeholder="Part name or category not in inventory">
                                        <input class="control" type="text" name="requestReason" placeholder="Reason / urgency">
                                    </div>
                                    <div style="height: 12px;"></div>
                                    <button type="submit" class="btn btn-warning"><i class="fas fa-triangle-exclamation"></i> Request Inventory</button>
                                </form>
                            </section>

                            <section class="card panel">
                                <div class="panel-header">
                                    <div>
                                        <h3>Report Issue / Quick Note</h3>
                                        <p>Send workshop updates back to the front desk using the shared workshop notes thread.</p>
                                    </div>
                                </div>
                                <div class="split-grid">
                                    <form method="post" action="${pageContext.request.contextPath}/mechanic/dashboard">
                                        <input type="hidden" name="action" value="reportIssue">
                                        <input type="hidden" name="jobOrderId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                                        <label class="small-note">Report issue</label>
                                        <textarea class="textarea" name="issueNote" placeholder="Example: Additional leak found, approval required before proceeding."></textarea>
                                        <div style="height: 12px;"></div>
                                        <button type="submit" class="btn btn-danger"><i class="fas fa-bug"></i> Report Issue</button>
                                    </form>
                                    <form method="post" action="${pageContext.request.contextPath}/mechanic/dashboard">
                                        <input type="hidden" name="action" value="quickNote">
                                        <input type="hidden" name="jobOrderId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                                        <label class="small-note">Quick note to front desk</label>
                                        <textarea class="textarea" name="frontDeskNote" placeholder="Example: Customer may need tyre replacement quote after inspection."></textarea>
                                        <div style="height: 12px;"></div>
                                        <button type="submit" class="btn btn-secondary"><i class="fas fa-paper-plane"></i> Send Note</button>
                                    </form>
                                </div>
                            </section>

                            <section class="card panel" id="vehicle-history">
                                <div class="panel-header">
                                    <div>
                                        <h3>Vehicle History</h3>
                                        <p>Past services for this same vehicle.</p>
                                    </div>
                                </div>
                                <div class="history-list">
                                    <% if (selectedVehicleHistory.isEmpty()) { %>
                                    <div class="empty-state">No vehicle history is available yet.</div>
                                    <% } else {
                                           for (Map<String, Object> row : selectedVehicleHistory) { %>
                                    <div class="history-item">
                                        <strong><%= esc(row.get("service_type")) %></strong>
                                        <div class="subtle">Booking <%= esc(row.get("booking_id")) %> • Job <%= esc(text(row.get("job_order_id"), "-")) %> • <%= esc(row.get("requested_date")) %> • <%= esc(row.get("status")) %></div>
                                        <div style="margin-top:8px;"><%= esc(text(row.get("service_notes"), "No mechanic notes recorded.")) %></div>
                                    </div>
                                    <%     }
                                       } %>
                                </div>
                            </section>
                        </div>
                        <% } %>

                        <section class="card panel">
                            <div class="panel-header">
                                <div>
                                    <h3>Daily Schedule</h3>
                                    <p>Timeline snapshot of today's assigned jobs.</p>
                                </div>
                            </div>
                            <div class="schedule-list">
                                <% if (schedule.isEmpty()) { %>
                                <div class="empty-state">No scheduled items for today.</div>
                                <% } else {
                                       for (Map<String, Object> item : schedule) { %>
                                <div class="schedule-item">
                                    <div class="schedule-head">
                                        <strong><%= esc(item.get("requested_time")) %></strong>
                                        <span class="status-chip <%= statusClass(item.get("status")) %>"><%= esc(item.get("status")) %></span>
                                    </div>
                                    <div><strong><%= esc(item.get("service_type")) %></strong></div>
                                    <div class="subtle"><%= esc(item.get("license_plate")) %> • <%= esc(item.get("brand_model")) %> • <%= esc(item.get("job_order_id")) %></div>
                                </div>
                                <%     }
                                   } %>
                            </div>
                        </section>

                        <section class="card panel">
                            <div class="panel-header">
                                <div>
                                    <h3>Performance Summary</h3>
                                    <p>Your completed jobs trend.</p>
                                </div>
                            </div>
                            <div class="metric-strip">
                                <div class="metric">
                                    <span class="label">Completed This Week</span>
                                    <span class="value"><%= performance != null ? performance.get("completedThisWeek") : 0 %></span>
                                </div>
                                <div class="metric">
                                    <span class="label">Completed This Month</span>
                                    <span class="value"><%= performance != null ? performance.get("completedThisMonth") : 0 %></span>
                                </div>
                                <div class="metric">
                                    <span class="label">Current Focus</span>
                                    <span class="value"><%= stats != null ? stats.get("inProgress") : 0 %> Live</span>
                                </div>
                            </div>
                        </section>

                        <section class="card panel">
                            <div class="panel-header">
                                <div>
                                    <h3>Low Inventory Alerts</h3>
                                    <p>Parts below minimum threshold.</p>
                                </div>
                            </div>
                            <div class="inventory-list">
                                <% if (lowInventory.isEmpty()) { %>
                                <div class="empty-state">No low-stock alerts at the moment.</div>
                                <% } else {
                                       for (Map<String, Object> item : lowInventory) { %>
                                <div class="inventory-item">
                                    <div class="inventory-head">
                                        <strong><%= esc(item.get("part_name")) %></strong>
                                        <span class="mini-badge"><i class="fas fa-boxes-stacked"></i> <%= esc(item.get("quantity_on_hand")) %> left</span>
                                    </div>
                                    <div class="subtle">Part ID: <%= esc(item.get("part_id")) %> • Category: <%= esc(text(item.get("category"), "General")) %></div>
                                    <div class="small-note" style="margin-top: 8px;">Minimum threshold: <%= esc(item.get("min_threshold")) %></div>
                                </div>
                                <%     }
                                   } %>
                            </div>
                        </section>
                    </aside>
                </div>
            </main>
        </div>
    </body>
</html>
