<%@ page import="model.User, model.Vehicle, model.Booking, java.util.List, java.util.Map, java.util.HashMap, java.util.ArrayList" %>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 3) {
        response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
        return;
    }

    List<Vehicle> vehicles = (List<Vehicle>) request.getAttribute("vehicles");
    List<Booking> recentBookings = (List<Booking>) request.getAttribute("recentBookings");
    Map<String, String> vehicleStatuses = (Map<String, String>) request.getAttribute("vehicleStatuses");
    Map<String, Integer> vehicleBookingCounts = (Map<String, Integer>) request.getAttribute("vehicleBookingCounts");
    Map<String, List<Booking>> vehicleUpcomingBookings = (Map<String, List<Booking>>) request.getAttribute("vehicleUpcomingBookings");

    // Initialize if null
    if (vehicles == null) {
        vehicles = new ArrayList<>();
    }
    if (recentBookings == null) {
        recentBookings = new ArrayList<>();
    }
    if (vehicleStatuses == null) {
        vehicleStatuses = new HashMap<>();
    }
    if (vehicleBookingCounts == null) {
        vehicleBookingCounts = new HashMap<>();
    }
    if (vehicleUpcomingBookings == null) {
        vehicleUpcomingBookings = new HashMap<>();
    }

    List<Booking> ongoingBookings = new ArrayList<>();
    List<Booking> completedBookings = new ArrayList<>();
    for (Booking booking : recentBookings) {
        if ("Completed".equals(booking.getStatus())) {
            completedBookings.add(booking);
        } else if ("Pending".equals(booking.getStatus())
                || "Confirmed".equals(booking.getStatus())
                || "Scheduled".equals(booking.getStatus())
                || "In Progress".equals(booking.getStatus())) {
            ongoingBookings.add(booking);
        }
    }

    int totalVehicles = vehicles.size();
    int activeServicesCount = ongoingBookings.size();
    int completedServicesCount = completedBookings.size();
    int upcomingVehicleCount = 0;
    for (Integer count : vehicleBookingCounts.values()) {
        if (count != null && count > 0) {
            upcomingVehicleCount++;
        }
    }
    int readyVehicleCount = Math.max(0, totalVehicles - upcomingVehicleCount);

    // Handle redirect if data is missing
    if (vehicles == null || recentBookings == null) {
        response.sendRedirect(request.getContextPath() + "/customer/dashboard");
        return;
    }
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>My Dashboard - Car2Fix</title>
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
                z-index: 1000;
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

            .user-profile img {
                width: 50px;
                height: 50px;
                border-radius: 50%;
                margin-bottom: 10px;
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

            .header-copy p {
                margin-top: 6px;
                color: #6b7280;
                font-size: 14px;
            }

            .user-info {
                display: flex;
                align-items: center;
                gap: 15px;
            }

            .overview-hero {
                position: relative;
                overflow: hidden;
                background: linear-gradient(135deg, #141b2d 0%, #243254 58%, #2563eb 100%);
                border-radius: 20px;
                padding: 30px;
                color: white;
                margin-bottom: 24px;
                box-shadow: 0 18px 42px rgba(20, 27, 45, 0.18);
            }

            .overview-hero::after {
                content: "";
                position: absolute;
                inset: auto -60px -80px auto;
                width: 220px;
                height: 220px;
                background: radial-gradient(circle, rgba(255,255,255,0.18), transparent 68%);
            }

            .overview-hero-content {
                position: relative;
                z-index: 1;
                display: flex;
                justify-content: space-between;
                gap: 24px;
                align-items: flex-start;
            }

            .overview-hero h3 {
                font-size: 2rem;
                letter-spacing: -0.04em;
                margin-bottom: 10px;
            }

            .overview-hero p {
                max-width: 560px;
                color: rgba(255, 255, 255, 0.78);
                line-height: 1.7;
                font-size: 0.96rem;
            }

            .hero-highlight {
                min-width: 220px;
                background: rgba(255, 255, 255, 0.08);
                border: 1px solid rgba(255,255,255,0.14);
                border-radius: 16px;
                padding: 18px 18px 16px;
                backdrop-filter: blur(8px);
            }

            .hero-highlight-label {
                font-size: 0.78rem;
                text-transform: uppercase;
                letter-spacing: 0.08em;
                color: rgba(255,255,255,0.66);
                margin-bottom: 8px;
            }

            .hero-highlight-number {
                font-size: 2rem;
                font-weight: 700;
                letter-spacing: -0.04em;
                margin-bottom: 6px;
            }

            .hero-highlight-note {
                font-size: 0.88rem;
                color: rgba(255,255,255,0.76);
                line-height: 1.6;
            }

            .stats-grid {
                display: grid;
                grid-template-columns: repeat(4, minmax(0, 1fr));
                gap: 16px;
                margin-bottom: 26px;
            }

            .stat-summary {
                background: white;
                border-radius: 16px;
                padding: 20px;
                border: 1px solid #e2e8f0;
                box-shadow: 0 8px 20px rgba(15, 23, 42, 0.05);
            }

            .stat-summary .label {
                display: flex;
                align-items: center;
                gap: 8px;
                color: #6b7280;
                font-size: 13px;
                margin-bottom: 12px;
            }

            .stat-summary .value {
                font-size: 30px;
                font-weight: 700;
                letter-spacing: -0.04em;
                color: #1a1a2e;
                margin-bottom: 6px;
            }

            .stat-summary .meta {
                color: #6b7280;
                font-size: 13px;
            }

            .notification-btn {
                background: none;
                border: none;
                font-size: 20px;
                color: #666;
                cursor: pointer;
                position: relative;
                width: 40px;
                height: 40px;
                display: flex;
                align-items: center;
                justify-content: center;
                border-radius: 50%;
                transition: all 0.3s;
            }

            .notification-btn:hover {
                background: #f0f0f0;
            }

            .notification-count {
                position: absolute;
                top: -5px;
                right: -5px;
                background: #ff4757;
                color: white;
                border-radius: 50%;
                width: 20px;
                height: 20px;
                font-size: 12px;
                display: flex;
                align-items: center;
                justify-content: center;
                font-weight: bold;
            }

            /* Dashboard Content */
            .dashboard-content {
                display: grid;
                grid-template-columns: 2fr 1fr;
                gap: 30px;
            }

            /* My Garage Section */
            .garage-section {
                background: linear-gradient(180deg, #ffffff 0%, #f8f9ff 100%);
                border-radius: 20px;
                padding: 28px;
                border: 1px solid #e2e8f0;
                box-shadow: 0 14px 30px rgba(15, 23, 42, 0.06);
                margin-bottom: 30px;
            }

            .section-header {
                display: flex;
                justify-content: space-between;
                align-items: center;
                margin-bottom: 24px;
            }

            .section-header h3 {
                font-size: 22px;
                font-weight: 700;
                color: #1a1a2e;
            }

            .add-vehicle-btn {
                background: linear-gradient(135deg, #2563eb 0%, #1d4ed8 100%);
                color: white;
                border: none;
                padding: 11px 18px;
                border-radius: 12px;
                cursor: pointer;
                display: flex;
                align-items: center;
                gap: 8px;
                font-size: 14px;
                font-weight: 500;
                text-decoration: none;
                transition: all 0.3s;
            }

            .add-vehicle-btn:hover {
                background: #3a3fa0;
                transform: translateY(-2px);
                box-shadow: 0 4px 12px rgba(78, 84, 200, 0.2);
            }

            .vehicle-list {
                display: flex;
                flex-direction: column;
                gap: 16px;
            }

            .vehicle-card {
                border: 1px solid #dbe4f0;
                border-radius: 18px;
                padding: 22px;
                background: #ffffff;
                transition: all 0.3s;
            }

            .vehicle-card:hover {
                border-color: #2563eb;
                box-shadow: 0 10px 24px rgba(78, 84, 200, 0.12);
            }

            .vehicle-header {
                display: flex;
                justify-content: space-between;
                align-items: center;
                margin-bottom: 18px;
            }

            .vehicle-title h4 {
                font-size: 18px;
                font-weight: 700;
                margin-bottom: 6px;
                color: #1a1a2e;
            }

            .vehicle-subtitle {
                color: #6b7280;
                font-size: 13px;
                display: flex;
                align-items: center;
                gap: 8px;
                flex-wrap: wrap;
            }

            .color-indicator {
                display: inline-block;
                width: 12px;
                height: 12px;
                border-radius: 50%;
                border: 1px solid #ddd;
            }

            .vehicle-status {
                padding: 7px 12px;
                border-radius: 20px;
                font-size: 12px;
                font-weight: 600;
                display: flex;
                align-items: center;
                gap: 5px;
                min-width: 112px;
                justify-content: center;
            }

            .status-icon {
                font-size: 14px;
            }

            .booking-count {
                font-size: 11px;
                opacity: 0.8;
                margin-left: 3px;
            }

            .status-available {
                background: #d4edda;
                color: #155724;
                border: 1px solid #c3e6cb;
            }

            .status-scheduled {
                background: #e8f4ff;
                color: #1a73e8;
                border: 1px solid #bbdefb;
            }

            .status-inservice {
                background: #fff3cd;
                color: #856404;
                border: 1px solid #ffeaa7;
            }

            /* Upcoming Services */
            .upcoming-services {
                margin: 18px 0;
                padding: 14px;
                background: linear-gradient(180deg, #f8f9ff 0%, #eef4ff 100%);
                border-radius: 14px;
                border: 1px solid #e2e8f0;
            }

            .upcoming-header {
                display: flex;
                align-items: center;
                gap: 8px;
                font-size: 13px;
                color: #2563eb;
                font-weight: 500;
                margin-bottom: 10px;
            }

            .upcoming-list {
                display: flex;
                flex-direction: column;
                gap: 8px;
            }

            .upcoming-item {
                display: flex;
                justify-content: space-between;
                align-items: center;
                padding: 10px 12px;
                background: white;
                border-radius: 10px;
                border: 1px solid #f0f0f0;
                font-size: 12px;
            }

            .service-type {
                font-weight: 500;
                color: #333;
            }

            .service-date {
                color: #666;
                display: flex;
                align-items: center;
                gap: 5px;
                font-size: 11px;
            }

            .more-services {
                text-align: center;
                font-size: 11px;
                color: #888;
                padding: 5px;
                font-style: italic;
            }

            .vehicle-details {
                display: flex;
                justify-content: space-between;
                align-items: center;
                font-size: 14px;
                color: #666;
                margin-top: 18px;
                padding-top: 16px;
                border-top: 1px solid #eef2f7;
            }

            .last-service {
                display: flex;
                align-items: center;
                gap: 8px;
            }

            /* Button Styles */
            .book-btn {
                display: flex;
                flex-direction: column;
                align-items: center;
                justify-content: center;
                padding: 12px 16px;
                border-radius: 12px;
                font-size: 13px;
                font-weight: 600;
                text-decoration: none;
                transition: all 0.3s;
                min-width: 138px;
                text-align: center;
                border: none;
                cursor: pointer;
            }

            .book-btn i {
                font-size: 14px;
                margin-bottom: 3px;
            }

            .book-btn:hover:not(.disabled) {
                transform: translateY(-2px);
                box-shadow: 0 4px 8px rgba(0,0,0,0.1);
            }

            .btn-subtext {
                font-size: 10px;
                opacity: 0.8;
                margin-top: 2px;
                font-weight: normal;
            }

            /* Different button styles */
            .first-service-btn {
                background: linear-gradient(135deg, #10b981 0%, #0da271 100%);
                color: white;
            }

            .first-service-btn:hover {
                background: linear-gradient(135deg, #0da271 0%, #0b8d5f 100%);
            }

            .add-service-btn {
                background: linear-gradient(135deg, #2563eb 0%, #1d4ed8 100%);
                color: white;
            }

            .add-service-btn:hover {
                background: linear-gradient(135deg, #3a3fa0 0%, #2e3280 100%);
            }

            .book-btn.disabled {
                background: #d1d5db;
                color: #6b7280;
                cursor: not-allowed;
                opacity: 0.7;
            }

            /* Recent Activity Section */
            .activity-section {
                background: white;
                border-radius: 12px;
                padding: 25px;
                box-shadow: 0 4px 12px rgba(0,0,0,0.05);
            }

            .activity-list {
                display: flex;
                flex-direction: column;
                gap: 20px;
            }

            .activity-group {
                margin-bottom: 24px;
            }

            .activity-group:last-child {
                margin-bottom: 0;
            }

            .activity-group-title {
                font-size: 13px;
                font-weight: 700;
                letter-spacing: 0.04em;
                text-transform: uppercase;
                color: #6b7280;
                margin-bottom: 12px;
            }

            .activity-item {
                padding: 16px;
                border-radius: 8px;
                border: 1px solid #e2e8f0;
                transition: all 0.3s;
            }

            .activity-item:hover {
                border-color: #2563eb;
                background: #f8f9ff;
            }

            .activity-header {
                display: flex;
                justify-content: space-between;
                align-items: center;
                margin-bottom: 10px;
            }

            .activity-title {
                font-weight: 600;
                color: #1a1a2e;
                font-size: 14px;
            }

            .activity-subtitle {
                font-size: 13px;
                color: #666;
                margin-bottom: 8px;
            }

            .activity-footer {
                display: flex;
                justify-content: space-between;
                align-items: center;
                margin-top: 10px;
            }

            .activity-price {
                font-weight: 600;
                color: #10b981;
                font-size: 14px;
            }

            .activity-status {
                padding: 4px 12px;
                border-radius: 20px;
                font-size: 11px;
                font-weight: 500;
            }

            .status-pending {
                background: #fff3cd;
                color: #856404;
                border: 1px solid #ffeaa7;
            }

            .status-completed {
                background: #d4edda;
                color: #155724;
                border: 1px solid #c3e6cb;
            }

            .status-inprogress {
                background: #d1ecf1;
                color: #0c5460;
                border: 1px solid #bee5eb;
            }

            .status-confirmed {
                background: #e7eafc;
                color: #2f3b8f;
                border: 1px solid #cfd6ff;
            }

            .invoice-btn {
                background: none;
                border: 1px solid #2563eb;
                color: #2563eb;
                padding: 6px 16px;
                border-radius: 6px;
                cursor: pointer;
                font-size: 12px;
                transition: all 0.3s;
                text-decoration: none;
                display: inline-block;
            }

            .invoice-btn:hover {
                background: #2563eb;
                color: white;
            }

            .view-history {
                margin-top: 20px;
                text-align: center;
            }

            .view-history-btn {
                background: none;
                border: 1px solid #d1d5db;
                color: #6b7280;
                padding: 10px 24px;
                border-radius: 6px;
                cursor: pointer;
                font-size: 14px;
                transition: all 0.3s;
                width: 100%;
            }

            .view-history-btn:hover {
                border-color: #2563eb;
                color: #2563eb;
            }

            /* Empty States */
            .empty-state {
                text-align: center;
                padding: 40px 20px;
            }

            .garage-overview {
                display: grid;
                grid-template-columns: repeat(3, minmax(0, 1fr));
                gap: 12px;
                margin-bottom: 22px;
            }

            .garage-overview-item {
                padding: 14px 16px;
                border-radius: 14px;
                background: #ffffff;
                border: 1px solid #e5e7eb;
            }

            .garage-overview-item .mini-label {
                font-size: 11px;
                text-transform: uppercase;
                letter-spacing: 0.08em;
                color: #6b7280;
                margin-bottom: 8px;
            }

            .garage-overview-item .mini-value {
                font-size: 24px;
                font-weight: 700;
                letter-spacing: -0.04em;
                color: #1a1a2e;
            }

            .empty-state i {
                font-size: 48px;
                color: #d1d5db;
                margin-bottom: 15px;
            }

            .empty-state h4 {
                color: #6b7280;
                margin-bottom: 10px;
            }

            .empty-state p {
                color: #9ca3af;
                margin-bottom: 20px;
            }

            /* Tooltips */
            .vehicle-status {
                position: relative;
                cursor: help;
            }

            .vehicle-status:hover::after {
                content: attr(title);
                position: absolute;
                bottom: 100%;
                left: 50%;
                transform: translateX(-50%);
                background: #333;
                color: white;
                padding: 5px 10px;
                border-radius: 4px;
                font-size: 12px;
                white-space: nowrap;
                z-index: 100;
                margin-bottom: 5px;
            }

            .vehicle-status:hover::before {
                content: '';
                position: absolute;
                bottom: 100%;
                left: 50%;
                transform: translateX(-50%);
                border: 5px solid transparent;
                border-top-color: #333;
                margin-bottom: -5px;
                z-index: 100;
            }

            /* Responsive Design */
            @media (max-width: 1024px) {
                .dashboard-content {
                    grid-template-columns: 1fr;
                }

                .stats-grid {
                    grid-template-columns: repeat(2, minmax(0, 1fr));
                }

                .garage-overview {
                    grid-template-columns: 1fr;
                }
            }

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
                    padding: 20px;
                }

                .vehicle-details {
                    flex-direction: column;
                    gap: 15px;
                    align-items: stretch;
                }

                .book-btn {
                    width: 100%;
                }

                .section-header {
                    flex-direction: column;
                    gap: 15px;
                    align-items: stretch;
                }

                .add-vehicle-btn {
                    width: 100%;
                    justify-content: center;
                }

                .overview-hero-content,
                .header {
                    flex-direction: column;
                    align-items: flex-start;
                }

                .hero-highlight {
                    width: 100%;
                }
            }

            @media (max-width: 480px) {
                .stats-grid {
                    grid-template-columns: 1fr;
                }

                .vehicle-header {
                    flex-direction: column;
                    align-items: flex-start;
                    gap: 10px;
                }

                .vehicle-status {
                    align-self: flex-start;
                }

                .upcoming-item {
                    flex-direction: column;
                    align-items: flex-start;
                    gap: 5px;
                }

                .activity-header {
                    flex-direction: column;
                    align-items: flex-start;
                    gap: 5px;
                }

                .activity-footer {
                    flex-direction: column;
                    gap: 10px;
                    align-items: stretch;
                }

                .invoice-btn {
                    width: 100%;
                    text-align: center;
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
                    <a href="${pageContext.request.contextPath}/customer/dashboard" class="nav-link active">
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

        <!-- Main Content -->
        <div class="main-content">
            <div class="header">
                <div class="header-copy">
                    <h2>My Dashboard</h2>
                    <p>Track your vehicles, active services, and invoices from one place.</p>
                </div>
                <div class="user-info">
                    <button class="notification-btn">
                        <i class="fas fa-bell"></i>
                        <span class="notification-count">3</span>
                    </button>
                </div>
            </div>

            <div class="overview-hero">
                <div class="overview-hero-content">
                    <div>
                        <h3>Welcome back, <%= user.getFullName()%></h3>
                        <p>Your garage is ready. Review service progress, plan your next appointment, and keep every invoice within easy reach.</p>
                    </div>
                    <div class="hero-highlight">
                        <div class="hero-highlight-label">Active Services</div>
                        <div class="hero-highlight-number"><%= activeServicesCount%></div>
                        <div class="hero-highlight-note"><%= activeServicesCount == 0 ? "No ongoing services right now." : "Service activity is currently being tracked for your account." %></div>
                    </div>
                </div>
            </div>

            <div class="stats-grid">
                <div class="stat-summary">
                    <div class="label"><i class="fas fa-car"></i><span>Vehicles</span></div>
                    <div class="value"><%= totalVehicles%></div>
                    <div class="meta">Registered in your garage</div>
                </div>
                <div class="stat-summary">
                    <div class="label"><i class="fas fa-tools"></i><span>Active Services</span></div>
                    <div class="value"><%= activeServicesCount%></div>
                    <div class="meta">Pending, scheduled, or in progress</div>
                </div>
                <div class="stat-summary">
                    <div class="label"><i class="fas fa-calendar-check"></i><span>Upcoming Vehicles</span></div>
                    <div class="value"><%= upcomingVehicleCount%></div>
                    <div class="meta">Vehicles with planned appointments</div>
                </div>
                <div class="stat-summary">
                    <div class="label"><i class="fas fa-history"></i><span>Completed</span></div>
                    <div class="value"><%= completedServicesCount%></div>
                    <div class="meta"><%= readyVehicleCount%> vehicle<%= readyVehicleCount != 1 ? "s" : "" %> ready to book</div>
                </div>
            </div>

            <div class="dashboard-content">
                <!-- Left Column: My Garage -->
                <div>
                    <div class="garage-section">
                        <div class="section-header">
                            <div>
                                <h3>My Garage</h3>
                                <p style="margin-top: 6px; color: #6b7280; font-size: 13px;">A live view of your vehicles and their current service readiness.</p>
                            </div>
                            <a href="${pageContext.request.contextPath}/customer/add-vehicle.jsp" class="add-vehicle-btn">
                                <i class="fas fa-plus"></i>
                                <span>Add Vehicle</span>
                            </a>
                        </div>

                        <div class="garage-overview">
                            <div class="garage-overview-item">
                                <div class="mini-label">Total Vehicles</div>
                                <div class="mini-value"><%= totalVehicles %></div>
                            </div>
                            <div class="garage-overview-item">
                                <div class="mini-label">Ready To Book</div>
                                <div class="mini-value"><%= readyVehicleCount %></div>
                            </div>
                            <div class="garage-overview-item">
                                <div class="mini-label">With Appointments</div>
                                <div class="mini-value"><%= upcomingVehicleCount %></div>
                            </div>
                        </div>

                        <div class="vehicle-list">
                            <% for (Vehicle vehicle : vehicles) {
                                    // Get status and booking count
                                    String status = vehicleStatuses.get(vehicle.getVehicleId());
                                    if (status == null) {
                                        status = "Available";
                                    }

                                    Integer bookingCount = vehicleBookingCounts.get(vehicle.getVehicleId());
                                    if (bookingCount == null) {
                                        bookingCount = 0;
                                    }

                                    String statusClass = "vehicle-status";
                                    String statusIcon = "";
                                    String statusTitle = "";
                                    boolean isInService = false;
                                    boolean hasUpcoming = bookingCount > 0;

                                    // Determine status details
                                    if ("In Service".equals(status)) {
                                        statusClass = "vehicle-status status-inservice";
                                        statusIcon = "🔧";
                                        isInService = true;
                                        statusTitle = "Vehicle is currently in the workshop";
                                    } else if ("Scheduled".equals(status)) {
                                        statusClass = "vehicle-status status-scheduled";
                                        statusIcon = "📅";
                                        statusTitle = bookingCount + " service" + (bookingCount > 1 ? "s" : "") + " scheduled";
                                    } else {
                                        statusClass = "vehicle-status status-available";
                                        statusIcon = "✅";
                                        statusTitle = "Ready for service - no upcoming appointments";
                                    }

                                    // Get color hex
                                    String colorHex = "#2563eb";
                                    if (vehicle.getColor() != null && !vehicle.getColor().isEmpty()) {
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
                                        }
                                    }
                            %>
                            <div class="vehicle-card">
                                <div class="vehicle-header">
                                    <div class="vehicle-title">
                                        <h4><%= vehicle.getBrandModel()%></h4>
                                        <div class="vehicle-subtitle">
                                            <%= vehicle.getYearManufactured()%> • <%= vehicle.getLicensePlate()%>
                                            <% if (vehicle.getColor() != null && !vehicle.getColor().isEmpty()) {%>
                                            • <span class="color-indicator" style="background-color: <%= colorHex%>;"></span>
                                            <%= vehicle.getColor()%>
                                            <% }%>
                                        </div>
                                    </div>
                                    <div class="<%= statusClass%>" title="<%= statusTitle%>">
                                        <span class="status-icon"><%= statusIcon%></span>
                                        <%= status%>
                                        <% if (hasUpcoming && !isInService) {%>
                                        <span class="booking-count">(<%= bookingCount%>)</span>
                                        <% } %>
                                    </div>
                                </div>

                                <%-- Show upcoming services if any (and not in service) --%>
                                <% if (hasUpcoming && !isInService) {
                                        List<Booking> upcoming = vehicleUpcomingBookings.get(vehicle.getVehicleId());
                                        if (upcoming != null && !upcoming.isEmpty()) {
                                            // Filter only pending/scheduled bookings
                                            List<Booking> filteredUpcoming = new ArrayList<>();
                                            for (Booking b : upcoming) {
                                                if ("Pending".equals(b.getStatus()) || "Scheduled".equals(b.getStatus())) {
                                                    filteredUpcoming.add(b);
                                                }
                                            }
                                            if (!filteredUpcoming.isEmpty()) { %>
                                <div class="upcoming-services">
                                    <div class="upcoming-header">
                                        <i class="fas fa-calendar-alt"></i>
                                        <span>Upcoming Services:</span>
                                    </div>
                                    <div class="upcoming-list">
                                        <% for (int i = 0; i < Math.min(filteredUpcoming.size(), 3); i++) {
                                                Booking booking = filteredUpcoming.get(i);%>
                                        <div class="upcoming-item">
                                            <span class="service-type"><%= booking.getServiceType()%></span>
                                            <span class="service-date">
                                                <i class="far fa-calendar"></i>
                                                <%= booking.getFormattedDate()%>
                                                <% if (booking.getRequestedTime() != null) {%>
                                                at <%= booking.getFormattedTime()%>
                                                <% } %>
                                            </span>
                                        </div>
                                        <% } %>
                                        <% if (filteredUpcoming.size() > 3) {%>
                                        <div class="more-services">
                                            +<%= filteredUpcoming.size() - 3%> more services scheduled
                                        </div>
                                        <% } %>
                                    </div>
                                </div>
                                <% } %>
                                <% } %>
                                <% } %>

                                <div class="vehicle-details">
                                    <%-- Enhanced Button Logic --%>
                                    <% if (isInService) { %>
                                    <button class="book-btn disabled" disabled title="Vehicle is currently in service">
                                        <i class="fas fa-tools"></i>
                                        In Workshop
                                        <span class="btn-subtext">(Unavailable)</span>
                                    </button>
                                    <% } else if (hasUpcoming) {%>
                                    <a href="${pageContext.request.contextPath}/customer/booking?vehicleId=<%= vehicle.getVehicleId()%>" 
                                       class="book-btn add-service-btn" 
                                       title="Add another service appointment">
                                        <i class="fas fa-plus-circle"></i>
                                        <% if (bookingCount == 1) { %>
                                        Add Service
                                        <span class="btn-subtext">(1 scheduled)</span>
                                        <% } else {%>
                                        Add Service
                                        <span class="btn-subtext">(<%= bookingCount%> scheduled)</span>
                                        <% } %>
                                    </a>
                                    <% } else {%>
                                    <a href="${pageContext.request.contextPath}/customer/booking?vehicleId=<%= vehicle.getVehicleId()%>" 
                                       class="book-btn first-service-btn"
                                       title="Book first service for this vehicle">
                                        <i class="fas fa-calendar-plus"></i>
                                        Book Service
                                    </a>
                                    <% } %>
                                </div>
                            </div>
                            <% } %>

                            <% if (vehicles.isEmpty()) { %>
                            <div class="vehicle-card empty-state">
                                <i class="fas fa-car"></i>
                                <h4>No Vehicles Added</h4>
                                <p>Add your first vehicle to get started with our services</p>
                                <a href="${pageContext.request.contextPath}/customer/add-vehicle.jsp" class="add-vehicle-btn" style="display: inline-flex; margin-top: 10px;">
                                    <i class="fas fa-plus"></i>
                                    <span>Add Your First Vehicle</span>
                                </a>
                            </div>
                            <% } %>
                        </div>
                    </div>
                </div>

                <!-- Right Column: Recent Activity -->
                <div>
                    <div class="activity-section">
                        <div class="section-header">
                            <h3>Recent Activity</h3>
                        </div>

                        <div class="activity-list">
                            <div class="activity-group">
                                <div class="activity-group-title">Ongoing Services</div>
                                <% if (ongoingBookings.isEmpty()) { %>
                                <div class="activity-item empty-state">
                                    <i class="fas fa-tools"></i>
                                    <h4>No Ongoing Services</h4>
                                    <p>Your active bookings will appear here</p>
                                </div>
                                <% } else {
                                        for (Booking booking : ongoingBookings) {
                                            String statusClass = "status-pending";
                                            if ("In Progress".equals(booking.getStatus())) {
                                                statusClass = "status-inprogress";
                                            } else if ("Confirmed".equals(booking.getStatus())
                                                    || "Scheduled".equals(booking.getStatus())) {
                                                statusClass = "status-confirmed";
                                            }
                                %>
                                <div class="activity-item">
                                    <div class="activity-header">
                                        <div class="activity-title"><%= booking.getServiceType()%></div>
                                        <div class="activity-status <%= statusClass%>"><%= booking.getStatus()%></div>
                                    </div>
                                    <div class="activity-subtitle">
                                        <i class="fas fa-car"></i>
                                        <%= booking.getBrandModel()%> &bull;
                                        <i class="far fa-calendar"></i>
                                        <%= booking.getFormattedDate()%>
                                        <% if (booking.getRequestedTime() != null) {%>
                                        <i class="far fa-clock"></i>
                                        <%= booking.getFormattedTime()%>
                                        <% } %>
                                    </div>
                                    <div class="activity-footer">
                                        <div style="color: #666; font-size: 12px;">
                                            <i class="fas fa-clock"></i>
                                            Active Booking
                                        </div>
                                        <% if ("Pending".equals(booking.getStatus())) { %>
                                        <button class="invoice-btn" style="border-color: #d1d5db; color: #666;" onclick="cancelBooking('<%= booking.getBookingId()%>')">
                                            <i class="fas fa-times"></i>
                                            Cancel
                                        </button>
                                        <% } else { %>
                                        <a href="${pageContext.request.contextPath}/customer/booking?action=view&bookingId=<%= booking.getBookingId()%>" class="invoice-btn">
                                            <i class="fas fa-eye"></i>
                                            View Details
                                        </a>
                                        <% } %>
                                    </div>
                                </div>
                                <%      }
                                    } %>
                            </div>

                            <div class="activity-group">
                                <div class="activity-group-title">Completed Services</div>
                                <% if (completedBookings.isEmpty()) { %>
                                <div class="activity-item empty-state">
                                    <i class="fas fa-history"></i>
                                    <h4>No Completed Services</h4>
                                    <p>Your finished service history will appear here</p>
                                </div>
                                <% } else {
                                        for (Booking booking : completedBookings) {
                                %>
                                <div class="activity-item">
                                    <div class="activity-header">
                                        <div class="activity-title"><%= booking.getServiceType()%></div>
                                        <div class="activity-status status-completed"><%= booking.getStatus()%></div>
                                    </div>
                                    <div class="activity-subtitle">
                                        <i class="fas fa-car"></i>
                                        <%= booking.getBrandModel()%> &bull;
                                        <i class="far fa-calendar"></i>
                                        <%= booking.getFormattedDate()%>
                                    </div>
                                    <div class="activity-footer">
                                        <% if (booking.getTotalAmount() > 0) { %>
                                        <div class="activity-price">
                                            <i class="fas fa-dollar-sign"></i>
                                            <%= String.format("%.2f", booking.getTotalAmount())%>
                                        </div>
                                        <% } else { %>
                                        <div style="color: #666; font-size: 12px;">
                                            <i class="fas fa-check-circle"></i>
                                            Service Completed
                                        </div>
                                        <% } %>
                                        <a href="${pageContext.request.contextPath}/customer/booking?action=view&bookingId=<%= booking.getBookingId()%>" class="invoice-btn">
                                            <i class="fas fa-eye"></i>
                                            View Details
                                        </a>
                                    </div>
                                </div>
                                <%      }
                                    } %>

                            </div>
                            <% if (false) { %>
                            <% for (Booking booking : recentBookings) {
                                    String statusClass = "";
                                    if ("Pending".equals(booking.getStatus())) {
                                        statusClass = "status-pending";
                                    } else if ("Completed".equals(booking.getStatus())) {
                                        statusClass = "status-completed";
                                    } else if ("In Progress".equals(booking.getStatus())) {
                                        statusClass = "status-inprogress";
                                    }
                            %>
                            <div class="activity-item">
                                <div class="activity-header">
                                    <div class="activity-title"><%= booking.getServiceType()%></div>
                                    <div class="activity-status <%= statusClass%>"><%= booking.getStatus()%></div>
                                </div>
                                <div class="activity-subtitle">
                                    <i class="fas fa-car"></i>
                                    <%= booking.getBrandModel()%> • 
                                    <i class="far fa-calendar"></i>
                                    <%= booking.getFormattedDate()%>
                                    <% if (booking.getRequestedTime() != null) {%>
                                    <i class="far fa-clock"></i>
                                    <%= booking.getFormattedTime()%>
                                    <% } %>
                                </div>
                                <% if (booking.getStatus().equals("Completed") && booking.getTotalAmount() > 0) {%>
                                <div class="activity-footer">
                                    <div class="activity-price">
                                        <i class="fas fa-dollar-sign"></i>
                                        <%= String.format("%.2f", booking.getTotalAmount())%>
                                    </div>
                                    <a href="#" class="invoice-btn">
                                        <i class="fas fa-file-invoice"></i>
                                        Invoice
                                    </a>
                                </div>
                                <% } else if (booking.getStatus().equals("Pending")) {%>
                                <div class="activity-footer">
                                    <div style="color: #666; font-size: 12px;">
                                        <i class="fas fa-clock"></i>
                                        Upcoming
                                    </div>
                                    <button class="invoice-btn" style="border-color: #d1d5db; color: #666;" onclick="cancelBooking('<%= booking.getBookingId()%>')">
                                        <i class="fas fa-times"></i>
                                        Cancel
                                    </button>
                                </div>
                                <% } %>
                            </div>
                            <% } %>

                            <% if (recentBookings.isEmpty()) { %>
                            <div class="activity-item empty-state">
                                <i class="fas fa-history"></i>
                                <h4>No Recent Activity</h4>
                                <p>Your service history will appear here</p>
                            </div>
                            <% }%>
                            <% } %>
                        </div>

                        <div class="view-history">
                            <a href="${pageContext.request.contextPath}/customer/appointments.jsp" class="view-history-btn" style="display: inline-flex; align-items: center; justify-content: center; gap: 8px; text-decoration: none;">
                                <i class="fas fa-history"></i>
                                View Full History
                            </a>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <script>
            // Tooltip enhancement
            document.addEventListener('DOMContentLoaded', function () {
                // Add tooltips to disabled buttons
                const disabledButtons = document.querySelectorAll('.book-btn.disabled');
                disabledButtons.forEach(button => {
                    if (!button.title) {
                        button.title = 'Vehicle is currently in service. Booking unavailable.';
                    }
                });

            });

            // Cancel booking function
            function cancelBooking(bookingId) {
                if (confirm('Are you sure you want to cancel this booking?')) {
                    alert('Booking ' + bookingId + ' cancellation requested.');
                    // In production: Send AJAX request to cancel booking
                    // fetch('${pageContext.request.contextPath}/customer/cancelBooking?bookingId=' + bookingId, {
                    //     method: 'POST'
                    // }).then(response => {
                    //     if (response.ok) {
                    //         location.reload();
                    //     }
                    // });
                }
            }

            // Refresh data every 30 seconds if there are active services
            function checkForActiveServices() {
                const inServiceElements = document.querySelectorAll('.status-inservice');
                if (inServiceElements.length > 0) {
                    setTimeout(() => {
                        window.location.reload();
                    }, 30000); // 30 seconds
                }
            }

            // Start checking if needed
            checkForActiveServices();
        </script>
    </body>
</html>
