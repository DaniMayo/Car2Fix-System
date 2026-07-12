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
    String jobDetailsModalId = selectedJob != null ? "job-details-modal" : "";
    boolean autoOpenModal = "1".equals(request.getParameter("openModal"));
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

                <section class="card panel">
                    <% if (selectedJob != null) { %>
                    <div class="panel-header">
                        <div>
                            <h3>Selected Job Actions</h3>
                            <p>You can review the selected job in a small window or jump into the detailed workflow pages.</p>
                        </div>
                        <div class="button-row">
                            <button type="button" class="btn btn-secondary" data-modal-open="<%= jobDetailsModalId %>">
                                <i class="fas fa-circle-info"></i> View Selected Job
                            </button>
                            <a class="btn btn-primary" href="${pageContext.request.contextPath}/mechanic/job-details?jobOrderId=<%= esc(selectedJob.get("job_order_id")) %>">
                                <i class="fas fa-file-lines"></i> Job Workflow
                            </a>
                        </div>
                    </div>
                    <% } %>

                    <section>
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
                                    <td><a class="view-link" href="${pageContext.request.contextPath}/mechanic/job-details?jobOrderId=<%= esc(job.get("job_order_id")) %>">View</a></td>
                                </tr>
                                <% } %>
                            </tbody>
                        </table>
                        <% } %>
                    </section>
                </section>
            </main>
        </div>
        <% if (selectedJob != null) { %>
        <div class="modal-backdrop<%= autoOpenModal ? " is-open" : "" %>" id="<%= jobDetailsModalId %>" aria-hidden="<%= autoOpenModal ? "false" : "true" %>">
            <div class="modal-card modal-sm" role="dialog" aria-modal="true" aria-labelledby="job-details-title">
                <div class="modal-header">
                    <div>
                        <h3 id="job-details-title">Selected Job</h3>
                        <p><%= esc(selectedJob.get("job_order_id")) %> &bull; <%= esc(selectedJob.get("service_type")) %></p>
                    </div>
                    <button type="button" class="modal-close" data-modal-close="<%= jobDetailsModalId %>" aria-label="Close">
                        <i class="fas fa-xmark"></i>
                    </button>
                </div>

                <div class="modal-section modal-summary">
                    <div class="focus-top">
                        <div>
                            <div class="job-code"><%= esc(selectedJob.get("job_order_id")) %></div>
                            <div class="subtle"><%= esc(selectedJob.get("service_type")) %> &bull; <%= esc(selectedJob.get("license_plate")) %></div>
                        </div>
                        <span class="status-chip <%= statusClass(selectedJob.get("status")) %>"><%= esc(selectedJob.get("status")) %></span>
                    </div>
                </div>

                <div class="modal-detail-list modal-section">
                    <div><strong>Customer:</strong> <span><%= esc(selectedJob.get("customer_name")) %></span></div>
                    <div><strong>Phone:</strong> <span><%= esc(text(selectedJob.get("phone_number"), "-")) %></span></div>
                    <div><strong>Vehicle:</strong> <span><%= esc(selectedJob.get("brand_model")) %> (<%= esc(selectedJob.get("license_plate")) %>)</span></div>
                    <div><strong>Year:</strong> <span><%= esc(text(selectedJob.get("year_manufactured"), "-")) %></span></div>
                    <div><strong>Color:</strong> <span><%= esc(text(selectedJob.get("color"), "-")) %></span></div>
                    <div><strong>Requested:</strong> <span><%= esc(selectedJob.get("requested_date")) %> <%= esc(selectedJob.get("requested_time")) %></span></div>
                    <div><strong>Clock In:</strong> <span><%= esc(text(selectedJob.get("start_date"), "-")) %> <%= esc(text(selectedJob.get("start_time"), "")) %></span></div>
                    <div><strong>Actual Duration:</strong> <span><%= esc(text(selectedJob.get("actual_duration"), "-")) %></span></div>
                    <div><strong>Labor Cost:</strong> <span>RM <%= money(selectedJob.get("labor_cost")) %></span></div>
                    <div><strong>Customer Notes:</strong> <span><%= esc(text(selectedJob.get("customer_notes"), "No customer notes.")) %></span></div>
                    <div><strong>Front Desk Notes:</strong> <span><%= esc(text(selectedJob.get("staff_notes"), "No staff notes.")) %></span></div>
                    <div><strong>Service Notes:</strong> <span><%= esc(text(selectedJob.get("service_notes"), "No mechanic notes yet.")) %></span></div>
                </div>

                <div class="modal-actions modal-section">
                    <form method="post" action="${pageContext.request.contextPath}/mechanic/jobs">
                        <input type="hidden" name="action" value="startJob">
                        <input type="hidden" name="jobOrderId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                        <button type="submit" class="btn btn-primary"><i class="fas fa-play"></i> Start Job</button>
                    </form>
                    <a class="btn btn-secondary" href="${pageContext.request.contextPath}/mechanic/job-details?jobOrderId=<%= esc(selectedJob.get("job_order_id")) %>">
                        <i class="fas fa-file-lines"></i> Open Workflow
                    </a>
                </div>
            </div>
        </div>
        <% } %>
        <script>
            (function () {
                var openButtons = document.querySelectorAll("[data-modal-open]");
                var closeButtons = document.querySelectorAll("[data-modal-close]");

                function setModalState(id, isOpen) {
                    if (!id) return;
                    var modal = document.getElementById(id);
                    if (!modal) return;
                    modal.classList.toggle("is-open", isOpen);
                    modal.setAttribute("aria-hidden", isOpen ? "false" : "true");
                    document.body.classList.toggle("modal-open", isOpen);
                }

                openButtons.forEach(function (button) {
                    button.addEventListener("click", function () {
                        setModalState(button.getAttribute("data-modal-open"), true);
                    });
                });

                closeButtons.forEach(function (button) {
                    button.addEventListener("click", function () {
                        setModalState(button.getAttribute("data-modal-close"), false);
                    });
                });

                document.querySelectorAll(".modal-backdrop").forEach(function (modal) {
                    modal.addEventListener("click", function (event) {
                        if (event.target === modal) {
                            setModalState(modal.id, false);
                        }
                    });
                });

                document.addEventListener("keydown", function (event) {
                    if (event.key === "Escape") {
                        document.querySelectorAll(".modal-backdrop.is-open").forEach(function (modal) {
                            setModalState(modal.id, false);
                        });
                    }
                });

                <% if (selectedJob != null && autoOpenModal) { %>
                document.body.classList.add("modal-open");
                <% } %>
            })();
        </script>
    </body>
</html>
