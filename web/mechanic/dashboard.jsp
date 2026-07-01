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

    private boolean sameJob(Object selectedJobId, Object rowJobId) {
        return selectedJobId != null && rowJobId != null && String.valueOf(selectedJobId).equals(String.valueOf(rowJobId));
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
    Map<String, Integer> stats = (Map<String, Integer>) request.getAttribute("stats");
    Map<String, Integer> performance = (Map<String, Integer>) request.getAttribute("performance");
    Map<String, Object> selectedJob = (Map<String, Object>) request.getAttribute("selectedJob");

    if (todayJobs == null) todayJobs = Collections.emptyList();
    if (allJobs == null) allJobs = Collections.emptyList();
    if (schedule == null) schedule = Collections.emptyList();
    if (lowInventory == null) lowInventory = Collections.emptyList();

    String selectedJobId = (String) request.getAttribute("selectedJobId");
    String statusFilter = (String) request.getAttribute("statusFilter");
    String searchQuery = (String) request.getAttribute("searchQuery");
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

            <main class="main" id="overview">
                <div class="topbar">
                    <div>
                        <h2>Mechanic Dashboard</h2>
                        <p>A cleaner overview of today's assigned work, active jobs, and workshop priorities.</p>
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

                <div class="dashboard-summary-grid">
                    <section class="card panel overview-panel">
                        <div class="panel-header panel-header-tight">
                            <div>
                                <h3>Workshop Overview</h3>
                                <p>A quick summary of your workshop activity and next actions.</p>
                            </div>
                        </div>
                        <div class="overview-body">
                            <div class="overview-copy">
                                <h4><%= selectedJob != null ? "Keep the next important job in focus" : "Your dashboard is ready for today's work" %></h4>
                                <p>
                                    <% if (selectedJob != null) { %>
                                    Selected job <strong><%= esc(selectedJob.get("job_order_id")) %></strong> is for <%= esc(selectedJob.get("customer_name")) %> and
                                    <%= esc(selectedJob.get("license_plate")) %>. Open the job page when you need full details, notes, and parts handling.
                                    <% } else { %>
                                    Review assigned jobs, monitor today's queue, and open any job from the list when you are ready to start work.
                                    <% } %>
                                </p>
                            </div>
                            <div class="overview-actions">
                                <a class="btn btn-primary" href="${pageContext.request.contextPath}/mechanic/jobs">
                                    <i class="fas fa-clipboard-list"></i> Open My Jobs
                                </a>
                                <% if (selectedJobId != null) { %>
                                <a class="btn btn-secondary" href="${pageContext.request.contextPath}/mechanic/job-details?jobOrderId=<%= esc(selectedJobId) %>">
                                    <i class="fas fa-eye"></i> View Selected Job
                                </a>
                                <% } %>
                            </div>
                        </div>
                    </section>

                    <section class="card panel compact-panel">
                        <div class="panel-header panel-header-tight">
                            <div>
                                <h3>Current Focus</h3>
                                <p>The selected job and main details.</p>
                            </div>
                        </div>

                        <% if (selectedJob == null) { %>
                        <div class="empty-state">
                            <i class="fas fa-screwdriver-wrench"></i>
                            <p>No job is selected right now.</p>
                        </div>
                        <% } else { %>
                        <div class="focus-card">
                            <div class="focus-top">
                                <div>
                                    <div class="job-code"><%= esc(selectedJob.get("job_order_id")) %></div>
                                    <div class="subtle">Booking <%= esc(selectedJob.get("booking_id")) %> &bull; <%= esc(selectedJob.get("service_type")) %></div>
                                </div>
                                <span class="status-chip <%= statusClass(selectedJob.get("status")) %>"><%= esc(selectedJob.get("status")) %></span>
                            </div>

                            <div class="focus-list">
                                <div><strong>Customer:</strong> <%= esc(selectedJob.get("customer_name")) %></div>
                                <div><strong>Vehicle:</strong> <%= esc(selectedJob.get("brand_model")) %> (<%= esc(selectedJob.get("license_plate")) %>)</div>
                                <div><strong>Requested:</strong> <%= esc(selectedJob.get("requested_date")) %> <%= esc(selectedJob.get("requested_time")) %></div>
                                <div><strong>Labor Cost:</strong> RM <%= money(selectedJob.get("labor_cost")) %></div>
                                <div><strong>Notes:</strong> <%= esc(text(selectedJob.get("customer_notes"), "No customer notes.")) %></div>
                            </div>

                            <div class="button-row">
                                <a class="btn btn-primary" href="${pageContext.request.contextPath}/mechanic/job-details?jobOrderId=<%= esc(selectedJob.get("job_order_id")) %>">
                                    <i class="fas fa-eye"></i> Open Job
                                </a>
                                <a class="btn btn-secondary" href="${pageContext.request.contextPath}/mechanic/vehicle-history?jobOrderId=<%= esc(selectedJob.get("job_order_id")) %>">
                                    <i class="fas fa-clock-rotate-left"></i> History
                                </a>
                            </div>
                        </div>
                        <% } %>
                    </section>
                </div>

                <div class="content-grid dashboard-grid">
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
                                                <span><i class="fas fa-car-side"></i> <%= esc(job.get("license_plate")) %> &bull; <%= esc(job.get("brand_model")) %></span>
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
                                    <p>All assigned jobs with simple filter and search controls.</p>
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

                    <aside id="job-detail" class="dashboard-rail">
                        <section class="card panel compact-panel">
                            <div class="panel-header">
                                <div>
                                    <h3>Today's Queue</h3>
                                    <p>Only the timeline items that matter right now.</p>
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
                                    <div class="subtle"><%= esc(item.get("license_plate")) %> &bull; <%= esc(item.get("job_order_id")) %></div>
                                </div>
                                <%     }
                                   } %>
                            </div>
                        </section>

                        <section class="card panel compact-panel">
                            <div class="panel-header">
                                <div>
                                    <h3>Performance</h3>
                                    <p>Main completion and alert counts.</p>
                                </div>
                            </div>
                            <div class="metric-stack">
                                <div class="metric-row">
                                    <span>Completed This Week</span>
                                    <strong><%= performance != null ? performance.get("completedThisWeek") : 0 %></strong>
                                </div>
                                <div class="metric-row">
                                    <span>Completed This Month</span>
                                    <strong><%= performance != null ? performance.get("completedThisMonth") : 0 %></strong>
                                </div>
                                <div class="metric-row">
                                    <span>Low Stock Alerts</span>
                                    <strong><%= lowInventory.size() %></strong>
                                </div>
                            </div>
                        </section>
                    </aside>
                </div>
            </main>
        </div>
    </body>
</html>
