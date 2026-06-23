<%@page import="java.util.Collections"%>
<%@page import="java.util.List"%>
<%@page import="java.util.Map"%>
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
%>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 1) {
        response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
        return;
    }

    String pageMode = text(request.getAttribute("pageMode"), "create");
    boolean editMode = "edit".equalsIgnoreCase(pageMode);
    String partId = text(request.getAttribute("partId"), "");
    String errorMessage = text(request.getAttribute("errorMessage"), "");
    String formPartName = text(request.getAttribute("formPartName"), "");
    String formCategory = text(request.getAttribute("formCategory"), "");
    String formUnitPrice = String.valueOf(request.getAttribute("formUnitPrice") != null ? request.getAttribute("formUnitPrice") : "");
    String formQuantityOnHand = String.valueOf(request.getAttribute("formQuantityOnHand") != null ? request.getAttribute("formQuantityOnHand") : "");
    String formMinThreshold = String.valueOf(request.getAttribute("formMinThreshold") != null ? request.getAttribute("formMinThreshold") : "");
    String formSupplierId = String.valueOf(request.getAttribute("formSupplierId") != null ? request.getAttribute("formSupplierId") : "");
    List<String> partCategories = (List<String>) request.getAttribute("partCategories");
    List<Map<String, Object>> supplierOptions = (List<Map<String, Object>>) request.getAttribute("supplierOptions");
    if (partCategories == null) partCategories = Collections.emptyList();
    if (supplierOptions == null) supplierOptions = Collections.emptyList();
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title><%= editMode ? "Edit Inventory Item" : "Add Inventory Item" %> - Car2Fix</title>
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
                    <div class="nav-label">Supply Chain</div>
                    <ul class="admin-nav">
                        <li><a href="${pageContext.request.contextPath}/admin/inventory" class="active"><i class="fas fa-boxes-stacked"></i><span>Master Inventory</span></a></li>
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
                        <h1><%= editMode ? "Edit Inventory Item" : "Add Inventory Item" %></h1>
                        <p><%= editMode ? "Update a stocked part, supplier link, price, and reorder threshold." : "Create a new stocked part for workshop inventory tracking." %></p>
                    </div>
                    <div class="toolbar">
                        <a href="${pageContext.request.contextPath}/admin/inventory" class="btn-ghost"><i class="fas fa-arrow-left"></i> Back to inventory</a>
                    </div>
                </section>

                <% if (!errorMessage.isEmpty()) { %>
                <div class="flash error" style="margin-bottom:18px;"><%= esc(errorMessage) %></div>
                <% } %>

                <section class="form-card">
                    <form method="post" action="${pageContext.request.contextPath}<%= editMode ? "/admin/inventory/edit" : "/admin/inventory/new" %>">
                        <% if (editMode) { %>
                        <input type="hidden" name="partId" value="<%= esc(partId) %>">
                        <% } %>
                        <div class="form-grid">
                            <div class="field">
                                <label for="partName">Part Name</label>
                                <input id="partName" type="text" name="partName" value="<%= esc(formPartName) %>" placeholder="e.g. Cabin Air Filter">
                            </div>
                            <div class="field">
                                <label for="category">Category</label>
                                <input id="category" name="category" list="partCategoryList" value="<%= esc(formCategory) %>" placeholder="e.g. Filters">
                                <datalist id="partCategoryList">
                                    <% for (String category : partCategories) { %>
                                    <option value="<%= esc(category) %>"></option>
                                    <% } %>
                                </datalist>
                            </div>
                            <div class="field">
                                <label for="unitPrice">Unit Price (RM)</label>
                                <input id="unitPrice" type="number" min="0" step="0.01" name="unitPrice" value="<%= esc(formUnitPrice) %>" placeholder="0.00">
                            </div>
                            <div class="field">
                                <label for="quantityOnHand">Quantity On Hand</label>
                                <input id="quantityOnHand" type="number" min="0" step="1" name="quantityOnHand" value="<%= esc(formQuantityOnHand) %>" placeholder="0">
                            </div>
                            <div class="field">
                                <label for="minThreshold">Minimum Threshold</label>
                                <input id="minThreshold" type="number" min="0" step="1" name="minThreshold" value="<%= esc(formMinThreshold) %>" placeholder="0">
                            </div>
                            <div class="field">
                                <label for="supplierId">Supplier</label>
                                <select id="supplierId" name="supplierId">
                                    <option value="">No supplier linked</option>
                                    <% for (Map<String, Object> supplier : supplierOptions) { 
                                           String optionId = String.valueOf(supplier.get("supplier_id"));
                                    %>
                                    <option value="<%= esc(optionId) %>" <%= optionId.equals(formSupplierId) ? "selected" : "" %>>
                                        <%= esc(supplier.get("supplier_name")) %>
                                    </option>
                                    <% } %>
                                </select>
                            </div>
                        </div>
                        <div class="form-actions">
                            <a href="${pageContext.request.contextPath}/admin/inventory" class="btn-secondary">Cancel</a>
                            <button type="submit" class="btn-primary"><i class="fas <%= editMode ? "fa-save" : "fa-plus" %>"></i> <%= editMode ? "Save Changes" : "Create Part" %></button>
                        </div>
                    </form>
                </section>
            </main>
        </div>
    </body>
</html>
