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
%>
<%
    User user = (User) session.getAttribute("user");
    if (user == null || (user.getRoleId() != 2 && user.getRoleId() != 4)) {
        response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
        return;
    }

    User profileUser = (User) request.getAttribute("profileUser");
    if (profileUser == null) {
        profileUser = user;
    }

    boolean mechanicView = user.getRoleId() == 4;
    String phoneValue = request.getAttribute("phoneNumberValue") != null
            ? String.valueOf(request.getAttribute("phoneNumberValue"))
            : (profileUser.getPhoneNumber() != null ? profileUser.getPhoneNumber() : "");
    String successMessage = (String) session.getAttribute("successMessage");
    String errorMessage = (String) request.getAttribute("errorMessage");
    if (errorMessage == null) {
        errorMessage = (String) session.getAttribute("errorMessage");
    }
    String passwordSuccess = (String) session.getAttribute("passwordSuccess");
    String passwordError = (String) request.getAttribute("passwordError");
    if (passwordError == null) {
        passwordError = (String) session.getAttribute("passwordError");
    }
    session.removeAttribute("successMessage");
    session.removeAttribute("errorMessage");
    session.removeAttribute("passwordSuccess");
    session.removeAttribute("passwordError");
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Manage Profile - Car2Fix</title>
        <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
        <% if (mechanicView) { %>
        <link rel="stylesheet" href="${pageContext.request.contextPath}/mechanic/mechanic-ui.css?v=20260702-profile">
        <% } else { %>
        <link rel="stylesheet" href="${pageContext.request.contextPath}/staff/css/frontdesk-style.css?v=20260702-profile">
        <% } %>
    </head>
    <body>
        <% if (mechanicView) { %>
        <div class="layout">
            <aside class="sidebar">
                <div class="brand">
                    <h1><i class="fas fa-tools"></i> Car2Fix</h1>
                    <p>Mechanic workspace</p>
                </div>

                <ul class="nav-list">
                    <li><a href="${pageContext.request.contextPath}/mechanic/dashboard" class="nav-link"><i class="fas fa-gauge-high"></i><span>Dashboard</span></a></li>
                    <li><a href="${pageContext.request.contextPath}/mechanic/jobs" class="nav-link"><i class="fas fa-clipboard-list"></i><span>My Jobs</span></a></li>
                    <li><a href="${pageContext.request.contextPath}/mechanic/inventory" class="nav-link"><i class="fas fa-box-open"></i><span>Inventory</span></a></li>
                    <li><a href="${pageContext.request.contextPath}/mechanic/vehicle-history" class="nav-link"><i class="fas fa-clock-rotate-left"></i><span>Vehicle History</span></a></li>
                    <li><a href="${pageContext.request.contextPath}/staff/profile" class="nav-link active"><i class="fas fa-user-gear"></i><span>Manage Profile</span></a></li>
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
                <div class="staff-profile-page">
                    <div class="topbar">
                        <div>
                            <h2>Manage Profile</h2>
                            <p>Update your phone number and password only.</p>
                        </div>
                    </div>
        <% } else { %>
        <div class="sidebar">
            <div class="sidebar-header">
                <h2>Car2Fix</h2>
                <p>Front Desk</p>
            </div>

            <ul class="sidebar-nav">
                <li><a href="${pageContext.request.contextPath}/staff/dashboard.jsp"><i class="fas fa-home"></i><span>Dashboard</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/bookings.jsp"><i class="fas fa-calendar-check"></i><span>Bookings</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/joborders.jsp"><i class="fas fa-tools"></i><span>Job Orders</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/customers.jsp"><i class="fas fa-users"></i><span>Customers</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/payments.jsp"><i class="fas fa-credit-card"></i><span>Payments</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/profile" class="active"><i class="fas fa-user-gear"></i><span>Manage Profile</span></a></li>
            </ul>

            <%@ include file="includes/sidebar-footer.jspf" %>
        </div>

        <div class="main-content">
            <div class="content-header">
                <div>
                    <h1>Manage Profile</h1>
                    <p style="margin-top: 8px; color: #64748b;">Update your phone number and password only.</p>
                </div>
            </div>

            <div class="staff-profile-page">
        <% } %>

                    <% if (successMessage != null) { %>
                    <div class="alert alert-success"><i class="fas fa-circle-check"></i> <%= esc(successMessage) %></div>
                    <% } %>
                    <% if (errorMessage != null) { %>
                    <div class="alert alert-error"><i class="fas fa-circle-exclamation"></i> <%= esc(errorMessage) %></div>
                    <% } %>
                    <% if (passwordSuccess != null) { %>
                    <div class="alert alert-success"><i class="fas fa-circle-check"></i> <%= esc(passwordSuccess) %></div>
                    <% } %>
                    <% if (passwordError != null) { %>
                    <div class="alert alert-error"><i class="fas fa-circle-exclamation"></i> <%= esc(passwordError) %></div>
                    <% } %>

                    <div class="staff-profile-grid">
                        <section class="card profile-card">
                            <div class="profile-card-header">
                                <div>
                                    <h3>Profile Details</h3>
                                    <p>Only phone number can be updated.</p>
                                </div>
                            </div>

                            <div class="profile-readonly-grid">
                                <div class="profile-readonly-item">
                                    <span>Full Name</span>
                                    <strong><%= esc(profileUser.getFullName()) %></strong>
                                </div>
                                <div class="profile-readonly-item">
                                    <span>Username</span>
                                    <strong><%= esc(profileUser.getUsername()) %></strong>
                                </div>
                                <div class="profile-readonly-item">
                                    <span>Role</span>
                                    <strong><%= esc(profileUser.getRoleName()) %></strong>
                                </div>
                            </div>

                            <form method="post" action="${pageContext.request.contextPath}/staff/profile" class="profile-form">
                                <input type="hidden" name="action" value="updatePhone">
                                <label for="phoneNumber">Phone Number</label>
                                <input type="text" id="phoneNumber" name="phoneNumber" value="<%= esc(phoneValue) %>" maxlength="20" placeholder="Enter phone number">
                                <div class="profile-hint">Accepted characters: numbers, spaces, <code>+</code>, and <code>-</code>.</div>
                                <button type="submit" class="btn btn-primary">
                                    <i class="fas fa-save"></i> Update Phone Number
                                </button>
                            </form>
                        </section>

                        <section class="card profile-card">
                            <div class="profile-card-header">
                                <div>
                                    <h3>Change Password</h3>
                                    <p>Use your current password to set a new one.</p>
                                </div>
                            </div>

                            <form method="post" action="${pageContext.request.contextPath}/staff/profile" class="profile-form">
                                <input type="hidden" name="action" value="changePassword">

                                <label for="currentPassword">Current Password</label>
                                <input type="password" id="currentPassword" name="currentPassword" required>

                                <label for="newPassword">New Password</label>
                                <input type="password" id="newPassword" name="newPassword" required>

                                <label for="confirmPassword">Confirm New Password</label>
                                <input type="password" id="confirmPassword" name="confirmPassword" required>

                                <div class="profile-hint">Password must be at least 6 characters long.</div>

                                <button type="submit" class="btn btn-primary">
                                    <i class="fas fa-key"></i> Change Password
                                </button>
                            </form>
                        </section>
                    </div>
                </div>
        <% if (mechanicView) { %>
            </main>
        </div>
        <% } else { %>
        </div>
        <% } %>
    </body>
</html>
