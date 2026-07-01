<%@ page import="model.User, model.Payment, dao.PaymentDAO" %>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 3) {
        response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
        return;
    }

    String invId = request.getParameter("invId");
    if (invId == null || invId.trim().isEmpty()) {
        response.sendRedirect(request.getContextPath() + "/customer/invoices");
        return;
    }

    PaymentDAO paymentDAO = new PaymentDAO();
    Payment invoice = paymentDAO.getInvoiceById(invId, user.getUserId());
    String paymentErrorMessage = (String) session.getAttribute("paymentErrorMessage");
    session.removeAttribute("paymentErrorMessage");

    if (invoice == null || invoice.isPaid()) {
        response.sendRedirect(request.getContextPath() + "/customer/invoices");
        return;
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Make Payment - Car2Fix</title>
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

        .main-content {
            flex: 1;
            margin-left: 250px;
            padding: 30px;
            min-height: 100vh;
        }

        .page-header {
            display: flex;
            justify-content: space-between;
            align-items: center;
            margin-bottom: 24px;
            gap: 16px;
        }

        .page-header h2 {
            font-size: 28px;
            font-weight: 600;
            color: #1a1a2e;
            margin-bottom: 6px;
        }

        .page-header p {
            color: #6b7280;
            font-size: 14px;
        }

        .header-actions {
            display: flex;
            align-items: center;
            gap: 12px;
        }

        .header-chip {
            display: inline-flex;
            align-items: center;
            gap: 8px;
            padding: 10px 14px;
            border-radius: 999px;
            background: #ffffff;
            border: 1px solid #e5e7eb;
            color: #4b5563;
            font-weight: 600;
        }

        .checkout-shell {
            display: grid;
            grid-template-columns: minmax(0, 1.35fr) minmax(300px, 0.85fr);
            gap: 24px;
            align-items: start;
        }

        .checkout-card {
            background: #ffffff;
            border-radius: 18px;
            border: 1px solid #e5e7eb;
            box-shadow: 0 10px 30px rgba(15, 23, 42, 0.06);
        }

        .checkout-card-header {
            padding: 24px 26px 18px;
            border-bottom: 1px solid #eef2f7;
        }

        .checkout-card-header h3 {
            font-size: 22px;
            color: #111827;
        }

        .checkout-card-body {
            padding: 24px 26px 26px;
        }

        .payment-alert {
            margin-bottom: 18px;
            padding: 14px 16px;
            border-radius: 14px;
            border: 1px solid #fecaca;
            background: #fef2f2;
            color: #b91c1c;
            font-size: 0.93rem;
            line-height: 1.5;
        }

        .section-label {
            display: inline-flex;
            align-items: center;
            gap: 8px;
            font-size: 0.82rem;
            text-transform: uppercase;
            letter-spacing: 0.08em;
            color: #6b7280;
            margin-bottom: 12px;
            font-weight: 700;
        }

        .invoice-grid {
            display: grid;
            gap: 14px;
            grid-template-columns: repeat(2, minmax(0, 1fr));
        }

        .invoice-item {
            background: #f8fafc;
            border: 1px solid #e5e7eb;
            border-radius: 16px;
            padding: 16px 18px;
        }

        .invoice-label {
            color: #6b7280;
            font-size: 0.82rem;
            text-transform: uppercase;
            letter-spacing: 0.06em;
            margin-bottom: 8px;
            display: block;
        }

        .invoice-value {
            color: #111827;
            font-weight: 700;
            font-size: 1rem;
            line-height: 1.5;
        }

        .method-list {
            display: grid;
            gap: 14px;
            margin-top: 8px;
        }

        .payment-option {
            display: flex;
            align-items: flex-start;
            gap: 14px;
            padding: 16px 18px;
            border: 1px solid #dbe3ef;
            border-radius: 18px;
            background: #ffffff;
            cursor: pointer;
            transition: transform 0.18s ease, border-color 0.18s ease, box-shadow 0.18s ease, background 0.18s ease;
        }

        .payment-option:hover {
            transform: translateY(-1px);
            border-color: #4e54c8;
            box-shadow: 0 12px 20px rgba(20, 27, 45, 0.05);
        }

        .payment-option.selected {
            border-color: #4e54c8;
            background: #f8faff;
            box-shadow: 0 12px 22px rgba(78, 84, 200, 0.10);
        }

        .payment-option input[type="radio"] {
            accent-color: #4e54c8;
            margin-top: 4px;
        }

        .payment-option-icon {
            width: 48px;
            height: 48px;
            border-radius: 14px;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            background: rgba(78, 84, 200, 0.12);
            color: #4e54c8;
            font-size: 1.05rem;
            flex-shrink: 0;
        }

        .payment-option-content {
            display: flex;
            flex-direction: column;
            gap: 3px;
        }

        .payment-option-content strong {
            color: #111827;
            font-size: 1rem;
        }

        .payment-option-content span {
            color: #6b7280;
            font-size: 0.9rem;
            line-height: 1.5;
        }

        .payment-actions-row {
            display: flex;
            justify-content: space-between;
            align-items: center;
            gap: 14px;
            margin-top: 24px;
        }

        .back-link {
            display: inline-flex;
            align-items: center;
            gap: 8px;
            color: #6b7280;
            text-decoration: none;
            font-weight: 600;
        }

        .back-link:hover {
            color: #4e54c8;
        }

        .payment-submit {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            gap: 8px;
            padding: 14px 22px;
            border-radius: 14px;
            border: none;
            background: linear-gradient(135deg, #10b981, #0f9d8a);
            color: #ffffff;
            font-weight: 600;
            font-size: 0.96rem;
            cursor: pointer;
            box-shadow: 0 14px 24px rgba(16, 185, 129, 0.20);
        }

        .payment-submit:hover {
            transform: translateY(-1px);
        }

        .summary-panel {
            background: linear-gradient(180deg, #1f2937 0%, #111827 100%);
            color: #ffffff;
            padding: 24px;
        }

        .summary-badge {
            display: inline-flex;
            align-items: center;
            gap: 8px;
            padding: 8px 12px;
            border-radius: 999px;
            background: rgba(255, 255, 255, 0.08);
            color: #dbeafe;
            font-size: 0.82rem;
            font-weight: 600;
            margin-bottom: 16px;
        }

        .summary-panel h3 {
            font-size: 1.5rem;
            margin-bottom: 22px;
        }

        .summary-total {
            padding: 18px 20px;
            border-radius: 16px;
            background: rgba(255, 255, 255, 0.08);
            margin-bottom: 18px;
        }

        .summary-total span {
            display: block;
            font-size: 0.82rem;
            text-transform: uppercase;
            letter-spacing: 0.08em;
            color: rgba(255, 255, 255, 0.66);
            margin-bottom: 8px;
        }

        .summary-total strong {
            font-size: 2rem;
            letter-spacing: -0.04em;
        }

        .summary-list {
            display: grid;
            gap: 12px;
            margin-bottom: 18px;
        }

        .summary-row {
            display: flex;
            justify-content: space-between;
            gap: 12px;
            padding-bottom: 12px;
            border-bottom: 1px solid rgba(255, 255, 255, 0.08);
        }

        .summary-row:last-child {
            border-bottom: none;
            padding-bottom: 0;
        }

        .summary-row-label {
            color: rgba(255, 255, 255, 0.68);
            font-size: 0.88rem;
        }

        .summary-row-value {
            color: #ffffff;
            font-weight: 600;
            text-align: right;
        }

        .summary-note {
            display: flex;
            gap: 10px;
            padding: 14px 16px;
            border-radius: 14px;
            background: rgba(255, 255, 255, 0.06);
            color: rgba(255, 255, 255, 0.82);
            font-size: 0.9rem;
            line-height: 1.5;
        }

        .summary-note i {
            margin-top: 2px;
            color: #93c5fd;
        }

        @media (max-width: 1024px) {
            .checkout-shell {
                grid-template-columns: 1fr;
            }
        }

        @media (max-width: 768px) {
            .sidebar {
                width: 84px;
            }

            .logo h1 span,
            .nav-link span,
            .user-profile h4,
            .user-profile p,
            .user-profile button span {
                display: none;
            }

            .nav-menu {
                padding: 0 10px;
            }

            .nav-link {
                justify-content: center;
                padding: 12px;
            }

            .main-content {
                margin-left: 84px;
                padding: 20px;
            }

            .page-header,
            .payment-actions-row {
                flex-direction: column;
                align-items: flex-start;
            }

            .invoice-grid {
                grid-template-columns: 1fr;
            }
        }

        @media (max-width: 640px) {
            .main-content {
                padding: 16px;
            }

            .checkout-card-header,
            .checkout-card-body,
            .summary-panel {
                padding: 20px;
            }

            .payment-submit {
                width: 100%;
            }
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
                    <i class="fas fa-sign-out-alt"></i><span>Logout</span>
                </button>
            </form>
        </div>
    </div>

    <div class="main-content">
        <div class="page-header">
            <div>
                <h2>Payment Checkout</h2>
            </div>
            <div class="header-actions">
                <span class="header-chip"><i class="fa-solid fa-shield-halved"></i> Secure Checkout</span>
                <a href="${pageContext.request.contextPath}/customer/invoices" class="back-link">
                    <i class="fa-solid fa-arrow-left"></i> Back to Invoices
                </a>
            </div>
        </div>

        <div class="checkout-shell">
            <div class="checkout-card">
                <div class="checkout-card-header">
                    <h3>Choose Payment Method</h3>
                </div>
                <div class="checkout-card-body">
                    <% if (paymentErrorMessage != null) { %>
                        <div class="payment-alert"><%= paymentErrorMessage %></div>
                    <% } %>

                    <div class="section-label">
                        <i class="fa-solid fa-file-invoice"></i>
                        <span>Invoice Details</span>
                    </div>

                    <div class="invoice-grid">
                        <div class="invoice-item">
                            <span class="invoice-label">Invoice ID</span>
                            <span class="invoice-value"><%= invoice.getInvId() %></span>
                        </div>
                        <div class="invoice-item">
                            <span class="invoice-label">Amount Due</span>
                            <span class="invoice-value"><%= invoice.getFormattedAmount() %></span>
                        </div>
                        <div class="invoice-item">
                            <span class="invoice-label">Service</span>
                            <span class="invoice-value"><%= invoice.getServiceType() %></span>
                        </div>
                        <div class="invoice-item">
                            <span class="invoice-label">Vehicle</span>
                            <span class="invoice-value"><%= invoice.getVehicleInfo() %></span>
                        </div>
                    </div>

                    <form method="post" action="${pageContext.request.contextPath}/customer/processPayment" style="margin-top: 28px;">
                        <input type="hidden" name="invId" value="<%= invoice.getInvId() %>">
                        <input type="hidden" name="paymentMethod" id="selectedPaymentMethod">

                        <div class="section-label">
                            <i class="fa-solid fa-credit-card"></i>
                            <span>Payment Options</span>
                        </div>

                        <div class="method-list">
                            <label class="payment-option" for="toyyibpay" data-method="toyyibpay">
                                <input type="radio" name="paymentMethodOption" value="toyyibpay" id="toyyibpay">
                                <span class="payment-option-icon"><i class="fa-solid fa-globe"></i></span>
                                <span class="payment-option-content">
                                    <strong>Online Payment</strong>
                                    <span>Continue to ToyyibPay.</span>
                                </span>
                            </label>

                            <label class="payment-option" for="cash" data-method="cash">
                                <input type="radio" name="paymentMethodOption" value="cash" id="cash">
                                <span class="payment-option-icon"><i class="fa-solid fa-money-bill-wave"></i></span>
                                <span class="payment-option-content">
                                    <strong>Cash at Workshop</strong>
                                    <span>Pay at the counter.</span>
                                </span>
                            </label>
                        </div>

                        <div class="payment-actions-row">
                            <a href="${pageContext.request.contextPath}/customer/invoices" class="back-link">
                                <i class="fa-solid fa-arrow-left"></i> Cancel and return
                            </a>
                            <button type="submit" class="payment-submit" onclick="return validatePayment()">
                                <i class="fa-solid fa-lock"></i>
                                Pay <%= invoice.getFormattedAmount() %>
                            </button>
                        </div>
                    </form>
                </div>
            </div>

            <aside class="checkout-card summary-panel">
                <span class="summary-badge"><i class="fa-solid fa-receipt"></i> Order Summary</span>
                <h3><%= invoice.getFormattedAmount() %></h3>

                <div class="summary-total">
                    <span>Total Due</span>
                    <strong><%= invoice.getFormattedAmount() %></strong>
                </div>

                <div class="summary-list">
                    <div class="summary-row">
                        <span class="summary-row-label">Invoice</span>
                        <span class="summary-row-value"><%= invoice.getInvId() %></span>
                    </div>
                    <div class="summary-row">
                        <span class="summary-row-label">Service</span>
                        <span class="summary-row-value"><%= invoice.getServiceType() %></span>
                    </div>
                    <div class="summary-row">
                        <span class="summary-row-label">Vehicle</span>
                        <span class="summary-row-value"><%= invoice.getVehicleInfo() %></span>
                    </div>
                    <div class="summary-row">
                        <span class="summary-row-label">Status</span>
                        <span class="summary-row-value"><%= invoice.getPaymentStatus() %></span>
                    </div>
                </div>
            </aside>
        </div>
    </div>

    <script>
        document.querySelectorAll('.payment-option').forEach(option => {
            option.addEventListener('click', function () {
                const method = this.getAttribute('data-method');
                document.querySelectorAll('.payment-option').forEach(item => item.classList.remove('selected'));
                this.classList.add('selected');
                document.getElementById('selectedPaymentMethod').value = method;
                document.getElementById(method).checked = true;
            });
        });

        function validatePayment() {
            const method = document.getElementById('selectedPaymentMethod').value;
            if (!method) {
                alert('Please select a payment method.');
                return false;
            }
            if (method === 'cash') {
                return confirm('Keep this invoice as counter payment for <%= invoice.getFormattedAmount() %>?');
            }
            return confirm('Continue to ToyyibPay for payment of <%= invoice.getFormattedAmount() %> via ' + method.replace('_', ' ').toUpperCase() + '?');
        }
    </script>
</body>
</html>
