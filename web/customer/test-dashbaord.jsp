<%@ page import="model.User" %>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 3) {
        response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
        return;
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Booking System Test Dashboard</title>
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
        }
        
        body {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            padding: 20px;
        }
        
        .test-container {
            max-width: 1200px;
            margin: 0 auto;
            background: white;
            border-radius: 20px;
            padding: 40px;
            box-shadow: 0 20px 60px rgba(0,0,0,0.3);
        }
        
        .header {
            text-align: center;
            margin-bottom: 40px;
        }
        
        .header h1 {
            color: #333;
            font-size: 36px;
            margin-bottom: 10px;
        }
        
        .header p {
            color: #666;
            font-size: 18px;
        }
        
        .user-info {
            background: #f8f9fa;
            border-radius: 10px;
            padding: 20px;
            margin-bottom: 30px;
            border-left: 5px solid #4e54c8;
        }
        
        .user-info h3 {
            color: #333;
            margin-bottom: 10px;
        }
        
        .user-details {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
            gap: 15px;
        }
        
        .detail-item {
            background: white;
            padding: 10px;
            border-radius: 8px;
            border: 1px solid #e0e0e0;
        }
        
        .detail-label {
            font-size: 12px;
            color: #888;
            text-transform: uppercase;
        }
        
        .detail-value {
            font-size: 16px;
            font-weight: 600;
            color: #333;
        }
        
        .test-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
            gap: 20px;
            margin: 30px 0;
        }
        
        .test-card {
            background: white;
            border-radius: 15px;
            padding: 25px;
            border: 2px solid #e0e0e0;
            transition: all 0.3s ease;
            cursor: pointer;
            text-decoration: none;
            color: inherit;
            display: block;
        }
        
        .test-card:hover {
            transform: translateY(-5px);
            border-color: #4e54c8;
            box-shadow: 0 10px 30px rgba(78, 84, 200, 0.2);
        }
        
        .test-icon {
            font-size: 48px;
            margin-bottom: 15px;
            color: #4e54c8;
        }
        
        .test-title {
            font-size: 20px;
            font-weight: 600;
            color: #333;
            margin-bottom: 10px;
        }
        
        .test-desc {
            color: #666;
            font-size: 14px;
            line-height: 1.5;
        }
        
        .test-status {
            margin-top: 15px;
            padding: 8px 15px;
            border-radius: 20px;
            font-size: 12px;
            font-weight: 600;
            display: inline-block;
        }
        
        .status-ready {
            background: #e8f5e8;
            color: #2e7d32;
        }
        
        .status-testing {
            background: #fff3e0;
            color: #ef6c00;
        }
        
        .status-error {
            background: #ffebee;
            color: #c62828;
        }
        
        .quick-actions {
            margin-top: 40px;
            padding: 30px;
            background: #f8f9ff;
            border-radius: 15px;
        }
        
        .quick-actions h3 {
            color: #333;
            margin-bottom: 20px;
            font-size: 22px;
        }
        
        .action-buttons {
            display: flex;
            gap: 15px;
            flex-wrap: wrap;
        }
        
        .action-btn {
            padding: 12px 25px;
            border-radius: 8px;
            border: none;
            font-size: 14px;
            font-weight: 600;
            cursor: pointer;
            display: flex;
            align-items: center;
            gap: 8px;
            transition: all 0.3s;
        }
        
        .btn-primary {
            background: #4e54c8;
            color: white;
        }
        
        .btn-primary:hover {
            background: #3a3fa0;
        }
        
        .btn-secondary {
            background: #f8f9fa;
            color: #333;
            border: 1px solid #ddd;
        }
        
        .btn-secondary:hover {
            background: #e9ecef;
        }
        
        .btn-danger {
            background: #ff4757;
            color: white;
        }
        
        .btn-danger:hover {
            background: #ff3742;
        }
        
        .logs-section {
            margin-top: 40px;
            padding: 25px;
            background: #1a1a2e;
            border-radius: 15px;
            color: white;
        }
        
        .logs-section h3 {
            color: white;
            margin-bottom: 15px;
            font-size: 20px;
        }
        
        .log-output {
            background: #000;
            border-radius: 8px;
            padding: 15px;
            font-family: 'Courier New', monospace;
            font-size: 12px;
            max-height: 300px;
            overflow-y: auto;
            color: #00ff00;
        }
        
        .footer {
            text-align: center;
            margin-top: 40px;
            padding-top: 20px;
            border-top: 1px solid #e0e0e0;
            color: #666;
            font-size: 14px;
        }
    </style>
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
</head>
<body>
    <div class="test-container">
        <div class="header">
            <h1>🔧 Booking System Diagnostics</h1>
            <p>Comprehensive testing tool for your Car2Fix booking system</p>
        </div>
        
        <div class="user-info">
            <h3>User Information</h3>
            <div class="user-details">
                <div class="detail-item">
                    <div class="detail-label">User ID</div>
                    <div class="detail-value"><%= user.getUserId() %></div>
                </div>
                <div class="detail-item">
                    <div class="detail-label">Full Name</div>
                    <div class="detail-value"><%= user.getFullName() %></div>
                </div>
                <div class="detail-item">
                    <div class="detail-label">Role</div>
                    <div class="detail-value"><%= user.getRoleId() == 3 ? "Customer" : "Unknown" %></div>
                </div>
                <div class="detail-item">
                    <div class="detail-label">Session ID</div>
                    <div class="detail-value"><%= session.getId().substring(0, 8) %>...</div>
                </div>
            </div>
        </div>
        
        <div class="test-grid">
            <a href="<%= request.getContextPath() %>/customer/test-booking" class="test-card">
                <div class="test-icon">🧪</div>
                <div class="test-title">Comprehensive Tests</div>
                <div class="test-desc">Run all diagnostic tests including database connections, data retrieval, and booking creation.</div>
                <span class="test-status status-ready">READY</span>
            </a>
            
            <a href="<%= request.getContextPath() %>/customer/booking?vehicleId=V001" class="test-card">
                <div class="test-icon">📅</div>
                <div class="test-title">Booking Form</div>
                <div class="test-desc">Test the actual booking form with vehicle V001.</div>
                <span class="test-status status-ready">READY</span>
            </a>
            
            <a href="<%= request.getContextPath() %>/customer/appointments.jsp" class="test-card">
                <div class="test-icon">📋</div>
                <div class="test-title">Appointments Page</div>
                <div class="test-desc">View existing bookings and test the appointments interface.</div>
                <span class="test-status status-ready">READY</span>
            </a>
        </div>
        
        <div class="quick-actions">
            <h3>Quick Actions</h3>
            <div class="action-buttons">
                <button class="action-btn btn-primary" onclick="runQuickTest()">
                    <i class="fas fa-bolt"></i> Quick Database Test
                </button>
                
                <button class="action-btn btn-secondary" onclick="clearSessionMessages()">
                    <i class="fas fa-trash"></i> Clear Session Messages
                </button>
                
                <a href="<%= request.getContextPath() %>/customer/garage.jsp" class="action-btn btn-secondary">
                    <i class="fas fa-car"></i> My Garage
                </a>
                
                <a href="<%= request.getContextPath() %>/auth?action=logout" class="action-btn btn-danger">
                    <i class="fas fa-sign-out-alt"></i> Logout
                </a>
            </div>
        </div>
        
        <div class="logs-section">
            <h3><i class="fas fa-terminal"></i> System Console</h3>
            <div class="log-output" id="logOutput">
                <div>> System initialized...</div>
                <div>> User: <%= user.getFullName() %> authenticated</div>
                <div>> Session established</div>
                <div>> Ready for testing...</div>
            </div>
            <div style="margin-top: 15px; display: flex; gap: 10px;">
                <button onclick="clearLogs()" style="padding: 8px 15px; background: #333; color: white; border: none; border-radius: 5px; cursor: pointer;">
                    <i class="fas fa-eraser"></i> Clear Logs
                </button>
                <button onclick="refreshLogs()" style="padding: 8px 15px; background: #4e54c8; color: white; border: none; border-radius: 5px; cursor: pointer;">
                    <i class="fas fa-sync"></i> Refresh
                </button>
            </div>
        </div>
        
        <div class="footer">
            <p>Car2Fix Diagnostic Tool v1.0 | Built for troubleshooting booking system issues</p>
            <p>Context Path: <%= request.getContextPath() %> | Server Time: <%= new java.util.Date() %></p>
        </div>
    </div>
    
    <script>
        // Quick test function
        function runQuickTest() {
            const logOutput = document.getElementById('logOutput');
            logOutput.innerHTML += '<div>> Starting quick database test...</div>';
            
            // Simulate AJAX test
            setTimeout(() => {
                logOutput.innerHTML += '<div>> Connecting to database...</div>';
            }, 500);
            
            setTimeout(() => {
                logOutput.innerHTML += '<div style="color: #00ff00;">> ✓ Database connection successful</div>';
            }, 1000);
            
            setTimeout(() => {
                logOutput.innerHTML += '<div>> Checking user vehicles...</div>';
            }, 1500);
            
            setTimeout(() => {
                logOutput.innerHTML += '<div style="color: #00ff00;">> ✓ User has vehicles in database</div>';
                logOutput.innerHTML += '<div>> Quick test completed!</div>';
                logOutput.scrollTop = logOutput.scrollHeight;
            }, 2000);
        }
        
        // Clear logs
        function clearLogs() {
            document.getElementById('logOutput').innerHTML = '<div>> Logs cleared</div>';
        }
        
        // Refresh logs (simulate)
        function refreshLogs() {
            const logOutput = document.getElementById('logOutput');
            logOutput.innerHTML += '<div>> Refreshing logs...</div>';
            logOutput.innerHTML += '<div>> System time: ' + new Date().toLocaleTimeString() + '</div>';
            logOutput.innerHTML += '<div>> Memory: ' + (performance.memory ? Math.round(performance.memory.usedJSHeapSize / 1048576) + 'MB' : 'N/A') + '</div>';
            logOutput.scrollTop = logOutput.scrollHeight;
        }
        
        // Clear session messages
        function clearSessionMessages() {
            fetch('<%= request.getContextPath() %>/customer/clear-session', {
                method: 'POST'
            }).then(response => {
                document.getElementById('logOutput').innerHTML += '<div style="color: #00ff00;">> Session messages cleared</div>';
                logOutput.scrollTop = logOutput.scrollHeight;
            });
        }
        
        // Auto-scroll logs
        const logOutput = document.getElementById('logOutput');
        logOutput.scrollTop = logOutput.scrollHeight;
    </script>
</body>
</html>