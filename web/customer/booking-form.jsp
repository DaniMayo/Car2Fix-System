<%-- 
    Document   : booking-form
    Created on : 21 Jan 2026, 7:17:09 PM
    Author     : Danish
--%>

<%@ page import="model.User, model.Vehicle, model.ServiceType, java.util.List" %>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 3) {
        response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
        return;
    }

    Vehicle vehicle = (Vehicle) request.getAttribute("vehicle");
    List<ServiceType> serviceTypes = (List<ServiceType>) request.getAttribute("serviceTypes");
    List<String> categories = (List<String>) request.getAttribute("categories");

    if (vehicle == null || serviceTypes == null) {
        response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
        return;
    }

    String errorMessage = (String) session.getAttribute("errorMessage");
    session.removeAttribute("errorMessage");
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Book Service - Car2Fix</title>
        <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
        <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/flatpickr/dist/flatpickr.min.css">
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
                z-index: 1000;
                overflow-y: auto;
                box-shadow: 2px 0 8px rgba(0,0,0,0.1);
            }

            .sidebar .logo {
                padding: 0 16px 30px;
                border-bottom: 1px solid #2d3748;
                margin-bottom: 20px;
            }

            .sidebar .logo h1 {
                display: flex;
                align-items: center;
                gap: 10px;
                font-size: 22px;
                margin: 0;
                color: white;
            }

            .sidebar .logo i {
                color: #4e54c8;
                font-size: 24px;
            }

            .nav-menu {
                list-style: none;
                padding: 0;
                margin: 0;
            }

            .nav-item {
                margin: 0;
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
                margin: 0 8px;
            }

            .nav-link:hover, .nav-link.active {
                background: #4e54c8;
                color: white;
                padding-left: 20px;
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
                border: 2px solid #4e54c8;
                color: #4e54c8;
                padding: 10px 20px;
                border-radius: 6px;
                cursor: pointer;
                text-decoration: none;
                display: flex;
                align-items: center;
                gap: 8px;
                font-weight: 500;
                transition: all 0.3s;
            }

            .back-btn:hover {
                background: #4e54c8;
                color: white;
            }

            /* Booking Container */
            .booking-container {
                max-width: 1000px;
                margin: 0 auto;
            }

            .booking-steps {
                display: flex;
                margin-bottom: 40px;
                position: relative;
            }

            .step {
                flex: 1;
                text-align: center;
                position: relative;
                padding: 15px;
            }

            .step-number {
                width: 40px;
                height: 40px;
                background: #e2e8f0;
                color: #666;
                border-radius: 50%;
                display: flex;
                align-items: center;
                justify-content: center;
                margin: 0 auto 10px;
                font-weight: bold;
                font-size: 18px;
            }

            .step.active .step-number {
                background: #4e54c8;
                color: white;
            }

            .step.completed .step-number {
                background: #10b981;
                color: white;
            }

            .step-line {
                position: absolute;
                top: 20px;
                left: 0;
                right: 0;
                height: 2px;
                background: #e2e8f0;
                z-index: -1;
            }

            .booking-card {
                background: white;
                border-radius: 12px;
                padding: 40px;
                box-shadow: 0 4px 12px rgba(0,0,0,0.08);
                border: 1px solid #f0f0f0;
            }

            .vehicle-summary {
                display: flex;
                align-items: center;
                gap: 20px;
                padding: 20px;
                background: linear-gradient(135deg, #f8f9ff 0%, white 100%);
                border-radius: 10px;
                margin-bottom: 30px;
                border: 1px solid #e2e8f0;
            }

            .vehicle-icon {
                font-size: 48px;
                color: #4e54c8;
                width: 60px;
                height: 60px;
                display: flex;
                align-items: center;
                justify-content: center;
                background: #f0f2fa;
                border-radius: 10px;
            }

            .vehicle-info h4 {
                margin-bottom: 5px;
                color: #1a1a2e;
                font-size: 16px;
            }

            .vehicle-info p {
                color: #666;
                font-size: 14px;
                margin: 0;
            }

            /* Service Selection */
            .service-categories {
                display: flex;
                gap: 10px;
                margin-bottom: 20px;
                flex-wrap: wrap;
            }

            .category-btn {
                padding: 8px 16px;
                background: white;
                border: 2px solid #e2e8f0;
                border-radius: 20px;
                cursor: pointer;
                font-size: 14px;
                transition: all 0.3s;
                font-weight: 500;
            }

            .category-btn:hover {
                border-color: #4e54c8;
                color: #4e54c8;
            }

            .category-btn.active {
                background: #4e54c8;
                color: white;
                border-color: #4e54c8;
                box-shadow: 0 4px 12px rgba(78, 84, 200, 0.2);
            }

            .service-grid {
                display: grid;
                grid-template-columns: repeat(auto-fill, minmax(300px, 1fr));
                gap: 20px;
                margin-bottom: 30px;
            }

            .service-card {
                border: 2px solid #e2e8f0;
                border-radius: 10px;
                padding: 20px;
                cursor: pointer;
                transition: all 0.3s;
                background: white;
                position: relative;
            }

            .service-card:hover {
                border-color: #4e54c8;
                transform: translateY(-4px);
                box-shadow: 0 8px 16px rgba(78, 84, 200, 0.1);
            }

            .service-card.selected {
                border-color: #4e54c8;
                background: linear-gradient(135deg, #eef2ff 0%, #ffffff 100%);
                box-shadow: 0 10px 24px rgba(78, 84, 200, 0.18);
            }

            .service-card.selected::after {
                content: '\f00c';
                font-family: 'Font Awesome 6 Free';
                font-weight: 900;
                position: absolute;
                top: 14px;
                right: 14px;
                width: 28px;
                height: 28px;
                border-radius: 50%;
                background: #4e54c8;
                color: white;
                display: flex;
                align-items: center;
                justify-content: center;
                font-size: 12px;
                box-shadow: 0 6px 14px rgba(78, 84, 200, 0.28);
            }

            .service-header {
                display: flex;
                justify-content: space-between;
                align-items: start;
                margin-bottom: 10px;
            }

            .service-name {
                font-weight: 600;
                color: #1a1a2e;
            }

            .service-price {
                color: #10b981;
                font-weight: bold;
            }

            .service-description {
                color: #666;
                font-size: 14px;
                margin-top: 10px;
            }

            .selected-services-panel {
                margin-bottom: 22px;
                padding: 16px 18px;
                border: 1px solid #dbe4ff;
                border-radius: 12px;
                background: linear-gradient(135deg, #f8faff 0%, #eef3ff 100%);
            }

            .selected-services-panel h4 {
                margin: 0 0 10px;
                font-size: 15px;
                color: #243b7a;
            }

            .selected-services-empty {
                color: #6b7280;
                font-size: 14px;
            }

            .selected-services-list {
                display: grid;
                gap: 10px;
                margin-bottom: 12px;
            }

            .selected-service-chip {
                display: flex;
                align-items: center;
                justify-content: space-between;
                gap: 12px;
                width: 100%;
                padding: 12px 14px;
                border-radius: 10px;
                background: #ffffff;
                border: 1px solid #c7d2fe;
                box-shadow: 0 4px 10px rgba(78, 84, 200, 0.08);
            }

            .selected-service-chip-label {
                flex: 1;
                min-width: 0;
                color: #1a1a2e;
                font-size: 14px;
                font-weight: 600;
                line-height: 1.4;
                word-break: break-word;
            }

            .selected-service-chip button {
                width: 28px;
                height: 28px;
                border: 1px solid #c7d2fe;
                border-radius: 50%;
                background: #f8faff;
                color: #4e54c8;
                cursor: pointer;
                padding: 0;
                font-size: 12px;
                flex-shrink: 0;
                display: inline-flex;
                align-items: center;
                justify-content: center;
            }

            .selected-service-chip button:hover {
                background: #4e54c8;
                color: #ffffff;
                border-color: #4e54c8;
            }

            .selected-services-total {
                display: flex;
                justify-content: space-between;
                align-items: center;
                gap: 16px;
                flex-wrap: wrap;
                color: #374151;
                font-size: 14px;
            }

            .selected-services-total strong {
                color: #1a1a2e;
            }

            /* Date & Time Selection */
            .datetime-section {
                display: grid;
                grid-template-columns: 1fr 1fr;
                gap: 30px;
                margin-bottom: 30px;
            }

            .form-group {
                margin-bottom: 20px;
            }

            .form-label {
                display: block;
                margin-bottom: 8px;
                color: #555;
                font-weight: 500;
            }

            .form-control {
                width: 100%;
                padding: 12px;
                border: 2px solid #e2e8f0;
                border-radius: 8px;
                font-size: 16px;
                transition: all 0.3s;
            }

            .form-control:focus {
                outline: none;
                border-color: #4e54c8;
                box-shadow: 0 0 0 3px rgba(78, 84, 200, 0.1);
            }

            .time-slots {
                display: grid;
                grid-template-columns: repeat(auto-fill, minmax(100px, 1fr));
                gap: 10px;
                margin-top: 10px;
            }

            .time-slot {
                padding: 10px;
                text-align: center;
                border: 2px solid #e2e8f0;
                border-radius: 6px;
                cursor: pointer;
                transition: all 0.3s;
                background: white;
            }

            .time-slot:hover {
                border-color: #4e54c8;
                transform: scale(1.05);
            }

            .time-slot.selected {
                background: #4e54c8;
                color: white;
                border-color: #4e54c8;
                box-shadow: 0 4px 8px rgba(78, 84, 200, 0.2);
            }

            .time-slot.unavailable {
                background: #f8f9fa;
                color: #999;
                cursor: not-allowed;
                border-color: #e2e8f0;
            }

            /* Notes Section */
            .notes-section {
                background: #fdfdfd;
                border: 1px dashed #cbd5e1;
                padding: 20px;
                border-radius: 10px;
                margin-top: 25px;
            }

            .notes-section .form-label {
                display: flex;
                align-items: center;
                gap: 8px;
                color: #475569;
                font-weight: 600;
            }

            .notes-section .form-label i {
                color: #4e54c8;
            }

            .notes-section textarea {
                width: 100%;
                padding: 14px;
                border: 2px solid #e2e8f0;
                border-radius: 8px;
                font-size: 15px;
                resize: vertical;
                min-height: 120px;
                transition: all 0.3s;
                background: #fff;
            }

            .notes-section textarea:focus {
                outline: none;
                border-color: #4e54c8;
                box-shadow: 0 0 0 3px rgba(78, 84, 200, 0.1);
                background: #fff;
            }

            /* Booking Summary */
            .booking-summary {
                background: #f8f9ff;
                border-radius: 10px;
                padding: 25px;
                margin-top: 30px;
                border: 1px solid #e2e8f0;
            }

            .summary-item {
                display: flex;
                justify-content: space-between;
                margin-bottom: 15px;
                padding-bottom: 15px;
                border-bottom: 1px solid #e2e8f0;
                font-size: 15px;
            }

            .summary-item:last-child {
                margin-bottom: 0;
                padding-bottom: 0;
                border-bottom: none;
            }

            .summary-total {
                display: flex;
                justify-content: space-between;
                font-size: 18px;
                font-weight: bold;
                color: #1a1a2e;
                margin-top: 20px;
                padding-top: 20px;
                border-top: 2px solid #e2e8f0;
            }

            /* Actions */
            .booking-actions {
                display: flex;
                justify-content: space-between;
                margin-top: 30px;
                padding-top: 20px;
                border-top: 1px solid #e2e8f0;
            }

            .btn {
                padding: 14px 30px;
                border-radius: 8px;
                font-size: 16px;
                font-weight: 500;
                cursor: pointer;
                border: none;
                display: flex;
                align-items: center;
                gap: 8px;
                text-decoration: none;
                transition: all 0.3s;
            }

            .btn-prev {
                background: #f8f9fa;
                color: #666;
                border: 2px solid #e2e8f0;
            }

            .btn-prev:hover {
                background: white;
                border-color: #4e54c8;
                color: #4e54c8;
            }

            .btn-next {
                background: #4e54c8;
                color: white;
            }

            .btn-next:hover {
                background: #3d4399;
                transform: translateY(-2px);
                box-shadow: 0 4px 12px rgba(78, 84, 200, 0.3);
            }

            .btn-submit {
                background: #10b981;
                color: white;
            }

            .btn-submit:hover {
                background: #059669;
                transform: translateY(-2px);
                box-shadow: 0 4px 12px rgba(16, 185, 129, 0.3);
            }

            /* Error Message */
            .error-message {
                background: linear-gradient(135deg, #ffebee 0%, #ffcdd2 100%);
                color: #c62828;
                padding: 15px 20px;
                border-radius: 8px;
                margin-bottom: 20px;
                text-align: center;
                border-left: 4px solid #c62828;
                font-weight: 500;
            }

            /* Responsive */
            @media (max-width: 768px) {
                .sidebar {
                    width: 250px;
                }

                .main-content {
                    margin-left: 250px;
                    padding: 20px;
                }

                .header {
                    flex-direction: column;
                    align-items: flex-start;
                    gap: 15px;
                }

                .datetime-section {
                    grid-template-columns: 1fr;
                }

                .service-grid {
                    grid-template-columns: 1fr;
                }

                .booking-actions {
                    gap: 10px;
                }

                .btn {
                    flex: 1;
                    justify-content: center;
                }
            }

            @media (max-width: 600px) {
                .sidebar {
                    width: 70px;
                }

                .sidebar .logo span {
                    display: none;
                }

                .nav-link span {
                    display: none;
                }

                .nav-link {
                    justify-content: center;
                    gap: 0;
                }

                .main-content {
                    margin-left: 70px;
                }

                .header h2 {
                    font-size: 20px;
                }

                .back-btn {
                    padding: 8px 12px;
                    font-size: 14px;
                }

                .booking-card {
                    padding: 20px;
                }

                .vehicle-summary {
                    gap: 15px;
                }

                .vehicle-icon {
                    width: 50px;
                    height: 50px;
                    font-size: 32px;
                }

                .btn {
                    padding: 12px 16px;
                    font-size: 14px;
                }
            }
        </style>
    </head>
    <body>
        <!-- Sidebar (same as other pages) -->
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
                    <a href="${pageContext.request.contextPath}/customer/booking" class="nav-link active" >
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
                    <i class="fas fa-user-circle" style="font-size: 40px; color: #4e54c8;"></i>
                    <div style="text-align: left;">
                        <h4 style="margin: 0; font-size: 14px;"><%= user.getFullName()%></h4>
                        <p style="margin: 0; font-size: 12px; color: #b0b3b8;">Customer</p>
                    </div>
                </div>

                <form action="${pageContext.request.contextPath}/auth" method="post" style="margin-top: 10px;">
                    <input type="hidden" name="action" value="logout">
                    <button type="submit" style="background: none; border: 1px solid #4e54c8; color: white;
                            padding: 8px 16px; border-radius: 6px; cursor: pointer; width: 100%;
                            display: flex; align-items: center; justify-content: center; gap: 8px;">
                        <i class="fas fa-sign-out-alt"></i> Logout
                    </button>
                </form>
            </div>
        </div>

        <!-- Main Content -->
        <div class="main-content">
            <div class="header">
                <h2>Book Service</h2>
                <a href="${pageContext.request.contextPath}/customer/garage.jsp" class="back-btn">
                    <i class="fas fa-arrow-left"></i> Back to Garage
                </a>
            </div>

            <div class="booking-container">
                <!-- Booking Steps -->
                <div class="booking-steps">
                    <div class="step active" id="step1">
                        <div class="step-number">1</div>
                        <div>Select Service</div>
                    </div>
                    <div class="step" id="step2">
                        <div class="step-number">2</div>
                        <div>Date & Time</div>
                    </div>
                    <div class="step" id="step3">
                        <div class="step-number">3</div>
                        <div>Confirm</div>
                    </div>
                    <div class="step-line"></div>
                </div>

                <!-- Error Message -->
                <% if (errorMessage != null) {%>
                <div class="error-message">
                    <%= errorMessage%>
                </div>
                <% }%>

                <!-- Vehicle Summary -->
                <div class="vehicle-summary">
                    <div class="vehicle-icon">
                        <i class="fas fa-car"></i>
                    </div>
                    <div class="vehicle-info">
                        <h4><%= vehicle.getBrandModel()%></h4>
                        <p><%= vehicle.getLicensePlate()%> • <%= vehicle.getYearManufactured()%> • <%= vehicle.getColor()%></p>
                    </div>
                </div>

                <!-- Booking Form -->
                <form id="bookingForm" action="${pageContext.request.contextPath}/customer/booking" method="post">
                    <input type="hidden" name="vehicleId" value="<%= vehicle.getVehicleId()%>">
                    <input type="hidden" name="serviceTypeIds" id="selectedServiceIds" value="">
                    <input type="hidden" name="serviceTypeNames" id="selectedServiceNames" value="">

                    <div class="booking-card">
                        <!-- Step 1: Service Selection -->
                        <div id="step1-content">
                            <h3 style="margin-bottom: 20px; color: #1a1a2e;">Select Service Type(s)</h3>
                            <p style="margin-bottom: 18px; color: #666;">Choose one or more services for the same visit.</p>

                            <div class="selected-services-panel">
                                <h4>Selected Services</h4>
                                <div id="selectedServicesList" class="selected-services-list" style="display: none;"></div>
                                <div id="selectedServicesEmpty" class="selected-services-empty">No service selected yet.</div>
                                <div class="selected-services-total">
                                    <span>Total selected: <strong id="selectedServicesCount">0</strong></span>
                                    <span>Estimated total: <strong id="selectedServicesPrice">RM 0.00</strong></span>
                                </div>
                            </div>

                            <!-- Service Categories -->
                            <div class="service-categories">
                                <button type="button" class="category-btn active" data-category="all">All Services</button>
                                <% for (String category : categories) {%>
                                <button type="button" class="category-btn" data-category="<%= category%>">
                                    <%= category%>
                                </button>
                                <% } %>
                            </div>

                            <!-- Service Grid -->
                            <div class="service-grid" id="serviceGrid">
                                <% for (ServiceType service : serviceTypes) {%>
                                <div class="service-card" data-service-id="<%= service.getServiceId()%>" 
                                     data-category="<%= service.getCategory()%>"
                                     data-price="<%= service.getBasePrice()%>"
                                     data-duration="<%= service.getEstimatedDuration() != null ? service.getEstimatedDuration() : ""%>">
                                    <div class="service-header">
                                        <div class="service-name"><%= service.getServiceName()%></div>
                                        <div class="service-price"><%= service.getFormattedPrice()%></div>
                                    </div>
                                    <div class="service-description">
                                        <%= service.getDescription()%>
                                    </div>
                                </div>
                                <% }%>
                            </div>

                        </div>

                        <!-- Step 2: Date & Time Selection -->
                        <div id="step2-content" style="display: none;">
                            <h3 style="margin-bottom: 20px; color: #1a1a2e;">Select Date & Time</h3>

                            <div class="datetime-section">
                                <div class="form-group">
                                    <label class="form-label">Select Date</label>
                                    <input type="date" name="requestedDate" id="requestedDate" 
                                           class="form-control" required min="<%= new java.sql.Date(System.currentTimeMillis())%>">
                                </div>

                                <div class="form-group">
                                    <label class="form-label">Select Time</label>
                                    <select name="requestedTime" id="requestedTime" class="form-control" required>
                                        <option value="">Select Time</option>
                                        <%
                                            String[] timeSlots = {"09:00", "09:30", "10:00", "10:30", "11:00", "11:30",
                                                "14:00", "14:30", "15:00", "15:30", "16:00", "16:30"};
                                            for (String time : timeSlots) {
                                        %>
                                        <option value="<%= time%>"><%= time%></option>
                                        <% }%>
                                    </select>
                                </div>
                            </div>

                            <div class="form-group notes-section">
                                <label class="form-label">
                                    <i class="far fa-comment-alt"></i> Additional Notes (Optional)
                                </label>
                                <textarea name="notes" placeholder="Tell us about any specific issues, symptoms, or special requests..."></textarea>
                            </div>
                        </div>

                        <!-- Step 3: Booking Summary -->
                        <div id="step3-content" style="display: none;">
                            <h3 style="margin-bottom: 20px; color: #1a1a2e;">Booking Summary</h3>

                            <div class="booking-summary">
                                <div class="summary-item">
                                    <span>Vehicle:</span>
                                    <span><%= vehicle.getBrandModel()%> (<%= vehicle.getLicensePlate()%>)</span>
                                </div>
                                <div class="summary-item">
                                    <span>Services:</span>
                                    <span id="summaryService">-</span>
                                </div>
                                <div class="summary-item">
                                    <span>Date:</span>
                                    <span id="summaryDate">-</span>
                                </div>
                                <div class="summary-item">
                                    <span>Time:</span>
                                    <span id="summaryTime">-</span>
                                </div>
                                <div class="summary-total">
                                    <span>Estimated Total:</span>
                                    <span id="summaryPrice">-</span>
                                </div>
                            </div>

                            <div style="margin-top: 20px; padding: 15px; background: #e8f4ff; border-radius: 8px;">
                                <p style="color: #1a73e8; margin-bottom: 10px;">
                                    <i class="fas fa-info-circle"></i> 
                                    <strong>Booking Process:</strong>
                                </p>
                                <ol style="color: #666; padding-left: 20px; font-size: 14px;">
                                    <li>Submit your booking request (Status: Pending)</li>
                                    <li>Our staff will review and confirm your booking</li>
                                    <li>You'll receive notification when status changes</li>
                                    <li>Arrive on time for your scheduled service</li>
                                </ol>
                            </div>
                        </div>

                        <!-- Navigation Buttons -->
                        <div class="booking-actions">
                            <button type="button" class="btn btn-prev" id="prevBtn" style="display: none;">
                                <i class="fas fa-arrow-left"></i> Previous
                            </button>
                            <button type="button" class="btn btn-next" id="nextBtn">
                                Next <i class="fas fa-arrow-right"></i>
                            </button>
                            <button type="submit" class="btn btn-submit" id="submitBtn" style="display: none;">
                                <i class="fas fa-calendar-check"></i> Confirm Booking
                            </button>
                        </div>
                    </div>
                </form>
            </div>
        </div>

        <script src="https://cdn.jsdelivr.net/npm/flatpickr"></script>
        <script>
            let currentStep = 1;
            let selectedServices = [];
            let selectedDate = null;
            let selectedTime = null;

            // Initialize date picker
            const today = new Date();
            const minDate = today.toISOString().split('T')[0];

            // Set min date to today
            document.getElementById('requestedDate').min = minDate;

            // Service selection
            document.querySelectorAll('.service-card').forEach(card => {
                card.addEventListener('click', function () {
                    const service = {
                        id: this.dataset.serviceId,
                        name: this.querySelector('.service-name').textContent,
                        price: this.dataset.price,
                        duration: this.dataset.duration
                    };

                    const existingIndex = selectedServices.findIndex(item => item.id === service.id);
                    if (existingIndex >= 0) {
                        selectedServices.splice(existingIndex, 1);
                        this.classList.remove('selected');
                    } else {
                        selectedServices.push(service);
                        this.classList.add('selected');
                    }

                    document.getElementById('selectedServiceIds').value = selectedServices.map(item => item.id).join(',');
                    document.getElementById('selectedServiceNames').value = selectedServices.map(item => item.name).join(', ');
                    renderSelectedServices();
                });
            });

            // Category filtering
            document.querySelectorAll('.category-btn').forEach(btn => {
                btn.addEventListener('click', function () {
                    // Update active category
                    document.querySelectorAll('.category-btn').forEach(b => {
                        b.classList.remove('active');
                    });
                    this.classList.add('active');

                    const category = this.dataset.category;
                    const services = document.querySelectorAll('.service-card');

                    services.forEach(service => {
                        if (category === 'all' || service.dataset.category === category) {
                            service.style.display = 'block';
                        } else {
                            service.style.display = 'none';
                        }
                    });
                });
            });

            // Step navigation
            document.getElementById('nextBtn').addEventListener('click', function () {
                if (validateCurrentStep()) {
                    if (currentStep === 1) {
                        // Move to step 2
                        showStep(2);
                    } else if (currentStep === 2) {
                        // Update summary and move to step 3
                        updateSummary();
                        showStep(3);
                    }
                }
            });

            document.getElementById('prevBtn').addEventListener('click', function () {
                if (currentStep > 1) {
                    showStep(currentStep - 1);
                }
            });

            function showStep(step) {
                // Hide all steps
                document.getElementById('step1-content').style.display = 'none';
                document.getElementById('step2-content').style.display = 'none';
                document.getElementById('step3-content').style.display = 'none';

                // Update step indicators
                document.querySelectorAll('.step').forEach((stepEl, index) => {
                    stepEl.classList.remove('active', 'completed');
                    if (index + 1 < step) {
                        stepEl.classList.add('completed');
                    } else if (index + 1 === step) {
                        stepEl.classList.add('active');
                    }
                });

                // Show current step
                document.getElementById('step' + step + '-content').style.display = 'block';

                // Update buttons
                if (step === 1) {
                    document.getElementById('prevBtn').style.display = 'none';
                    document.getElementById('nextBtn').style.display = 'flex';
                    document.getElementById('submitBtn').style.display = 'none';
                } else if (step === 2) {
                    document.getElementById('prevBtn').style.display = 'flex';
                    document.getElementById('nextBtn').style.display = 'flex';
                    document.getElementById('submitBtn').style.display = 'none';
                } else if (step === 3) {
                    document.getElementById('prevBtn').style.display = 'flex';
                    document.getElementById('nextBtn').style.display = 'none';
                    document.getElementById('submitBtn').style.display = 'flex';
                }

                currentStep = step;
            }

            function validateCurrentStep() {
                if (currentStep === 1) {
                    if (!selectedServices.length) {
                        alert('Please select at least one service.');
                        return false;
                    }
                    return true;
                } else if (currentStep === 2) {
                    const date = document.getElementById('requestedDate').value;
                    const time = document.getElementById('requestedTime').value;

                    if (!date) {
                        alert('Please select a date.');
                        return false;
                    }

                    if (!time) {
                        alert('Please select a time.');
                        return false;
                    }

                    selectedDate = date;
                    selectedTime = time;
                    return true;
                }
                return true;
            }

            function renderSelectedServices() {
                const list = document.getElementById('selectedServicesList');
                const empty = document.getElementById('selectedServicesEmpty');
                const count = document.getElementById('selectedServicesCount');
                const total = document.getElementById('selectedServicesPrice');

                if (!list || !empty || !count || !total) {
                    return;
                }

                list.innerHTML = '';

                if (!selectedServices.length) {
                    list.style.display = 'none';
                    empty.style.display = 'block';
                    count.textContent = '0';
                    total.textContent = 'RM 0.00';
                    return;
                }

                list.style.display = 'flex';
                empty.style.display = 'none';

                selectedServices.forEach(service => {
                    const chip = document.createElement('div');
                    chip.className = 'selected-service-chip';

                    const label = document.createElement('div');
                    label.className = 'selected-service-chip-label';
                    label.textContent = service.name;

                    const removeButton = document.createElement('button');
                    removeButton.type = 'button';
                    removeButton.dataset.serviceId = service.id;
                    removeButton.setAttribute('aria-label', 'Remove service');
                    removeButton.innerHTML = '<i class="fas fa-times"></i>';

                    chip.appendChild(label);
                    chip.appendChild(removeButton);
                    list.appendChild(chip);
                });

                count.textContent = String(selectedServices.length);
                const totalPrice = selectedServices.reduce((sum, service) => sum + parseFloat(service.price || 0), 0);
                total.textContent = 'RM ' + totalPrice.toFixed(2);

                list.querySelectorAll('button[data-service-id]').forEach(button => {
                    button.addEventListener('click', function () {
                        removeSelectedService(this.dataset.serviceId);
                    });
                });
            }

            function removeSelectedService(serviceId) {
                const nextServices = selectedServices.filter(service => service.id !== serviceId);
                if (nextServices.length === selectedServices.length) {
                    return;
                }
                selectedServices = nextServices;

                document.querySelectorAll('.service-card').forEach(card => {
                    if (card.dataset.serviceId === serviceId) {
                        card.classList.remove('selected');
                    }
                });

                document.getElementById('selectedServiceIds').value = selectedServices.map(item => item.id).join(',');
                document.getElementById('selectedServiceNames').value = selectedServices.map(item => item.name).join(', ');
                renderSelectedServices();
            }

            function updateSummary() {
                if (selectedServices.length) {
                    const totalPrice = selectedServices.reduce((sum, service) => sum + parseFloat(service.price || 0), 0);
                    document.getElementById('summaryService').textContent = selectedServices.map(service => service.name).join(', ');
                    document.getElementById('summaryPrice').textContent = 'RM ' + totalPrice.toFixed(2);
                }

                if (selectedDate) {
                    const date = new Date(selectedDate);
                    document.getElementById('summaryDate').textContent =
                            date.toLocaleDateString('en-US', {weekday: 'long', year: 'numeric', month: 'long', day: 'numeric'});
                }

                if (selectedTime) {
                    document.getElementById('summaryTime').textContent = selectedTime;
                }
            }

            // Form validation before submission
            document.getElementById('bookingForm').addEventListener('submit', function (e) {
                if (!selectedServices.length || !selectedDate || !selectedTime) {
                    e.preventDefault();
                    alert('Please complete all steps before submitting.');
                    return false;
                }

                // Optional: Show confirmation dialog
                const confirmed = confirm('Are you sure you want to submit this booking request?');
                if (!confirmed) {
                    e.preventDefault();
                }
            });

            renderSelectedServices();
        </script>
    </body>
</html>
