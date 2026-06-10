<%@ page import="model.User, model.Booking, java.util.List, dao.BookingDAO" %>
<%@ page import="java.util.ArrayList" %>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 3) {
        response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
        return;
    }

    BookingDAO bookingDAO = new BookingDAO();
    List<Booking> allBookings = bookingDAO.getAllBookingsByUserId(user.getUserId());

    // Filter bookings by status using traditional loops (no lambda)
    List<Booking> upcomingBookings = new ArrayList<>();
    List<Booking> pastBookings = new ArrayList<>();

    for (Booking booking : allBookings) {
        String status = booking.getStatus();
        if ("Completed".equals(status) || "Cancelled".equals(status) || "Rejected".equals(status)) {
            pastBookings.add(booking);
        } else {
            upcomingBookings.add(booking);
        }
    }

    // Calculate completed count without lambda
    int completedCount = 0;
    for (Booking booking : allBookings) {
        if ("Completed".equals(booking.getStatus())) {
            completedCount++;
        }
    }

    String successMessage = (String) session.getAttribute("successMessage");
    String errorMessage = (String) session.getAttribute("errorMessage");
    session.removeAttribute("successMessage");
    session.removeAttribute("errorMessage");
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>My Appointments - Car2Fix</title>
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

            /* Sidebar Styles (same as other pages) */
            .sidebar {
                width: 250px;
                background: #1a1a2e;
                color: white;
                height: 100vh;
                position: fixed;
                padding: 30px 0;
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

            .new-booking-btn {
                background: #4e54c8;
                color: white;
                padding: 12px 24px;
                border-radius: 8px;
                text-decoration: none;
                display: flex;
                align-items: center;
                gap: 8px;
                font-weight: 500;
                transition: all 0.3s;
            }

            .new-booking-btn:hover {
                background: #3a3fa0;
                transform: translateY(-2px);
                box-shadow: 0 4px 12px rgba(78, 84, 200, 0.2);
            }

            /* Stats Cards */
            .stats-cards {
                display: grid;
                grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
                gap: 20px;
                margin-bottom: 30px;
            }

            .stat-card {
                background: white;
                padding: 25px;
                border-radius: 12px;
                box-shadow: 0 4px 12px rgba(0,0,0,0.05);
                text-align: center;
                transition: all 0.3s;
            }

            .stat-card:hover {
                transform: translateY(-5px);
                box-shadow: 0 8px 25px rgba(0,0,0,0.1);
            }

            .stat-card h3 {
                font-size: 32px;
                color: #4e54c8;
                margin-bottom: 5px;
            }

            .stat-card p {
                color: #666;
                font-size: 14px;
            }

            /* Tabs */
            .tabs {
                display: flex;
                gap: 10px;
                margin-bottom: 30px;
                border-bottom: 2px solid #e2e8f0;
                padding-bottom: 10px;
            }

            .tab {
                padding: 12px 24px;
                background: none;
                border: none;
                font-size: 16px;
                color: #666;
                cursor: pointer;
                border-bottom: 3px solid transparent;
                transition: all 0.3s;
                position: relative;
            }

            .tab:hover {
                color: #4e54c8;
            }

            .tab.active {
                color: #4e54c8;
                border-bottom-color: #4e54c8;
                font-weight: 500;
            }

            .tab-count {
                position: absolute;
                top: -8px;
                right: -8px;
                background: #ff4757;
                color: white;
                font-size: 11px;
                padding: 2px 6px;
                border-radius: 10px;
                min-width: 20px;
            }

            /* Bookings List */
            .bookings-container {
                display: none;
            }

            .bookings-container.active {
                display: block;
            }

            .booking-card {
                background: white;
                border-radius: 12px;
                padding: 25px;
                margin-bottom: 20px;
                box-shadow: 0 4px 12px rgba(0,0,0,0.05);
                border-left: 5px solid;
                transition: all 0.3s;
            }

            .booking-card:hover {
                transform: translateY(-2px);
                box-shadow: 0 8px 25px rgba(0,0,0,0.1);
            }

            .booking-header {
                display: flex;
                justify-content: space-between;
                align-items: start;
                margin-bottom: 20px;
            }

            .booking-info h4 {
                font-size: 18px;
                color: #1a1a2e;
                margin-bottom: 5px;
            }

            .booking-subtitle {
                color: #666;
                font-size: 14px;
            }

            .booking-status {
                padding: 6px 16px;
                border-radius: 20px;
                font-size: 14px;
                font-weight: 500;
                display: flex;
                align-items: center;
                gap: 8px;
            }

            .booking-details {
                display: grid;
                grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
                gap: 20px;
                margin-bottom: 20px;
                padding: 20px;
                background: #f8f9ff;
                border-radius: 8px;
            }

            .detail-item {
                display: flex;
                flex-direction: column;
            }

            .detail-label {
                font-size: 12px;
                color: #666;
                margin-bottom: 5px;
            }

            .detail-value {
                font-weight: 500;
                color: #1a1a2e;
            }

            .booking-actions {
                display: flex;
                gap: 10px;
                justify-content: flex-end;
            }

            .action-btn {
                padding: 8px 16px;
                border-radius: 6px;
                border: none;
                cursor: pointer;
                font-size: 14px;
                font-weight: 500;
                text-decoration: none;
                display: inline-flex;
                align-items: center;
                gap: 6px;
                transition: all 0.3s;
            }

            .btn-view {
                background: #4e54c8;
                color: white;
            }

            .btn-view:hover {
                background: #3a3fa0;
            }

            .btn-cancel {
                background: #ff6b6b;
                color: white;
            }

            .btn-cancel:hover {
                background: #ff4757;
            }

            .btn-cancel:disabled {
                background: #d1d5db;
                color: #6b7280;
                cursor: not-allowed;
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
            }

            /* Message Styles */
            .message {
                padding: 15px;
                border-radius: 8px;
                margin-bottom: 30px;
                text-align: center;
            }

            .success-message {
                background-color: #e8f5e8;
                color: #2e7d32;
                border: 1px solid #c8e6c9;
            }

            .error-message {
                background-color: #ffebee;
                color: #c62828;
                border: 1px solid #ffcdd2;
            }

            /* Status-specific colors */
            .status-pending {
                color: #ffc107;
            }
            .status-confirmed {
                color: #17a2b8;
            }
            .status-inprogress {
                color: #007bff;
            }
            .status-completed {
                color: #28a745;
            }
            .status-cancelled {
                color: #dc3545;
            }
            .status-rejected {
                color: #6c757d;
            }

            /* Responsive */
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

                .booking-header {
                    flex-direction: column;
                    gap: 15px;
                }

                .booking-actions {
                    flex-direction: column;
                    width: 100%;
                }

                .action-btn {
                    width: 100%;
                    justify-content: center;
                }

                .stats-cards {
                    grid-template-columns: 1fr;
                }
            }
        </style>
    </head>
    <body>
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
                    <a href="${pageContext.request.contextPath}/customer/garage.jsp" class="nav-link">
                        <i class="fas fa-car"></i>
                        <span>My Garage</span>
                    </a>
                </li>
                <li class="nav-item">
                    <a href="${pageContext.request.contextPath}/customer/add-vehicle.jsp" class="nav-link ">
                        <i class="fas fa-plus-circle"></i>
                        <span>Add Vehicle</span>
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
                <h2>My Appointments</h2>
                <a href="${pageContext.request.contextPath}/customer/garage.jsp" class="new-booking-btn">
                    <i class="fas fa-plus-circle"></i> Book New Service
                </a>
            </div>

            <!-- Messages -->
            <% if (successMessage != null) {%>
            <div class="message success-message">
                <i class="fas fa-check-circle"></i> <%= successMessage%>
            </div>
            <% } %>

            <% if (errorMessage != null) {%>
            <div class="message error-message">
                <i class="fas fa-exclamation-circle"></i> <%= errorMessage%>
            </div>
            <% }%>

            <!-- Stats -->
            <div class="stats-cards">
                <div class="stat-card">
                    <h3><%= allBookings.size()%></h3>
                    <p>Total Bookings</p>
                </div>
                <div class="stat-card">
                    <h3><%= upcomingBookings.size()%></h3>
                    <p>Upcoming Appointments</p>
                </div>
                <div class="stat-card">
                    <h3><%= pastBookings.size()%></h3>
                    <p>Past Services</p>
                </div>
                <div class="stat-card">
                    <h3><%= completedCount%></h3>
                    <p>Completed Services</p>
                </div>
            </div>

            <!-- Tabs -->
            <div class="tabs">
                <button class="tab active" onclick="showTab('upcoming')">
                    Upcoming
                    <span class="tab-count"><%= upcomingBookings.size()%></span>
                </button>
                <button class="tab" onclick="showTab('past')">
                    Past Services
                    <span class="tab-count"><%= pastBookings.size()%></span>
                </button>
                <button class="tab" onclick="showTab('all')">
                    All Bookings
                    <span class="tab-count"><%= allBookings.size()%></span>
                </button>
            </div>

            <!-- Upcoming Bookings -->
            <div id="upcoming-bookings" class="bookings-container active">
                <% if (upcomingBookings.isEmpty()) { %>
                <div class="empty-state">
                    <i class="fas fa-calendar-plus"></i>
                    <h3>No Upcoming Appointments</h3>
                    <p>You don't have any scheduled services. Book your first service now!</p>
                    <a href="${pageContext.request.contextPath}/customer/garage.jsp" class="new-booking-btn" style="display: inline-flex;">
                        <i class="fas fa-plus-circle"></i> Book Service
                    </a>
                </div>
                <% } else { %>
                <% for (Booking booking : upcomingBookings) {
                        String statusColor = "";
                        String statusIcon = "";

                        switch (booking.getStatus()) {
                            case "Pending":
                                statusColor = "#ffc107";
                                statusIcon = "⏳";
                                break;
                            case "Confirmed":
                                statusColor = "#17a2b8";
                                statusIcon = "✓";
                                break;
                            case "In Progress":
                                statusColor = "#007bff";
                                statusIcon = "🔧";
                                break;
                            case "Completed":
                                statusColor = "#28a745";
                                statusIcon = "✅";
                                break;
                            case "Cancelled":
                                statusColor = "#dc3545";
                                statusIcon = "❌";
                                break;
                            case "Rejected":
                                statusColor = "#6c757d";
                                statusIcon = "🚫";
                                break;
                            default:
                                statusColor = "#6c757d";
                                statusIcon = "📝";
                        }
                %>
                <div class="booking-card" style="border-left-color: <%= statusColor%>;">
                    <div class="booking-header">
                        <div class="booking-info">
                            <h4><%= booking.getServiceType()%></h4>
                            <div class="booking-subtitle">
                                <i class="fas fa-car"></i> <%= booking.getBrandModel()%> • 
                                <i class="far fa-calendar"></i> <%= booking.getFormattedDate()%> • 
                                <i class="far fa-clock"></i> <%= booking.getFormattedTime()%>
                            </div>
                        </div>
                        <div class="booking-status" style="background: <%= statusColor%>20; color: <%= statusColor%>;">
                            <span><%= statusIcon%></span>
                            <span class="status-<%= booking.getStatus().toLowerCase().replace(" ", "")%>">
                                <%= booking.getStatus()%>
                            </span>
                        </div>
                    </div>

                    <div class="booking-details">
                        <div class="detail-item">
                            <span class="detail-label">Booking ID</span>
                            <span class="detail-value"><%= booking.getBookingId()%></span>
                        </div>
                        <div class="detail-item">
                            <span class="detail-label">Vehicle</span>
                            <span class="detail-value"><%= booking.getLicensePlate()%></span>
                        </div>
                        <div class="detail-item">
                            <span class="detail-label">Duration</span>
                            <span class="detail-value">
                                <% if (booking.getEstimatedDuration() != null && booking.getEstimatedDuration() > 0) {
                                        int hours = booking.getEstimatedDuration() / 60;
                                        int minutes = booking.getEstimatedDuration() % 60;
                                        if (hours > 0 && minutes > 0) {
                                            out.print(hours + "h " + minutes + "m");
                                        } else if (hours > 0) {
                                            out.print(hours + " hour" + (hours > 1 ? "s" : ""));
                                        } else {
                                                out.print(minutes + " minutes");
                                            }
                                        } else { %>
                                N/A
                                <% }%>
                            </span>
                        </div>
                        <div class="detail-item">
                            <span class="detail-label">Booked On</span>
                            <span class="detail-value"><%= booking.getFormattedBookedAt()%></span>
                        </div>
                    </div>

                    <div class="booking-actions">
                        <a href="${pageContext.request.contextPath}/customer/booking?action=view&bookingId=<%= booking.getBookingId()%>" 
                           class="action-btn btn-view">
                            <i class="fas fa-eye"></i> View Details
                        </a>
                        <% if ("Pending".equals(booking.getStatus())) {%>
                        <button class="action-btn btn-cancel" 
                                onclick="cancelBooking('<%= booking.getBookingId()%>', '<%= booking.getServiceType()%>')">
                            <i class="fas fa-times"></i> Cancel
                        </button>
                        <% } else { %>
                        <button class="action-btn btn-cancel" disabled>
                            <i class="fas fa-times"></i> Cancel
                        </button>
                        <% } %>
                    </div>
                </div>
                <% } %>
                <% } %>
            </div>

            <!-- Past Bookings -->
            <div id="past-bookings" class="bookings-container">
                <% if (pastBookings.isEmpty()) { %>
                <div class="empty-state">
                    <i class="fas fa-history"></i>
                    <h3>No Past Services</h3>
                    <p>Your service history will appear here once you complete services.</p>
                </div>
                <% } else { %>
                <% for (Booking booking : pastBookings) {
                        String statusColor = "";
                        String statusIcon = "";

                        switch (booking.getStatus()) {
                            case "Pending":
                                statusColor = "#ffc107";
                                statusIcon = "⏳";
                                break;
                            case "Confirmed":
                                statusColor = "#17a2b8";
                                statusIcon = "✓";
                                break;
                            case "In Progress":
                                statusColor = "#007bff";
                                statusIcon = "🔧";
                                break;
                            case "Completed":
                                statusColor = "#28a745";
                                statusIcon = "✅";
                                break;
                            case "Cancelled":
                                statusColor = "#dc3545";
                                statusIcon = "❌";
                                break;
                            case "Rejected":
                                statusColor = "#6c757d";
                                statusIcon = "🚫";
                                break;
                            default:
                                statusColor = "#6c757d";
                                statusIcon = "📝";
                        }
                %>
                <div class="booking-card" style="border-left-color: <%= statusColor%>;">
                    <div class="booking-header">
                        <div class="booking-info">
                            <h4><%= booking.getServiceType()%></h4>
                            <div class="booking-subtitle">
                                <i class="fas fa-car"></i> <%= booking.getBrandModel()%> • 
                                <i class="far fa-calendar"></i> <%= booking.getFormattedDate()%>
                                <% if (booking.getCompletedAt() != null) {%>
                                • <i class="fas fa-check-circle"></i> Completed: <%= booking.getFormattedCompletedAt()%>
                                <% }%>
                            </div>
                        </div>
                        <div class="booking-status" style="background: <%= statusColor%>20; color: <%= statusColor%>;">
                            <span><%= statusIcon%></span>
                            <span class="status-<%= booking.getStatus().toLowerCase().replace(" ", "")%>">
                                <%= booking.getStatus()%>
                            </span>
                        </div>
                    </div>

                    <div class="booking-details">
                        <div class="detail-item">
                            <span class="detail-label">Vehicle</span>
                            <span class="detail-value"><%= booking.getLicensePlate()%></span>
                        </div>
                        <div class="detail-item">
                            <span class="detail-label">Service Date</span>
                            <span class="detail-value"><%= booking.getFormattedDate()%></span>
                        </div>
                        <% if (booking.getTotalAmount() > 0) {%>
                        <div class="detail-item">
                            <span class="detail-label">Amount</span>
                            <span class="detail-value" style="color: #10b981; font-weight: bold;">
                                RM <%= String.format("%.2f", booking.getTotalAmount())%>
                            </span>
                        </div>
                        <% } %>
                        <% if (booking.getJobOrderId() != null) {%>
                        <div class="detail-item">
                            <span class="detail-label">Job Order</span>
                            <span class="detail-value"><%= booking.getJobOrderId()%></span>
                        </div>
                        <% }%>
                    </div>

                    <div class="booking-actions">
                        <a href="${pageContext.request.contextPath}/customer/booking?action=view&bookingId=<%= booking.getBookingId()%>" 
                           class="action-btn btn-view">
                            <i class="fas fa-eye"></i> View Details
                        </a>
                        <% if (booking.getTotalAmount() > 0) {%>
                        <a href="#" class="action-btn btn-view" onclick="viewInvoice('<%= booking.getBookingId()%>')">
                            <i class="fas fa-file-invoice"></i> View Invoice
                        </a>
                        <% } %>
                    </div>
                </div>
                <% } %>
                <% } %>
            </div>

            <!-- All Bookings -->
            <div id="all-bookings" class="bookings-container">
                <% if (allBookings.isEmpty()) { %>
                <div class="empty-state">
                    <i class="fas fa-calendar"></i>
                    <h3>No Bookings Yet</h3>
                    <p>You haven't made any service bookings yet.</p>
                    <a href="${pageContext.request.contextPath}/customer/garage.jsp" class="new-booking-btn" style="display: inline-flex;">
                        <i class="fas fa-plus-circle"></i> Book Your First Service
                    </a>
                </div>
                <% } else { %>
                <% for (Booking booking : allBookings) {
                        String statusColor = "";
                        String statusIcon = "";

                        switch (booking.getStatus()) {
                            case "Pending":
                                statusColor = "#ffc107";
                                statusIcon = "⏳";
                                break;
                            case "Confirmed":
                                statusColor = "#17a2b8";
                                statusIcon = "✓";
                                break;
                            case "In Progress":
                                statusColor = "#007bff";
                                statusIcon = "🔧";
                                break;
                            case "Completed":
                                statusColor = "#28a745";
                                statusIcon = "✅";
                                break;
                            case "Cancelled":
                                statusColor = "#dc3545";
                                statusIcon = "❌";
                                break;
                            case "Rejected":
                                statusColor = "#6c757d";
                                statusIcon = "🚫";
                                break;
                            default:
                                statusColor = "#6c757d";
                                statusIcon = "📝";
                        }
                %>
                <div class="booking-card" style="border-left-color: <%= statusColor%>;">
                    <div class="booking-header">
                        <div class="booking-info">
                            <h4><%= booking.getServiceType()%></h4>
                            <div class="booking-subtitle">
                                <i class="fas fa-car"></i> <%= booking.getBrandModel()%> • 
                                <i class="far fa-calendar"></i> <%= booking.getFormattedDate()%> • 
                                <i class="far fa-clock"></i> <%= booking.getFormattedTime()%>
                            </div>
                        </div>
                        <div class="booking-status" style="background: <%= statusColor%>20; color: <%= statusColor%>;">
                            <span><%= statusIcon%></span>
                            <span class="status-<%= booking.getStatus().toLowerCase().replace(" ", "")%>">
                                <%= booking.getStatus()%>
                            </span>
                        </div>
                    </div>

                    <div class="booking-details">
                        <div class="detail-item">
                            <span class="detail-label">Booking ID</span>
                            <span class="detail-value"><%= booking.getBookingId()%></span>
                        </div>
                        <div class="detail-item">
                            <span class="detail-label">Vehicle</span>
                            <span class="detail-value"><%= booking.getLicensePlate()%></span>
                        </div>
                        <div class="detail-item">
                            <span class="detail-label">Date & Time</span>
                            <span class="detail-value"><%= booking.getFormattedDate()%> at <%= booking.getFormattedTime()%></span>
                        </div>
                        <div class="detail-item">
                            <span class="detail-label">Booked On</span>
                            <span class="detail-value"><%= booking.getFormattedBookedAt()%></span>
                        </div>
                    </div>

                    <div class="booking-actions">
                        <a href="${pageContext.request.contextPath}/customer/booking?action=view&bookingId=<%= booking.getBookingId()%>" 
                           class="action-btn btn-view">
                            <i class="fas fa-eye"></i> View Details
                        </a>
                    </div>
                </div>
                <% } %>
                <% }%>
            </div>
        </div>

        <script>
            // Tab navigation
            function showTab(tabName) {
                // Hide all tab contents
                document.getElementById('upcoming-bookings').classList.remove('active');
                document.getElementById('past-bookings').classList.remove('active');
                document.getElementById('all-bookings').classList.remove('active');

                // Remove active class from all tabs
                document.querySelectorAll('.tab').forEach(tab => {
                    tab.classList.remove('active');
                });

                // Show selected tab content
                document.getElementById(tabName + '-bookings').classList.add('active');

                // Activate selected tab
                event.target.classList.add('active');
            }

            // Cancel booking function
            function cancelBooking(bookingId, serviceName) {
                if (confirm('Are you sure you want to cancel "' + serviceName + '" booking?\n\nCancellation fees may apply if cancelled less than 24 hours before appointment.')) {
                    // Create form and submit
                    const form = document.createElement('form');
                    form.method = 'POST';
                    form.action = '${pageContext.request.contextPath}/customer/cancelBooking';

                    const input = document.createElement('input');
                    input.type = 'hidden';
                    input.name = 'bookingId';
                    input.value = bookingId;

                    form.appendChild(input);
                    document.body.appendChild(form);
                    form.submit();
                }
            }

            // View invoice function
            function viewInvoice(bookingId) {
                alert('Invoice feature coming soon!\n\nInvoice for booking: ' + bookingId);
                // In future implementation:
                // window.location.href = '${pageContext.request.contextPath}/customer/invoice.jsp?bookingId=' + bookingId;
            }

            // Initialize with upcoming tab
            document.addEventListener('DOMContentLoaded', function () {
                showTab('upcoming');
            });

            // Add some interactive effects
            document.querySelectorAll('.booking-card').forEach(card => {
                card.addEventListener('mouseenter', function () {
                    this.style.transform = 'translateY(-5px)';
                });

                card.addEventListener('mouseleave', function () {
                    this.style.transform = 'translateY(0)';
                });
            });
        </script>
    </body>
</html>