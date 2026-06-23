<%@page import="java.util.Collections"%>
<%@page import="java.util.List"%>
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
    String serviceId = text(request.getAttribute("serviceId"), "");
    String errorMessage = text(request.getAttribute("errorMessage"), "");
    String formServiceName = text(request.getAttribute("formServiceName"), "");
    String formCategory = text(request.getAttribute("formCategory"), "");
    String formDescription = text(request.getAttribute("formDescription"), "");
    String formBasePrice = String.valueOf(request.getAttribute("formBasePrice") != null ? request.getAttribute("formBasePrice") : "");
    List<String> serviceCategories = (List<String>) request.getAttribute("serviceCategories");
    if (serviceCategories == null) {
        serviceCategories = Collections.emptyList();
    }
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title><%= editMode ? "Edit Service" : "Add Service" %> - Car2Fix</title>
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
                    <div class="nav-label">Operations</div>
                    <ul class="admin-nav">
                        <li><a href="${pageContext.request.contextPath}/admin/services" class="active"><i class="fas fa-screwdriver-wrench"></i><span>Services</span></a></li>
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
                        <h1><%= editMode ? "Edit Service" : "Add Service" %></h1>
                        <p><%= editMode ? "Update an existing service in the workshop catalog." : "Create a new service offering for bookings and workshop operations." %></p>
                    </div>
                    <div class="toolbar">
                        <a href="${pageContext.request.contextPath}/admin/services" class="btn-ghost"><i class="fas fa-arrow-left"></i> Back to services</a>
                    </div>
                </section>

                <% if (!errorMessage.isEmpty()) { %>
                <div class="flash error" style="margin-bottom:18px;"><%= esc(errorMessage) %></div>
                <% } %>

                <section class="form-card">
                    <form method="post" action="${pageContext.request.contextPath}<%= editMode ? "/admin/services/edit" : "/admin/services/new" %>">
                        <% if (editMode) { %>
                        <input type="hidden" name="serviceId" value="<%= esc(serviceId) %>">
                        <% } %>
                        <div class="form-grid">
                            <div class="field">
                                <label for="serviceName">Service Name</label>
                                <input id="serviceName" type="text" name="serviceName" value="<%= esc(formServiceName) %>" placeholder="e.g. Brake Inspection">
                            </div>
                            <div class="field">
                                <label for="basePrice">Base Price (RM)</label>
                                <input id="basePrice" type="number" min="0" step="0.01" name="basePrice" value="<%= esc(formBasePrice) %>" placeholder="0.00">
                            </div>
                            <div class="field-wide">
                                <label for="category">Category</label>
                                <input id="category" name="category" list="serviceCategoryList" value="<%= esc(formCategory) %>" placeholder="e.g. Diagnostics">
                                <datalist id="serviceCategoryList">
                                    <% for (String category : serviceCategories) { %>
                                    <option value="<%= esc(category) %>"></option>
                                    <% } %>
                                </datalist>
                            </div>
                            <div class="field-wide">
                                <label for="description">Description</label>
                                <textarea id="description" name="description" rows="5" placeholder="Explain what this service includes."><%= esc(formDescription) %></textarea>
                            </div>
                        </div>
                        <div class="form-actions">
                            <a href="${pageContext.request.contextPath}/admin/services" class="btn-secondary">Cancel</a>
                            <button type="submit" class="btn-primary"><i class="fas <%= editMode ? "fa-save" : "fa-plus" %>"></i> <%= editMode ? "Save Changes" : "Create Service" %></button>
                        </div>
                    </form>
                </section>
            </main>
        </div>
    </body>
</html>
