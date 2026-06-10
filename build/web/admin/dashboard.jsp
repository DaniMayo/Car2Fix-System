<%-- 
    Document   : dashboard
    Created on : 20 Jan 2026, 2:37:51 PM
    Author     : Danish
--%>

<%@ page import="model.User" %>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 1) {
        response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
        return;
    }
%>
<!DOCTYPE html>
<html>
<head>
    <title>Admin Dashboard - Car2Fix</title>
    <style>
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            margin: 0;
            background-color: #f5f5f5;
        }
        
        .header {
            background: linear-gradient(135deg, #4facfe 0%, #00f2fe 100%);
            color: white;
            padding: 20px;
            display: flex;
            justify-content: space-between;
            align-items: center;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
        }
        
        .logo {
            font-size: 24px;
            font-weight: bold;
        }
        
        .user-info {
            display: flex;
            align-items: center;
            gap: 15px;
        }
        
        .container {
            max-width: 1200px;
            margin: 30px auto;
            padding: 0 20px;
        }
        
        .welcome-card {
            background: white;
            border-radius: 10px;
            padding: 30px;
            margin-bottom: 30px;
            box-shadow: 0 5px 15px rgba(0,0,0,0.1);
        }
        
        .dashboard-cards {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
            gap: 20px;
        }
        
        .card {
            background: white;
            border-radius: 10px;
            padding: 25px;
            box-shadow: 0 5px 15px rgba(0,0,0,0.1);
            transition: transform 0.3s;
            text-decoration: none;
            color: inherit;
            display: block;
        }
        
        .card:hover {
            transform: translateY(-5px);
        }
        
        .card h3 {
            color: #4facfe;
            margin-top: 0;
            display: flex;
            align-items: center;
            gap: 10px;
        }
        
        .btn-logout {
            background: white;
            color: #4facfe;
            border: 2px solid #4facfe;
            padding: 8px 20px;
            border-radius: 5px;
            cursor: pointer;
            font-weight: bold;
            text-decoration: none;
        }
        
        .btn-logout:hover {
            background: #4facfe;
            color: white;
        }
    </style>
</head>
<body>
    <div class="header">
        <div class="logo">👑 Car2Fix - Admin Dashboard</div>
        <div class="user-info">
            <span>Welcome, <%= user.getFullName() %> (Administrator)</span>
            <form action="${pageContext.request.contextPath}/auth" method="post" style="display: inline;">
                <input type="hidden" name="action" value="logout">
                <button type="submit" class="btn-logout">Logout</button>
            </form>
        </div>
    </div>
    
    <div class="container">
        <div class="welcome-card">
            <h1>Administrator Dashboard</h1>
            <p>System administration and management</p>
        </div>
        
        <div class="dashboard-cards">
            <a href="manageUsers.jsp" class="card">
                <h3>👥 User Management</h3>
                <p>Manage system users and permissions</p>
            </a>
            
            <a href="#" class="card">
                <h3>📊 Reports</h3>
                <p>View system analytics and reports</p>
            </a>
            
            <a href="#" class="card">
                <h3>⚙️ System Settings</h3>
                <p>Configure system parameters</p>
            </a>
            
            <a href="${pageContext.request.contextPath}/staff/dashboard.jsp" class="card">
                <h3>🔧 Staff Dashboard</h3>
                <p>Switch to staff operations view</p>
            </a>
        </div>
    </div>
</body>
</html>