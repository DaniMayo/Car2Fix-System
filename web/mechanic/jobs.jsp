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

    List<Map<String, Object>> allJobs = (List<Map<String, Object>>) request.getAttribute("allJobs");
    List<Map<String, Object>> jobMessages = (List<Map<String, Object>>) request.getAttribute("jobMessages");
    Map<String, Integer> stats = (Map<String, Integer>) request.getAttribute("stats");
    Map<String, Object> selectedJob = (Map<String, Object>) request.getAttribute("selectedJob");

    if (allJobs == null) allJobs = Collections.emptyList();
    if (jobMessages == null) jobMessages = Collections.emptyList();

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
        <title>My Jobs - Car2Fix Mechanic</title>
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
                    <li><a href="${pageContext.request.contextPath}/mechanic/jobs" class="nav-link active"><i class="fas fa-clipboard-list"></i><span>My Jobs</span></a></li>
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

            <main class="main">
                <div class="topbar">
                    <div>
                        <h2>My Jobs</h2>
                        <p>Search, filter, and work through every job assigned to you from one focused page.</p>
                    </div>
                    <div class="topbar-meta">
                        <div class="pill"><i class="fas fa-user-hard-hat"></i> <span><%= esc(user.getRoleName()) %></span></div>
                        <div class="pill"><i class="fas fa-briefcase"></i> <span><%= allJobs.size() %> total assigned</span></div>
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
                        <div class="stat-label">Assigned</div>
                        <div class="stat-value"><%= allJobs.size() %></div>
                        <div class="stat-foot"><span>Total jobs on your board</span><i class="fas fa-clipboard-list"></i></div>
                    </section>
                    <section class="card stat-card">
                        <div class="stat-label">Assigned Today</div>
                        <div class="stat-value"><%= stats != null ? stats.get("assignedToday") : 0 %></div>
                        <div class="stat-foot"><span>Scheduled for today</span><i class="fas fa-calendar-check"></i></div>
                    </section>
                    <section class="card stat-card">
                        <div class="stat-label">In Progress</div>
                        <div class="stat-value"><%= stats != null ? stats.get("inProgress") : 0 %></div>
                        <div class="stat-foot"><span>Currently active jobs</span><i class="fas fa-screwdriver-wrench"></i></div>
                    </section>
                    <section class="card stat-card">
                        <div class="stat-label">Awaiting Parts</div>
                        <div class="stat-value"><%= stats != null ? stats.get("awaitingParts") : 0 %></div>
                        <div class="stat-foot"><span>Blocked by stock</span><i class="fas fa-triangle-exclamation"></i></div>
                    </section>
                </div>

                <section class="card panel">
                    <div class="panel-header">
                        <div>
                            <h3>Search & Filter</h3>
                            <p>Find jobs by status, job order ID, booking ID, or customer name.</p>
                        </div>
                    </div>
                    <form method="get" action="${pageContext.request.contextPath}/mechanic/jobs" class="filter-bar">
                        <input class="control" type="text" name="search" value="<%= esc(text(searchQuery, "")) %>" placeholder="Search job order, booking, or customer">
                        <select class="select" name="status">
                            <option value="" <%= statusFilter == null ? "selected" : "" %>>All statuses</option>
                            <option value="Assigned" <%= "Assigned".equals(statusFilter) ? "selected" : "" %>>Assigned</option>
                            <option value="In Progress" <%= "In Progress".equals(statusFilter) ? "selected" : "" %>>In Progress</option>
                            <option value="Awaiting Parts" <%= "Awaiting Parts".equals(statusFilter) ? "selected" : "" %>>Awaiting Parts</option>
                            <option value="Quality Check" <%= "Quality Check".equals(statusFilter) ? "selected" : "" %>>Quality Check</option>
                            <option value="Completed" <%= "Completed".equals(statusFilter) ? "selected" : "" %>>Completed</option>
                        </select>
                        <button type="submit" class="btn btn-secondary"><i class="fas fa-search"></i> Apply</button>
                    </form>
                </section>

                <div class="content-grid">
                    <section class="card panel">
                        <div class="panel-header">
                            <div>
                                <h3>Assigned Jobs</h3>
                                <p>Open a job to continue work, write notes, or move it through the workshop flow.</p>
                            </div>
                        </div>

                        <% if (allJobs.isEmpty()) { %>
                        <div class="empty-state">No jobs matched your current filters.</div>
                        <% } else { %>
                        <table class="jobs-table">
                            <thead>
                                <tr>
                                    <th>Job Order</th>
                                    <th>Vehicle</th>
                                    <th>Service</th>
                                    <th>Status</th>
                                    <th>Due</th>
                                    <th></th>
                                </tr>
                            </thead>
                            <tbody>
                                <% for (Map<String, Object> job : allJobs) { %>
                                <tr<%= sameJob(selectedJobId, job.get("job_order_id")) ? " style=\"background:#f8fbff;\"" : "" %>>
                                    <td>
                                        <strong><%= esc(job.get("job_order_id")) %></strong>
                                        <div class="subtle">Booking <%= esc(job.get("booking_id")) %></div>
                                    </td>
                                    <td>
                                        <strong><%= esc(job.get("license_plate")) %></strong>
                                        <div class="subtle"><%= esc(job.get("brand_model")) %></div>
                                    </td>
                                    <td><%= esc(job.get("service_type")) %></td>
                                    <td><span class="status-chip <%= statusClass(job.get("status")) %>"><%= esc(job.get("status")) %></span></td>
                                    <td><%= esc(text(job.get("due_datetime"), "-")) %></td>
                                    <td><a class="view-link" href="${pageContext.request.contextPath}/mechanic/jobs?selectedJobId=<%= esc(job.get("job_order_id")) %>">Open</a></td>
                                </tr>
                                <% } %>
                            </tbody>
                        </table>
                        <% } %>
                    </section>

                    <aside>
                        <% if (selectedJob == null) { %>
                        <section class="card panel">
                            <div class="empty-state">Select a job from the list to see its live workspace.</div>
                        </section>
                        <% } else { %>
                        <section class="detail-hero" style="margin-bottom:22px;">
                            <div class="status-chip <%= statusClass(selectedJob.get("status")) %>" style="background: rgba(255,255,255,0.16); color:#fff;"><%= esc(selectedJob.get("status")) %></div>
                            <h3><%= esc(selectedJob.get("job_order_id")) %></h3>
                            <p><%= esc(selectedJob.get("service_type")) %> - <%= esc(selectedJob.get("license_plate")) %> - <%= esc(selectedJob.get("customer_name")) %></p>
                            <div class="detail-facts">
                                <div class="fact">
                                    <div class="fact-label">Requested</div>
                                    <div class="fact-value"><%= esc(selectedJob.get("requested_date")) %> <%= esc(selectedJob.get("requested_time")) %></div>
                                </div>
                                <div class="fact">
                                    <div class="fact-label">Clock In</div>
                                    <div class="fact-value"><%= esc(text(selectedJob.get("start_date"), "-")) %> <%= esc(text(selectedJob.get("start_time"), "")) %></div>
                                </div>
                            </div>
                        </section>

                        <section class="card panel">
                            <div class="panel-header">
                                <div>
                                    <h3>Quick Actions</h3>
                                    <p>Move the job forward or jump into the dedicated workflow pages.</p>
                                </div>
                            </div>
                            <div class="button-row">
                                <form method="post" action="${pageContext.request.contextPath}/mechanic/jobs">
                                    <input type="hidden" name="action" value="startJob">
                                    <input type="hidden" name="jobOrderId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                                    <button type="submit" class="btn btn-primary"><i class="fas fa-play"></i> Start Job</button>
                                </form>
                                <a class="btn btn-primary" href="${pageContext.request.contextPath}/mechanic/job-details?jobOrderId=<%= esc(selectedJob.get("job_order_id")) %>"><i class="fas fa-file-lines"></i> Job Details</a>
                                <a class="btn btn-secondary" href="${pageContext.request.contextPath}/mechanic/inventory?jobOrderId=<%= esc(selectedJob.get("job_order_id")) %>"><i class="fas fa-box-open"></i> Inventory</a>
                                <a class="btn btn-secondary" href="${pageContext.request.contextPath}/mechanic/vehicle-history?jobOrderId=<%= esc(selectedJob.get("job_order_id")) %>"><i class="fas fa-clock-rotate-left"></i> Vehicle History</a>
                            </div>

                            <div style="height: 14px;"></div>

                            <form method="post" action="${pageContext.request.contextPath}/mechanic/jobs" class="inline-form">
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

                        <section class="metric-strip" style="margin-bottom:22px;">
                            <div class="metric">
                                <span class="label">Completion Time</span>
                                <span class="value"><%= esc(text(selectedJob.get("completed_at"), "Not completed")) %></span>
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
                                        <div><strong>Service Notes:</strong> <%= esc(text(selectedJob.get("service_notes"), "No mechanic notes yet.")) %></div>
                                    </div>
                                </div>
                            </div>
                        </section>

                        <section class="card panel">
                            <div class="panel-header">
                                <div>
                                    <h3>Front Desk Conversation</h3>
                                    <p>Structured job messages and issue updates for this work order.</p>
                                </div>
                            </div>
                            <div class="history-list">
                                <% if (jobMessages.isEmpty()) { %>
                                <div class="empty-state">No job messages recorded yet.</div>
                                <% } else {
                                       for (Map<String, Object> message : jobMessages) { %>
                                <div class="history-item">
                                    <strong><%= esc(message.get("message_type")) %></strong>
                                    <div class="subtle"><%= esc(text(message.get("sender_name"), "Unknown")) %> - <%= esc(text(message.get("sender_role"), "User")) %> - <%= esc(message.get("created_at")) %></div>
                                    <div style="margin-top:8px;"><%= esc(message.get("message_text")) %></div>
                                </div>
                                <%     }
                                   } %>
                            </div>
                        </section>

                        <section class="card panel">
                            <div class="panel-header">
                                <div>
                                    <h3>Service Notes & Time Tracking</h3>
                                    <p>Record findings, labor, and completion context for this job.</p>
                                </div>
                            </div>
                            <form method="post" action="${pageContext.request.contextPath}/mechanic/jobs">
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
                                <button type="submit" class="btn btn-primary"><i class="fas fa-floppy-disk"></i> Add Service Notes</button>
                            </form>
                        </section>

                        <section class="card panel">
                            <div class="panel-header">
                                <div>
                                    <h3>Report Issue / Quick Note</h3>
                                    <p>Send workshop updates back to the front desk using the shared notes thread.</p>
                                </div>
                            </div>
                            <div class="split-grid">
                                <form method="post" action="${pageContext.request.contextPath}/mechanic/jobs">
                                    <input type="hidden" name="action" value="reportIssue">
                                    <input type="hidden" name="jobOrderId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                                    <label class="small-note">Report issue</label>
                                    <textarea class="textarea" name="issueNote" placeholder="Example: Additional leak found, approval required before proceeding."></textarea>
                                    <div style="height: 12px;"></div>
                                    <button type="submit" class="btn btn-danger"><i class="fas fa-bug"></i> Report Issue</button>
                                </form>
                                <form method="post" action="${pageContext.request.contextPath}/mechanic/jobs">
                                    <input type="hidden" name="action" value="quickNote">
                                    <input type="hidden" name="jobOrderId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                                    <label class="small-note">Quick note to front desk</label>
                                    <textarea class="textarea" name="frontDeskNote" placeholder="Example: Customer may need tyre replacement quote after inspection."></textarea>
                                    <div style="height: 12px;"></div>
                                    <button type="submit" class="btn btn-secondary"><i class="fas fa-paper-plane"></i> Send Note</button>
                                </form>
                            </div>
                        </section>
                        <% } %>
                    </aside>
                </div>
            </main>
        </div>
    </body>
</html>
