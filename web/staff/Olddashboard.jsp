<%-- 
    Document   : dashboard
    Created on : 20 Jan 2026, 2:37:26 PM
    Author     : Danish
--%>

<%@ page import="model.User" %>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || (user.getRoleId() != 1 && user.getRoleId() != 2)) {
        response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
        return;
    }
%>
<!DOCTYPE html>
<html>
<head>
    <title>Staff Dashboard - Car2Fix</title>
    <style>
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            margin: 0;
            background-color: #f5f5f5;
        }
        
        .header {
            background: linear-gradient(135deg, #f093fb 0%, #f5576c 100%);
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
            color: #f5576c;
            margin-top: 0;
            display: flex;
            align-items: center;
            gap: 10px;
        }
        
        .btn-logout {
            background: white;
            color: #f5576c;
            border: 2px solid #f5576c;
            padding: 8px 20px;
            border-radius: 5px;
            cursor: pointer;
            font-weight: bold;
            text-decoration: none;
        }
        
        .btn-logout:hover {
            background: #f5576c;
            color: white;
        }
        
        .admin-link {
            margin-left: 15px;
        }
    </style>
</head>
<body>
    <div class="header">
        <div class="logo">🔧 Car2Fix - Staff Dashboard</div>
        <div class="user-info">
            <span>Welcome, <%= user.getFullName() %> (<%= user.getRoleName() %>)</span>
            <% if (user.getRoleId() == 1) { %>
                <a href="${pageContext.request.contextPath}/admin/dashboard.jsp" class="admin-link" style="color: white; text-decoration: none; background: rgba(255,255,255,0.2); padding: 5px 15px; border-radius: 5px;">Admin Panel</a>
            <% } %>
            <form action="${pageContext.request.contextPath}/auth" method="post" style="display: inline;">
                <input type="hidden" name="action" value="logout">
                <button type="submit" class="btn-logout">Logout</button>
            </form>
        </div>
    </div>
    
    <div class="container">
        <div class="welcome-card">
            <h1>Staff Dashboard</h1>
            <p>Manage service bookings and workshop operations</p>
        </div>
        
        <div class="dashboard-cards">
            <a href="manage-bookings.jsp" class="card">
                <h3>📋 Manage Bookings</h3>
                <p>View and process service appointments</p>
            </a>
            
            <a href="#" class="card">
                <h3>🔧 Job Orders</h3>
                <p>Create and track service work orders</p>
            </a>
            
            <a href="#" class="card">
                <h3>📦 Inventory</h3>
                <p>Manage parts and supplies</p>
            </a>
            
            <a href="#" class="card">
                <h3>💰 Invoices</h3>
                <p>Generate and manage customer invoices</p>
            </a>
        </div>
    </div>
</body>
</html>