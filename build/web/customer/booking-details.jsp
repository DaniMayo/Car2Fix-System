<%@ page import="model.User, model.Booking" %>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 3) {
        response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
        return;
    }

    Booking booking = (Booking) request.getAttribute("booking");
    if (booking == null) {
        response.sendRedirect(request.getContextPath() + "/customer/appointments.jsp");
        return;
    }
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Booking Details - Car2Fix</title>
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

            /* ========== SIDEBAR STYLES ========== */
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

            .user-profile img {
                width: 50px;
                height: 50px;
                border-radius: 50%;
                margin-bottom: 10px;
            }

            .logout-btn {
                background: none;
                border: 1px solid #4e54c8;
                color: white;
                padding: 8px 16px;
                border-radius: 6px;
                cursor: pointer;
                font-size: 14px;
                margin-top: 10px;
                display: flex;
                align-items: center;
                justify-content: center;
                gap: 8px;
                width: 100%;
            }

            /* ========== MAIN CONTENT ========== */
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

            /* ========== BOOKING DETAILS CARD ========== */
            .booking-details-card {
                background: white;
                border-radius: 12px;
                padding: 40px;
                box-shadow: 0 4px 12px rgba(0,0,0,0.05);
                max-width: 800px;
                margin: 0 auto;
            }

            .booking-header {
                display: flex;
                justify-content: space-between;
                align-items: center;
                margin-bottom: 30px;
                padding-bottom: 20px;
                border-bottom: 2px solid #f0f0f0;
            }

            .booking-title h3 {
                font-size: 24px;
                color: #1a1a2e;
                margin-bottom: 5px;
            }

            .booking-id {
                color: #666;
                font-size: 14px;
            }

            .booking-status {
                padding: 8px 20px;
                border-radius: 20px;
                font-weight: 500;
                font-size: 14px;
                display: flex;
                align-items: center;
                gap: 8px;
            }

            /* ========== DETAILS GRID ========== */
            .details-grid {
                display: grid;
                grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
                gap: 25px;
                margin-bottom: 30px;
            }

            .detail-section {
                padding: 20px;
                background: #f8f9ff;
                border-radius: 8px;
            }

            .detail-section h4 {
                color: #4e54c8;
                margin-bottom: 15px;
                font-size: 16px;
                display: flex;
                align-items: center;
                gap: 10px;
            }

            .detail-item {
                margin-bottom: 12px;
                display: flex;
                justify-content: space-between;
                padding-bottom: 12px;
                border-bottom: 1px dashed #e2e8f0;
            }

            .detail-item:last-child {
                margin-bottom: 0;
                padding-bottom: 0;
                border-bottom: none;
            }

            .detail-label {
                color: #666;
                font-size: 14px;
            }

            .detail-value {
                font-weight: 500;
                color: #1a1a2e;
                text-align: right;
            }

            /* ========== NOTES SECTION ========== */
            .notes-section {
                margin-top: 30px;
                padding-top: 20px;
                border-top: 2px solid #f0f0f0;
            }

            .notes-box {
                background: #fff8e1;
                border: 1px solid #ffeaa7;
                border-radius: 8px;
                padding: 20px;
                margin-top: 15px;
            }

            .notes-box p {
                color: #856404;
                line-height: 1.6;
            }

            /* ========== TIMELINE ========== */
            .timeline {
                margin-top: 40px;
                position: relative;
                padding-left: 30px;
            }

            .timeline::before {
                content: '';
                position: absolute;
                left: 10px;
                top: 0;
                bottom: 0;
                width: 2px;
                background: #e2e8f0;
            }

            .timeline-item {
                position: relative;
                margin-bottom: 25px;
                padding-left: 30px;
            }

            .timeline-item::before {
                content: '';
                position: absolute;
                left: -20px;
                top: 5px;
                width: 20px;
                height: 20px;
                border-radius: 50%;
                background: #4e54c8;
                border: 3px solid white;
                box-shadow: 0 0 0 3px #e2e8f0;
            }

            .timeline-item.completed::before {
                background: #10b981;
            }

            .timeline-item.pending::before {
                background: #ffc107;
            }

            .timeline-item.future::before {
                background: #e2e8f0;
            }

            .timeline-date {
                font-size: 12px;
                color: #666;
                margin-bottom: 5px;
            }

            .timeline-content {
                font-weight: 500;
                color: #1a1a2e;
            }

            /* ========== ACTIONS ========== */
            .booking-actions {
                display: flex;
                gap: 15px;
                margin-top: 30px;
                padding-top: 20px;
                border-top: 1px solid #e2e8f0;
            }

            .btn {
                padding: 12px 24px;
                border-radius: 8px;
                font-size: 16px;
                font-weight: 500;
                cursor: pointer;
                border: none;
                text-decoration: none;
                display: inline-flex;
                align-items: center;
                justify-content: center;
                gap: 8px;
                transition: all 0.3s;
            }

            .btn-back {
                background: #f8f9fa;
                color: #666;
                border: 2px solid #e2e8f0;
            }

            .btn-back:hover {
                background: #e9ecef;
                border-color: #d1d5db;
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

            .btn-print {
                background: #4e54c8;
                color: white;
            }

            .btn-print:hover {
                background: #3a3fa0;
            }

            /* ========== RESPONSIVE DESIGN ========== */
            @media (max-width: 1024px) {
                .details-grid {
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
                .user-profile span:not(.logout-btn) {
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
                    align-items: flex-start;
                    gap: 15px;
                }

                .booking-actions {
                    flex-direction: column;
                }

                .btn {
                    width: 100%;
                }

                .logout-btn span {
                    display: none;
                }
            }

            @media (max-width: 480px) {
                .main-content {
                    padding: 20px;
                }

                .booking-details-card {
                    padding: 25px;
                }

                .header {
                    flex-direction: column;
                    gap: 15px;
                    align-items: flex-start;
                }

                .back-btn {
                    width: 100%;
                    justify-content: center;
                }
            }
        </style>
    </head>
    <body>
        <!-- ========== SIDEBAR ========== -->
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
                    <a href="${pageContext.request.contextPath}/customer/booking" class="nav-link active">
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
                <i class="fas fa-user-circle" style="font-size: 50px; color: #4e54c8;"></i>
                <h4><%= user.getFullName()%></h4>
                <p>Customer</p>
                <form action="${pageContext.request.contextPath}/auth" method="post">
                    <input type="hidden" name="action" value="logout">
                    <button type="submit" class="logout-btn">
                        <i class="fas fa-sign-out-alt"></i>
                        <span>Logout</span>
                    </button>
                </form>
            </div>
        </div>    <div class="sidebar">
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
                    <a href="#" class="nav-link">
                        <i class="fas fa-file-invoice-dollar"></i>
                        <span>Invoices</span>
                    </a>
                </li>
                <li class="nav-item">
                    <a href="#" class="nav-link">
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

        <!-- ========== MAIN CONTENT ========== -->
        <div class="main-content">
            <div class="header">
                <h2>Booking Details</h2>
                <a href="${pageContext.request.contextPath}/customer/appointments.jsp" class="back-btn">
                    <i class="fas fa-arrow-left"></i> Back to Appointments
                </a>
            </div>

            <div class="booking-details-card">
                <!-- Booking Header -->
                <div class="booking-header">
                    <div class="booking-title">
                        <h3><%= booking.getServiceType()%></h3>
                        <div class="booking-id">Booking ID: <%= booking.getBookingId()%></div>
                    </div>
                    <div class="booking-status" style="background: <%= booking.getStatusColor()%>20; color: <%= booking.getStatusColor()%>;">
                        <span><%= booking.getStatusIcon()%></span>
                        <%= booking.getStatus()%>
                    </div>
                </div>

                <!-- Details Grid -->
                <div class="details-grid">
                    <!-- Vehicle Details -->
                    <div class="detail-section">
                        <h4><i class="fas fa-car"></i> Vehicle Details</h4>
                        <div class="detail-item">
                            <span class="detail-label">Vehicle</span>
                            <span class="detail-value"><%= booking.getBrandModel()%></span>
                        </div>
                        <div class="detail-item">
                            <span class="detail-label">License Plate</span>
                            <span class="detail-value"><%= booking.getLicensePlate()%></span>
                        </div>
                        <div class="detail-item">
                            <span class="detail-label">Booking For</span>
                            <span class="detail-value"><%= booking.getServiceType()%></span>
                        </div>
                    </div>

                    <!-- Service Details -->
                    <div class="detail-section">
                        <h4><i class="fas fa-calendar-alt"></i> Service Schedule</h4>
                        <div class="detail-item">
                            <span class="detail-label">Date</span>
                            <span class="detail-value"><%= booking.getFormattedDate()%></span>
                        </div>
                        <div class="detail-item">
                            <span class="detail-label">Time</span>
                            <span class="detail-value"><%= booking.getFormattedTime()%></span>
                        </div>
                        <div class="detail-item">
                            <span class="detail-label">Duration</span>
                            <span class="detail-value">
                                <% if (booking.getEstimatedDuration() != null && booking.getEstimatedDuration() > 0) {
                                        int hours = booking.getEstimatedDuration() / 60;
                                        int minutes = booking.getEstimatedDuration() % 60;
                                %>
                                <%= hours > 0 ? hours + " hours " : ""%><%= minutes > 0 ? minutes + " minutes" : ""%>
                                <% } else { %>
                                N/A
                                <% }%>
                            </span>
                        </div>
                    </div>

                    <!-- Status & Payment -->
                    <div class="detail-section">
                        <h4><i class="fas fa-info-circle"></i> Status & Payment</h4>
                        <div class="detail-item">
                            <span class="detail-label">Current Status</span>
                            <span class="detail-value"><%= booking.getStatus()%></span>
                        </div>
                        <div class="detail-item">
                            <span class="detail-label">Booked On</span>
                            <span class="detail-value"><%= booking.getFormattedBookedAt()%></span>
                        </div>
                        <% if (booking.getTotalAmount() > 0) {%>
                        <div class="detail-item">
                            <span class="detail-label">Total Amount</span>
                            <span class="detail-value" style="color: #10b981; font-weight: bold;">
                                RM <%= String.format("%.2f", booking.getTotalAmount())%>
                            </span>
                        </div>
                        <% } %>
                    </div>
                </div>

                <!-- Notes Section -->
                <% if (booking.getNotes() != null && !booking.getNotes().isEmpty()) {%>
                <div class="notes-section">
                    <h4><i class="fas fa-sticky-note"></i> Your Notes</h4>
                    <div class="notes-box">
                        <p><%= booking.getNotes()%></p>
                    </div>
                </div>
                <% } %>

                <% if (booking.getStaffNotes() != null && !booking.getStaffNotes().isEmpty()) {%>
                <div class="notes-section">
                    <h4><i class="fas fa-tools"></i> Staff Notes</h4>
                    <div class="notes-box" style="background: #e8f4ff; border-color: #bbdefb;">
                        <p><%= booking.getStaffNotes()%></p>
                    </div>
                </div>
                <% }%>

                <!-- Timeline -->
                <div class="timeline">
                    <h4 style="margin-bottom: 20px; color: #1a1a2e;">Booking Timeline</h4>

                    <div class="timeline-item <%= booking.getBookedAt() != null ? "completed" : "pending"%>">
                        <div class="timeline-date">
                            <%= booking.getFormattedBookedAt() != null ? booking.getFormattedBookedAt() : "Pending"%>
                        </div>
                        <div class="timeline-content">Booking Created</div>
                    </div>

                         <div class="timeline-item <%= booking.getConfirmedAt() != null ? "completed"
                                 : ("Pending".equals(booking.getStatus()) ? "pending" : "future")%>">
                        <div class="timeline-date">
                            <%= booking.getConfirmedAt() != null ? booking.getConfirmedAt().toString().substring(0, 16)
                                    : ("Pending".equals(booking.getStatus()) ? "Awaiting Confirmation" : "Not Confirmed")%>
                        </div>
                        <div class="timeline-content">Staff Confirmation</div>
                    </div>

                         <div class="timeline-item <%= "In Progress".equals(booking.getStatus()) ? "pending"
                                 : ("Completed".equals(booking.getStatus()) ? "completed" : "future")%>">
                        <div class="timeline-date">
                            <%= booking.getRequestedDate() != null ? booking.getFormattedDate() + " " + booking.getFormattedTime() : "Scheduled"%>
                        </div>
                        <div class="timeline-content">Service Appointment</div>
                    </div>

                    <div class="timeline-item <%= booking.getCompletedAt() != null ? "completed" : "future"%>">
                        <div class="timeline-date">
                            <%= booking.getCompletedAt() != null ? booking.getFormattedCompletedAt() : "Not Completed"%>
                        </div>
                        <div class="timeline-content">Service Completed</div>
                    </div>
                </div>

                <!-- Actions -->
                <div class="booking-actions">
                    <a href="${pageContext.request.contextPath}/customer/appointments.jsp" class="btn btn-back">
                        <i class="fas fa-arrow-left"></i> Back to Appointments
                    </a>

                    <% if ("Pending".equals(booking.getStatus())) {%>
                    <button class="btn btn-cancel" onclick="cancelBooking('<%= booking.getBookingId()%>', '<%= booking.getServiceType()%>')">
                        <i class="fas fa-times"></i> Cancel Booking
                    </button>
                    <% } else { %>
                    <button class="btn btn-cancel" disabled>
                        <i class="fas fa-times"></i> Cancel Booking
                    </button>
                    <% }%>

                    <button class="btn btn-print" onclick="window.print()">
                        <i class="fas fa-print"></i> Print Details
                    </button>
                </div>
            </div>
        </div>

        <script>
            function cancelBooking(bookingId, serviceName) {
                if (confirm('Are you sure you want to cancel "' + serviceName + '" booking?')) {
                    // Create form and submit
                    const form = document.createElement('form');
                    form.method = 'POST';
                    form.action = '${pageContext.request.contextPath}/customer/cancelBooking';

                    const bookingIdInput = document.createElement('input');
                    bookingIdInput.type = 'hidden';
                    bookingIdInput.name = 'bookingId';
                    bookingIdInput.value = bookingId;

                    form.appendChild(bookingIdInput);
                    document.body.appendChild(form);
                    form.submit();
                }
            }

            // Responsive sidebar toggle (optional)
            document.addEventListener('DOMContentLoaded', function () {
                // You can add mobile menu toggle here if needed
                const sidebar = document.querySelector('.sidebar');
                const mainContent = document.querySelector('.main-content');

                // Example: Toggle sidebar on small screens
                function checkScreenSize() {
                    if (window.innerWidth <= 768) {
                        sidebar.style.width = '70px';
                        mainContent.style.marginLeft = '70px';
                    } else {
                        sidebar.style.width = '250px';
                        mainContent.style.marginLeft = '250px';
                    }
                }

                // Check on load and resize
                checkScreenSize();
                window.addEventListener('resize', checkScreenSize);
            });
        </script>
    </body>
</html>