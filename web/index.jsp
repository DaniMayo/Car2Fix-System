<%-- 
    Document   : index
    Created on : 20 Jan 2026, 2:32:16 PM
    Author     : Danish
--%>

<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<!DOCTYPE html>
<html>
<head>
    <title>Car2Fix - Car Service Management</title>
    <link rel="stylesheet" type="text/css" href="css/style.css">
    <style>
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            display: flex;
            justify-content: center;
            align-items: center;
            margin: 0;
        }
        
        .container {
            max-width: 1200px;
            margin: 0 auto;
            padding: 20px;
        }
        
        .welcome-box {
            background: white;
            border-radius: 15px;
            padding: 50px;
            box-shadow: 0 20px 60px rgba(0,0,0,0.3);
            text-align: center;
        }
        
        .logo {
            font-size: 3em;
            color: #667eea;
            margin-bottom: 20px;
            font-weight: bold;
        }
        
        .tagline {
            color: #666;
            font-size: 1.2em;
            margin-bottom: 40px;
        }
        
        .btn-container {
            display: flex;
            gap: 30px;
            justify-content: center;
            flex-wrap: wrap;
        }
        
        .btn {
            padding: 18px 40px;
            font-size: 1.1em;
            border: none;
            border-radius: 50px;
            cursor: pointer;
            transition: all 0.3s ease;
            font-weight: bold;
            text-decoration: none;
            display: inline-block;
            min-width: 200px;
        }
        
        .btn-customer {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
        }
        
        .btn-staff {
            background: linear-gradient(135deg, #f093fb 0%, #f5576c 100%);
            color: white;
        }
        
        .btn:hover {
            transform: translateY(-5px);
            box-shadow: 0 10px 20px rgba(0,0,0,0.2);
        }
        
        .features {
            margin-top: 40px;
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
            gap: 20px;
        }
        
        .feature {
            background: #f8f9fa;
            padding: 20px;
            border-radius: 10px;
            text-align: center;
        }
        
        .feature h3 {
            color: #667eea;
            margin-top: 0;
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="welcome-box">
            <div class="logo">🚗 Car2Fix</div>
            <h1>Car Service Management System</h1>
            <p class="tagline">Professional automotive service and maintenance solutions</p>
            
            <div class="btn-container">
                <a href="customer/login.jsp" class="btn btn-customer">Customer Login</a>
                <a href="staff/login.jsp" class="btn btn-staff">Staff/Admin Login</a>
            </div>
            
            <div class="features">
                <div class="feature">
                    <h3>📅 Easy Booking</h3>
                    <p>Book service appointments online 24/7</p>
                </div>
                <div class="feature">
                    <h3>🔧 Expert Service</h3>
                    <p>Certified technicians and quality parts</p>
                </div>
                <div class="feature">
                    <h3>💰 Transparent Pricing</h3>
                    <p>No hidden costs, clear estimates</p>
                </div>
                <div class="feature">
                    <h3>📱 Real-time Updates</h3>
                    <p>Track your vehicle service status</p>
                </div>
            </div>
        </div>
    </div>
</body>
</html>
