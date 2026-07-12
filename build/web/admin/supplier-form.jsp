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
    String supplierId = text(request.getAttribute("supplierId"), "");
    String errorMessage = text(request.getAttribute("errorMessage"), "");
    String formSupplierName = text(request.getAttribute("formSupplierName"), "");
    String formSupplierContactInfo = text(request.getAttribute("formSupplierContactInfo"), "");
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title><%= editMode ? "Edit Supplier" : "Add Supplier" %> - Car2Fix</title>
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
                        <li><a href="${pageContext.request.contextPath}/admin/suppliers" class="active"><i class="fas fa-truck-field"></i><span>Suppliers</span></a></li>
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
                        <h1><%= editMode ? "Edit Supplier" : "Add Supplier" %></h1>
                        <p><%= editMode ? "Update an existing supplier record used by inventory." : "Create a supplier record that can be linked to inventory items." %></p>
                    </div>
                    <div class="toolbar">
                        <a href="${pageContext.request.contextPath}/admin/suppliers" class="btn-ghost"><i class="fas fa-arrow-left"></i> Back to suppliers</a>
                    </div>
                </section>

                <% if (!errorMessage.isEmpty()) { %>
                <div class="flash error" style="margin-bottom:18px;"><%= esc(errorMessage) %></div>
                <% } %>

                <section class="form-card">
                    <form method="post" action="${pageContext.request.contextPath}<%= editMode ? "/admin/suppliers/edit" : "/admin/suppliers/new" %>">
                        <% if (editMode) { %>
                        <input type="hidden" name="supplierId" value="<%= esc(supplierId) %>">
                        <% } %>
                        <div class="form-grid">
                            <div class="field-wide">
                                <label for="supplierName">Supplier Name</label>
                                <input id="supplierName" type="text" name="supplierName" value="<%= esc(formSupplierName) %>" placeholder="e.g. Auto Parts Distributors Sdn Bhd">
                            </div>
                            <div class="field-wide">
                                <label for="supplierContactInfo">Contact Information</label>
                                <textarea id="supplierContactInfo" name="supplierContactInfo" rows="6" placeholder="Phone, email, address, or account notes"><%= esc(formSupplierContactInfo) %></textarea>
                            </div>
                        </div>
                        <div class="form-actions">
                            <a href="${pageContext.request.contextPath}/admin/suppliers" class="btn-secondary">Cancel</a>
                            <button type="submit" class="btn-primary"><i class="fas <%= editMode ? "fa-save" : "fa-plus" %>"></i> <%= editMode ? "Save Changes" : "Create Supplier" %></button>
                        </div>
                    </form>
                </section>
            </main>
        </div>
    </body>
</html>
