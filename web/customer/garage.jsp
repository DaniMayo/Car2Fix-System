<%@ page import="model.User, model.Vehicle, java.util.List, dao.VehicleDAO, dao.BookingDAO, java.util.Map, java.util.HashMap" %>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 3) {
        response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
        return;
    }

    VehicleDAO vehicleDAO = new VehicleDAO();

    // Get ONLY active vehicles for the main display
    List<Vehicle> vehicles = vehicleDAO.getAllActiveVehiclesByUserId(user.getUserId());

    // Get deleted vehicles for the archived section
    List<Vehicle> deletedVehicles = vehicleDAO.getDeletedVehiclesByUserId(user.getUserId());
    int deletedCount = deletedVehicles.size();

    // Calculate statistics without using lambda expressions
    int totalVehicles = vehicles.size();
    int withDetails = 0;
    int withPhotos = 0;

    for (Vehicle vehicle : vehicles) {
        if (vehicle.getColor() != null && !vehicle.getColor().isEmpty()) {
            withDetails++;
        }
        if (vehicle.getCarPhoto() != null && !vehicle.getCarPhoto().isEmpty()) {
            withPhotos++;
        }
    }

    String errorMessage = (String) session.getAttribute("errorMessage");
    String successMessage = (String) session.getAttribute("successMessage");
    session.removeAttribute("errorMessage");
    session.removeAttribute("successMessage");
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>My Garage - Car2Fix</title>
        <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
        <link rel="stylesheet" href="${pageContext.request.contextPath}/customer/customer-ui.css">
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

            /* Sidebar Styles */
            .sidebar {
                width: 250px;
                background: #1a1a2e;
                color: white;
                height: 100vh;
                position: fixed;
                padding: 30px 0;
                transition: all 0.3s;
            }

            .logo {
                text-align: center;
                margin-bottom: 40px;
                padding: 0 20px;
            }

            .logo h1 {
                font-size: 24px;
                color: #2563eb;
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
                background: #2563eb;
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

            /* Main Content */
            .main-content {
                flex: 1;
                margin-left: 250px;
                padding: 30px;
                min-height: 100vh;
            }

            /* Utility buttons and form controls */
            .btn {
                display: inline-flex;
                align-items: center;
                justify-content: center;
                gap: 8px;
                padding: 10px 16px;
                border-radius: 8px;
                border: none;
                cursor: pointer;
                font-size: 14px;
                font-weight: 600;
                text-decoration: none;
                box-sizing: border-box;
            }

            .btn:disabled {
                opacity: 0.6;
                cursor: not-allowed;
            }

            .btn-cancel {
                background: #f8f9fa;
                color: #333;
                border: 1px solid #e2e8f0;
            }

            .btn-delete {
                background: #ff6b6b;
                color: white;
            }

            .btn-delete:hover {
                background: #ff4757;
            }

            .btn-restore {
                background: #20c997;
                color: white;
            }

            .form-control, select.form-control, textarea.form-control {
                display: block;
                width: 100%;
                padding: 10px 12px;
                border-radius: 6px;
                border: 1px solid #e2e8f0;
                background: #fff;
                font-size: 14px;
                color: #1a1a2e;
                box-sizing: border-box;
                resize: vertical;
            }

            /* Make anchor-styled buttons consistent */
            .add-vehicle-btn {
                display: inline-flex;
                align-items: center;
                gap: 8px;
                padding: 12px 24px;
                border-radius: 8px;
                text-decoration: none;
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

            .add-vehicle-btn {
                background: #2563eb;
                color: white;
                border: none;
                padding: 12px 24px;
                border-radius: 8px;
                cursor: pointer;
                display: flex;
                align-items: center;
                gap: 8px;
                font-size: 15px;
                font-weight: 500;
                text-decoration: none;
                transition: all 0.3s;
            }

            .add-vehicle-btn:hover {
                background: #1d4ed8;
                box-shadow: 0 4px 12px rgba(37, 99, 235, 0.2);
            }

            /* Garage Content */
            .garage-container {
                max-width: 1200px;
                margin: 0 auto;
            }

            .garage-header {
                position: relative;
                overflow: hidden;
                background: linear-gradient(135deg, #141b2d 0%, #243254 58%, #2563eb 100%);
                border-radius: 20px;
                padding: 30px;
                margin-bottom: 30px;
                box-shadow: 0 18px 42px rgba(20, 27, 45, 0.18);
                color: white;
            }

            .garage-header::after {
                content: "";
                position: absolute;
                inset: auto -60px -90px auto;
                width: 240px;
                height: 240px;
                background: radial-gradient(circle, rgba(255,255,255,0.18), transparent 68%);
            }

            .garage-stats {
                display: grid;
                grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
                gap: 20px;
                margin-top: 22px;
            }

            .stat-card {
                background: rgba(255,255,255,0.1);
                padding: 20px;
                border-radius: 14px;
                text-align: left;
                border: 1px solid rgba(255,255,255,0.12);
                backdrop-filter: blur(8px);
            }

            .stat-card h4 {
                color: white;
                font-size: 32px;
                margin-bottom: 8px;
            }

            .stat-card p {
                color: rgba(255,255,255,0.78);
                font-size: 14px;
            }

            .stat-deleted {
                background: rgba(255, 243, 205, 0.16);
                color: #fff6d5;
            }

            .stat-deleted h4 {
                color: #fff6d5;
            }

            /* Message Styles */
            .message {
                padding: 15px;
                border-radius: 8px;
                margin-bottom: 30px;
                text-align: center;
            }

            .error-message {
                background-color: #ffebee;
                color: #c62828;
                border: 1px solid #ffcdd2;
            }

            .success-message {
                background-color: #e8f5e8;
                color: #2e7d32;
                border: 1px solid #c8e6c9;
            }

            /* Vehicles Grid */
            .vehicles-grid {
                display: grid;
                grid-template-columns: repeat(auto-fill, minmax(300px, 1fr));
                gap: 25px;
            }

            .vehicle-card {
                background: white;
                border-radius: 18px;
                overflow: hidden;
                border: 1px solid #dbe4f0;
                box-shadow: 0 8px 20px rgba(15, 23, 42, 0.06);
                transition: all 0.3s;
                display: flex;
                flex-direction: column;
                height: 100%;
            }

            .vehicle-card:hover {
                transform: translateY(-5px);
                box-shadow: 0 12px 28px rgba(37, 99, 235, 0.12);
                border-color: #2563eb;
            }

            .vehicle-image {
                height: 180px;
                background: linear-gradient(135deg, #1d4ed8 0%, #2563eb 100%);
                display: flex;
                align-items: center;
                justify-content: center;
                overflow: hidden;
                flex-shrink: 0;
                position: relative;
            }

            .vehicle-image img {
                width: 100%;
                height: 100%;
                object-fit: cover;
                display: block;
            }

            .vehicle-image .placeholder {
                color: white;
                font-size: 48px;
                opacity: 0.9;
                display: flex;
                align-items: center;
                justify-content: center;
                width: 100%;
                height: 100%;
            }

            .vehicle-content {
                padding: 22px;
                display: flex;
                flex-direction: column;
                flex: 1 1 auto;
            }

            .vehicle-header {
                display: flex;
                justify-content: space-between;
                align-items: start;
                margin-bottom: 15px;
            }

            .vehicle-info h4 {
                font-size: 18px;
                color: #1a1a2e;
                margin-bottom: 5px;
            }

            .vehicle-subtitle {
                color: #6b7280;
                font-size: 13px;
            }

            .color-indicator {
                display: inline-block;
                width: 12px;
                height: 12px;
                border-radius: 50%;
                vertical-align: middle;
                margin: 0 5px;
                border: 1px solid #ddd;
            }

            .vehicle-color {
                width: 20px;
                height: 20px;
                border-radius: 50%;
                border: 2px solid #e2e8f0;
            }

            .vehicle-status {
                padding: 4px 12px;
                border-radius: 20px;
                font-size: 12px;
                font-weight: 500;
            }

            .status-available {
                background: #d4edda;
                color: #155724;
            }

            .status-active {
                background: #d4edda;
                color: #155724;
            }

            .status-removed {
                background: #f8d7da;
                color: #721c24;
                border: 1px solid #f5c6cb;
            }

            .vehicle-details {
                display: flex;
                flex-direction: column;
                gap: 10px;
                margin-bottom: 20px;
                padding-top: 10px;
            }

            .detail-item {
                display: flex;
                justify-content: space-between;
                align-items: center;
                padding: 10px 0;
                border-bottom: 1px solid #eef2f7;
            }

            .detail-label {
                color: #666;
                font-size: 14px;
            }

            .detail-value {
                color: #1a1a2e;
                font-weight: 500;
                font-size: 14px;
            }

            .vehicle-actions {
                display: flex;
                gap: 10px;
                margin-top: auto;
                flex-wrap: wrap;
            }

            .action-btn {
                flex: 1 1 calc(33.333% - 7px);
                padding: 11px 14px;
                border-radius: 10px;
                border: 1px solid transparent;
                cursor: pointer;
                font-size: 13px;
                font-weight: 600;
                transition: all 0.3s;
                display: inline-flex;
                align-items: center;
                justify-content: center;
                gap: 7px;
                min-height: 42px;
                box-sizing: border-box;
                text-decoration: none;
                letter-spacing: 0.01em;
            }

            .btn-service {
                background: #1f3c88;
                color: white;
                box-shadow: 0 10px 20px rgba(31, 60, 136, 0.18);
            }

            .btn-service:hover {
                background: #17306f;
                transform: translateY(-1px);
            }

            .btn-service:disabled {
                background: #d1d5db;
                color: #6b7280;
                box-shadow: none;
                cursor: not-allowed;
            }

            .btn-edit {
                background: #f8fafc;
                color: #1f3c88;
                border-color: #d7dfef;
            }

            .btn-edit:hover {
                background: #eef3fb;
                border-color: #bdd0ef;
            }

            .btn-delete {
                background: #fff5f5;
                color: #c24141;
                border-color: #f3c4c4;
            }

            .btn-delete:hover {
                background: #feeaea;
                border-color: #e8a3a3;
            }

            .btn-restore {
                background: #e8f7ef;
                color: #1f7a4d;
                border-color: #bfe6cf;
            }

            .btn-restore:hover {
                background: #dbf2e5;
                border-color: #9ed5b8;
            }

            .action-btn i {
                font-size: 12px;
            }

            .action-btn:focus-visible {
                outline: 3px solid rgba(31, 60, 136, 0.18);
                outline-offset: 2px;
            }

            .action-btn:disabled:hover {
                transform: none;
            }

            @media (max-width: 960px) {
                .action-btn {
                    flex-basis: calc(50% - 5px);
                }
            }

            @media (max-width: 560px) {
                .action-btn {
                    flex-basis: 100%;
                }
            }

            /* Removed Vehicles Section */
            .removed-vehicles-section {
                margin-top: 40px;
                padding-top: 20px;
                border-top: 1px solid #e2e8f0;
            }

            .removed-header {
                display: flex;
                justify-content: space-between;
                align-items: center;
                margin-bottom: 20px;
            }

            .removed-header h3 {
                display: flex;
                align-items: center;
                gap: 10px;
                color: #1a1a2e;
            }

            .btn-toggle {
                background: none;
                border: 1px solid #2563eb;
                color: #2563eb;
                padding: 8px 16px;
                border-radius: 6px;
                cursor: pointer;
                display: flex;
                align-items: center;
                gap: 8px;
                font-size: 14px;
            }

            .removed-card {
                opacity: 0.8;
                border: 2px dashed #ddd;
            }

            .removed-card:hover {
                opacity: 1;
                border-color: #999;
            }

            .removed-info {
                font-size: 12px;
                color: #666;
                margin-bottom: 15px;
            }

            .removed-reason, .removed-date {
                margin-bottom: 5px;
                display: flex;
                align-items: center;
                gap: 8px;
            }

            /* Empty State */
            .empty-state {
                text-align: center;
                padding: 60px 20px;
                background: white;
                border-radius: 12px;
                box-shadow: 0 4px 12px rgba(0,0,0,0.05);
            }

            .empty-state i {
                font-size: 80px;
                color: #e2e8f0;
                margin-bottom: 20px;
            }

            .empty-state h3 {
                color: #1a1a2e;
                margin-bottom: 10px;
            }

            .empty-state p {
                color: #666;
                margin-bottom: 30px;
                max-width: 400px;
                margin-left: auto;
                margin-right: auto;
            }

            /* Modal Styles for Delete Confirmation */
            .modal {
                display: none;
                position: fixed;
                top: 0;
                left: 0;
                width: 100%;
                height: 100%;
                background: rgba(0,0,0,0.5);
                z-index: 1000;
                align-items: center;
                justify-content: center;
                padding: 20px;
            }

            .modal-content {
                background: white;
                border-radius: 12px;
                width: 100%;
                max-width: 600px;
                max-height: 90vh;
                overflow-y: auto;
                box-shadow: 0 10px 40px rgba(0,0,0,0.12);
            }

            .modal-header {
                display: flex;
                justify-content: space-between;
                align-items: center;
                padding: 20px;
                border-bottom: 1px solid #e2e8f0;
            }

            .modal-header h3 {
                margin: 0;
                color: #1a1a2e;
            }

            .close-btn {
                background: none;
                border: none;
                font-size: 24px;
                color: #666;
                cursor: pointer;
            }

            .modal-body {
                padding: 20px;
            }

            .warning-box {
                background: #fff3cd;
                border: 1px solid #ffeaa7;
                border-radius: 6px;
                padding: 12px;
                margin-top: 20px;
                display: flex;
                align-items: center;
                gap: 10px;
                color: #856404;
            }


            .modal-footer {
                display: flex;
                justify-content: flex-end;
                gap: 15px;
                padding: 20px;
                border-top: 1px solid #e2e8f0;
            }

            .btn-cancel {
                padding: 10px 20px;
                background: #f8f9fa;
                color: #666;
                border: 1px solid #e2e8f0;
                border-radius: 6px;
                cursor: pointer;
            }

            /* Responsive Design */
            @media (max-width: 768px) {
                .sidebar {
                    width: 70px;
                    padding: 20px 0;
                }

                .logo h1 span,
                .nav-link span,
                .user-profile span {
                    display: none;
                }

                .logo h1 {
                    justify-content: center;
                }

                .nav-link {
                    justify-content: center;
                    padding: 15px;
                }

                .nav-link i {
                    font-size: 18px;
                }

                .main-content {
                    margin-left: 70px;
                }

                .vehicles-grid {
                    grid-template-columns: 1fr;
                }

                .vehicle-actions {
                    flex-direction: column;
                }

                .garage-stats {
                    grid-template-columns: 1fr;
                }
            }
        </style>
    </head>
    <body>
        <!-- Sidebar -->
        <!-- Sidebar -->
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
                    <a href="${pageContext.request.contextPath}/customer/garage.jsp" class="nav-link active">
                        <i class="fas fa-car"></i>
                        <span>My Garage</span>
                    </a>
                </li>
                <li class="nav-item">
                    <a href="${pageContext.request.contextPath}/customer/booking" class="nav-link">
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
                    <a href="${pageContext.request.contextPath}/customer/settings" class="nav-link">
                        <i class="fas fa-cog"></i>
                        <span>Settings</span>
                    </a>
                </li>
            </ul>

            <div class="user-profile">
                <div style="display: flex; align-items: center; justify-content: center; gap: 15px; margin-bottom: 15px;">
                    <i class="fas fa-user-circle" style="font-size: 40px; color: #2563eb;"></i>
                    <div style="text-align: left;">
                        <h4 style="margin: 0; font-size: 14px;"><%= user.getFullName()%></h4>
                        <p style="margin: 0; font-size: 12px; color: #b0b3b8;">Customer</p>
                    </div>
                </div>

                <form action="${pageContext.request.contextPath}/auth" method="post" style="margin-top: 10px;">
                    <input type="hidden" name="action" value="logout">
                    <button type="submit" style="background: none; border: 1px solid #2563eb; color: white;
                            padding: 8px 16px; border-radius: 6px; cursor: pointer; width: 100%;
                            display: flex; align-items: center; justify-content: center; gap: 8px;">
                        <i class="fas fa-sign-out-alt"></i> Logout
                    </button>
                </form>
            </div>
        </div>
    </div>
</div>

<!-- Main Content -->
<div class="main-content">
    <div class="header">
        <h2>My Garage</h2>
        <a href="${pageContext.request.contextPath}/customer/add-vehicle.jsp" class="add-vehicle-btn">
            <i class="fas fa-plus-circle"></i>
            Add Vehicle
        </a>
    </div>

    <div class="garage-container">
        <% if (errorMessage != null) {%>
        <div class="message error-message">
            <%= errorMessage%>
        </div>
        <% } %>

        <% if (successMessage != null) {%>
        <div class="message success-message">
            <%= successMessage%>
        </div>
        <% }%>

        <div class="garage-header">
            <h3 style="font-size: 2rem; letter-spacing: -0.04em; margin-bottom: 10px;">Vehicle Collection</h3>
            <p style="max-width: 560px; color: rgba(255,255,255,0.78); line-height: 1.7;">Manage all your registered vehicles in one place and keep your garage information up to date.</p>

            <div class="garage-stats">
                <div class="stat-card">
                    <h4><%= totalVehicles%></h4>
                    <p>Active Vehicles</p>
                </div>
                <% if (deletedCount > 0) {%>
                <div class="stat-card stat-deleted">
                    <h4><%= deletedCount%></h4>
                    <p>Removed Vehicles</p>
                </div>
                <% }%>
                <div class="stat-card">
                    <h4><%= withDetails%></h4>
                    <p>With Details</p>
                </div>
                <div class="stat-card">
                    <h4><%= withPhotos%></h4>
                    <p>With Photos</p>
                </div>
            </div>
        </div>

        <% if (vehicles.isEmpty()) { %>
        <div class="empty-state">
            <i class="fas fa-car"></i>
            <h3>No Vehicles Added</h3>
            <p>You haven't added any vehicles to your garage yet. Add your first vehicle to get started with our services.</p>
            <a href="${pageContext.request.contextPath}/customer/add-vehicle.jsp" class="add-vehicle-btn" style="display: inline-flex;">
                <i class="fas fa-plus-circle"></i>
                Add Your First Vehicle
            </a>
        </div>
        <% } else { %>
        <div class="vehicles-grid">
            <% for (Vehicle vehicle : vehicles) {
                    String colorHex = "";
                    if (vehicle.getColor() != null) {
                        switch (vehicle.getColor()) {
                            case "Black":
                                colorHex = "#000000";
                                break;
                            case "White":
                                colorHex = "#ffffff";
                                break;
                            case "Silver":
                                colorHex = "#c0c0c0";
                                break;
                            case "Gray":
                                colorHex = "#808080";
                                break;
                            case "Blue":
                                colorHex = "#0000ff";
                                break;
                            case "Red":
                                colorHex = "#ff0000";
                                break;
                            case "Green":
                                colorHex = "#008000";
                                break;
                            case "Yellow":
                                colorHex = "#ffff00";
                                break;
                            case "Brown":
                                colorHex = "#a52a2a";
                                break;
                            case "Orange":
                                colorHex = "#ffa500";
                                break;
                            case "Purple":
                                colorHex = "#800080";
                                break;
                            case "Gold":
                                colorHex = "#ffd700";
                                break;
                            case "Beige":
                                colorHex = "#f5f5dc";
                                break;
                            default:
                                colorHex = "#2563eb";
                        }
                    } else {
                        colorHex = "#f8f9fa";
                    }
            %>
            <div class="vehicle-card">
                <div class="vehicle-image">
                    <% if (vehicle.getCarPhoto() != null && !vehicle.getCarPhoto().isEmpty()) {
                            String photoPath = request.getContextPath() + "/" + vehicle.getCarPhoto();
                    %>
                    <img src="<%= photoPath%>" alt="<%= vehicle.getBrandModel()%>" 
                         onerror="this.onerror=null; this.parentElement.innerHTML='<div class=&quot;placeholder&quot;><i class=&quot;fas fa-car&quot;></i></div>';">
                    <% } else { %>
                    <div class="placeholder">
                        <i class="fas fa-car"></i>
                    </div>
                    <% }%>
                </div>

                <div class="vehicle-content">
                    <div class="vehicle-header">
                        <div class="vehicle-info">
                            <h4><%= vehicle.getBrandModel()%></h4>
                            <div class="vehicle-subtitle">
                                <%= vehicle.getYearManufactured()%> • <%= vehicle.getLicensePlate()%>
                                <% if (vehicle.getColor() != null && !vehicle.getColor().isEmpty()) {%>
                                • <span class="color-indicator" style="background-color: <%= colorHex%>;"></span> <%= vehicle.getColor()%>
                                <% }%>
                            </div>
                        </div>
                        <div class="vehicle-status status-active">
                            <i class="fas fa-check-circle"></i> Active
                        </div>
                    </div>

                    <div class="vehicle-details">
                        <div class="detail-item">
                            <span class="detail-label">Vehicle ID:</span>
                            <span class="detail-value"><%= vehicle.getVehicleId()%></span>
                        </div>
                        <div class="detail-item">
                            <span class="detail-label">Status:</span>
                            <span class="detail-value" style="color: #10b981;">Active</span>
                        </div>
                    </div>

                    <div class="vehicle-actions">
                        <a href="${pageContext.request.contextPath}/customer/booking?vehicleId=<%= vehicle.getVehicleId()%>" 
                           class="action-btn btn-service">
                            <i class="fas fa-wrench"></i> Book Service
                        </a>
                        <a href="${pageContext.request.contextPath}/customer/editVehicle?id=<%= vehicle.getVehicleId()%>" 
                           class="action-btn btn-edit" 
                           title="Edit vehicle details"
                           onclick="console.log('Editing vehicle: <%= vehicle.getVehicleId()%>');">
                            <i class="fas fa-edit"></i> Edit
                        </a>
                        <button class="action-btn btn-delete" 
                                onclick="showDeleteModal('<%= vehicle.getVehicleId()%>', '<%= vehicle.getBrandModel()%>')">
                            <i class="fas fa-trash-alt"></i> Remove
                        </button>
                    </div>
                </div>
            </div>
            <% } %>
        </div>
        <% } %>

        <!-- Removed Vehicles Section -->
        <% if (deletedCount > 0) {%>
        <div class="removed-vehicles-section">
            <div class="removed-header">
                <h3>
                    <i class="fas fa-archive"></i>
                    Removed Vehicles (<%= deletedCount%>)
                </h3>
                <button class="btn-toggle" onclick="toggleRemovedVehicles()">
                    <i class="fas fa-chevron-down"></i> Show/Hide
                </button>
            </div>

            <div id="removedVehiclesList" style="display: none;">
                <div class="vehicles-grid">
                    <% for (Vehicle vehicle : deletedVehicles) {
                            String colorHex = "";
                            if (vehicle.getColor() != null) {
                                switch (vehicle.getColor()) {
                                    case "Black":
                                        colorHex = "#000000";
                                        break;
                                    case "White":
                                        colorHex = "#ffffff";
                                        break;
                                    case "Silver":
                                        colorHex = "#c0c0c0";
                                        break;
                                    case "Gray":
                                        colorHex = "#808080";
                                        break;
                                    case "Blue":
                                        colorHex = "#0000ff";
                                        break;
                                    case "Red":
                                        colorHex = "#ff0000";
                                        break;
                                    case "Green":
                                        colorHex = "#008000";
                                        break;
                                    case "Yellow":
                                        colorHex = "#ffff00";
                                        break;
                                    case "Brown":
                                        colorHex = "#a52a2a";
                                        break;
                                    case "Orange":
                                        colorHex = "#ffa500";
                                        break;
                                    case "Purple":
                                        colorHex = "#800080";
                                        break;
                                    case "Gold":
                                        colorHex = "#ffd700";
                                        break;
                                    case "Beige":
                                        colorHex = "#f5f5dc";
                                        break;
                                    default:
                                        colorHex = "#2563eb";
                                }
                            }
                    %>
                    <div class="vehicle-card removed-card">
                        <div class="vehicle-image" style="background: linear-gradient(135deg, #666 0%, #999 100%);">
                            <% if (vehicle.getCarPhoto() != null && !vehicle.getCarPhoto().isEmpty()) {
                                    String photoPath = request.getContextPath() + "/" + vehicle.getCarPhoto();
                            %>
                            <img src="<%= photoPath%>" alt="<%= vehicle.getBrandModel()%>"
                                 onerror="this.style.display='none'; this.parentElement.innerHTML='<div class=\"placeholder\"><i class=\"fas fa-car\"></i></div>';">
                            <% } else { %>
                            <div class="placeholder">
                                <i class="fas fa-car"></i>
                            </div>
                            <% }%>
                        </div>

                        <div class="vehicle-content">
                            <div class="vehicle-header">
                                <div class="vehicle-info">
                                    <h4><%= vehicle.getBrandModel()%></h4>
                                    <div class="vehicle-subtitle">
                                        <%= vehicle.getYearManufactured()%> • <%= vehicle.getLicensePlate()%>
                                        <% if (vehicle.getColor() != null && !vehicle.getColor().isEmpty()) {%>
                                        • <span class="color-indicator" style="background-color: <%= colorHex%>;"></span> <%= vehicle.getColor()%>
                                        <% } %>
                                    </div>
                                </div>
                                <div class="vehicle-status status-removed">
                                    <i class="fas fa-trash-alt"></i> Removed
                                </div>
                            </div>

                            <div class="vehicle-details">
                                <div class="removed-info">
                                    <% if (vehicle.getDeletionReason() != null && !vehicle.getDeletionReason().isEmpty()) {%>
                                    <div class="removed-reason">
                                        <i class="fas fa-comment-alt"></i>
                                        Reason: <%= vehicle.getDeletionReason()%>
                                    </div>
                                    <% } %>
                                    <% if (vehicle.getDeletedAt() != null) {%>
                                    <div class="removed-date">
                                        <i class="far fa-calendar-times"></i>
                                        Removed: <%= vehicle.getDeletedAt().toString().substring(0, 10)%>
                                    </div>
                                    <% }%>
                                </div>

                                <div class="vehicle-actions">
                                    <form method="post" action="${pageContext.request.contextPath}/customer/restoreVehicle" 
                                          style="display: inline; width: 100%;">
                                        <input type="hidden" name="vehicleId" value="<%= vehicle.getVehicleId()%>">
                                        <button type="submit" class="action-btn btn-restore" 
                                                onclick="return confirm('Restore this vehicle to your active garage?')">
                                            <i class="fas fa-undo"></i> Restore
                                        </button>
                                    </form>
                                </div>
                            </div>
                        </div>
                    </div>
                    <% } %>
                </div>
            </div>
        </div>
        <% }%>
    </div>
</div>

<!-- Delete Confirmation Modal -->
<div id="deleteModal" class="modal">
    <div class="modal-content">
        <div class="modal-header">
            <h3>Remove Vehicle</h3>
            <button class="close-btn" onclick="hideDeleteModal()">&times;</button>
        </div>
        <form id="deleteForm" method="post" action="${pageContext.request.contextPath}/customer/deleteVehicle">
            <div class="modal-body">
                <p>Are you sure you want to remove <strong id="vehicleName"></strong> from your garage?</p>
                <p class="note">Note: Your service history and data will be preserved for records.</p>

                <div class="reason-section">
                    <label>Reason for removal:</label>
                    <select id="deleteReason" name="reason" class="form-control" onchange="toggleCustomReason()">
                        <option value="VEHICLE_SOLD">Vehicle sold/traded in</option>
                        <option value="VEHICLE_SCRAPPED">Vehicle scrapped/destroyed</option>
                        <option value="DATA_CORRECTION">Incorrect information</option>
                        <option value="DUPLICATE_ENTRY">Duplicate entry</option>
                        <option value="TEMPORARY_VEHICLE">Temporary/rental vehicle</option>
                        <option value="OTHER">Other reason</option>
                    </select>

                    <div id="customReasonContainer" style="display: none; margin-top: 10px;">
                        <label>Please specify:</label>
                        <textarea id="customReason" name="customReason" class="form-control" rows="3" 
                                  placeholder="Please provide details..."></textarea>
                    </div>
                </div>

                <div class="warning-box">
                    <i class="fas fa-exclamation-triangle"></i>
                    <span>This action cannot be undone. The vehicle will be hidden but data preserved.</span>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-cancel" onclick="hideDeleteModal()">Cancel</button>
                <button type="submit" class="btn btn-delete">Remove Vehicle</button>
            </div>
        </form>
    </div>
</div>

<script>
    let currentVehicleId = '';

    function showDeleteModal(vehicleId, vehicleName) {
        currentVehicleId = vehicleId;
        document.getElementById('vehicleName').textContent = vehicleName;

        // Add vehicleId to form
        const form = document.getElementById('deleteForm');
        let existingInput = form.querySelector('input[name="vehicleId"]');
        if (!existingInput) {
            const input = document.createElement('input');
            input.type = 'hidden';
            input.name = 'vehicleId';
            input.value = vehicleId;
            form.appendChild(input);
        } else {
            existingInput.value = vehicleId;
        }

        document.getElementById('deleteModal').style.display = 'flex';
    }

    function hideDeleteModal() {
        document.getElementById('deleteModal').style.display = 'none';
        currentVehicleId = '';
        document.getElementById('customReasonContainer').style.display = 'none';
        document.getElementById('deleteReason').value = 'VEHICLE_SOLD';
        document.getElementById('customReason').value = '';
    }

    function toggleCustomReason() {
        const reason = document.getElementById('deleteReason').value;
        const container = document.getElementById('customReasonContainer');
        container.style.display = reason === 'OTHER' ? 'block' : 'none';
    }

    function toggleRemovedVehicles() {
        const list = document.getElementById('removedVehiclesList');
        const icon = document.querySelector('.btn-toggle i');

        if (list.style.display === 'none') {
            list.style.display = 'block';
            icon.className = 'fas fa-chevron-up';
        } else {
            list.style.display = 'none';
            icon.className = 'fas fa-chevron-down';
        }
    }

    function editVehicle(vehicleId) {
        // Implement edit functionality
        alert('Edit vehicle: ' + vehicleId);
        // window.location.href = '${pageContext.request.contextPath}/customer/edit-vehicle.jsp?id=' + vehicleId;
    }

    // Close modal when clicking outside
    document.getElementById('deleteModal').addEventListener('click', function (e) {
        if (e.target === this) {
            hideDeleteModal();
        }
    });

    // Prevent form submission if custom reason is required but empty
    document.getElementById('deleteForm').addEventListener('submit', function (e) {
        const reason = document.getElementById('deleteReason').value;
        const customReason = document.getElementById('customReason').value;

        if (reason === 'OTHER' && (!customReason || customReason.trim() === '')) {
            e.preventDefault();
            alert('Please specify the reason for removal.');
            document.getElementById('customReason').focus();
        }
    });
</script>
</body>
</html>
