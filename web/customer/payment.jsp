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
        .payment-page {
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 28px;
        }

        .payment-shell {
            width: 100%;
            max-width: 760px;
        }

        .payment-card {
            background: var(--customer-surface);
            border: 1px solid var(--customer-border);
            border-radius: 28px;
            box-shadow: var(--customer-shadow);
            overflow: hidden;
        }

        .payment-header {
            padding: 28px 32px;
            background: linear-gradient(135deg, var(--customer-navy) 0%, #212b43 100%);
            color: #ffffff;
        }

        .payment-header-top {
            display: flex;
            justify-content: space-between;
            align-items: center;
            gap: 16px;
            margin-bottom: 18px;
        }

        .payment-brand {
            display: inline-flex;
            align-items: center;
            gap: 10px;
            font-weight: 700;
            font-size: 1.1rem;
        }

        .payment-brand i {
            color: var(--customer-primary);
        }

        .payment-header h1 {
            margin: 0 0 10px;
            font-size: 2rem;
            letter-spacing: -0.04em;
        }

        .payment-header p {
            margin: 0;
            color: rgba(255, 255, 255, 0.74);
            line-height: 1.7;
        }

        .payment-body {
            padding: 28px 32px 32px;
        }

        .invoice-details {
            display: grid;
            grid-template-columns: repeat(2, minmax(0, 1fr));
            gap: 14px;
            background: var(--customer-surface-soft);
            border: 1px solid #edf2fb;
            border-radius: 22px;
            padding: 20px;
            margin-bottom: 24px;
        }

        .invoice-item {
            display: flex;
            flex-direction: column;
            gap: 4px;
        }

        .invoice-label {
            color: var(--customer-muted);
            font-size: 0.84rem;
            text-transform: uppercase;
            letter-spacing: 0.06em;
        }

        .invoice-value {
            color: var(--customer-navy);
            font-weight: 600;
        }

        .invoice-total {
            grid-column: 1 / -1;
            padding-top: 10px;
            border-top: 1px solid var(--customer-border);
        }

        .invoice-total .invoice-value {
            font-size: 1.5rem;
            color: var(--customer-primary);
        }

        .payment-section-title {
            margin: 0 0 14px;
            color: var(--customer-navy);
            font-size: 1.05rem;
            font-weight: 700;
        }

        .payment-options {
            display: grid;
            gap: 14px;
            margin-bottom: 24px;
        }

        .payment-option {
            display: flex;
            align-items: center;
            gap: 14px;
            padding: 16px 18px;
            border: 1px solid var(--customer-border);
            border-radius: 18px;
            background: #ffffff;
            cursor: pointer;
            transition: transform 0.18s ease, border-color 0.18s ease, box-shadow 0.18s ease, background 0.18s ease;
        }

        .payment-option:hover {
            transform: translateY(-1px);
            border-color: var(--customer-primary);
            box-shadow: 0 12px 20px rgba(20, 27, 45, 0.05);
        }

        .payment-option.selected {
            border-color: var(--customer-primary);
            background: var(--customer-surface-soft);
            box-shadow: 0 12px 22px rgba(78, 84, 200, 0.10);
        }

        .payment-option input[type="radio"] {
            accent-color: var(--customer-primary);
            margin: 0;
        }

        .payment-option-icon {
            width: 42px;
            height: 42px;
            border-radius: 14px;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            background: rgba(78, 84, 200, 0.12);
            color: var(--customer-primary);
            font-size: 1rem;
            flex-shrink: 0;
        }

        .payment-option-content {
            display: flex;
            flex-direction: column;
            gap: 3px;
        }

        .payment-option-content strong {
            color: var(--customer-navy);
            font-size: 0.96rem;
        }

        .payment-option-content span {
            color: var(--customer-muted);
            font-size: 0.88rem;
        }

        .payment-actions {
            display: flex;
            justify-content: space-between;
            align-items: center;
            gap: 14px;
            margin-top: 10px;
        }

        .back-link {
            display: inline-flex;
            align-items: center;
            gap: 8px;
            color: var(--customer-muted);
            text-decoration: none;
            font-weight: 600;
        }

        .back-link:hover {
            color: var(--customer-primary);
        }

        .pay-button {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            gap: 10px;
            padding: 14px 22px;
            border: none;
            border-radius: 14px;
            background: linear-gradient(135deg, var(--customer-success), #0f9d8a);
            color: #ffffff;
            font-size: 0.96rem;
            font-weight: 700;
            cursor: pointer;
            box-shadow: 0 14px 24px rgba(16, 185, 129, 0.20);
        }

        .pay-button:hover {
            transform: translateY(-1px);
        }

        @media (max-width: 640px) {
            .payment-page {
                padding: 14px;
            }

            .payment-header,
            .payment-body {
                padding: 22px 20px;
            }

            .invoice-details {
                grid-template-columns: 1fr;
            }

            .payment-actions,
            .payment-header-top {
                flex-direction: column;
                align-items: flex-start;
            }

            .pay-button {
                width: 100%;
            }
        }
    </style>
</head>
<body class="payment-page">
    <div class="payment-shell">
        <div class="payment-card">
            <div class="payment-header">
                <div class="payment-header-top">
                    <div class="payment-brand">
                        <i class="fa-solid fa-wrench"></i>
                        <span>Car2Fix</span>
                    </div>
                    <a href="${pageContext.request.contextPath}/customer/invoices" class="back-link" style="color: rgba(255,255,255,0.78);">
                        <i class="fa-solid fa-arrow-left"></i> Back to Invoices
                    </a>
                </div>
                <h1>Make Payment</h1>
                <p>Review the invoice details below and choose your preferred payment method to continue.</p>
            </div>

            <div class="payment-body">
                <div class="invoice-details">
                    <div class="invoice-item">
                        <span class="invoice-label">Invoice ID</span>
                        <span class="invoice-value"><%= invoice.getInvId() %></span>
                    </div>
                    <div class="invoice-item">
                        <span class="invoice-label">Service</span>
                        <span class="invoice-value"><%= invoice.getServiceType() %></span>
                    </div>
                    <div class="invoice-item">
                        <span class="invoice-label">Vehicle</span>
                        <span class="invoice-value"><%= invoice.getVehicleInfo() %></span>
                    </div>
                    <div class="invoice-item invoice-total">
                        <span class="invoice-label">Amount Due</span>
                        <span class="invoice-value"><%= invoice.getFormattedAmount() %></span>
                    </div>
                </div>

                <h2 class="payment-section-title">Select Payment Method</h2>
                <div class="payment-options">
                    <label class="payment-option" for="credit_card" data-method="credit_card">
                        <input type="radio" name="paymentMethodOption" value="credit_card" id="credit_card">
                        <span class="payment-option-icon"><i class="fa-regular fa-credit-card"></i></span>
                        <span class="payment-option-content">
                            <strong>Credit or Debit Card</strong>
                            <span>Fast and secure checkout using your bank card.</span>
                        </span>
                    </label>

                    <label class="payment-option" for="online_banking" data-method="online_banking">
                        <input type="radio" name="paymentMethodOption" value="online_banking" id="online_banking">
                        <span class="payment-option-icon"><i class="fa-solid fa-building-columns"></i></span>
                        <span class="payment-option-content">
                            <strong>Online Banking</strong>
                            <span>Pay directly through your online banking service.</span>
                        </span>
                    </label>

                    <label class="payment-option" for="tng" data-method="tng">
                        <input type="radio" name="paymentMethodOption" value="tng" id="tng">
                        <span class="payment-option-icon"><i class="fa-solid fa-mobile-screen-button"></i></span>
                        <span class="payment-option-content">
                            <strong>Touch 'n Go eWallet</strong>
                            <span>Use your preferred wallet for a faster checkout flow.</span>
                        </span>
                    </label>

                    <label class="payment-option" for="cash" data-method="cash">
                        <input type="radio" name="paymentMethodOption" value="cash" id="cash">
                        <span class="payment-option-icon"><i class="fa-solid fa-money-bill-wave"></i></span>
                        <span class="payment-option-content">
                            <strong>Cash at Workshop</strong>
                            <span>Reserve the invoice and complete payment during your visit.</span>
                        </span>
                    </label>
                </div>

                <form method="post" action="${pageContext.request.contextPath}/customer/processPayment">
                    <input type="hidden" name="invId" value="<%= invoice.getInvId() %>">
                    <input type="hidden" name="paymentMethod" id="selectedPaymentMethod">

                    <div class="payment-actions">
                        <a href="${pageContext.request.contextPath}/customer/invoices" class="back-link">
                            <i class="fa-solid fa-arrow-left"></i> Cancel and return
                        </a>
                        <button type="submit" class="pay-button" onclick="return validatePayment()">
                            <i class="fa-solid fa-lock"></i>
                            Pay <%= invoice.getFormattedAmount() %>
                        </button>
                    </div>
                </form>
            </div>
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
            return confirm('Confirm payment of <%= invoice.getFormattedAmount() %> via ' + method.replace('_', ' ').toUpperCase() + '?');
        }
    </script>
</body>
</html>
