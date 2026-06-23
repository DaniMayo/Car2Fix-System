<%@ page import="model.User" %>
<%@ page import="model.Vehicle" %>
<%@ page import="model.ServiceHistory" %>
<%@ page import="dao.VehicleDAO" %>
<%@ page import="dao.ServiceHistoryDAO" %>
<%@ page import="java.util.List" %>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 3) {
        response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
        return;
    }

    String vehicleId = request.getParameter("id");
    if (vehicleId == null || vehicleId.isEmpty()) {
        response.sendRedirect("myGarage.jsp");
        return;
    }

    VehicleDAO vehicleDAO = new VehicleDAO();
    Vehicle vehicle = vehicleDAO.getVehicleByIdAndUserId(vehicleId, user.getUserId());

    // Check if vehicle belongs to user
    if (vehicle == null) {
        response.sendRedirect("myGarage.jsp");
        return;
    }

    ServiceHistoryDAO historyDAO = new ServiceHistoryDAO();
    List<ServiceHistory> serviceHistory = historyDAO.getServiceHistoryByVehicleId(vehicleId);

    // Calculate statistics
    int totalServices = serviceHistory.size();
    long completedServices = 0;
    double totalSpent = 0.0;
    String lastServiceDate = "Never";
    java.util.Date mostRecentDate = null;

    for (ServiceHistory service : serviceHistory) {
        if (service.isCompleted()) {
            completedServices++;
            totalSpent += service.getTotalAmount();
        }

        // Find most recent service date
        if (service.getServiceDate() != null) {
            java.util.Date serviceDate = new java.util.Date(service.getServiceDate().getTime());
            if (mostRecentDate == null || serviceDate.after(mostRecentDate)) {
                mostRecentDate = serviceDate;
            }
        }
    }

    // Format last service date
    if (mostRecentDate != null) {
        java.text.SimpleDateFormat sdf = new java.text.SimpleDateFormat("MMM dd, yyyy");
        lastServiceDate = sdf.format(mostRecentDate);
    }

    // Get next service due (3 months from last service or from now if never serviced)
    String nextServiceDue = "In 3 months";
    if (mostRecentDate != null) {
        java.util.Calendar cal = java.util.Calendar.getInstance();
        cal.setTime(mostRecentDate);
        cal.add(java.util.Calendar.MONTH, 3);
        java.util.Date nextDue = cal.getTime();
        java.util.Date now = new java.util.Date();

        if (nextDue.before(now)) {
            nextServiceDue = "Overdue";
        } else {
            long diff = nextDue.getTime() - now.getTime();
            long days = diff / (1000 * 60 * 60 * 24);
            if (days <= 7) {
                nextServiceDue = "In " + days + " day(s)";
            } else if (days <= 30) {
                long weeks = days / 7;
                nextServiceDue = "In " + weeks + " week(s)";
            } else {
                long months = days / 30;
                nextServiceDue = "In " + months + " month(s)";
            }
        }
    }

    // Determine color for UI - use stored color or generate from vehicle data
    String vehicleColor = "silver"; // Default
    if (vehicle.getColor() != null && !vehicle.getColor().isEmpty()) {
        vehicleColor = vehicle.getColor();
    }

    // Color mapping
    java.util.Map<String, String> colorMap = new java.util.HashMap<>();
    colorMap.put("silver", "#c0c0c0");
    colorMap.put("black", "#000000");
    colorMap.put("white", "#ffffff");
    colorMap.put("red", "#ff0000");
    colorMap.put("blue", "#0000ff");
    colorMap.put("green", "#008000");
    colorMap.put("gray", "#808080");
    colorMap.put("yellow", "#ffff00");
    colorMap.put("orange", "#FFA500");
    colorMap.put("purple", "#800080");
    colorMap.put("brown", "#A52A2A");

    java.util.Map<String, String> colorNames = new java.util.HashMap<>();
    colorNames.put("silver", "Silver");
    colorNames.put("black", "Black");
    colorNames.put("white", "White");
    colorNames.put("red", "Red");
    colorNames.put("blue", "Blue");
    colorNames.put("green", "Green");
    colorNames.put("gray", "Gray");
    colorNames.put("yellow", "Yellow");
    colorNames.put("orange", "Orange");
    colorNames.put("purple", "Purple");
    colorNames.put("brown", "Brown");

    String colorHex = colorMap.getOrDefault(vehicleColor.toLowerCase(), "#c0c0c0");
    String colorName = colorNames.getOrDefault(vehicleColor.toLowerCase(), "Silver");

    // Get vehicle statistics from database
    int vehicleCount = vehicleDAO.getVehicleCountByUserId(user.getUserId());

    // Check if there are any pending services
    boolean hasPendingServices = false;
    for (ServiceHistory service : serviceHistory) {
        if (service.isPending()) {
            hasPendingServices = true;
            break;
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title><%= vehicle.getBrandModel()%> - Details - Car2Fix</title>
        <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
        <link rel="stylesheet" href="${pageContext.request.contextPath}/customer/customer-ui.css">
        <style>
            :root {
                --primary: #667eea;
                --primary-dark: #5a67d8;
                --secondary: #764ba2;
                --success: #10b981;
                --warning: #f59e0b;
                --danger: #ef4444;
                --gray-50: #f9fafb;
                --gray-100: #f3f4f6;
                --gray-200: #e5e7eb;
                --gray-300: #d1d5db;
                --gray-400: #9ca3af;
                --gray-500: #6b7280;
                --gray-600: #4b5563;
                --gray-700: #374151;
                --gray-800: #1f2937;
                --gray-900: #111827;
            }

            * {
                margin: 0;
                padding: 0;
                box-sizing: border-box;
            }

            body {
                font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Oxygen, Ubuntu, sans-serif;
                background-color: var(--gray-50);
                color: var(--gray-800);
                line-height: 1.5;
            }

            .dashboard-container {
                display: flex;
                min-height: 100vh;
            }

            /* Sidebar Styles */
            .sidebar {
                width: 260px;
                background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
                color: white;
                padding: 0;
                position: fixed;
                height: 100vh;
                overflow-y: auto;
                box-shadow: 0 0 20px rgba(0, 0, 0, 0.1);
                z-index: 100;
            }

            .sidebar-header {
                padding: 24px;
                border-bottom: 1px solid rgba(255, 255, 255, 0.1);
            }

            .logo {
                display: flex;
                align-items: center;
                gap: 12px;
                font-size: 1.5rem;
                font-weight: 700;
            }

            .logo i {
                font-size: 1.75rem;
            }

            .user-profile {
                display: flex;
                align-items: center;
                gap: 12px;
                padding: 20px 24px;
                border-bottom: 1px solid rgba(255, 255, 255, 0.1);
            }

            .user-avatar {
                width: 48px;
                height: 48px;
                background: rgba(255, 255, 255, 0.2);
                border-radius: 50%;
                display: flex;
                align-items: center;
                justify-content: center;
                font-size: 1.25rem;
                font-weight: 600;
            }

            .user-info h3 {
                font-size: 1rem;
                margin-bottom: 4px;
            }

            .user-info p {
                font-size: 0.875rem;
                opacity: 0.8;
            }

            .nav-menu {
                padding: 24px 0;
            }

            .nav-item {
                display: flex;
                align-items: center;
                gap: 12px;
                padding: 14px 24px;
                color: rgba(255, 255, 255, 0.8);
                text-decoration: none;
                transition: all 0.2s;
                font-size: 0.95rem;
            }

            .nav-item:hover {
                background: rgba(255, 255, 255, 0.1);
                color: white;
            }

            .nav-item.active {
                background: rgba(255, 255, 255, 0.15);
                color: white;
                border-left: 4px solid white;
            }

            .nav-item i {
                width: 20px;
                text-align: center;
                font-size: 1.1rem;
            }

            .logout-btn {
                margin: 20px 24px 0;
                padding: 12px;
                background: rgba(255, 255, 255, 0.1);
                border: 1px solid rgba(255, 255, 255, 0.2);
                color: white;
                border-radius: 8px;
                cursor: pointer;
                font-size: 0.95rem;
                width: calc(100% - 48px);
                transition: all 0.2s;
                display: flex;
                align-items: center;
                justify-content: center;
                gap: 8px;
            }

            .logout-btn:hover {
                background: rgba(255, 255, 255, 0.2);
            }

            /* Main Content */
            .main-content {
                flex: 1;
                margin-left: 260px;
                padding: 0;
            }

            .top-bar {
                background: white;
                padding: 20px 32px;
                border-bottom: 1px solid var(--gray-200);
                display: flex;
                justify-content: space-between;
                align-items: center;
                position: sticky;
                top: 0;
                z-index: 10;
            }

            .page-title h1 {
                font-size: 1.75rem;
                font-weight: 700;
                color: var(--gray-900);
            }

            .page-title p {
                color: var(--gray-500);
                margin-top: 4px;
            }

            .action-buttons {
                display: flex;
                gap: 12px;
                align-items: center;
            }

            .btn-back {
                background: var(--gray-200);
                color: var(--gray-700);
                border: none;
                padding: 10px 20px;
                border-radius: 8px;
                font-weight: 600;
                cursor: pointer;
                display: flex;
                align-items: center;
                gap: 8px;
                transition: all 0.2s;
                text-decoration: none;
            }

            .btn-back:hover {
                background: var(--gray-300);
            }

            .dropdown {
                position: relative;
            }

            .dropdown-toggle {
                background: var(--gray-200);
                color: var(--gray-700);
                border: none;
                width: 40px;
                height: 40px;
                border-radius: 8px;
                cursor: pointer;
                display: flex;
                align-items: center;
                justify-content: center;
                font-size: 1.2rem;
            }

            .dropdown-toggle:hover {
                background: var(--gray-300);
            }

            .dropdown-menu {
                position: absolute;
                top: 100%;
                right: 0;
                background: white;
                border: 1px solid var(--gray-200);
                border-radius: 8px;
                box-shadow: 0 4px 12px rgba(0,0,0,0.1);
                min-width: 200px;
                display: none;
                z-index: 1000;
            }

            .dropdown-menu.show {
                display: block;
            }

            .dropdown-item {
                padding: 12px 16px;
                display: flex;
                align-items: center;
                gap: 10px;
                color: var(--gray-700);
                text-decoration: none;
                transition: background 0.2s;
                cursor: pointer;
                border: none;
                background: none;
                width: 100%;
                text-align: left;
                font-size: 0.95rem;
            }

            .dropdown-item:hover {
                background: var(--gray-100);
            }

            .dropdown-item.delete {
                color: var(--danger);
            }

            .dropdown-item.delete:hover {
                background: #fee2e2;
            }

            .menu-toggle {
                display: none;
                background: none;
                border: none;
                font-size: 1.5rem;
                color: var(--gray-700);
                cursor: pointer;
            }

            /* Content Area */
            .content-area {
                padding: 32px;
            }

            /* Vehicle Detail Card */
            .vehicle-detail-card {
                background: white;
                border-radius: 16px;
                overflow: hidden;
                box-shadow: 0 4px 12px rgba(0,0,0,0.08);
                margin-bottom: 32px;
            }

            .vehicle-header {
                padding: 32px;
                border-bottom: 1px solid var(--gray-100);
                display: flex;
                gap: 32px;
                align-items: center;
            }

            .vehicle-image-container {
                position: relative;
                width: 300px;
                height: 200px;
                border-radius: 12px;
                overflow: hidden;
                background: var(--gray-100);
            }

            .vehicle-image {
                width: 100%;
                height: 100%;
                object-fit: cover;
                transition: transform 0.3s ease;
            }

            .vehicle-image:hover {
                transform: scale(1.05);
            }

            .image-overlay {
                position: absolute;
                top: 0;
                left: 0;
                right: 0;
                bottom: 0;
                background: rgba(0,0,0,0.3);
                display: flex;
                align-items: center;
                justify-content: center;
                opacity: 0;
                transition: opacity 0.3s;
            }

            .vehicle-image-container:hover .image-overlay {
                opacity: 1;
            }

            .image-upload-btn {
                background: rgba(255,255,255,0.9);
                color: var(--gray-800);
                border: none;
                padding: 10px 16px;
                border-radius: 20px;
                font-weight: 600;
                cursor: pointer;
                display: flex;
                align-items: center;
                gap: 8px;
                font-size: 0.9rem;
            }

            .vehicle-info {
                flex: 1;
            }

            .vehicle-model {
                font-size: 2rem;
                font-weight: 700;
                color: var(--gray-900);
                margin-bottom: 8px;
            }

            .vehicle-details {
                color: var(--gray-600);
                margin-bottom: 16px;
                display: flex;
                flex-wrap: wrap;
                gap: 16px;
            }

            .detail-item {
                display: flex;
                align-items: center;
                gap: 8px;
            }

            .detail-item i {
                color: var(--primary);
                width: 16px;
            }

            .vehicle-stats {
                display: flex;
                gap: 24px;
                margin-top: 24px;
            }

            .stat {
                text-align: center;
                padding: 16px;
                background: var(--gray-50);
                border-radius: 12px;
                min-width: 120px;
            }

            .stat-value {
                font-size: 1.5rem;
                font-weight: 700;
                color: var(--primary);
                margin-bottom: 4px;
            }

            .stat-label {
                font-size: 0.9rem;
                color: var(--gray-500);
            }

            .vehicle-body {
                padding: 32px;
            }

            .section-title {
                font-size: 1.25rem;
                font-weight: 600;
                margin-bottom: 20px;
                color: var(--gray-900);
                display: flex;
                justify-content: space-between;
                align-items: center;
            }

            .section-title a {
                font-size: 0.875rem;
                color: var(--primary);
                text-decoration: none;
                font-weight: 500;
                display: flex;
                align-items: center;
                gap: 6px;
            }

            .section-title a:hover {
                text-decoration: underline;
            }

            /* Tabs Navigation */
            .tabs {
                display: flex;
                border-bottom: 1px solid var(--gray-200);
                margin-bottom: 24px;
            }

            .tab {
                padding: 12px 24px;
                background: none;
                border: none;
                font-size: 1rem;
                font-weight: 600;
                color: var(--gray-500);
                cursor: pointer;
                position: relative;
                transition: all 0.2s;
            }

            .tab:hover {
                color: var(--gray-700);
            }

            .tab.active {
                color: var(--primary);
            }

            .tab.active::after {
                content: '';
                position: absolute;
                bottom: -1px;
                left: 0;
                right: 0;
                height: 2px;
                background: var(--primary);
            }

            .tab-content {
                display: none;
            }

            .tab-content.active {
                display: block;
            }

            /* Service History Table */
            .history-table {
                width: 100%;
                border-collapse: collapse;
                background: white;
                border-radius: 12px;
                overflow: hidden;
                box-shadow: 0 1px 3px rgba(0,0,0,0.1);
            }

            .history-table thead {
                background: var(--gray-50);
            }

            .history-table th {
                padding: 16px;
                text-align: left;
                font-weight: 600;
                color: var(--gray-700);
                border-bottom: 2px solid var(--gray-200);
            }

            .history-table td {
                padding: 16px;
                border-bottom: 1px solid var(--gray-100);
                vertical-align: middle;
            }

            .history-table tr:hover {
                background: var(--gray-50);
            }

            .history-table tr:last-child td {
                border-bottom: none;
            }

            .status-badge {
                display: inline-block;
                padding: 6px 12px;
                border-radius: 20px;
                font-size: 0.8rem;
                font-weight: 600;
            }

            .status-completed {
                background: #d1fae5;
                color: #065f46;
            }

            .status-pending {
                background: #fef3c7;
                color: #92400e;
            }

            .status-inprogress {
                background: #dbeafe;
                color: #1e40af;
            }

            .status-cancelled {
                background: #f3f4f6;
                color: #6b7280;
            }

            .action-btn {
                background: var(--primary);
                color: white;
                border: none;
                padding: 8px 16px;
                border-radius: 6px;
                font-weight: 500;
                cursor: pointer;
                font-size: 0.9rem;
                display: flex;
                align-items: center;
                gap: 6px;
                transition: all 0.2s;
            }

            .action-btn:hover {
                background: var(--primary-dark);
                transform: translateY(-1px);
            }

            .action-btn.secondary {
                background: var(--gray-200);
                color: var(--gray-700);
            }

            .action-btn.secondary:hover {
                background: var(--gray-300);
            }

            /* Vehicle Info Table */
            .info-table {
                width: 100%;
                border-collapse: collapse;
            }

            .info-table tr {
                border-bottom: 1px solid var(--gray-100);
            }

            .info-table tr:last-child {
                border-bottom: none;
            }

            .info-table td {
                padding: 16px;
            }

            .info-label {
                font-weight: 600;
                color: var(--gray-700);
                width: 200px;
            }

            .info-value {
                color: var(--gray-600);
            }

            /* Empty State */
            .empty-state {
                text-align: center;
                padding: 60px 20px;
                background: white;
                border-radius: 12px;
                box-shadow: 0 1px 3px rgba(0,0,0,0.1);
            }

            .empty-icon {
                font-size: 3rem;
                color: var(--gray-300);
                margin-bottom: 20px;
            }

            .empty-state h3 {
                font-size: 1.25rem;
                color: var(--gray-700);
                margin-bottom: 12px;
            }

            .empty-state p {
                color: var(--gray-500);
                max-width: 400px;
                margin: 0 auto 24px;
            }

            /* Modal for Delete Confirmation */
            .modal {
                display: none;
                position: fixed;
                top: 0;
                left: 0;
                width: 100%;
                height: 100%;
                background: rgba(0,0,0,0.5);
                z-index: 2000;
                align-items: center;
                justify-content: center;
                padding: 20px;
            }

            .modal.show {
                display: flex;
            }

            .modal-content {
                background: white;
                border-radius: 12px;
                padding: 32px;
                max-width: 500px;
                width: 100%;
                box-shadow: 0 20px 60px rgba(0,0,0,0.3);
                animation: modalFadeIn 0.3s ease;
            }

            @keyframes modalFadeIn {
                from {
                    opacity: 0;
                    transform: translateY(-20px);
                }
                to {
                    opacity: 1;
                    transform: translateY(0);
                }
            }

            .modal-header {
                margin-bottom: 20px;
                display: flex;
                align-items: center;
                gap: 12px;
            }

            .modal-header i {
                font-size: 1.5rem;
                color: var(--danger);
            }

            .modal-header h3 {
                font-size: 1.5rem;
                color: var(--gray-900);
            }

            .modal-body {
                margin-bottom: 24px;
            }

            .modal-body p {
                color: var(--gray-600);
                line-height: 1.6;
                margin-bottom: 12px;
            }

            .warning-list {
                background: #fef3c7;
                border: 1px solid #f59e0b;
                border-radius: 8px;
                padding: 16px;
                margin: 16px 0;
            }

            .warning-list ul {
                margin-left: 20px;
                color: #92400e;
            }

            .warning-list li {
                margin-bottom: 8px;
            }

            .modal-actions {
                display: flex;
                gap: 12px;
                justify-content: flex-end;
            }

            .btn-cancel {
                background: var(--gray-200);
                color: var(--gray-700);
                border: none;
                padding: 12px 24px;
                border-radius: 8px;
                font-weight: 600;
                cursor: pointer;
                transition: all 0.2s;
            }

            .btn-delete {
                background: var(--danger);
                color: white;
                border: none;
                padding: 12px 24px;
                border-radius: 8px;
                font-weight: 600;
                cursor: pointer;
                transition: all 0.2s;
            }

            .btn-cancel:hover {
                background: var(--gray-300);
            }

            .btn-delete:hover {
                background: #dc2626;
            }

            /* Loading Spinner */
            .loading-spinner {
                display: none;
                text-align: center;
                padding: 40px;
            }

            .loading-spinner.show {
                display: block;
            }

            .spinner {
                border: 3px solid var(--gray-200);
                border-top: 3px solid var(--primary);
                border-radius: 50%;
                width: 40px;
                height: 40px;
                animation: spin 1s linear infinite;
                margin: 0 auto 16px;
            }

            @keyframes spin {
                0% {
                    transform: rotate(0deg);
                }
                100% {
                    transform: rotate(360deg);
                }
            }

            /* Toast Notification */
            .toast {
                position: fixed;
                bottom: 20px;
                right: 20px;
                background: var(--gray-800);
                color: white;
                padding: 12px 20px;
                border-radius: 8px;
                font-size: 0.9rem;
                z-index: 3000;
                display: flex;
                align-items: center;
                gap: 10px;
                box-shadow: 0 4px 12px rgba(0,0,0,0.15);
                animation: slideIn 0.3s ease;
                max-width: 400px;
            }

            .toast.success {
                background: #10b981;
            }

            .toast.error {
                background: #ef4444;
            }

            @keyframes slideIn {
                from {
                    transform: translateX(100%);
                    opacity: 0;
                }
                to {
                    transform: translateX(0);
                    opacity: 1;
                }
            }

            /* Alert Banner */
            .alert-banner {
                background: linear-gradient(135deg, #f59e0b 0%, #d97706 100%);
                color: white;
                padding: 16px 24px;
                border-radius: 8px;
                margin-bottom: 24px;
                display: flex;
                align-items: center;
                gap: 12px;
                animation: slideDown 0.3s ease;
            }

            .alert-banner.hidden {
                display: none;
            }

            @keyframes slideDown {
                from {
                    transform: translateY(-20px);
                    opacity: 0;
                }
                to {
                    transform: translateY(0);
                    opacity: 1;
                }
            }

            /* Responsive */
            @media (max-width: 1024px) {
                .sidebar {
                    width: 240px;
                }

                .main-content {
                    margin-left: 240px;
                }

                .vehicle-header {
                    flex-direction: column;
                    text-align: center;
                    gap: 24px;
                }

                .vehicle-image-container {
                    width: 100%;
                    max-width: 400px;
                    height: 250px;
                }

                .vehicle-stats {
                    justify-content: center;
                    flex-wrap: wrap;
                }
            }

            @media (max-width: 768px) {
                .sidebar {
                    transform: translateX(-100%);
                    transition: transform 0.3s;
                }

                .sidebar.active {
                    transform: translateX(0);
                }

                .main-content {
                    margin-left: 0;
                }

                .menu-toggle {
                    display: block;
                }

                .top-bar {
                    padding: 16px;
                }

                .content-area {
                    padding: 20px;
                }

                .vehicle-header {
                    padding: 24px;
                }

                .vehicle-body {
                    padding: 24px;
                }

                .vehicle-stats {
                    gap: 12px;
                }

                .stat {
                    min-width: 100px;
                    padding: 12px;
                }

                .history-table {
                    display: block;
                    overflow-x: auto;
                }

                .tabs {
                    overflow-x: auto;
                    white-space: nowrap;
                }

                .tab {
                    padding: 12px 16px;
                    font-size: 0.9rem;
                }
            }

            @media (max-width: 480px) {
                .action-buttons {
                    flex-direction: column;
                    align-items: flex-end;
                    gap: 8px;
                }

                .btn-back {
                    width: 100%;
                    justify-content: center;
                }

                .modal-actions {
                    flex-direction: column;
                }

                .btn-cancel, .btn-delete {
                    width: 100%;
                }
            }
        </style>
    </head>
    <body>
        <div class="dashboard-container">
            <!-- Sidebar -->
            <aside class="sidebar" id="sidebar">
                <div class="sidebar-header">
                    <div class="logo">
                        <i class="fas fa-car"></i>
                        <span>Car2Fix</span>
                    </div>
                </div>

                <div class="user-profile">
                    <div class="user-avatar">
                        <%= user.getFullName().charAt(0)%>
                    </div>
                    <div class="user-info">
                        <h3><%= user.getFullName()%></h3>
                        <p>Customer</p>
                    </div>
                </div>

                <nav class="nav-menu">
                    <a href="dashboard.jsp" class="nav-item">
                        <i class="fas fa-tachometer-alt"></i>
                        <span>Dashboard</span>
                    </a>
                    <a href="myGarage.jsp" class="nav-item active">
                        <i class="fas fa-car"></i>
                        <span>My Garage</span>
                        <% if (vehicleCount > 0) {%>
                        <span style="margin-left: auto; background: white; color: var(--primary); font-size: 0.8rem; padding: 2px 8px; border-radius: 10px; font-weight: bold;">
                            <%= vehicleCount%>
                        </span>
                        <% } %>
                    </a>
                    <a href="appointments.jsp" class="nav-item">
                        <i class="fas fa-calendar-alt"></i>
                        <span>Appointments</span>
                        <% if (hasPendingServices) { %>
                        <span style="margin-left: auto; background: var(--danger); color: white; font-size: 0.7rem; padding: 2px 6px; border-radius: 10px;">!</span>
                        <% }%>
                    </a>
                    <a href="invoices.jsp" class="nav-item">
                        <i class="fas fa-file-invoice-dollar"></i>
                        <span>Invoices</span>
                    </a>
                    <a href="history.jsp" class="nav-item">
                        <i class="fas fa-history"></i>
                        <span>Service History</span>
                    </a>
                    <a href="profile.jsp" class="nav-item">
                        <i class="fas fa-user-cog"></i>
                        <span>Profile Settings</span>
                    </a>
                </nav>

                <form action="${pageContext.request.contextPath}/auth" method="post">
                    <input type="hidden" name="action" value="logout">
                    <button type="submit" class="logout-btn">
                        <i class="fas fa-sign-out-alt"></i>
                        <span>Logout</span>
                    </button>
                </form>
            </aside>

            <!-- Main Content -->
            <main class="main-content">
                <!-- Top Bar -->
                <div class="top-bar">
                    <div class="page-title">
                        <h1><%= vehicle.getBrandModel()%></h1>
                        <p>Vehicle Details & Service History</p>
                    </div>
                    <div class="action-buttons">
                        <a href="myGarage.jsp" class="btn-back">
                            <i class="fas fa-arrow-left"></i> Back to Garage
                        </a>

                        <div class="dropdown">
                            <button class="dropdown-toggle" id="dropdownToggle">
                                <i class="fas fa-ellipsis-v"></i>
                            </button>
                            <div class="dropdown-menu" id="dropdownMenu">
                                <button class="dropdown-item" onclick="bookService()">
                                    <i class="fas fa-calendar-check"></i> Book Service
                                </button>
                                <button class="dropdown-item" onclick="editVehicle()">
                                    <i class="fas fa-edit"></i> Edit Vehicle
                                </button>
                                <button class="dropdown-item delete" onclick="showDeleteModal()">
                                    <i class="fas fa-trash"></i> Delete Vehicle
                                </button>
                            </div>
                        </div>

                        <button class="menu-toggle" id="menuToggle">
                            <i class="fas fa-bars"></i>
                        </button>
                    </div>
                </div>

                <!-- Content Area -->
                <div class="content-area">
                    <% if (nextServiceDue.equals("Overdue")) { %>
                    <!-- Alert Banner for Overdue Service -->
                    <div class="alert-banner">
                        <i class="fas fa-exclamation-triangle"></i>
                        <div>
                            <strong>Service Overdue!</strong>
                            <p>This vehicle is due for service. Please book an appointment soon.</p>
                        </div>
                        <button class="action-btn" onclick="bookService()" style="margin-left: auto; background: white; color: #d97706;">
                            <i class="fas fa-calendar-check"></i> Book Now
                        </button>
                    </div>
                    <% }%>

                    <!-- Vehicle Detail Card -->
                    <div class="vehicle-detail-card">
                        <!-- Vehicle Header -->
                        <div class="vehicle-header">
                            <!-- Vehicle Image Container - Look for this section -->
                            <div class="vehicle-image-container">
                                <img src="<%= vehicle.getCarPictureUrl()%>" alt="<%= vehicle.getBrandModel()%>" 
                                     class="vehicle-image" 
                                     onerror="this.onerror=null; this.src='images/default_car.jpg';">
                                <div class="image-overlay">
                                    <button class="image-upload-btn" onclick="changeCarPicture()">
                                        <i class="fas fa-camera"></i> Change Picture
                                    </button>
                                </div>
                            </div>

                            <div class="vehicle-info">
                                <div class="vehicle-model"><%= vehicle.getBrandModel()%></div>
                                <div class="vehicle-details">
                                    <div class="detail-item">
                                        <i class="fas fa-calendar-alt"></i>
                                        <span><%= vehicle.getYearManufactured()%> Model</span>
                                    </div>
                                    <div class="detail-item">
                                        <i class="fas fa-palette"></i>
                                        <span><%= colorName%></span>
                                    </div>
                                    <div class="detail-item">
                                        <i class="fas fa-id-card"></i>
                                        <span><%= vehicle.getLicensePlate()%></span>
                                    </div>
                                    <div class="detail-item">
                                        <i class="fas fa-hashtag"></i>
                                        <span>ID: <%= vehicle.getVehicleId()%></span>
                                    </div>
                                </div>

                                <div class="vehicle-stats">
                                    <div class="stat">
                                        <div class="stat-value"><%= totalServices%></div>
                                        <div class="stat-label">Total Services</div>
                                    </div>
                                    <div class="stat">
                                        <div class="stat-value"><%= completedServices%></div>
                                        <div class="stat-label">Completed</div>
                                    </div>
                                    <div class="stat">
                                        <div class="stat-value">
                                            $<%= String.format("%.2f", totalSpent)%>
                                        </div>
                                        <div class="stat-label">Total Spent</div>
                                    </div>
                                    <div class="stat">
                                        <div class="stat-value"><%= nextServiceDue%></div>
                                        <div class="stat-label">Next Service</div>
                                    </div>
                                </div>
                            </div>
                        </div>

                        <!-- Vehicle Body -->
                        <div class="vehicle-body">
                            <!-- Tabs Navigation -->
                            <div class="tabs">
                                <button class="tab active" onclick="switchTab('service-history')">
                                    <i class="fas fa-history"></i> Service History
                                </button>
                                <button class="tab" onclick="switchTab('vehicle-info')">
                                    <i class="fas fa-info-circle"></i> Vehicle Information
                                </button>
                                <button class="tab" onclick="switchTab('maintenance')">
                                    <i class="fas fa-wrench"></i> Maintenance
                                </button>
                            </div>

                            <!-- Service History Tab -->
                            <div id="service-history" class="tab-content active">
                                <div class="section-title">
                                    <span>Service History (<%= serviceHistory.size()%>)</span>
                                    <a href="booking.jsp?vehicleId=<%= vehicle.getVehicleId()%>">
                                        <i class="fas fa-plus"></i> Book New Service
                                    </a>
                                </div>

                                <% if (serviceHistory.isEmpty()) { %>
                                <div class="empty-state">
                                    <div class="empty-icon">
                                        <i class="fas fa-history"></i>
                                    </div>
                                    <h3>No Service History</h3>
                                    <p>This vehicle hasn't had any services yet. Book your first service to get started.</p>
                                    <button class="action-btn" onclick="bookService()">
                                        <i class="fas fa-calendar-check"></i> Book First Service
                                    </button>
                                </div>
                                <% } else { %>
                                <div class="table-responsive">
                                    <table class="history-table">
                                        <thead>
                                            <tr>
                                                <th>Service Type</th>
                                                <th>Date</th>
                                                <th>Status</th>
                                                <th>Amount</th>
                                                <th>Invoice</th>
                                                <th>Actions</th>
                                            </tr>
                                        </thead>
                                        <tbody>
                                            <% for (ServiceHistory service : serviceHistory) {
                                                    String statusClass = "";
                                                    String status = service.getStatus();
                                                    if (status != null) {
                                                        if (status.equalsIgnoreCase("Completed") || status.equalsIgnoreCase("Paid")) {
                                                            statusClass = "status-completed";
                                                        } else if (status.equalsIgnoreCase("Pending") || status.equalsIgnoreCase("Scheduled")) {
                                                            statusClass = "status-pending";
                                                        } else if (status.equalsIgnoreCase("In Progress")) {
                                                            statusClass = "status-inprogress";
                                                        } else if (status.equalsIgnoreCase("Cancelled")) {
                                                            statusClass = "status-cancelled";
                                                        }
                                                    }
                                            %>
                                            <tr>
                                                <td>
                                                    <strong><%= service.getServiceType() != null ? service.getServiceType() : "General Service"%></strong>
                                                    <% if (service.getServiceNotes() != null && !service.getServiceNotes().isEmpty()) {%>
                                                    <br><small style="color: var(--gray-500);"><%= service.getServiceNotes()%></small>
                                                    <% }%>
                                                </td>
                                                <td>
                                                    <div><%= service.getFormattedDate()%></div>
                                                    <small style="color: var(--gray-500);"><%= service.getFormattedTime()%></small>
                                                </td>
                                                <td>
                                                    <span class="status-badge <%= statusClass%>">
                                                        <%= service.getStatus() != null ? service.getStatus() : "Pending"%>
                                                    </span>
                                                </td>
                                                <td>
                                                    <strong><%= service.getFormattedAmount()%></strong>
                                                </td>
                                                <td>
                                                    <% if (service.getInvoiceId() != null) {%>
                                                    <div class="detail-item">
                                                        <i class="fas fa-file-invoice"></i>
                                                        <span><%= service.getInvoiceId()%></span>
                                                    </div>
                                                    <% } else { %>
                                                    <span style="color: var(--gray-400); font-size: 0.9rem;">No invoice</span>
                                                    <% }%>
                                                </td>
                                                <td>
                                                    <div style="display: flex; gap: 8px;">
                                                        <button class="action-btn secondary" onclick="viewServiceDetails('<%= service.getBookingId() != null ? service.getBookingId() : ""%>')">
                                                            <i class="fas fa-eye"></i> View
                                                        </button>
                                                        <% if (service.getInvoiceId() != null) {%>
                                                        <button class="action-btn" onclick="downloadInvoice('<%= service.getInvoiceId()%>')">
                                                            <i class="fas fa-download"></i> Invoice
                                                        </button>
                                                        <% } %>
                                                    </div>
                                                </td>
                                            </tr>
                                            <% } %>
                                        </tbody>
                                    </table>
                                </div>
                                <% }%>
                            </div>

                            <!-- Vehicle Information Tab -->
                            <div id="vehicle-info" class="tab-content">
                                <div class="section-title">
                                    <span>Vehicle Information</span>
                                    <button class="action-btn secondary" onclick="editVehicle()">
                                        <i class="fas fa-edit"></i> Edit Information
                                    </button>
                                </div>

                                <table class="info-table">
                                    <tr>
                                        <td class="info-label">Vehicle ID</td>
                                        <td class="info-value"><%= vehicle.getVehicleId()%></td>
                                    </tr>
                                    <tr>
                                        <td class="info-label">Brand & Model</td>
                                        <td class="info-value"><%= vehicle.getBrandModel()%></td>
                                    </tr>
                                    <tr>
                                        <td class="info-label">License Plate</td>
                                        <td class="info-value"><%= vehicle.getLicensePlate()%></td>
                                    </tr>
                                    <tr>
                                        <td class="info-label">Year Manufactured</td>
                                        <td class="info-value"><%= vehicle.getYearManufactured()%></td>
                                    </tr>
                                    <tr>
                                        <td class="info-label">Color</td>
                                        <td class="info-value">
                                            <span style="display: inline-flex; align-items: center; gap: 8px;">
                                                <span class="color-dot" style="background-color: <%= colorHex%>; width: 16px; height: 16px; border-radius: 50%; border: 1px solid var(--gray-300);"></span>
                                                <%= colorName%>
                                            </span>
                                        </td>
                                    </tr>
                                    <tr>
                                        <td class="info-label">Picture</td>
                                        <td class="info-value">
                                            <%= vehicle.getCarPicture() != null && !vehicle.getCarPicture().isEmpty() ? vehicle.getCarPicture() : "Default image"%>
                                        </td>
                                    </tr>
                                    <tr>
                                        <td class="info-label">Total Services</td>
                                        <td class="info-value"><%= totalServices%> service(s)</td>
                                    </tr>
                                    <tr>
                                        <td class="info-label">Last Service</td>
                                        <td class="info-value"><%= lastServiceDate%></td>
                                    </tr>
                                    <tr>
                                        <td class="info-label">Next Service Due</td>
                                        <td class="info-value" style="color: <%= nextServiceDue.equals("Overdue") ? "var(--danger)" : "var(--warning)"%>; font-weight: 600;">
                                            <%= nextServiceDue%>
                                        </td>
                                    </tr>
                                    <tr>
                                        <td class="info-label">Total Amount Spent</td>
                                        <td class="info-value" style="font-weight: 700; color: var(--primary);">
                                            $<%= String.format("%.2f", totalSpent)%>
                                        </td>
                                    </tr>
                                </table>

                                <div style="margin-top: 32px;">
                                    <h3 style="font-size: 1.1rem; color: var(--gray-700); margin-bottom: 16px;">
                                        <i class="fas fa-clipboard-list"></i> Vehicle Notes
                                    </h3>
                                    <textarea id="vehicleNotes" placeholder="Add notes about this vehicle (e.g., special modifications, recurring issues, preferences)" 
                                              style="width: 100%; padding: 16px; border: 1px solid var(--gray-300); border-radius: 8px; font-family: inherit; font-size: 0.95rem; min-height: 120px; resize: vertical;"></textarea>
                                    <button class="action-btn" style="margin-top: 12px;" onclick="saveVehicleNotes()">
                                        <i class="fas fa-save"></i> Save Notes
                                    </button>
                                </div>
                            </div>

                            <!-- Maintenance Tab -->
                            <div id="maintenance" class="tab-content">
                                <div class="section-title">
                                    <span>Maintenance Schedule</span>
                                    <button class="action-btn" onclick="addMaintenanceTask()">
                                        <i class="fas fa-plus"></i> Add Task
                                    </button>
                                </div>

                                <div class="empty-state">
                                    <div class="empty-icon">
                                        <i class="fas fa-tools"></i>
                                    </div>
                                    <h3>No Maintenance Tasks</h3>
                                    <p>Add maintenance tasks to keep track of regular services like oil changes, tire rotations, and inspections.</p>
                                    <button class="action-btn" onclick="addMaintenanceTask()">
                                        <i class="fas fa-plus-circle"></i> Add First Task
                                    </button>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </main>
        </div>

        <!-- Delete Confirmation Modal -->
        <div class="modal" id="deleteModal">
            <div class="modal-content">
                <div class="modal-header">
                    <i class="fas fa-exclamation-triangle"></i>
                    <h3>Delete Vehicle</h3>
                </div>
                <div class="modal-body">
                    <p>Are you sure you want to delete <strong><%= vehicle.getBrandModel()%></strong> (<%= vehicle.getLicensePlate()%>)?</p>

                    <div class="warning-list">
                        <p style="font-weight: 600; color: #92400e; margin-bottom: 8px;">
                            <i class="fas fa-exclamation-circle"></i> Warning: This action will permanently delete:
                        </p>
                        <ul>
                            <li>All service history for this vehicle</li>
                            <li>All related bookings and appointments</li>
                            <li>All invoices and payment records</li>
                            <li>The vehicle picture (if uploaded)</li>
                        </ul>
                    </div>

                    <p style="color: var(--danger); font-weight: 600;">
                        <i class="fas fa-exclamation-triangle"></i> 
                        This action cannot be undone!
                    </p>
                </div>
                <div class="modal-actions">
                    <button class="btn-cancel" onclick="hideDeleteModal()">Cancel</button>
                    <button class="btn-delete" onclick="confirmDelete()">
                        <i class="fas fa-trash"></i> Delete Vehicle
                    </button>
                </div>
            </div>
        </div>

        <!-- Loading Spinner -->
        <div class="loading-spinner" id="loadingSpinner">
            <div class="spinner"></div>
            <p>Processing your request...</p>
        </div>

        <script>
            // Store vehicle data
            const vehicleId = '<%= vehicle.getVehicleId()%>';
            const vehicleName = '<%= vehicle.getBrandModel().replace("'", "\\'")%>';
            const vehiclePlate = '<%= vehicle.getLicensePlate()%>';

            // Mobile menu toggle
            const menuToggle = document.getElementById('menuToggle');
            const sidebar = document.getElementById('sidebar');

            menuToggle.addEventListener('click', function () {
                sidebar.classList.toggle('active');
            });

            // Close sidebar when clicking outside on mobile
            document.addEventListener('click', function (event) {
                if (window.innerWidth <= 768 &&
                        sidebar.classList.contains('active') &&
                        !sidebar.contains(event.target) &&
                        !menuToggle.contains(event.target)) {
                    sidebar.classList.remove('active');
                }
            });

            // Dropdown toggle
            const dropdownToggle = document.getElementById('dropdownToggle');
            const dropdownMenu = document.getElementById('dropdownMenu');

            dropdownToggle.addEventListener('click', function (e) {
                e.stopPropagation();
                dropdownMenu.classList.toggle('show');
            });

            // Close dropdown when clicking outside
            document.addEventListener('click', function () {
                dropdownMenu.classList.remove('show');
            });

            // Tab switching functionality
            function switchTab(tabName) {
                // Hide all tabs
                var tabContents = document.querySelectorAll('.tab-content');
                tabContents.forEach(function (tab) {
                    tab.classList.remove('active');
                });

                // Remove active class from all tab buttons
                var tabButtons = document.querySelectorAll('.tab');
                tabButtons.forEach(function (tabBtn) {
                    tabBtn.classList.remove('active');
                });

                // Show selected tab
                document.getElementById(tabName).classList.add('active');

                // Add active class to clicked tab button
                event.target.classList.add('active');
            }

            // Vehicle actions
            function bookService() {
                window.location.href = 'booking.jsp?vehicleId=' + vehicleId;
            }

            function editVehicle() {
                // In production: window.location.href = 'editVehicle.jsp?id=' + vehicleId;
                showToast('Edit vehicle functionality will be available soon!', 'info');
            }

            function viewServiceDetails(bookingId) {
                if (!bookingId) {
                    showToast('No booking details available', 'info');
                    return;
                }
                // In production: window.location.href = 'serviceDetails.jsp?id=' + bookingId;
                showToast('Viewing service details for booking: ' + bookingId, 'info');
            }

            function downloadInvoice(invoiceId) {
                // In production: window.location.href = 'downloadInvoice.jsp?id=' + invoiceId;
                showToast('Downloading invoice: ' + invoiceId, 'success');
            }

            function changeCarPicture() {
                // In production: Implement file upload for car picture
                showToast('Change car picture functionality will be available soon!', 'info');
            }

            function saveVehicleNotes() {
                var notes = document.getElementById('vehicleNotes').value;
                // In production: Save notes to database using AJAX
                // For now, save to localStorage
                localStorage.setItem('vehicle_notes_' + vehicleId, notes);
                showToast('Vehicle notes saved successfully!', 'success');
            }

            function addMaintenanceTask() {
                // In production: Open modal to add maintenance task
                showToast('Add maintenance task functionality will be available soon!', 'info');
            }

            // Delete modal functions
            function showDeleteModal() {
                document.getElementById('deleteModal').classList.add('show');
            }

            function hideDeleteModal() {
                document.getElementById('deleteModal').classList.remove('show');
            }

            function confirmDelete() {
                console.log('Confirm delete called for vehicle:', vehicleId);

                // Show loading spinner
                document.getElementById('loadingSpinner').classList.add('show');

                // Send delete request
                fetch('deleteVehicle?id=' + vehicleId, {
                    method: 'DELETE',
                    headers: {
                        'Content-Type': 'application/json',
                        'X-Requested-With': 'XMLHttpRequest'
                    }
                })
                        .then(response => {
                            console.log('Response status:', response.status);
                            console.log('Response ok:', response.ok);

                            document.getElementById('loadingSpinner').classList.remove('show');

                            if (response.ok) {
                                return response.text();
                            } else {
                                return response.text().then(text => {
                                    throw new Error('HTTP ' + response.status + ': ' + text);
                                });
                            }
                        })
                        .then(message => {
                            console.log('Success message:', message);
                            showToast('Vehicle deleted successfully! Redirecting...', 'success');

                            // Redirect to My Garage after 2 seconds
                            setTimeout(() => {
                                window.location.href = 'myGarage.jsp';
                            }, 2000);
                        })
                        .catch(error => {
                            console.error('Error details:', error);
                            document.getElementById('loadingSpinner').classList.remove('show');
                            showToast('Failed to delete vehicle: ' + error.message, 'error');
                            hideDeleteModal();
                        });
            }

            // Toast notification function
            function showToast(message, type) {
                if (!type)
                    type = 'info';

                // Remove existing toasts
                var existingToasts = document.querySelectorAll('.toast');
                existingToasts.forEach(function (toast) {
                    toast.remove();
                });

                // Determine icon based on type
                var iconClass = 'fa-info-circle';
                if (type === 'success') {
                    iconClass = 'fa-check-circle';
                } else if (type === 'error') {
                    iconClass = 'fa-exclamation-circle';
                }

                // Create toast element
                var toast = document.createElement('div');
                toast.className = 'toast ' + type;
                toast.innerHTML =
                        '<i class="fas ' + iconClass + '"></i>' +
                        '<span>' + message + '</span>';

                document.body.appendChild(toast);

                // Remove toast after 5 seconds
                setTimeout(function () {
                    toast.style.animation = 'slideIn 0.3s ease reverse';
                    setTimeout(function () {
                        if (toast.parentNode) {
                            toast.remove();
                        }
                    }, 300);
                }, 5000);
            }

            // Load saved vehicle notes
            function loadVehicleNotes() {
                var savedNotes = localStorage.getItem('vehicle_notes_' + vehicleId);
                if (savedNotes) {
                    document.getElementById('vehicleNotes').value = savedNotes;
                }
            }

            // Keyboard shortcuts
            document.addEventListener('keydown', function (e) {
                // Escape to close modal
                if (e.key === 'Escape') {
                    hideDeleteModal();
                    dropdownMenu.classList.remove('show');
                }

                // Ctrl+B to book service
                if (e.ctrlKey && e.key === 'b') {
                    e.preventDefault();
                    bookService();
                }

                // Ctrl+E to edit vehicle
                if (e.ctrlKey && e.key === 'e') {
                    e.preventDefault();
                    editVehicle();
                }
            });

            // Responsive menu toggle
            window.addEventListener('resize', function () {
                if (window.innerWidth > 768) {
                    sidebar.classList.remove('active');
                }
            });

            // Initialize
            if (window.innerWidth <= 768) {
                menuToggle.style.display = 'block';
            }

            // Load vehicle notes on page load
            window.addEventListener('load', loadVehicleNotes);

            // Prevent image right-click
            var vehicleImage = document.querySelector('.vehicle-image');
            if (vehicleImage) {
                vehicleImage.addEventListener('contextmenu', function (e) {
                    e.preventDefault();
                    showToast('Image right-click is disabled', 'info');
                });
            }

            // Add smooth scrolling for anchor links
            document.querySelectorAll('a[href^="#"]').forEach(function (anchor) {
                anchor.addEventListener('click', function (e) {
                    e.preventDefault();
                    var target = document.querySelector(this.getAttribute('href'));
                    if (target) {
                        target.scrollIntoView({
                            behavior: 'smooth',
                            block: 'start'
                        });
                    }
                });
            });

            // Auto-refresh service history every 30 seconds (optional)
            // setInterval(function() {
            //     console.log('Auto-refreshing service history...');
            //     // In production: Use AJAX to refresh service history without page reload
            // }, 30000);

            // Initialize notes from database if available
            function loadVehicleNotesFromDB() {
                // In production: Load notes from database via AJAX
                // For now, we're using localStorage
            }

            // Load notes on page load
            window.addEventListener('DOMContentLoaded', function () {
                loadVehicleNotes();
                loadVehicleNotesFromDB();
            });
        </script>
    </body>
</html>
