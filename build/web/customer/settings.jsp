<%@ page import="model.User" %>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 3) {
        response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
        return;
    }
    
    String errorMessage = (String) session.getAttribute("errorMessage");
    String successMessage = (String) session.getAttribute("successMessage");
    String passwordError = (String) session.getAttribute("passwordError");
    String passwordSuccess = (String) session.getAttribute("passwordSuccess");
    Integer vehicleCount = (Integer) request.getAttribute("vehicleCount");
    Integer bookingCount = (Integer) request.getAttribute("bookingCount");
    Integer completedCount = (Integer) request.getAttribute("completedCount");
    Integer pendingCount = (Integer) request.getAttribute("pendingCount");
    String fullNameValue = (String) request.getAttribute("fullNameValue");
    String phoneNumberValue = (String) request.getAttribute("phoneNumberValue");
    String addressValue = (String) request.getAttribute("addressValue");
    
    if (request.getAttribute("errorMessage") != null) {
        errorMessage = (String) request.getAttribute("errorMessage");
    }
    if (request.getAttribute("passwordError") != null) {
        passwordError = (String) request.getAttribute("passwordError");
    }
    
    // Clear messages after displaying
    session.removeAttribute("errorMessage");
    session.removeAttribute("successMessage");
    session.removeAttribute("passwordError");
    session.removeAttribute("passwordSuccess");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Account Settings - Car2Fix</title>
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Oxygen, Ubuntu, sans-serif;
        }
        
        body {
            display: flex;
            background: #f8f9fa;
            color: #333;
        }
        
        /* ========== SIDEBAR STYLES (Synced with Dashboard) ========== */
        .sidebar {
            width: 250px;
            background: #1a1a2e;
            color: white;
            height: 100vh;
            position: fixed;
            padding: 30px 0;
            transition: all 0.3s;
            z-index: 1000;
        }
        
        .logo {
            text-align: center;
            margin-bottom: 40px;
            padding: 0 20px;
        }
        
        .logo h1 {
            font-size: 24px;
            color: #4e54c8;
            display: flex;
            align-items: center;
            justify-content: center;
            gap: 10px;
        }
        
        .nav-menu {
            list-style: none;
            padding: 0 20px;
        }
        
        .nav-item {
            margin-bottom: 10px;
        }
        
        .nav-link {
            display: flex;
            align-items: center;
            gap: 12px;
            padding: 14px 16px;
            color: #b0b3b8;
            text-decoration: none;
            border-radius: 8px;
            transition: all 0.3s;
        }
        
        .nav-link:hover, .nav-link.active {
            background: #4e54c8;
            color: white;
        }
        
        .nav-link i {
            width: 20px;
            text-align: center;
        }
        
        .user-profile {
            position: absolute;
            bottom: 30px;
            left: 0;
            right: 0;
            padding: 20px;
            border-top: 1px solid #2d3748;
            text-align: center;
        }
        
        /* Main Content Styles */
        .main-content {
            flex: 1;
            margin-left: 250px;
            padding: 30px;
            min-height: 100vh;
        }
        
        .header {
            display: flex;
            justify-content: space-between;
            align-items: center;
            margin-bottom: 30px;
        }
        
        .header h2 {
            font-size: 28px;
            font-weight: 600;
            color: #1a1a2e;
        }
        
        .back-btn {
            background: none;
            border: 1px solid #4e54c8;
            color: #4e54c8;
            padding: 10px 20px;
            border-radius: 6px;
            cursor: pointer;
            text-decoration: none;
            display: flex;
            align-items: center;
            gap: 8px;
            font-size: 14px;
            transition: all 0.3s;
        }
        
        .back-btn:hover {
            background: #4e54c8;
            color: white;
        }
        
        /* Settings Container */
        .settings-container {
            max-width: 1000px;
            margin: 0 auto;
        }
        
        /* Profile Header */
        .profile-header {
            display: flex;
            align-items: center;
            gap: 20px;
            margin-bottom: 40px;
            padding: 25px;
            background: white;
            border-radius: 12px;
            box-shadow: 0 4px 12px rgba(0,0,0,0.05);
        }
        
        .profile-avatar-large {
            width: 80px;
            height: 80px;
            background: linear-gradient(135deg, #4e54c8 0%, #8f94fb 100%);
            border-radius: 50%;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 32px;
            color: white;
        }
        
        .profile-info h3 {
            font-size: 20px;
            color: #1a1a2e;
            margin-bottom: 5px;
        }
        
        .profile-info p {
            color: #666;
            font-size: 14px;
        }
        
        .member-since {
            color: #888;
            font-size: 13px;
            margin-top: 5px;
        }
        
        /* Settings Cards */
        .settings-grid {
            display: grid;
            grid-template-columns: 1fr;
            gap: 30px;
        }
        
        .settings-card {
            background: white;
            border-radius: 12px;
            padding: 30px;
            box-shadow: 0 4px 12px rgba(0,0,0,0.05);
        }
        
        .card-header {
            display: flex;
            align-items: center;
            gap: 12px;
            margin-bottom: 25px;
            padding-bottom: 15px;
            border-bottom: 1px solid #e2e8f0;
        }
        
        .card-header i {
            font-size: 20px;
            color: #4e54c8;
        }
        
        .card-header h3 {
            font-size: 18px;
            color: #1a1a2e;
        }
        
        /* Form Styles */
        .form-grid {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 25px;
        }
        
        .form-group {
            margin-bottom: 20px;
        }
        
        .form-group.full-width {
            grid-column: 1 / -1;
        }
        
        .form-label {
            display: block;
            margin-bottom: 8px;
            color: #555;
            font-weight: 500;
            font-size: 14px;
        }
        
        .form-label .required {
            color: #ff4757;
        }
        
        .form-control {
            width: 100%;
            padding: 12px;
            border: 2px solid #e2e8f0;
            border-radius: 8px;
            font-size: 15px;
            transition: all 0.3s;
            background: white;
        }
        
        .form-control:focus {
            outline: none;
            border-color: #4e54c8;
            box-shadow: 0 0 0 3px rgba(78, 84, 200, 0.1);
        }
        
        .form-control:disabled {
            background: #f8f9fa;
            color: #666;
            cursor: not-allowed;
        }
        
        /* Button Styles */
        .form-actions {
            display: flex;
            justify-content: flex-end;
            gap: 15px;
            margin-top: 30px;
            padding-top: 25px;
            border-top: 1px solid #e2e8f0;
        }
        
        .btn {
            padding: 12px 24px;
            border-radius: 8px;
            font-size: 15px;
            font-weight: 500;
            cursor: pointer;
            transition: all 0.3s;
            border: none;
            display: inline-flex;
            align-items: center;
            gap: 8px;
        }
        
        .btn-cancel {
            background: #f8f9fa;
            color: #666;
            border: 2px solid #e2e8f0;
        }
        
        .btn-save {
            background: #4e54c8;
            color: white;
        }
        
        /* Message Styles */
        .message {
            padding: 12px 15px;
            border-radius: 8px;
            margin-bottom: 20px;
            display: flex;
            align-items: center;
            gap: 10px;
        }
        
        .error-message { background-color: #ffebee; color: #c62828; border: 1px solid #ffcdd2; }
        .success-message { background-color: #e8f5e8; color: #2e7d32; border: 1px solid #c8e6c9; }
        .warning-message { background-color: #fff3cd; color: #856404; border: 1px solid #ffeaa7; }
        
        /* Account Stats */
        .account-stats {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
            gap: 15px;
            margin-top: 20px;
        }
        
        .stat-item {
            background: #f8f9ff;
            padding: 15px;
            border-radius: 8px;
            text-align: center;
        }
        
        .stat-value {
            font-size: 24px;
            font-weight: 600;
            color: #4e54c8;
            margin-bottom: 5px;
        }
        
        .stat-label {
            font-size: 13px;
            color: #666;
        }
        
        /* Password Strength */
        .password-strength {
            margin-top: 10px;
            height: 4px;
            background: #e2e8f0;
            border-radius: 2px;
            overflow: hidden;
        }
        
        .strength-bar {
            height: 100%;
            width: 0%;
            transition: all 0.3s;
        }
        
        .strength-weak { background: #ff4757; width: 33%; }
        .strength-medium { background: #ffa502; width: 66%; }
        .strength-strong { background: #2ed573; width: 100%; }

        @media (max-width: 768px) {
            .sidebar { width: 70px; padding: 20px 0; }
            .logo h1 span, .nav-link span, .user-profile span { display: none; }
            .main-content { margin-left: 70px; }
            .form-grid { grid-template-columns: 1fr; }
        }
    </style>
</head>
<body>
    <div class="sidebar">
        <div class="logo">
            <h1><i class="fas fa-car"></i> <span>Car2Fix</span></h1>
        </div>
        
        <ul class="nav-menu">
            <li class="nav-item">
                <a href="${pageContext.request.contextPath}/customer/dashboard" class="nav-link">
                    <i class="fas fa-tachometer-alt"></i>
                    <span>Dashboard</span>
                </a>
            </li>
            <li class="nav-item">
                <a href="${pageContext.request.contextPath}/customer/garage.jsp" class="nav-link">
                    <i class="fas fa-car"></i>
                    <span>My Garage</span>
                </a>
            </li>
            <li class="nav-item">
                <a href="${pageContext.request.contextPath}/customer/add-vehicle.jsp" class="nav-link">
                    <i class="fas fa-plus-circle"></i>
                    <span>Add Vehicle</span>
                </a>
            </li>
            <li class="nav-item">
                <a href="${pageContext.request.contextPath}/customer/appointments.jsp" class="nav-link">
                    <i class="fas fa-calendar-alt"></i>
                    <span>Appointments</span>
                </a>
            </li>
            <li class="nav-item">
                <a href="${pageContext.request.contextPath}/customer/invoices" class="nav-link">
                    <i class="fas fa-file-invoice-dollar"></i>
                    <span>Invoices</span>
                </a>
            </li>
            <li class="nav-item">
                <a href="${pageContext.request.contextPath}/customer/settings" class="nav-link active">
                    <i class="fas fa-cog"></i>
                    <span>Settings</span>
                </a>
            </li>
        </ul>
        
        <div class="user-profile">
            <div style="display: flex; align-items: center; justify-content: center; gap: 15px; margin-bottom: 15px;">
                <i class="fas fa-user-circle" style="font-size: 40px; color: #4e54c8;"></i>
                <div style="text-align: left;">
                    <h4 style="margin: 0; font-size: 14px;"><%= user.getFullName()%></h4>
                    <p style="margin: 0; font-size: 12px; color: #b0b3b8;">Customer</p>
                </div>
            </div>

            <form action="${pageContext.request.contextPath}/auth" method="post" style="margin-top: 10px;">
                <input type="hidden" name="action" value="logout">
                <button type="submit" style="background: none; border: 1px solid #4e54c8; color: white;
                        padding: 8px 16px; border-radius: 6px; cursor: pointer;
                        width: 100%; display: flex; align-items: center; justify-content: center; gap: 8px;">
                    <i class="fas fa-sign-out-alt"></i> Logout
                </button>
            </form>
        </div>
    </div>
    
    <div class="main-content">
        <div class="header">
            <h2>Account Settings</h2>
            <a href="${pageContext.request.contextPath}/customer/dashboard" class="back-btn">
                <i class="fas fa-arrow-left"></i> Back to Dashboard
            </a>
        </div>
        
        <div class="settings-container">
            <div class="profile-header">
                <div class="profile-avatar-large">
                    <%= user.getFullName() != null && !user.getFullName().isEmpty() ? user.getFullName().charAt(0) : 'U' %>
                </div>
                <div class="profile-info">
                    <h3><%= user.getFullName() %></h3>
                    <p><%= user.getUsername() %> • <%= user.getEmail() != null ? user.getEmail() : "No email" %></p>
                    <p class="member-since">
                        <i class="far fa-calendar"></i>
                        Member since <%= user.getCreatedAt() != null ? user.getCreatedAt().toString().substring(0, 10) : "Recently" %>
                    </p>
                </div>
            </div>
            
            <% if (errorMessage != null) { %>
                <div class="message error-message">
                    <i class="fas fa-exclamation-circle"></i> <%= errorMessage %>
                </div>
            <% } %>
            <% if (successMessage != null) { %>
                <div class="message success-message">
                    <i class="fas fa-check-circle"></i> <%= successMessage %>
                </div>
            <% } %>
            
            <div class="settings-grid">
                <div class="settings-card">
                    <div class="card-header">
                        <i class="fas fa-user"></i> <h3>Personal Information</h3>
                    </div>
                    
                    <form id="profileForm" action="${pageContext.request.contextPath}/customer/settings" method="post">
                        <input type="hidden" name="action" value="updateProfile">
                        <div class="form-grid">
                            <div class="form-group">
                                <label class="form-label">Username</label>
                                <input type="text" class="form-control" value="<%= user.getUsername() %>" disabled>
                            </div>
                            <div class="form-group">
                                <label class="form-label">Role</label>
                                <input type="text" class="form-control" value="<%= user.getRoleName() %>" disabled>
                            </div>
                            <div class="form-group full-width">
                                <label class="form-label">Full Name <span class="required">*</span></label>
                                <input type="text" name="fullName" class="form-control" required maxlength="100" value="<%= fullNameValue != null ? fullNameValue : (user.getFullName() != null ? user.getFullName() : "") %>">
                            </div>
                            <div class="form-group">
                                <label class="form-label">Phone Number</label>
                                <input type="tel" name="phoneNumber" class="form-control" maxlength="20" value="<%= phoneNumberValue != null ? phoneNumberValue : (user.getPhoneNumber() != null ? user.getPhoneNumber() : "") %>">
                            </div>
                            <div class="form-group">
                                <label class="form-label">Email Address</label>
                                <input type="email" class="form-control" value="<%= user.getEmail() != null ? user.getEmail() : "Not provided" %>" disabled>
                            </div>
                            <div class="form-group full-width">
                                <label class="form-label">Address</label>
                                <textarea name="address" class="form-control" rows="3"><%= addressValue != null ? addressValue : (user.getAddress() != null ? user.getAddress() : "") %></textarea>
                            </div>
                        </div>
                        <div class="form-actions">
                            <button type="reset" class="btn btn-cancel"><i class="fas fa-times"></i> Reset</button>
                            <button type="submit" class="btn btn-save"><i class="fas fa-save"></i> Save Changes</button>
                        </div>
                    </form>
                </div>
                
                <div class="settings-card">
                    <div class="card-header">
                        <i class="fas fa-lock"></i> <h3>Change Password</h3>
                    </div>
                    <% if (passwordError != null) { %>
                        <div class="message error-message"><i class="fas fa-exclamation-circle"></i> <%= passwordError %></div>
                    <% } %>
                    <% if (passwordSuccess != null) { %>
                        <div class="message success-message"><i class="fas fa-check-circle"></i> <%= passwordSuccess %></div>
                    <% } %>
                    
                    <form id="passwordForm" action="${pageContext.request.contextPath}/customer/settings" method="post">
                        <input type="hidden" name="action" value="changePassword">
                        <div class="form-grid">
                            <div class="form-group">
                                <label class="form-label">Current Password <span class="required">*</span></label>
                                <input type="password" name="currentPassword" id="currentPassword" class="form-control" required>
                            </div>
                            <div class="form-group">
                                <label class="form-label">New Password <span class="required">*</span></label>
                                <input type="password" name="newPassword" id="newPassword" class="form-control" required onkeyup="checkPasswordStrength(this.value)">
                                <div class="password-strength"><div id="strengthBar" class="strength-bar"></div></div>
                                <div id="strengthText" class="strength-text"></div>
                            </div>
                            <div class="form-group full-width">
                                <label class="form-label">Confirm Password <span class="required">*</span></label>
                                <input type="password" name="confirmPassword" id="confirmPassword" class="form-control" required onkeyup="checkPasswordMatch()">
                                <div id="passwordMatch" class="form-hint"></div>
                            </div>
                        </div>
                        <div class="form-actions">
                            <button type="reset" class="btn btn-cancel" onclick="resetPasswordForm()"><i class="fas fa-times"></i> Clear</button>
                            <button type="submit" class="btn btn-save"><i class="fas fa-key"></i> Change Password</button>
                        </div>
                    </form>
                </div>

                <div class="settings-card">
                    <div class="card-header">
                        <i class="fas fa-chart-bar"></i> <h3>Account Statistics</h3>
                    </div>
                    <div class="account-stats">
                        <div class="stat-item"><div class="stat-value" id="vehicleCount"><%= vehicleCount != null ? vehicleCount : 0 %></div><div class="stat-label">Vehicles</div></div>
                        <div class="stat-item"><div class="stat-value" id="bookingCount"><%= bookingCount != null ? bookingCount : 0 %></div><div class="stat-label">Total Bookings</div></div>
                        <div class="stat-item"><div class="stat-value" id="completedCount"><%= completedCount != null ? completedCount : 0 %></div><div class="stat-label">Services Done</div></div>
                        <div class="stat-item"><div class="stat-value" id="pendingCount"><%= pendingCount != null ? pendingCount : 0 %></div><div class="stat-label">Active Services</div></div>
                    </div>
                </div>
            </div>
        </div>
    </div>

    <script>
        function checkPasswordStrength(password) {
            const bar = document.getElementById('strengthBar');
            const text = document.getElementById('strengthText');
            bar.className = 'strength-bar';
            if (!password) return;
            let s = 0;
            if (password.length >= 6) s++;
            if (password.match(/[a-z]/) && password.match(/[A-Z]/)) s++;
            if (password.match(/\d/)) s++;
            if (s === 1) { bar.className += ' strength-weak'; text.textContent = 'Weak'; text.style.color = '#ff4757'; }
            else if (s === 2) { bar.className += ' strength-medium'; text.textContent = 'Medium'; text.style.color = '#ffa502'; }
            else if (s >= 3) { bar.className += ' strength-strong'; text.textContent = 'Strong'; text.style.color = '#2ed573'; }
        }
        
        function checkPasswordMatch() {
            const p1 = document.getElementById('newPassword').value;
            const p2 = document.getElementById('confirmPassword').value;
            const match = document.getElementById('passwordMatch');
            if (p1 === p2) { match.textContent = '✓ Match'; match.style.color = '#2ed573'; }
            else { match.textContent = '✗ Mismatch'; match.style.color = '#ff4757'; }
        }

        function resetPasswordForm() {
            document.getElementById('strengthBar').className = 'strength-bar';
            document.getElementById('strengthText').textContent = '';
            document.getElementById('passwordMatch').textContent = '';
        }
    </script>
</body>
</html>
