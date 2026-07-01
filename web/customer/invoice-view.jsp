<%@ page import="model.User, model.Payment" %>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 3) {
        response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
        return;
    }

    Payment invoice = (Payment) request.getAttribute("invoice");
    User invoiceUser = (User) request.getAttribute("invoiceUser");
    Boolean autoPrint = (Boolean) request.getAttribute("autoPrint");

    if (invoice == null || invoiceUser == null) {
        response.sendRedirect(request.getContextPath() + "/customer/invoices");
        return;
    }

    String vehicleInfo = invoice.getVehicleInfo() != null ? invoice.getVehicleInfo() : "-";
    String vehicleModel = vehicleInfo;
    String licensePlate = "-";
    int open = vehicleInfo.lastIndexOf(" (");
    int close = vehicleInfo.endsWith(")") ? vehicleInfo.length() - 1 : -1;
    if (open >= 0 && close > open) {
        vehicleModel = vehicleInfo.substring(0, open).trim();
        licensePlate = vehicleInfo.substring(open + 2, close).trim();
    }
    String vehicleMake = vehicleModel;
    int firstSpace = vehicleModel.indexOf(' ');
    if (firstSpace > 0) {
        vehicleMake = vehicleModel.substring(0, firstSpace);
    }

    String status = invoice.getPaymentStatus() != null ? invoice.getPaymentStatus() : "Pending";
    String statusClass = "pending";
    if ("Paid".equalsIgnoreCase(status)) {
        statusClass = "paid";
    } else if ("Overdue".equalsIgnoreCase(status)) {
        statusClass = "overdue";
    }

    String paymentMethod = invoice.getPaymentMethod() != null && !invoice.getPaymentMethod().trim().isEmpty()
            ? invoice.getPaymentMethod()
            : (invoice.isPaid() ? "Counter" : "Pending");
    String transactionId = invoice.getTransactionId() != null && !invoice.getTransactionId().trim().isEmpty()
            ? invoice.getTransactionId()
            : "-";
    String paymentDate = invoice.getPaymentDate() != null ? invoice.getPaymentDate().toString() : "-";
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Invoice <%= invoice.getInvId() %> - Car2Fix</title>
    <style>
        :root {
            --ink: #141b2d;
            --slate: #6b7280;
            --paper: #fafaf8;
            --line: #e2e8f0;
            --primary: #4e54c8;
            --primary-deep: #3d4399;
            --soft: #eef4ff;
            --paid: #2563eb;
            --paid-bg: #dbeafe;
            --overdue: #c53030;
            --overdue-bg: #fde8e8;
            --pending: #b7791f;
            --pending-bg: #fef3c7;
            --mono: "Courier New", ui-monospace, monospace;
        }

        * { box-sizing: border-box; }

        body {
            margin: 0;
            background: #edf2f7;
            font-family: -apple-system, "Segoe UI", Helvetica, Arial, sans-serif;
            color: var(--ink);
            padding: 40px 16px;
        }

        .actions {
            max-width: 820px;
            margin: 0 auto 16px;
            display: flex;
            justify-content: space-between;
            gap: 12px;
        }

        .action-link,
        .action-button {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            gap: 8px;
            padding: 10px 16px;
            border-radius: 10px;
            border: 1px solid #cbd5e1;
            background: #ffffff;
            color: var(--ink);
            text-decoration: none;
            font-size: 14px;
            font-weight: 600;
            cursor: pointer;
        }

        .action-button.primary {
            background: linear-gradient(135deg, var(--primary), var(--primary-deep));
            border-color: var(--primary);
            color: #ffffff;
        }

        .sheet {
            max-width: 820px;
            margin: 0 auto;
            background: var(--paper);
            border: 1px solid var(--line);
            box-shadow: 0 2px 24px rgba(0,0,0,0.08);
        }

        .head {
            display: flex;
            justify-content: space-between;
            align-items: flex-start;
            padding: 36px 44px 28px;
            border-bottom: 3px solid var(--ink);
        }

        .brand {
            display: flex;
            align-items: center;
            gap: 14px;
        }

        .mark {
            width: 44px;
            height: 44px;
            background: var(--ink);
            position: relative;
            flex-shrink: 0;
        }

        .mark::before,
        .mark::after {
            content: "";
            position: absolute;
            background: var(--primary);
        }

        .mark::before {
            width: 22px;
            height: 22px;
            border-radius: 50%;
            background: transparent;
            border: 5px solid var(--primary);
            top: 4px;
            left: 4px;
        }

        .mark::after {
            width: 5px;
            height: 20px;
            top: 20px;
            left: 27px;
            transform: rotate(45deg);
        }

        .brand-name {
            font-size: 21px;
            font-weight: 800;
            letter-spacing: 0.3px;
        }

        .brand-name span { color: var(--primary); }

        .brand-sub {
            font-size: 11.5px;
            color: var(--slate);
            margin-top: 2px;
            letter-spacing: 0.4px;
        }

        .head-right { text-align: right; }

        .doc-title {
            font-size: 12px;
            letter-spacing: 3px;
            color: var(--slate);
            font-weight: 700;
        }

        .doc-number {
            font-family: var(--mono);
            font-size: 26px;
            font-weight: 700;
            margin-top: 2px;
        }

        .status-pill {
            display: inline-block;
            margin-top: 10px;
            padding: 4px 12px;
            border-radius: 3px;
            font-size: 11px;
            font-weight: 700;
            letter-spacing: 0.5px;
            text-transform: uppercase;
            border: 1px solid currentColor;
        }

        .status-pill.paid { background: var(--paid-bg); color: var(--paid); }
        .status-pill.pending { background: var(--pending-bg); color: var(--pending); }
        .status-pill.overdue { background: var(--overdue-bg); color: var(--overdue); }

        .meta-strip {
            display: grid;
            grid-template-columns: repeat(3, 1fr);
            border-bottom: 1px solid var(--line);
        }

        .meta-cell {
            padding: 16px 44px;
            border-right: 1px solid var(--line);
        }

        .meta-cell:last-child { border-right: none; }

        .meta-cell .lbl {
            font-size: 10px;
            letter-spacing: 1px;
            text-transform: uppercase;
            color: var(--slate);
            margin-bottom: 4px;
        }

        .meta-cell .val {
            font-size: 13.5px;
            font-weight: 600;
        }

        .parties {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 24px;
            padding: 28px 44px 6px;
        }

        .party .heading {
            font-size: 10.5px;
            letter-spacing: 1.5px;
            text-transform: uppercase;
            color: var(--primary-deep);
            font-weight: 700;
            margin-bottom: 8px;
            border-bottom: 2px solid var(--primary);
            display: inline-block;
            padding-bottom: 3px;
        }

        .party .name {
            font-size: 16px;
            font-weight: 700;
            margin-bottom: 3px;
        }

        .party .line {
            font-size: 13px;
            color: var(--slate);
            line-height: 1.5;
        }

        .job-summary {
            margin: 26px 44px 0;
            background: var(--soft);
            border: 1px solid var(--line);
            border-left: 3px solid var(--primary);
            padding: 14px 20px;
            display: flex;
            justify-content: space-between;
            flex-wrap: wrap;
            gap: 12px;
            font-size: 13px;
        }

        .job-summary .item .lbl {
            font-size: 10px;
            text-transform: uppercase;
            letter-spacing: 0.6px;
            color: var(--slate);
            display: block;
            margin-bottom: 2px;
        }

        .job-summary .item .val { font-weight: 600; }

        table.items {
            width: 100%;
            border-collapse: collapse;
            margin: 28px 0 0;
        }

        table.items th {
            text-align: left;
            font-size: 10.5px;
            letter-spacing: 0.8px;
            text-transform: uppercase;
            color: var(--slate);
            padding: 10px 44px;
            border-top: 1px solid var(--ink);
            border-bottom: 1px solid var(--ink);
        }

        table.items th.num,
        table.items td.num { text-align: right; }

        table.items td {
            padding: 12px 44px;
            font-size: 13.5px;
            border-bottom: 1px solid var(--line);
        }

        table.items td.desc .sub {
            display: block;
            font-size: 11.5px;
            color: var(--slate);
            margin-top: 2px;
        }

        .section-label {
            font-size: 10px;
            font-weight: 700;
            letter-spacing: 1px;
            text-transform: uppercase;
            color: var(--primary-deep);
            background: var(--soft);
        }

        .section-label td {
            padding: 8px 44px;
            border-bottom: 1px solid var(--line);
        }

        .totals-wrap {
            display: flex;
            justify-content: flex-end;
            padding: 22px 44px 8px;
        }

        .totals { width: 280px; }

        .totals .row {
            display: flex;
            justify-content: space-between;
            font-size: 13px;
            padding: 6px 0;
            color: var(--slate);
        }

        .totals .row.grand {
            margin-top: 8px;
            padding-top: 12px;
            border-top: 2px solid var(--ink);
            color: var(--ink);
            font-size: 17px;
            font-weight: 800;
        }

        .totals .row.grand .amt { font-family: var(--mono); }

        .payment-info {
            margin: 8px 44px 0;
            padding: 14px 20px;
            background: var(--paid-bg);
            border: 1px solid var(--paid);
            border-radius: 3px;
            display: flex;
            justify-content: space-between;
            flex-wrap: wrap;
            gap: 10px;
            font-size: 12.5px;
        }

        .payment-info .lbl {
            font-size: 10px;
            text-transform: uppercase;
            letter-spacing: 0.6px;
            color: var(--paid);
            display: block;
            margin-bottom: 2px;
        }

        .payment-info .val {
            font-weight: 700;
            font-family: var(--mono);
        }

        .foot {
            margin-top: 30px;
            padding: 20px 44px 36px;
            border-top: 1px solid var(--line);
            display: flex;
            justify-content: space-between;
            align-items: flex-end;
            gap: 20px;
        }

        .foot .note {
            font-size: 11.5px;
            color: var(--slate);
            max-width: 420px;
            line-height: 1.6;
        }

        .foot .contact {
            text-align: right;
            font-size: 11.5px;
            color: var(--slate);
            line-height: 1.6;
        }

        @media print {
            body {
                background: #fff;
                padding: 0;
            }

            .actions { display: none; }

            .sheet {
                box-shadow: none;
                border: none;
                max-width: 100%;
            }
        }
    </style>
