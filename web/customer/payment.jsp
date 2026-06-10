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
<html>
<head>
    <title>Make Payment - Car2Fix</title>
    <style>
        /* Basic styling - we'll enhance this when we create the full payment page */
        body {
            font-family: Arial, sans-serif;
            padding: 20px;
        }
        .payment-container {
            max-width: 600px;
            margin: 0 auto;
            background: white;
            padding: 30px;
            border-radius: 10px;
            box-shadow: 0 0 10px rgba(0,0,0,0.1);
        }
        .invoice-details {
            background: #f8f9fa;
            padding: 20px;
            border-radius: 8px;
            margin-bottom: 20px;
        }
        .payment-options {
            display: grid;
            gap: 15px;
            margin-bottom: 30px;
        }
        .payment-option {
            padding: 15px;
            border: 2px solid #ddd;
            border-radius: 8px;
            cursor: pointer;
            transition: all 0.3s;
        }
        .payment-option.selected {
            border-color: #4e54c8;
            background: #f8f9ff;
        }
        .pay-button {
            background: #10b981;
            color: white;
            padding: 15px 30px;
            border: none;
            border-radius: 8px;
            font-size: 16px;
            font-weight: bold;
            cursor: pointer;
            width: 100%;
        }
    </style>
</head>
<body>
    <div class="payment-container">
        <h1>Make Payment</h1>
        <div class="invoice-details">
            <h3>Invoice: <%= invoice.getInvId() %></h3>
            <p>Service: <%= invoice.getServiceType() %></p>
            <p>Vehicle: <%= invoice.getVehicleInfo() %></p>
            <p>Amount: <strong><%= invoice.getFormattedAmount() %></strong></p>
        </div>
        
        <div class="payment-options">
            <h3>Select Payment Method:</h3>
            <div class="payment-option" onclick="selectPayment('credit_card')">
                <input type="radio" name="paymentMethod" value="credit_card" id="credit_card" style="margin-right: 10px;">
                <label for="credit_card">💳 Credit/Debit Card</label>
            </div>
            <div class="payment-option" onclick="selectPayment('online_banking')">
                <input type="radio" name="paymentMethod" value="online_banking" id="online_banking" style="margin-right: 10px;">
                <label for="online_banking">🏦 Online Banking</label>
            </div>
            <div class="payment-option" onclick="selectPayment="tng"">
                <input type="radio" name="paymentMethod" value="tng" id="tng" style="margin-right: 10px;">
                <label for="tng">📱 Touch 'n Go eWallet</label>
            </div>
            <div class="payment-option" onclick="selectPayment('cash')">
                <input type="radio" name="paymentMethod" value="cash" id="cash" style="margin-right: 10px;">
                <label for="cash">💵 Cash Payment (At Workshop)</label>
            </div>
        </div>
        
        <form method="post" action="${pageContext.request.contextPath}/customer/processPayment">
            <input type="hidden" name="invId" value="<%= invoice.getInvId() %>">
            <input type="hidden" name="paymentMethod" id="selectedPaymentMethod">
            <button type="submit" class="pay-button" onclick="return validatePayment()">
                Pay <%= invoice.getFormattedAmount() %>
            </button>
        </form>
    </div>
    
    <script>
        function selectPayment(method) {
            document.querySelectorAll('.payment-option').forEach(option => {
                option.classList.remove('selected');
            });
            event.currentTarget.classList.add('selected');
            document.getElementById('selectedPaymentMethod').value = method;
            document.getElementById(method).checked = true;
        }
        
        function validatePayment() {
            const method = document.getElementById('selectedPaymentMethod').value;
            if (!method) {
                alert('Please select a payment method');
                return false;
            }
            return confirm(`Confirm payment of <%= invoice.getFormattedAmount() %> via ${method.toUpperCase()}?`);
        }
    </script>
</body>
</html>