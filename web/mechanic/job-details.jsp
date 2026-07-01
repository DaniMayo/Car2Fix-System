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
%>
<%
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 4) {
        response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
        return;
    }

    Map<String, Object> selectedJob = (Map<String, Object>) request.getAttribute("selectedJob");
    List<Map<String, Object>> jobMessages = (List<Map<String, Object>>) request.getAttribute("jobMessages");
    List<Map<String, Object>> selectedJobParts = (List<Map<String, Object>>) request.getAttribute("selectedJobParts");
    List<Map<String, Object>> vehicleHistory = (List<Map<String, Object>>) request.getAttribute("vehicleHistory");
    String selectedJobId = (String) request.getAttribute("selectedJobId");
    String successMessage = (String) request.getAttribute("successMessage");
    String errorMessage = (String) request.getAttribute("errorMessage");
    boolean jobLocked = selectedJob != null && "Completed".equals(String.valueOf(selectedJob.get("status")).trim());

    if (jobMessages == null) jobMessages = Collections.emptyList();
    if (selectedJobParts == null) selectedJobParts = Collections.emptyList();
    if (vehicleHistory == null) vehicleHistory = Collections.emptyList();
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Job Details - Car2Fix Mechanic</title>
        <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
        <link rel="stylesheet" href="${pageContext.request.contextPath}/mechanic/mechanic-ui.css?v=20260702-jobdetails-fix">
    </head>
    <body class="job-workspace-page">
        <div class="layout">
            <aside class="sidebar">
                <div class="brand">
                    <h1><i class="fas fa-tools"></i> Car2Fix</h1>
                    <p>Focused work order view for one assigned job.</p>
                </div>

                <ul class="nav-list">
                    <li><a href="${pageContext.request.contextPath}/mechanic/dashboard" class="nav-link"><i class="fas fa-gauge-high"></i><span>Dashboard</span></a></li>
                    <li><a href="${pageContext.request.contextPath}/mechanic/jobs" class="nav-link active"><i class="fas fa-clipboard-list"></i><span>My Jobs</span></a></li>
                    <li><a href="${pageContext.request.contextPath}/mechanic/inventory?jobOrderId=<%= esc(selectedJobId) %>" class="nav-link"><i class="fas fa-box-open"></i><span>Inventory</span></a></li>
                    <li><a href="${pageContext.request.contextPath}/mechanic/vehicle-history?jobOrderId=<%= esc(selectedJobId) %>" class="nav-link"><i class="fas fa-clock-rotate-left"></i><span>Vehicle History</span></a></li>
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
                <div class="job-workspace-wrap">
                    <div class="job-workspace-page-title">
                        <h2>Job Details</h2>
                        <p>Handle the assigned job order without leaving the mechanic workspace.</p>
                    </div>

                    <% if (selectedJob == null) { %>
                    <div class="job-workspace-empty">
                        <h1>Job Details</h1>
                        <p>No job was selected.</p>
                        <a class="btn btn-primary" href="${pageContext.request.contextPath}/mechanic/jobs">Back to My Jobs</a>
                    </div>
                    <% } else { %>
                    <div class="job-workspace-back">
                        <a href="${pageContext.request.contextPath}/mechanic/jobs"><i class="fas fa-arrow-left"></i> Back to Job Queue</a>
                    </div>

                    <% if (successMessage != null) { %>
                    <div class="alert alert-success"><i class="fas fa-circle-check"></i> <%= esc(successMessage) %></div>
                    <% } %>
                    <% if (errorMessage != null) { %>
                    <div class="alert alert-error"><i class="fas fa-circle-exclamation"></i> <%= esc(errorMessage) %></div>
                    <% } %>

                    <section class="job-workspace-header">
                        <div>
                            <div class="job-workspace-jo"><%= esc(selectedJob.get("job_order_id")) %></div>
                            <h1><%= esc(selectedJob.get("service_type")) %></h1>
                            <div class="job-workspace-sub"><%= esc(selectedJob.get("brand_model")) %> &middot; <%= esc(selectedJob.get("license_plate")) %> &middot; Booking <%= esc(selectedJob.get("booking_id")) %></div>
                        </div>
                        <div class="job-workspace-header-actions">
                            <span class="job-status-pill <%= statusClass(selectedJob.get("status")) %>"><%= esc(selectedJob.get("status")) %></span>
                            <% if (jobLocked) { %>
                            <div class="job-workspace-lock-note">This completed job is now read-only.</div>
                            <% } else { %>
                            <form method="post" action="${pageContext.request.contextPath}/mechanic/job-details" class="job-status-form">
                                <input type="hidden" name="action" value="updateStatus">
                                <input type="hidden" name="jobOrderId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                                <select class="select job-status-select" name="status">
                                    <option value="Assigned" <%= "Assigned".equals(selectedJob.get("status")) ? "selected" : "" %>>Assigned</option>
                                    <option value="In Progress" <%= "In Progress".equals(selectedJob.get("status")) ? "selected" : "" %>>In Progress</option>
                                    <option value="Awaiting Parts" <%= "Awaiting Parts".equals(selectedJob.get("status")) ? "selected" : "" %>>Awaiting Parts</option>
                                    <option value="Quality Check" <%= "Quality Check".equals(selectedJob.get("status")) ? "selected" : "" %>>Quality Check</option>
                                    <option value="Completed" <%= "Completed".equals(selectedJob.get("status")) ? "selected" : "" %>>Completed</option>
                                </select>
                                <button type="submit" class="btn btn-secondary">Update Status</button>
                            </form>
                            <% } %>
                        </div>
                    </section>

                    <section class="job-workspace-summary-grid" aria-label="Job overview">
                        <div class="job-workspace-summary-card">
                            <span class="job-workspace-summary-label">Customer</span>
                            <strong><%= esc(selectedJob.get("customer_name")) %></strong>
                            <span><%= esc(text(selectedJob.get("phone_number"), "No phone number")) %></span>
                        </div>
                        <div class="job-workspace-summary-card">
                            <span class="job-workspace-summary-label">Vehicle</span>
                            <strong><%= esc(selectedJob.get("brand_model")) %></strong>
                            <span><%= esc(selectedJob.get("license_plate")) %></span>
                        </div>
                        <div class="job-workspace-summary-card">
                            <span class="job-workspace-summary-label">Timeline</span>
                            <strong><%= esc(text(selectedJob.get("requested_date"), "No requested date")) %></strong>
                            <span>Started <%= esc(text(selectedJob.get("start_date"), "Pending")) %></span>
                        </div>
                    </section>

                    <div class="job-workspace-grid-two">
                        <section class="job-workspace-panel">
                            <h3>Customer</h3>
                            <div class="job-workspace-kv"><span>Name:</span> <b><%= esc(selectedJob.get("customer_name")) %></b></div>
                            <div class="job-workspace-kv"><span>Phone:</span> <span><%= esc(text(selectedJob.get("phone_number"), "-")) %></span></div>
                        </section>

                        <section class="job-workspace-panel">
                            <h3>Vehicle</h3>
                            <div class="job-workspace-kv"><span>Model:</span> <b><%= esc(selectedJob.get("brand_model")) %></b></div>
                            <div class="job-workspace-kv"><span>Plate:</span> <span><%= esc(selectedJob.get("license_plate")) %></span></div>
                            <div class="job-workspace-kv"><span>Year:</span> <span><%= esc(text(selectedJob.get("year_manufactured"), "-")) %></span></div>
                        </section>
                    </div>

                    <section class="job-workspace-panel">
                        <h3>Service Requested</h3>
                        <div class="job-workspace-service-name"><%= esc(selectedJob.get("service_type")) %></div>
                        <div class="job-workspace-issue-box"><%= esc(text(selectedJob.get("customer_notes"), "No customer issue note was recorded.")) %></div>
                    </section>

                    <section class="job-workspace-panel">
                        <div class="job-workspace-history-head">
                            <h3>Vehicle Service History</h3>
                            <a class="job-workspace-inline-link" href="${pageContext.request.contextPath}/mechanic/vehicle-history?jobOrderId=<%= esc(selectedJobId) %>">Open full history</a>
                        </div>
                        <div class="job-workspace-history-list">
                            <% if (vehicleHistory.isEmpty()) { %>
                            <div class="job-workspace-empty-note">No service history available for this vehicle.</div>
                            <% } else {
                                   for (Map<String, Object> row : vehicleHistory) { %>
                            <div class="job-workspace-history-item">
                                <div class="job-workspace-history-top">
                                    <strong><%= esc(row.get("service_type")) %></strong>
                                    <span><%= esc(text(row.get("requested_date"), "-")) %></span>
                                </div>
                                <div class="job-workspace-history-note">
                                    Job <%= esc(text(row.get("job_order_id"), "-")) %> &middot; <%= esc(text(row.get("status"), "-")) %> &middot; <%= esc(text(row.get("parts_used_summary"), "No parts summary")) %>
                                </div>
                            </div>
                            <%     }
                               } %>
                        </div>
                    </section>

                    <section class="job-workspace-panel">
                        <h3>Service Notes</h3>
                        <% if (jobLocked) { %>
                        <div class="job-workspace-empty-note">This job is completed. Service notes and labor cost can no longer be changed.</div>
                        <% } %>
                        <form method="post" action="${pageContext.request.contextPath}/mechanic/job-details">
                            <input type="hidden" name="action" value="saveNotes">
                            <input type="hidden" name="jobOrderId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                            <textarea class="job-workspace-textarea" name="serviceNotes" placeholder="Document diagnostics, repairs performed, and recommendations." <%= jobLocked ? "disabled" : "" %>><%= esc(text(selectedJob.get("service_notes"), "")) %></textarea>
                            <div class="job-workspace-notes-grid">
                                <div>
                                    <label class="small-note">Labor cost (RM)</label>
                                    <input class="control" type="number" step="0.01" min="0" name="laborCost" value="<%= esc(text(selectedJob.get("labor_cost"), text(selectedJob.get("estimated_labor_cost"), ""))) %>" placeholder="0.00" <%= jobLocked ? "disabled" : "" %>>
                                    <div class="small-note">Auto-filled from the selected service type estimated cost.</div>
                                </div>
                                <div>
                                    <label class="small-note">Clock-in time</label>
                                    <input class="control" type="text" value="<%= esc(text(selectedJob.get("start_date"), "-")) %> <%= esc(text(selectedJob.get("start_time"), "")) %>" disabled>
                                </div>
                                <div>
                                    <label class="small-note">Clock-out time</label>
                                    <input class="control" type="text" value="<%= esc(text(selectedJob.get("completed_at"), "Not completed")) %>" disabled>
                                </div>
                            </div>
                            <% if (jobLocked) { %>
                            <input type="hidden" name="serviceNotes" value="<%= esc(text(selectedJob.get("service_notes"), "")) %>">
                            <input type="hidden" name="laborCost" value="<%= esc(text(selectedJob.get("labor_cost"), text(selectedJob.get("estimated_labor_cost"), ""))) %>">
                            <% } %>
                            <div class="job-workspace-form-actions">
                                <button type="submit" class="btn btn-primary" <%= jobLocked ? "disabled" : "" %>><i class="fas fa-floppy-disk"></i> Save Notes</button>
                            </div>
                        </form>
                    </section>

                    <section class="job-workspace-panel">
                        <div class="job-workspace-parts-head">
                            <h3>Parts Used</h3>
                            <% if (!jobLocked) { %>
                            <a class="btn btn-secondary" href="${pageContext.request.contextPath}/mechanic/inventory?jobOrderId=<%= esc(selectedJobId) %>"><i class="fas fa-plus"></i> Manage Parts</a>
                            <% } %>
                        </div>
                        <% if (selectedJobParts.isEmpty()) { %>
                        <div class="job-workspace-empty-note">No parts logged yet for this job.</div>
                        <% } else { %>
                        <div class="job-workspace-table-shell">
                            <table class="job-workspace-parts-table">
                                <thead>
                                    <tr>
                                        <th>Part</th>
                                        <th class="num">Qty</th>
                                        <th class="num">Unit Price</th>
                                        <th class="num">Subtotal</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <% for (Map<String, Object> part : selectedJobParts) { %>
                                    <tr>
                                        <td>
                                            <strong><%= esc(part.get("part_name")) %></strong>
                                            <div class="subtle"><%= esc(text(part.get("category"), "General")) %></div>
                                        </td>
                                        <td class="num"><%= esc(part.get("qty_used")) %></td>
                                        <td class="num">RM <%= money(part.get("unit_price")) %></td>
                                        <td class="num">RM <%= money(part.get("subtotal")) %></td>
                                    </tr>
                                    <% } %>
                                </tbody>
                            </table>
                        </div>
                        <% } %>
                    </section>

                    <section class="job-workspace-grid-two">
                        <section class="job-workspace-panel">
                            <h3>Workshop Feed</h3>
                            <div class="job-workspace-history-list">
                                <% if (jobMessages.isEmpty()) { %>
                                <div class="job-workspace-empty-note">No structured job messages recorded yet.</div>
                                <% } else {
                                       for (Map<String, Object> message : jobMessages) { %>
                                <div class="job-workspace-history-item">
                                    <div class="job-workspace-history-top">
                                        <strong><%= esc(message.get("message_type")) %></strong>
                                        <span><%= esc(text(message.get("created_at"), "-")) %></span>
                                    </div>
                                    <div class="job-workspace-history-note"><%= esc(text(message.get("sender_name"), "Unknown")) %> &middot; <%= esc(text(message.get("sender_role"), "User")) %></div>
                                    <div class="job-workspace-history-note"><%= esc(message.get("message_text")) %></div>
                                </div>
                                <%     }
                                   } %>
                            </div>
                        </section>

                        <section class="job-workspace-panel">
                            <h3>Escalation</h3>
                            <% if (jobLocked) { %>
                            <div class="job-workspace-empty-note">This completed job is locked. New issue reports and notes are disabled.</div>
                            <% } %>
                            <div class="job-workspace-escalation-grid">
                                <form method="post" action="${pageContext.request.contextPath}/mechanic/job-details">
                                    <input type="hidden" name="action" value="reportIssue">
                                    <input type="hidden" name="jobOrderId" value="<%= esc(selectedJobId) %>">
                                    <label class="small-note">Report issue</label>
                                    <textarea class="job-workspace-textarea small" name="issueNote" placeholder="Additional fault found, approval required, or job blocked reason." <%= jobLocked ? "disabled" : "" %>></textarea>
                                    <button type="submit" class="btn btn-danger" <%= jobLocked ? "disabled" : "" %>>Report Issue</button>
                                </form>
                                <form method="post" action="${pageContext.request.contextPath}/mechanic/job-details">
                                    <input type="hidden" name="action" value="quickNote">
                                    <input type="hidden" name="jobOrderId" value="<%= esc(selectedJobId) %>">
                                    <label class="small-note">Quick note</label>
                                    <textarea class="job-workspace-textarea small" name="frontDeskNote" placeholder="Short update back to front desk." <%= jobLocked ? "disabled" : "" %>></textarea>
                                    <button type="submit" class="btn btn-secondary" <%= jobLocked ? "disabled" : "" %>>Send Note</button>
                                </form>
                            </div>
                        </section>
                    </section>

                    <section class="job-workspace-complete-bar">
                        <div class="job-workspace-complete-note">Completing this job keeps the backend workflow intact and sends the work order forward using the existing system actions.</div>
                        <div class="job-workspace-complete-actions">
                            <a class="btn btn-secondary" href="${pageContext.request.contextPath}/mechanic/inventory?jobOrderId=<%= esc(selectedJobId) %>">Open Inventory</a>
                            <% if (!jobLocked) { %>
                            <form method="post" action="${pageContext.request.contextPath}/mechanic/job-details">
                                <input type="hidden" name="action" value="completeJob">
                                <input type="hidden" name="jobOrderId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                                <input type="hidden" name="serviceNotes" value="<%= esc(text(selectedJob.get("service_notes"), "")) %>">
                                <input type="hidden" name="laborCost" value="<%= esc(text(selectedJob.get("labor_cost"), "")) %>">
                                <button type="submit" class="btn btn-primary">Complete Job Order</button>
                            </form>
                            <% } else { %>
                            <span class="job-workspace-lock-note">Completed jobs cannot be modified further.</span>
                            <% } %>
                        </div>
                    </section>
                    <% } %>
                </div>
            </main>
        </div>
    </body>
</html>
