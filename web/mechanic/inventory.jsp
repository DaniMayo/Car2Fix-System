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

    List<Map<String, Object>> allJobs = (List<Map<String, Object>>) request.getAttribute("allJobs");
    List<Map<String, Object>> lowInventory = (List<Map<String, Object>>) request.getAttribute("lowInventory");
    List<Map<String, Object>> partResults = (List<Map<String, Object>>) request.getAttribute("partResults");
    List<Map<String, Object>> selectedJobParts = (List<Map<String, Object>>) request.getAttribute("selectedJobParts");
    List<Map<String, Object>> partRequests = (List<Map<String, Object>>) request.getAttribute("partRequests");
    List<String> partCategories = (List<String>) request.getAttribute("partCategories");
    Map<String, Integer> stats = (Map<String, Integer>) request.getAttribute("stats");
    Map<String, Object> selectedJob = (Map<String, Object>) request.getAttribute("selectedJob");

    if (allJobs == null) allJobs = Collections.emptyList();
    if (lowInventory == null) lowInventory = Collections.emptyList();
    if (partResults == null) partResults = Collections.emptyList();
    if (selectedJobParts == null) selectedJobParts = Collections.emptyList();
    if (partRequests == null) partRequests = Collections.emptyList();
    if (partCategories == null) partCategories = Collections.emptyList();

    String selectedJobId = (String) request.getAttribute("selectedJobId");
    String partSearch = (String) request.getAttribute("partSearch");
    String stockFilter = (String) request.getAttribute("stockFilter");
    String successMessage = (String) request.getAttribute("successMessage");
    String errorMessage = (String) request.getAttribute("errorMessage");
    boolean jobLocked = selectedJob != null && "Completed".equals(String.valueOf(selectedJob.get("status")).trim());
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Inventory - Car2Fix Mechanic</title>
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
                    <li><a href="${pageContext.request.contextPath}/mechanic/inventory<%= selectedJobId != null ? "?jobOrderId=" + esc(selectedJobId) : "" %>" class="nav-link active"><i class="fas fa-box-open"></i><span>Inventory</span></a></li>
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
                <div class="topbar workspace-topbar">
                    <div>
                        <h2>Inventory</h2>
                        <p>Search stock, attach parts to a job order, and keep parts requests organized from one page.</p>
                    </div>
                    <div class="topbar-meta">
                        <div class="pill"><i class="fas fa-boxes-stacked"></i> <span><%= partResults.size() %> items shown</span></div>
                        <div class="pill"><i class="fas fa-briefcase"></i> <span><%= allJobs.size() %> assigned jobs</span></div>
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
                    <section class="card stat-card">
                        <div class="stat-label">Low Inventory</div>
                        <div class="stat-value"><%= lowInventory.size() %></div>
                        <div class="stat-foot"><span>Items below threshold</span><i class="fas fa-box-open"></i></div>
                    </section>
                </div>

                <section class="card panel workspace-card">
                    <div class="panel-header">
                        <div>
                            <div class="workspace-section-label">Inventory Controls</div>
                            <h3>Inventory Search</h3>
                            <p>Pick the job order first, then search available stock by part name, category, or stock level.</p>
                        </div>
                    </div>
                    <form method="get" action="${pageContext.request.contextPath}/mechanic/inventory" class="inventory-toolbar">
                        <select class="select" name="jobOrderId">
                            <option value="">Select job order</option>
                            <% for (Map<String, Object> job : allJobs) {
                                   String jobId = String.valueOf(job.get("job_order_id"));
                                   String selected = jobId.equals(selectedJobId) ? "selected" : "";
                            %>
                            <option value="<%= esc(jobId) %>" <%= selected %>><%= esc(jobId) %> - <%= esc(job.get("license_plate")) %> - <%= esc(job.get("service_type")) %></option>
                            <% } %>
                        </select>
                        <input class="control" type="text" name="partSearch" value="<%= esc(text(partSearch, "")) %>" placeholder="Search part name or category">
                        <select class="select" name="stockFilter">
                            <option value="" <%= stockFilter == null ? "selected" : "" %>>All stock levels</option>
                            <option value="available" <%= "available".equals(stockFilter) ? "selected" : "" %>>Available only</option>
                            <option value="low" <%= "low".equals(stockFilter) ? "selected" : "" %>>Low stock</option>
                            <option value="out" <%= "out".equals(stockFilter) ? "selected" : "" %>>Out of stock</option>
                        </select>
                        <button type="submit" class="btn btn-secondary"><i class="fas fa-filter"></i> Filter</button>
                        <a href="${pageContext.request.contextPath}/mechanic/inventory<%= selectedJobId != null ? "?jobOrderId=" + esc(selectedJobId) : "" %>" class="btn btn-secondary"><i class="fas fa-rotate-left"></i> Reset</a>
                    </form>
                </section>

                <div class="workspace-two-column inventory-workspace-grid">
                    <div>
                        <section class="card panel workspace-card">
                            <div class="panel-header">
                                <div>
                                    <div class="workspace-section-label">Active Work Order</div>
                                    <h3>Selected Job</h3>
                                    <p>Inventory usage will be posted to this work order.</p>
                                </div>
                                <% if (selectedJob != null) { %>
                                <div class="status-chip <%= statusClass(selectedJob.get("status")) %>"><%= esc(selectedJob.get("status")) %></div>
                                <% } %>
                            </div>

                            <% if (selectedJob == null) { %>
                            <div class="empty-state">Choose a job order above to start attaching inventory items.</div>
                            <% } else { %>
                            <% if (jobLocked) { %>
                            <div class="empty-state">This job is completed. Inventory changes are locked.</div>
                            <div style="height: 14px;"></div>
                            <% } %>
                            <div class="info-grid">
                                <div class="info-box">
                                    <h4>Work Order</h4>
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
                                        <div><strong>Phone:</strong> <%= esc(text(selectedJob.get("phone_number"), "-")) %></div>
                                        <div><strong>Vehicle:</strong> <%= esc(selectedJob.get("brand_model")) %></div>
                                        <div><strong>Plate:</strong> <%= esc(selectedJob.get("license_plate")) %></div>
                                    </div>
                                </div>
                            </div>
                            <div style="height: 14px;"></div>
                            <div class="button-row">
                                <a href="${pageContext.request.contextPath}/mechanic/job-details?jobOrderId=<%= esc(selectedJob.get("job_order_id")) %>" class="btn btn-primary"><i class="fas fa-file-lines"></i> Open Job Details</a>
                            </div>
                            <% } %>
                        </section>

                        <section class="card panel workspace-card">
                            <div class="panel-header">
                                <div>
                                    <div class="workspace-section-label">Used Components</div>
                                    <h3>Parts Used For This Job</h3>
                                    <p>Current inventory already consumed by the selected work order.</p>
                                </div>
                            </div>

                            <div class="parts-grid">
                                <% if (selectedJobParts.isEmpty()) { %>
                                <div class="empty-state">No inventory has been added to this job yet.</div>
                                <% } else {
                                       for (Map<String, Object> part : selectedJobParts) { %>
                                <div class="part-item">
                                    <div class="part-head">
                                        <div>
                                            <strong><%= esc(part.get("part_name")) %></strong>
                                            <div class="subtle"><%= esc(text(part.get("category"), "General")) %></div>
                                        </div>
                                        <div class="subtle">Qty used: <strong><%= esc(part.get("qty_used")) %></strong></div>
                                    </div>
                                    <div class="job-meta">
                                        <span>Unit price: RM <%= money(part.get("unit_price")) %></span>
                                        <span>Subtotal: RM <%= money(part.get("subtotal")) %></span>
                                    </div>
                                    <div style="height: 12px;"></div>
                                    <div class="inventory-inline-grid">
                                        <form method="post" action="${pageContext.request.contextPath}/mechanic/inventory" class="inventory-action-row">
                                            <input type="hidden" name="action" value="updateJobPart">
                                            <input type="hidden" name="jobOrderId" value="<%= esc(selectedJobId) %>">
                                            <input type="hidden" name="partId" value="<%= esc(part.get("part_id")) %>">
                                            <input type="hidden" name="partSearch" value="<%= esc(text(partSearch, "")) %>">
                                            <input type="hidden" name="stockFilter" value="<%= esc(text(stockFilter, "")) %>">
                                            <input class="control quantity-control" type="number" name="quantity" min="1" value="<%= esc(part.get("qty_used")) %>" required <%= jobLocked ? "disabled" : "" %>>
                                            <button type="submit" class="btn btn-secondary" <%= jobLocked ? "disabled" : "" %>><i class="fas fa-pen"></i> Update Qty</button>
                                        </form>
                                        <form method="post" action="${pageContext.request.contextPath}/mechanic/inventory">
                                            <input type="hidden" name="action" value="removeJobPart">
                                            <input type="hidden" name="jobOrderId" value="<%= esc(selectedJobId) %>">
                                            <input type="hidden" name="partId" value="<%= esc(part.get("part_id")) %>">
                                            <input type="hidden" name="partSearch" value="<%= esc(text(partSearch, "")) %>">
                                            <input type="hidden" name="stockFilter" value="<%= esc(text(stockFilter, "")) %>">
                                            <button type="submit" class="btn btn-danger" <%= jobLocked ? "disabled" : "" %>><i class="fas fa-trash"></i> Remove</button>
                                        </form>
                                    </div>
                                </div>
                                <%     }
                                   } %>
                            </div>
                        </section>

                        <section class="card panel workspace-card">
                            <div class="panel-header">
                                <div>
                                    <div class="workspace-section-label">Stock Requests</div>
                                    <h3>Inventory Requests</h3>
                                    <p>Request unavailable items from front desk when stock does not meet the job needs.</p>
                                </div>
                            </div>

                            <% if (selectedJob != null) { %>
                            <% if (jobLocked) { %>
                            <div class="empty-state">This completed job can no longer submit inventory requests.</div>
                            <div style="height: 18px;"></div>
                            <% } %>
                            <form method="post" action="${pageContext.request.contextPath}/mechanic/inventory">
                                <input type="hidden" name="action" value="requestPart">
                                <input type="hidden" name="jobOrderId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                                <input type="hidden" name="partSearch" value="<%= esc(text(partSearch, "")) %>">
                                <input type="hidden" name="stockFilter" value="<%= esc(text(stockFilter, "")) %>">
                                <div class="split-grid">
                                    <div>
                                        <label class="small-note">Low-stock part</label>
                                        <select class="select" id="requestPartId" name="requestPartId" required <%= jobLocked ? "disabled" : "" %>>
                                            <option value="">Choose a part</option>
                                            <% for (Map<String, Object> item : lowInventory) { %>
                                            <option value="<%= esc(item.get("part_id")) %>" data-category="<%= esc(text(item.get("category"), "General")) %>">
                                                <%= esc(item.get("part_name")) %>
                                            </option>
                                            <% } %>
                                            <option value="OTHER">Other (Not in database)</option>
                                        </select>
                                    </div>
                                </div>
                                <div style="height: 12px;"></div>
                                <div class="split-grid">
                                    <div id="customPartNameWrap" style="display: none;">
                                        <label class="small-note">Other part name</label>
                                        <input class="control" type="text" id="customPartName" name="customPartName" placeholder="Enter part name" <%= jobLocked ? "disabled" : "" %>>
                                    </div>
                                    <div>
                                        <label class="small-note">Category</label>
                                        <select class="select" id="customCategory" name="customCategory" <%= jobLocked ? "disabled" : "" %>>
                                            <option value="">Choose category</option>
                                            <% for (String category : partCategories) { %>
                                            <option value="<%= esc(category) %>"><%= esc(category) %></option>
                                            <% } %>
                                        </select>
                                    </div>
                                </div>
                                <div style="height: 12px;"></div>
                                <div class="split-grid">
                                    <div>
                                        <label class="small-note">Quantity needed</label>
                                        <input class="control" type="number" min="1" name="requestQuantity" value="1" required <%= jobLocked ? "disabled" : "" %>>
                                    </div>
                                    <div>
                                        <label class="small-note">Reason</label>
                                        <input class="control" type="text" name="requestReason" placeholder="Why the part is needed" <%= jobLocked ? "disabled" : "" %>>
                                    </div>
                                </div>
                                <div style="height: 14px;"></div>
                                <button type="submit" class="btn btn-warning" <%= jobLocked ? "disabled" : "" %>><i class="fas fa-paper-plane"></i> Request Inventory</button>
                            </form>
                            <% } else { %>
                            <div class="empty-state">Select a job order before sending an inventory request.</div>
                            <% } %>

                            <div style="height: 18px;"></div>

                            <div class="history-list">
                                <% if (partRequests.isEmpty()) { %>
                                <div class="empty-state">No inventory requests for this job yet.</div>
                                <% } else {
                                       for (Map<String, Object> requestRow : partRequests) { %>
                                <div class="history-item">
                                    <strong><%= esc(requestRow.get("part_name")) %></strong>
                                    <div class="subtle"><%= esc(text(requestRow.get("category"), "General")) %> - Qty <%= esc(requestRow.get("quantity_requested")) %></div>
                                    <div class="subtle"><%= esc(text(requestRow.get("request_reason"), "No reason provided")) %></div>
                                    <div class="subtle">Requested by <%= esc(text(requestRow.get("requested_by_name"), "Unknown")) %> on <%= esc(requestRow.get("requested_at")) %></div>
                                </div>
                                <%     }
                                   } %>
                            </div>
                        </section>
                    </div>

                    <div>
                        <section class="card panel workspace-card">
                            <div class="panel-header">
                                <div>
                                    <div class="workspace-section-label">Available Stock</div>
                                    <h3>Available Stock</h3>
                                    <p>Search results show current stock, price, and how much can be used on the selected job.</p>
                                </div>
                            </div>

                            <div class="inventory-list">
                                <% if (partResults.isEmpty()) { %>
                                <div class="empty-state">No inventory items matched that search.</div>
                                <% } else {
                                       for (Map<String, Object> part : partResults) {
                                           int stockQty = 0;
                                           Object stockValue = part.get("quantity_on_hand");
                                           if (stockValue instanceof Number) {
                                               stockQty = ((Number) stockValue).intValue();
                                           } else if (stockValue != null) {
                                               try {
                                                   stockQty = Integer.parseInt(String.valueOf(stockValue));
                                               } catch (NumberFormatException ex) {
                                                   stockQty = 0;
                                               }
                                           }
                                %>
                                <div class="inventory-item">
                                    <div class="inventory-head">
                                        <div>
                                            <strong><%= esc(part.get("part_name")) %></strong>
                                            <div class="subtle"><%= esc(text(part.get("category"), "General")) %></div>
                                        </div>
                                        <div class="inventory-stock <%= stockQty <= 0 ? "stock-empty" : stockQty <= 3 ? "stock-low" : "stock-ok" %>">
                                            <%= stockQty <= 0 ? "Out of stock" : stockQty + " in stock" %>
                                        </div>
                                    </div>
                                    <div class="job-meta">
                                        <span>Unit price: RM <%= money(part.get("unit_price")) %></span>
                                        <span>Category: <%= esc(text(part.get("category"), "General")) %></span>
                                        <span>Stock: <%= esc(part.get("quantity_on_hand")) %></span>
                                        <span>Min threshold: <%= esc(part.get("min_threshold")) %></span>
                                    </div>
                                    <div style="height: 12px;"></div>
                                    <% if (selectedJob == null) { %>
                                    <div class="empty-state">Select a job order to add this item.</div>
                                    <% } else { %>
                                    <% if (jobLocked) { %>
                                    <div class="empty-state">This completed job cannot add more parts.</div>
                                    <% } else { %>
                                    <form method="post" action="${pageContext.request.contextPath}/mechanic/inventory" class="inventory-action-row">
                                        <input type="hidden" name="action" value="addPart">
                                        <input type="hidden" name="jobOrderId" value="<%= esc(selectedJob.get("job_order_id")) %>">
                                        <input type="hidden" name="partId" value="<%= esc(part.get("part_id")) %>">
                                        <input type="hidden" name="partSearch" value="<%= esc(text(partSearch, "")) %>">
                                        <input type="hidden" name="stockFilter" value="<%= esc(text(stockFilter, "")) %>">
                                        <input class="control quantity-control" type="number" name="quantity" min="1" max="<%= stockQty > 0 ? stockQty : 1 %>" value="1" required>
                                        <button type="submit" class="btn btn-primary" <%= stockQty <= 0 ? "disabled" : "" %>><i class="fas fa-plus"></i> Add to Job</button>
                                    </form>
                                    <% } %>
                                    <% } %>
                                </div>
                                <%     }
                                   } %>
                            </div>
                        </section>

                        <section class="card panel workspace-card">
                            <div class="panel-header">
                                <div>
                                    <div class="workspace-section-label">Alerts</div>
                                    <h3>Low Inventory Alerts</h3>
                                    <p>Items already below minimum threshold so the workshop can restock proactively.</p>
                                </div>
                            </div>

                            <div class="history-list">
                                <% if (lowInventory.isEmpty()) { %>
                                <div class="empty-state">No low inventory alerts right now.</div>
                                <% } else {
                                       for (Map<String, Object> item : lowInventory) { %>
                                <div class="history-item">
                                    <strong><%= esc(item.get("part_name")) %></strong>
                                    <div class="subtle"><%= esc(text(item.get("category"), "General")) %></div>
                                    <div class="job-meta">
                                        <span>Stock: <%= esc(item.get("quantity_on_hand")) %></span>
                                        <span>Minimum: <%= esc(item.get("min_threshold")) %></span>
                                        <span>Unit price: RM <%= money(item.get("unit_price")) %></span>
                                    </div>
                                </div>
                                <%     }
                                   } %>
                            </div>
                        </section>
                    </div>
                </div>
            </main>
        </div>
        <script>
            (function () {
                var partSelect = document.getElementById('requestPartId');
                var customPartWrap = document.getElementById('customPartNameWrap');
                var customPartInput = document.getElementById('customPartName');
                var categorySelect = document.getElementById('customCategory');

                if (!partSelect || !customPartWrap || !customPartInput || !categorySelect) {
                    return;
                }

                function syncRequestFields() {
                    var selectedOption = partSelect.options[partSelect.selectedIndex];
                    var selectedValue = partSelect.value;
                    var selectedCategory = selectedOption ? (selectedOption.getAttribute('data-category') || '') : '';
                    var isOther = selectedValue === 'OTHER';
                    var hasDbPart = selectedValue !== '' && !isOther;

                    customPartWrap.style.display = isOther ? 'block' : 'none';
                    customPartInput.required = isOther;
                    customPartInput.disabled = !isOther;

                    categorySelect.disabled = hasDbPart;
                    categorySelect.required = isOther;

                    if (hasDbPart) {
                        categorySelect.value = selectedCategory;
                    } else if (!isOther) {
                        categorySelect.value = '';
                    }
                }

                partSelect.addEventListener('change', syncRequestFields);
                syncRequestFields();
            })();
        </script>
    </body>
</html>