</head>
<body>
    <div class="actions">
        <a href="${pageContext.request.contextPath}/customer/invoices" class="action-link">Back to Invoices</a>
        <button type="button" class="action-button primary" onclick="window.print()">Print / Save PDF</button>
    </div>

    <div class="sheet">
        <div class="head">
            <div class="brand">
                <div class="mark"></div>
                <div>
                    <div class="brand-name">CAR<span>2</span>FIX</div>
                    <div class="brand-sub">WORKSHOP &amp; SERVICE CENTRE</div>
                </div>
            </div>
            <div class="head-right">
                <div class="doc-title">INVOICE</div>
                <div class="doc-number"><%= invoice.getInvId() %></div>
                <div class="status-pill <%= statusClass %>"><%= status %></div>
            </div>
        </div>

        <div class="meta-strip">
            <div class="meta-cell">
                <div class="lbl">Invoice Date</div>
                <div class="val"><%= invoice.getFormattedDate() %></div>
            </div>
            <div class="meta-cell">
                <div class="lbl">Job Order</div>
                <div class="val"><%= invoice.getJobOrderId() != null ? invoice.getJobOrderId() : "-" %></div>
            </div>
            <div class="meta-cell">
                <div class="lbl">Time</div>
                <div class="val"><%= invoice.getGenTime() != null ? invoice.getGenTime().toString() : "-" %></div>
            </div>
        </div>

        <div class="parties">
            <div class="party">
                <div class="heading">Billed To</div>
                <div class="name"><%= invoice.getCustomerName() != null ? invoice.getCustomerName() : invoiceUser.getFullName() %></div>
                <div class="line">
                    <%= invoiceUser.getAddress() != null ? invoiceUser.getAddress() : "-" %><br>
                    <%= invoiceUser.getPhoneNumber() != null ? invoiceUser.getPhoneNumber() : "-" %>
                </div>
            </div>
            <div class="party">
                <div class="heading">Vehicle</div>
                <div class="name"><%= vehicleModel %></div>
                <div class="line">
                    Plate: <%= licensePlate %><br>
                    Make: <%= vehicleMake %>
                </div>
            </div>
        </div>

        <div class="job-summary">
            <div class="item">
                <span class="lbl">Service Requested</span>
                <span class="val"><%= invoice.getServiceType() != null ? invoice.getServiceType() : "-" %></span>
            </div>
            <div class="item">
                <span class="lbl">Invoice Status</span>
                <span class="val"><%= status %></span>
            </div>
            <div class="item">
                <span class="lbl">Recorded</span>
                <span class="val"><%= invoice.getFormattedDate() %></span>
            </div>
        </div>

        <table class="items">
            <thead>
                <tr>
                    <th style="padding-left:44px;">Description</th>
                    <th class="num">Qty</th>
                    <th class="num">Unit Price</th>
                    <th class="num" style="padding-right:44px;">Amount</th>
                </tr>
            </thead>
            <tbody>
                <tr class="section-label"><td colspan="4">Service</td></tr>
                <tr>
                    <td class="desc">
                        <%= invoice.getServiceType() != null ? invoice.getServiceType() : "Service charge" %>
                        <span class="sub">Job Order <%= invoice.getJobOrderId() != null ? invoice.getJobOrderId() : "-" %></span>
                    </td>
                    <td class="num">1</td>
                    <td class="num"><%= invoice.getFormattedAmount() %></td>
                    <td class="num"><%= invoice.getFormattedAmount() %></td>
                </tr>
            </tbody>
        </table>

        <div class="totals-wrap">
            <div class="totals">
                <div class="row"><span>Subtotal</span><span><%= invoice.getFormattedAmount() %></span></div>
                <div class="row"><span>Tax</span><span>RM 0.00</span></div>
                <div class="row grand"><span>Total Due</span><span class="amt"><%= invoice.getFormattedAmount() %></span></div>
            </div>
        </div>

        <div class="payment-info">
            <div class="item">
                <span class="lbl">Payment Method</span>
                <span class="val"><%= paymentMethod %></span>
            </div>
            <div class="item">
                <span class="lbl">Transaction ID</span>
                <span class="val"><%= transactionId %></span>
            </div>
            <div class="item">
                <span class="lbl">Paid On</span>
                <span class="val"><%= paymentDate %></span>
            </div>
        </div>

        <div class="foot">
            <div class="note">
                Thank you for servicing your vehicle with Car2Fix. Please keep this invoice for payment verification and future reference.
            </div>
            <div class="contact">
                Car2Fix Workshop &amp; Service Centre<br>
                Shah Alam, Selangor
            </div>
        </div>
    </div>

    <% if (Boolean.TRUE.equals(autoPrint)) { %>
    <script>
        window.addEventListener('load', function () {
            window.print();
        });
    </script>
    <% } %>
</body>
</html>
