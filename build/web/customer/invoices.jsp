<%@ page import="model.User, model.Payment, java.util.List, java.util.Map" %>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 3) {
        response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
        return;
    }
    
    Map<String, Object> summary = (Map<String, Object>) request.getAttribute("summary");
    Payment lastInvoice = (Payment) request.getAttribute("lastInvoice");
    List<Payment> invoices = (List<Payment>) request.getAttribute("invoices");
    String currentFilter = (String) request.getAttribute("currentFilter");
    String currentSearch = (String) request.getAttribute("currentSearch");
    String paymentSuccessMessage = (String) session.getAttribute("paymentSuccessMessage");
    String paymentErrorMessage = (String) session.getAttribute("paymentErrorMessage");
    session.removeAttribute("paymentSuccessMessage");
    session.removeAttribute("paymentErrorMessage");

    if (summary == null || invoices == null) {
        response.sendRedirect(request.getContextPath() + "/customer/invoices");
        return;
    }
    
    double totalSpent = summary.get("totalSpent") != null ? (Double) summary.get("totalSpent") : 0.0;
    double unpaidBalance = summary.get("unpaidBalance") != null ? (Double) summary.get("unpaidBalance") : 0.0;
    int totalInvoices = summary.get("totalInvoices") != null ? (Integer) summary.get("totalInvoices") : 0;
    int paidCount = summary.get("paidCount") != null ? (Integer) summary.get("paidCount") : 0;
    int unpaidCount = summary.get("unpaidCount") != null ? (Integer) summary.get("unpaidCount") : 0;
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Invoices - Car2Fix</title>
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
        
        /* Sidebar Styles (Synced with dashboard.jsp) */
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
        
        /* Summary Cards */
        .summary-cards {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
            gap: 20px;
            margin-bottom: 30px;
        }
        
        .summary-card {
            background: white;
            border-radius: 12px;
            padding: 25px;
            box-shadow: 0 4px 12px rgba(0,0,0,0.05);
        }
        
        .summary-card h3 {
            font-size: 16px;
            color: #666;
            margin-bottom: 10px;
            display: flex;
            align-items: center;
            gap: 10px;
        }
        
        .summary-card .amount {
            font-size: 28px;
            font-weight: 700;
            color: #1a1a2e;
        }
        
        .summary-card.total-spent .amount { color: #10b981; }
        .summary-card.unpaid-balance .amount { color: #ff6b6b; }
        .summary-card.last-invoice { grid-column: span 2; }
        
        .last-invoice-details {
            display: flex;
            justify-content: space-between;
            align-items: center;
            margin-top: 15px;
        }
        
        .last-invoice-status {
            padding: 6px 12px;
            border-radius: 20px;
            font-size: 12px;
            font-weight: 500;
        }
        
        .status-paid { background: #d4edda; color: #155724; }
        .status-pending { background: #fff3cd; color: #856404; }
        
        /* Controls Section */
        .controls-section {
            background: white;
            border-radius: 12px;
            padding: 25px;
            margin-bottom: 30px;
            box-shadow: 0 4px 12px rgba(0,0,0,0.05);
        }
        
        .controls-header {
            display: flex;
            justify-content: space-between;
            align-items: center;
            margin-bottom: 20px;
        }
        
        .filter-tabs { display: flex; gap: 10px; }
        
        .filter-tab {
            padding: 8px 20px;
            border: 1px solid #e2e8f0;
            background: white;
            color: #666;
            border-radius: 6px;
            cursor: pointer;
            transition: all 0.3s;
            text-decoration: none;
            font-size: 14px;
        }
        
        .filter-tab.active { background: #4e54c8; color: white; border-color: #4e54c8; }
        
        .search-container { display: flex; gap: 10px; width: 300px; }
        
        .search-input {
            flex: 1;
            padding: 10px 15px;
            border: 2px solid #e2e8f0;
            border-radius: 6px;
            font-size: 14px;
        }
        
        .search-btn {
            padding: 10px 20px;
            background: #4e54c8;
            color: white;
            border: none;
            border-radius: 6px;
            cursor: pointer;
        }
        
        /* Invoices Table */
        .invoices-container {
            background: white;
            border-radius: 12px;
            padding: 25px;
            box-shadow: 0 4px 12px rgba(0,0,0,0.05);
        }
        
        .invoices-table {
            width: 100%;
            border-collapse: collapse;
        }
        
        .invoices-table th {
            padding: 15px;
            text-align: left;
            color: #666;
            font-weight: 600;
            font-size: 14px;
            background: #f8f9fa;
            border-bottom: 2px solid #e2e8f0;
        }
        
        .invoices-table td {
            padding: 15px;
            border-bottom: 1px solid #f0f0f0;
            font-size: 14px;
        }
        
        .invoice-actions { display: flex; gap: 8px; }
        
        .action-btn {
            padding: 6px 12px;
            border-radius: 6px;
            font-size: 12px;
            font-weight: 500;
            cursor: pointer;
            text-decoration: none;
            display: inline-flex;
            align-items: center;
            gap: 5px;
            color: white;
        }
        
        .btn-pay { background: #10b981; }
        .btn-download { background: #4e54c8; }
        .btn-view { background: #6c757d; }

        .alert-banner {
            margin-bottom: 20px;
            padding: 14px 16px;
            border-radius: 10px;
            font-size: 14px;
            line-height: 1.5;
        }

        .alert-success {
            background: #ecfdf5;
            border: 1px solid #a7f3d0;
            color: #065f46;
        }

        .alert-error {
            background: #fef2f2;
            border: 1px solid #fecaca;
            color: #b91c1c;
        }

        @media (max-width: 1024px) {
            .summary-card.last-invoice { grid-column: span 1; }
            .controls-header { flex-direction: column; align-items: flex-start; gap: 15px; }
        }
    </style>
</head>
<body>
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
                <a href="${pageContext.request.contextPath}/customer/booking" class="nav-link">
                    <i class="fas fa-calendar-alt"></i>
                    <span>Appointments</span>
                </a>
            </li>
            <li class="nav-item">
                <a href="${pageContext.request.contextPath}/customer/invoices" class="nav-link active">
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
                    <h4 style="margin: 0; font-size: 14px;"><%= user.getFullName() %></h4>
                    <p style="margin: 0; font-size: 12px; color: #b0b3b8;">Customer</p>
                </div>
            </div>
            <form action="${pageContext.request.contextPath}/auth" method="post" style="margin-top: 10px;">
                <input type="hidden" name="action" value="logout">
                <button type="submit" style="background: none; border: 1px solid #4e54c8; color: white; padding: 8px 16px; border-radius: 6px; cursor: pointer; width: 100%; display: flex; align-items: center; justify-content: center; gap: 8px;">
                    <i class="fas fa-sign-out-alt"></i> Logout
                </button>
            </form>
        </div>
    </div>
    
    <div class="main-content">
        <div class="header">
            <h2>Invoices</h2>
        </div>

        <% if (paymentSuccessMessage != null) { %>
            <div class="alert-banner alert-success"><%= paymentSuccessMessage %></div>
        <% } %>
        <% if (paymentErrorMessage != null) { %>
            <div class="alert-banner alert-error"><%= paymentErrorMessage %></div>
        <% } %>
        
        <div class="summary-cards">
            <div class="summary-card total-spent">
                <h3><i class="fas fa-money-bill-wave"></i> Total Spent</h3>
                <div class="amount">RM <%= String.format("%.2f", totalSpent) %></div>
                <p style="color: #666; font-size: 14px; margin-top: 5px;">
                    <%= paidCount %> paid invoice<%= paidCount != 1 ? "s" : "" %>
                </p>
            </div>
            
            <div class="summary-card unpaid-balance">
                <h3><i class="fas fa-exclamation-circle"></i> Unpaid Balance</h3>
                <div class="amount">RM <%= String.format("%.2f", unpaidBalance) %></div>
                <p style="color: #666; font-size: 14px; margin-top: 5px;">
                    <%= unpaidCount %> unpaid invoice<%= unpaidCount != 1 ? "s" : "" %>
                </p>
            </div>
            
            <div class="summary-card last-invoice">
                <h3><i class="fas fa-receipt"></i> Last Invoice</h3>
                <% if (lastInvoice != null) { %>
                    <div class="last-invoice-details">
                        <div class="last-invoice-info">
                            <h4 style="color: #1a1a2e; margin-bottom: 5px;"><%= lastInvoice.getInvId() %></h4>
                            <p style="color: #666; font-size: 14px;"><%= lastInvoice.getServiceType() %> • <%= lastInvoice.getVehicleInfo() %></p>
                            <p style="font-size: 12px; color: #888;"><%= lastInvoice.getFormattedDate() %></p>
                        </div>
                        <div>
                            <div style="font-size: 20px; font-weight: 700; color: #1a1a2e; text-align: right;"><%= lastInvoice.getFormattedAmount() %></div>
                            <div class="last-invoice-status <%= lastInvoice.isPaid() ? "status-paid" : "status-pending" %>">
                                <%= lastInvoice.isPaid() ? "Paid" : "Pending" %>
                            </div>
                        </div>
                    </div>
                <% } else { %>
                    <p style="padding: 20px; color: #666; text-align: center;">No invoices found</p>
                <% } %>
            </div>
        </div>
        
        <div class="controls-section">
            <div class="controls-header">
                <div class="filter-tabs">
                    <a href="?filter=all<%= currentSearch != null ? "&search=" + currentSearch : "" %>" class="filter-tab <%= "all".equals(currentFilter) ? "active" : "" %>">All Invoices (<%= totalInvoices %>)</a>
                    <a href="?filter=unpaid<%= currentSearch != null ? "&search=" + currentSearch : "" %>" class="filter-tab <%= "unpaid".equals(currentFilter) ? "active" : "" %>">Unpaid (<%= unpaidCount %>)</a>
                    <a href="?filter=paid<%= currentSearch != null ? "&search=" + currentSearch : "" %>" class="filter-tab <%= "paid".equals(currentFilter) ? "active" : "" %>">Paid (<%= paidCount %>)</a>
                </div>
                
                <form method="get" action="${pageContext.request.contextPath}/customer/invoices" class="search-container">
                    <input type="hidden" name="filter" value="<%= currentFilter %>">
                    <input type="text" name="search" class="search-input" placeholder="Search invoices..." value="<%= currentSearch != null ? currentSearch : "" %>">
                    <button type="submit" class="search-btn"><i class="fas fa-search"></i></button>
                </form>
            </div>
        </div>
        
        <div class="invoices-container">
            <% if (invoices.isEmpty()) { %>
                <div class="empty-state">
                    <i class="fas fa-file-invoice" style="font-size: 80px; color: #e2e8f0; margin-bottom: 20px;"></i>
                    <h3>No Invoices Found</h3>
                </div>
            <% } else { %>
                <table class="invoices-table">
                    <thead>
                        <tr>
                            <th>Invoice ID</th>
                            <th>Service</th>
                            <th>Vehicle</th>
                            <th>Date</th>
                            <th>Amount</th>
                            <th>Status</th>
                            <th>Actions</th>
                        </tr>
                    </thead>
                    <tbody>
                        <% for (Payment invoice : invoices) { %>
                            <tr>
                                <td style="font-weight: 600;"><%= invoice.getInvId() %></td>
                                <td><%= invoice.getServiceType() %></td>
                                <td><%= invoice.getVehicleInfo() %></td>
                                <td><%= invoice.getFormattedDate() %></td>
                                <td style="font-weight: 600;"><%= invoice.getFormattedAmount() %></td>
                                <td>
                                    <span class="last-invoice-status <%= invoice.isPaid() ? "status-paid" : "status-pending" %>">
                                        <%= invoice.getPaymentStatus() %>
                                    </span>
                                </td>
                                <td>
                                    <div class="invoice-actions">
                                        <% if (invoice.isPaid()) { %>
                                            <a href="${pageContext.request.contextPath}/customer/downloadInvoice?invId=<%= invoice.getInvId() %>" class="action-btn btn-download"><i class="fas fa-download"></i></a>
                                        <% } else { %>
                                            <a href="${pageContext.request.contextPath}/customer/payment.jsp?invId=<%= invoice.getInvId() %>" class="action-btn btn-pay"><i class="fas fa-credit-card"></i></a>
                                        <% } %>
                                        <a href="${pageContext.request.contextPath}/customer/viewInvoice?invId=<%= invoice.getInvId() %>" class="action-btn btn-view"><i class="fas fa-eye"></i></a>
                                    </div>
                                </td>
                            </tr>
                        <% } %>
                    </tbody>
                </table>
            <% } %>
        </div>
    </div>
</body>
</html>
