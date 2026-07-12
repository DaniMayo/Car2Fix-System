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

    String generatedPassword = text(request.getAttribute("generatedPassword"), "");
    String errorMessage = (String) request.getAttribute("errorMessage");
    String formFullName = text(request.getAttribute("formFullName"), "");
    String formUsername = text(request.getAttribute("formUsername"), "");
    String formPhoneNumber = text(request.getAttribute("formPhoneNumber"), "");
    String formAddress = text(request.getAttribute("formAddress"), "");
    String formRole = text(request.getAttribute("formRole"), "frontdesk");
    String pageMode = text(request.getAttribute("pageMode"), "create");
    String staffId = text(request.getAttribute("staffId"), "");
    boolean editMode = "edit".equalsIgnoreCase(pageMode);
    boolean staffActive = Boolean.TRUE.equals(request.getAttribute("staffActive"));
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title><%= editMode ? "Edit Staff" : "Add New Staff" %> - Car2Fix</title>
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
                    <div class="nav-label">Management</div>
                    <ul class="admin-nav">
                        <li><a href="${pageContext.request.contextPath}/admin/staff" class="active"><i class="fas fa-users-gear"></i><span>Staff Access</span></a></li>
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
                        <h1><%= editMode ? "Edit Staff" : "Add New Staff" %></h1>
                        <p><%= editMode ? "Update role, contact details, login ID, and optionally replace the current password." : "Create a real workshop account and store the initial password as a secure hash in the database." %></p>
                    </div>
                    <div class="toolbar">
                        <a href="${pageContext.request.contextPath}/admin/staff" class="btn-ghost"><i class="fas fa-arrow-left"></i> Back to staff</a>
                    </div>
                </section>

                <% if (errorMessage != null && !errorMessage.trim().isEmpty()) { %>
                <div class="flash error" style="margin-bottom:18px;"><%= esc(errorMessage) %></div>
                <% } %>

                <section class="form-card">
                    <form method="post" action="${pageContext.request.contextPath}<%= editMode ? "/admin/staff/edit" : "/admin/staff/new" %>">
                        <% if (editMode) { %>
                        <input type="hidden" name="staffId" value="<%= esc(staffId) %>">
                        <% } %>
                        <div class="form-grid">
                            <div class="field">
                                <label for="fullName">Full Name</label>
                                <input id="fullName" type="text" name="fullName" value="<%= esc(formFullName) %>" placeholder="e.g. Sarah Connor">
                            </div>
                            <div class="field">
                                <label for="username">Login ID</label>
                                <input id="username" type="text" name="username" value="<%= esc(formUsername) %>" placeholder="staff@car2fix.com">
                            </div>
                            <div class="field">
                                <label for="phoneNumber">Phone</label>
                                <input id="phoneNumber" type="text" name="phoneNumber" value="<%= esc(formPhoneNumber) %>" placeholder="e.g. 012-3456789">
                            </div>
                            <div class="field">
                                <label for="address">Address</label>
                                <input id="address" type="text" name="address" value="<%= esc(formAddress) %>" placeholder="Street, city, postcode">
                            </div>
                            <div class="field-wide">
                                <label>Role / Access Level</label>
                                <div class="role-grid">
                                    <label class="role-card">
                                        <input type="radio" name="role" value="frontdesk" <%= "frontdesk".equalsIgnoreCase(formRole) ? "checked" : "" %>>
                                        <span><i class="fas fa-headset"></i> Front Desk</span>
                                    </label>
                                    <label class="role-card">
                                        <input type="radio" name="role" value="mechanic" <%= "mechanic".equalsIgnoreCase(formRole) ? "checked" : "" %>>
                                        <span><i class="fas fa-screwdriver-wrench"></i> Mechanic</span>
                                    </label>
                                    <label class="role-card">
                                        <input type="radio" name="role" value="admin" <%= "admin".equalsIgnoreCase(formRole) ? "checked" : "" %>>
                                        <span><i class="fas fa-user-shield"></i> Admin</span>
                                    </label>
                                </div>
                            </div>
                            <div class="field-wide">
                                <label for="initialPassword"><%= editMode ? "New Password" : "Initial Password" %></label>
                                <input id="initialPassword" type="text" name="initialPassword" value="<%= esc(generatedPassword) %>" placeholder="<%= editMode ? "Leave blank to keep the current password" : "" %>">
                                <% if (editMode) { %>
                                <div class="muted" style="margin-top: 6px;">Current status: <strong><%= staffActive ? "Active" : "Inactive" %></strong></div>
                                <% } %>
                            </div>
                        </div>
                        <div class="form-actions">
                            <a href="${pageContext.request.contextPath}/admin/staff" class="btn-secondary">Cancel</a>
                            <button type="submit" class="btn-primary"><i class="fas <%= editMode ? "fa-save" : "fa-user-plus" %>"></i> <%= editMode ? "Save Changes" : "Create Account" %></button>
                        </div>
                    </form>
                </section>
            </main>
        </div>
    </body>
</html>
