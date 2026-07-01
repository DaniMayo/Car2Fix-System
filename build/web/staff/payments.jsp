<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.HashMap" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.Map" %>
<%@ page import="javax.servlet.ServletException" %>
<%@ page import="util.DBConnection" %>
<%!
    private String esc(String value) {
        if (value == null) {
            return "";
        }
        return value.replace("&", "&amp;")
                .replace("\"", "&quot;")
                .replace("<", "&lt;")
                .replace(">", "&gt;")
                .replace("'", "&#39;");
    }

    private String nvl(String value) {
        return value == null || value.trim().isEmpty() ? "-" : value;
    }
%>
<%
    String action = request.getParameter("action");
    String statusFilter = request.getParameter("status");
    String search = request.getParameter("search");
    String jobOrderIdFilter = request.getParameter("jobOrderId");
    String bookingFilter = request.getParameter("booking");
    String notice = null;
    String errorNotice = null;

    if (statusFilter == null || statusFilter.trim().isEmpty()) {
        statusFilter = "all";
    }

    List<Map<String, String>> payments = new ArrayList<>();
    List<Map<String, String>> recentTransactions = new ArrayList<>();
    int totalInvoices = 0;
    int pendingPayments = 0;
    int paidInvoices = 0;
    double totalRevenue = 0.0;
    double totalPendingAmount = 0.0;

    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;

    try {
        conn = DBConnection.getConnection();

        if ("markPaid".equals(action)) {
            String invId = request.getParameter("invId");
            String paymentMethod = request.getParameter("paymentMethod");
            String transactionId = request.getParameter("transactionId");

            if (invId == null || invId.trim().isEmpty() || paymentMethod == null || paymentMethod.trim().isEmpty()) {
                errorNotice = "Invoice ID and payment method are required.";
            } else {
                ps = conn.prepareStatement("UPDATE payments SET payment_status = 'Paid', payment_method = ?, transaction_id = ?, payment_date = NOW() WHERE inv_id = ?");
                ps.setString(1, paymentMethod.trim());
                ps.setString(2, transactionId != null && !transactionId.trim().isEmpty() ? transactionId.trim() : null);
                ps.setString(3, invId.trim());
                int updated = ps.executeUpdate();
                ps.close();
                if (updated > 0) {
                    notice = "Payment marked as paid for invoice " + invId.trim() + ".";
                } else {
                    errorNotice = "Unable to update that invoice.";
                }
            }
        }

        String statsSql = "SELECT "
                + "COUNT(*) AS total_invoices, "
                + "SUM(CASE WHEN payment_status = 'Paid' THEN 1 ELSE 0 END) AS paid_invoices, "
                + "SUM(CASE WHEN payment_status IN ('Pending', 'Overdue') THEN 1 ELSE 0 END) AS pending_payments, "
                + "COALESCE(SUM(CASE WHEN payment_status = 'Paid' THEN total_amount ELSE 0 END), 0) AS total_revenue, "
                + "COALESCE(SUM(CASE WHEN payment_status IN ('Pending', 'Overdue') THEN total_amount ELSE 0 END), 0) AS total_pending_amount "
                + "FROM payments";
        ps = conn.prepareStatement(statsSql);
        rs = ps.executeQuery();
        if (rs.next()) {
            totalInvoices = rs.getInt("total_invoices");
            paidInvoices = rs.getInt("paid_invoices");
            pendingPayments = rs.getInt("pending_payments");
            totalRevenue = rs.getDouble("total_revenue");
            totalPendingAmount = rs.getDouble("total_pending_amount");
        }
        rs.close();
        ps.close();

        StringBuilder paymentsSql = new StringBuilder();
        paymentsSql.append("SELECT p.inv_id, p.job_order_id, p.total_amount, p.payment_status, p.gen_date, p.gen_time, ");
        paymentsSql.append("p.payment_date, p.payment_method, p.transaction_id, ");
        paymentsSql.append("j.status AS job_status, b.booking_id, b.service_type, ");
        paymentsSql.append("u.full_name AS customer_name, u.phone_number, ");
        paymentsSql.append("v.license_plate, v.brand_model ");
        paymentsSql.append("FROM payments p ");
        paymentsSql.append("LEFT JOIN job_orders j ON p.job_order_id = j.job_order_id ");
        paymentsSql.append("LEFT JOIN bookings b ON j.booking_id = b.booking_id ");
        paymentsSql.append("LEFT JOIN vehicles v ON b.vehicle_id = v.vehicle_id ");
        paymentsSql.append("LEFT JOIN users u ON v.user_id = u.user_id ");
        paymentsSql.append("WHERE 1 = 1 ");

        if (!"all".equals(statusFilter)) {
            paymentsSql.append("AND p.payment_status = ? ");
        }
        if (search != null && !search.trim().isEmpty()) {
            paymentsSql.append("AND (p.inv_id LIKE ? OR p.job_order_id LIKE ? OR u.full_name LIKE ? OR v.license_plate LIKE ? OR b.service_type LIKE ?) ");
        }
        if (jobOrderIdFilter != null && !jobOrderIdFilter.trim().isEmpty()) {
            paymentsSql.append("AND p.job_order_id = ? ");
        }
        if (bookingFilter != null && !bookingFilter.trim().isEmpty()) {
            paymentsSql.append("AND b.booking_id = ? ");
        }
        paymentsSql.append("ORDER BY p.gen_date DESC, p.gen_time DESC, p.inv_id DESC");

        ps = conn.prepareStatement(paymentsSql.toString());
        int idx = 1;
        if (!"all".equals(statusFilter)) {
            ps.setString(idx++, statusFilter);
        }
        if (search != null && !search.trim().isEmpty()) {
            String pattern = "%" + search.trim() + "%";
            ps.setString(idx++, pattern);
            ps.setString(idx++, pattern);
            ps.setString(idx++, pattern);
            ps.setString(idx++, pattern);
            ps.setString(idx++, pattern);
        }
        if (jobOrderIdFilter != null && !jobOrderIdFilter.trim().isEmpty()) {
            ps.setString(idx++, jobOrderIdFilter.trim());
        }
        if (bookingFilter != null && !bookingFilter.trim().isEmpty()) {
            ps.setString(idx++, bookingFilter.trim());
        }

        rs = ps.executeQuery();
        while (rs.next()) {
            Map<String, String> item = new HashMap<>();
            item.put("invId", rs.getString("inv_id"));
            item.put("jobOrderId", rs.getString("job_order_id"));
            item.put("bookingId", rs.getString("booking_id"));
            item.put("totalAmount", rs.getString("total_amount"));
            item.put("paymentStatus", rs.getString("payment_status"));
            item.put("genDate", rs.getString("gen_date"));
            item.put("genTime", rs.getString("gen_time"));
            item.put("paymentDate", rs.getString("payment_date"));
            item.put("paymentMethod", rs.getString("payment_method"));
            item.put("transactionId", rs.getString("transaction_id"));
            item.put("serviceType", rs.getString("service_type"));
            item.put("customerName", rs.getString("customer_name"));
            item.put("phoneNumber", rs.getString("phone_number"));
            item.put("licensePlate", rs.getString("license_plate"));
            item.put("brandModel", rs.getString("brand_model"));
            item.put("jobStatus", rs.getString("job_status"));
            payments.add(item);
        }
        rs.close();
        ps.close();

        String recentSql = "SELECT inv_id, job_order_id, total_amount, payment_method, payment_date, payment_status, transaction_id "
                + "FROM payments WHERE payment_date IS NOT NULL "
                + "ORDER BY payment_date DESC LIMIT 8";
        ps = conn.prepareStatement(recentSql);
        rs = ps.executeQuery();
        while (rs.next()) {
            Map<String, String> item = new HashMap<>();
            item.put("transactionId", rs.getString("transaction_id"));
            item.put("invoiceId", rs.getString("inv_id"));
            item.put("jobOrderId", rs.getString("job_order_id"));
            item.put("amount", rs.getString("total_amount"));
            item.put("method", rs.getString("payment_method"));
            item.put("paymentDate", rs.getString("payment_date"));
            item.put("status", rs.getString("payment_status"));
            recentTransactions.add(item);
        }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Payment Management - Car2Fix</title>
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.0.0/css/all.min.css">
    <link rel="stylesheet" href="${pageContext.request.contextPath}/staff/css/frontdesk-style.css">
    <style>
        .notice {
            padding: 14px 16px;
            border-radius: 8px;
            margin-bottom: 18px;
        }
        .notice-success {
            background: #ecfdf5;
            color: #166534;
            border: 1px solid #bbf7d0;
        }
        .notice-error {
            background: #fef2f2;
            color: #991b1b;
            border: 1px solid #fecaca;
        }
        .filter-row {
            display: grid;
            grid-template-columns: 1.2fr 0.8fr auto auto;
            gap: 10px;
            align-items: center;
        }
        .invoice-card {
            border: 1px solid #e5e7eb;
            border-radius: 8px;
            padding: 16px;
            background: #fff;
            margin-top: 14px;
        }
        .invoice-card h4 {
            margin: 0 0 12px;
            font-size: 15px;
            color: #1f2937;
        }
        .invoice-card p {
            margin-bottom: 8px;
            color: #374151;
        }
        .modal-grid {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 16px;
        }
        @media (max-width: 900px) {
            .filter-row,
            .modal-grid {
                grid-template-columns: 1fr;
            }
        }
    </style>
</head>
<body>
    <div class="sidebar">
        <div class="sidebar-header">
            <h2>Car2Fix</h2>
            <p>Front Desk</p>
        </div>
        
        <ul class="sidebar-nav">
            <li><a href="${pageContext.request.contextPath}/staff/dashboard.jsp"><i class="fas fa-home"></i><span>Dashboard</span></a></li>
            <li><a href="${pageContext.request.contextPath}/staff/bookings.jsp"><i class="fas fa-calendar-check"></i><span>Bookings</span></a></li>
            <li><a href="${pageContext.request.contextPath}/staff/joborders.jsp"><i class="fas fa-tools"></i><span>Job Orders</span></a></li>
            <li><a href="${pageContext.request.contextPath}/staff/customers.jsp"><i class="fas fa-users"></i><span>Customers</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/payments.jsp" class="active"><i class="fas fa-credit-card"></i><span>Payments</span></a></li>
                <li><a href="${pageContext.request.contextPath}/staff/profile"><i class="fas fa-user-gear"></i><span>Manage Profile</span></a></li>
            </ul>
        <%@ include file="includes/sidebar-footer.jspf" %>
    </div>
    
    <div class="main-content">
        <div class="content-header">
            <h1>Payment Management</h1>
            <div class="header-actions">
                <div class="date-time">
                    Total Pending: <strong>RM <%= String.format(java.util.Locale.US, "%.2f", totalPendingAmount) %></strong>
                </div>
            </div>
        </div>

        <% if (notice != null) { %>
            <div class="notice notice-success"><%= esc(notice) %></div>
        <% } %>
        <% if (errorNotice != null) { %>
            <div class="notice notice-error"><%= esc(errorNotice) %></div>
        <% } %>
        
        <div class="stats-grid">
            <div class="stat-card">
                <div class="stat-icon"><i class="fas fa-file-invoice"></i></div>
                <div class="stat-info">
                    <h3>Total Invoices</h3>
                    <div class="stat-number"><%= totalInvoices %></div>
                </div>
            </div>
            <div class="stat-card">
                <div class="stat-icon"><i class="fas fa-clock"></i></div>
                <div class="stat-info">
                    <h3>Pending Payments</h3>
                    <div class="stat-number"><%= pendingPayments %></div>
                </div>
            </div>
            <div class="stat-card">
                <div class="stat-icon"><i class="fas fa-check-circle"></i></div>
                <div class="stat-info">
                    <h3>Paid Invoices</h3>
                    <div class="stat-number"><%= paidInvoices %></div>
                </div>
            </div>
            <div class="stat-card">
                <div class="stat-icon"><i class="fas fa-dollar-sign"></i></div>
                <div class="stat-info">
                    <h3>Total Revenue</h3>
                    <div class="stat-number">RM <%= String.format(java.util.Locale.US, "%.2f", totalRevenue) %></div>
                </div>
            </div>
        </div>
        
        <div class="data-table-container">
            <div class="table-header">
                <h3>Invoices & Payments</h3>
            </div>
            <form method="get" action="${pageContext.request.contextPath}/staff/payments.jsp" style="margin-bottom: 18px;">
                <div class="filter-row">
                    <input type="text" name="search" class="form-control" placeholder="Search invoice, job order, customer, plate, service" value="<%= search != null ? esc(search) : "" %>">
                    <select name="status" class="form-control">
                        <option value="all" <%= "all".equals(statusFilter) ? "selected" : "" %>>All Status</option>
                        <option value="Pending" <%= "Pending".equals(statusFilter) ? "selected" : "" %>>Pending</option>
                        <option value="Paid" <%= "Paid".equals(statusFilter) ? "selected" : "" %>>Paid</option>
                        <option value="Overdue" <%= "Overdue".equals(statusFilter) ? "selected" : "" %>>Overdue</option>
                        <option value="Cancelled" <%= "Cancelled".equals(statusFilter) ? "selected" : "" %>>Cancelled</option>
                    </select>
                    <button class="btn btn-primary" type="submit"><i class="fas fa-search"></i> Apply</button>
                    <a class="btn btn-secondary" href="${pageContext.request.contextPath}/staff/payments.jsp">Clear</a>
                </div>
            </form>
            
            <div style="overflow-x: auto;">
                <table class="data-table" style="min-width: 1350px;">
                    <thead>
                        <tr>
                            <th>Invoice ID</th>
                            <th>Job Order</th>
                            <th>Customer</th>
                            <th>Total Amount</th>
                            <th>Generated Date</th>
                            <th>Payment Status</th>
                            <th>Payment Date</th>
                            <th>Payment Method</th>
                            <th>Actions</th>
                        </tr>
                    </thead>
                    <tbody>
                        <% if (payments.isEmpty()) { %>
                            <tr>
                                <td colspan="9" class="text-muted">No invoices found.</td>
                            </tr>
                        <% } else { %>
                            <% for (Map<String, String> payment : payments) {
                                String badgeClass = "badge-secondary";
                                String paymentStatus = payment.get("paymentStatus");
                                if ("Paid".equals(paymentStatus)) {
                                    badgeClass = "badge-success";
                                } else if ("Pending".equals(paymentStatus)) {
                                    badgeClass = "badge-warning";
                                } else if ("Overdue".equals(paymentStatus)) {
                                    badgeClass = "badge-danger";
                                } else if ("Cancelled".equals(paymentStatus)) {
                                    badgeClass = "badge-secondary";
                                }
                            %>
                                <tr>
                                    <td><strong><%= esc(payment.get("invId")) %></strong></td>
                                    <td>
                                        <%= esc(nvl(payment.get("jobOrderId"))) %><br>
                                        <small><%= esc(nvl(payment.get("serviceType"))) %></small>
                                    </td>
                                    <td>
                                        <%= esc(nvl(payment.get("customerName"))) %><br>
                                        <small><%= esc(nvl(payment.get("licensePlate"))) %></small>
                                    </td>
                                    <td><strong>RM <%= esc(nvl(payment.get("totalAmount"))) %></strong></td>
                                    <td>
                                        <%= esc(nvl(payment.get("genDate"))) %><br>
                                        <small><%= payment.get("genTime") != null && payment.get("genTime").length() >= 5 ? esc(payment.get("genTime").substring(0, 5)) : "-" %></small>
                                    </td>
                                    <td><span class="badge <%= badgeClass %>"><%= esc(nvl(paymentStatus)) %></span></td>
                                    <td><%= esc(nvl(payment.get("paymentDate"))) %></td>
                                    <td><%= esc(nvl(payment.get("paymentMethod"))) %></td>
                                    <td>
                                        <div class="action-group">
                                            <button class="btn btn-info btn-sm" type="button" onclick="openInvoiceModal('<%= esc(payment.get("invId")) %>')">
                                                <i class="fas fa-eye"></i> Details
                                            </button>
                                            <% if (!"Paid".equals(paymentStatus)) { %>
                                                <button class="btn btn-success btn-sm" type="button" onclick="openMarkPaidModal('<%= esc(payment.get("invId")) %>')">
                                                    <i class="fas fa-check"></i> Mark Paid
                                                </button>
                                            <% } %>
                                        </div>
                                    </td>
                                </tr>
                            <% } %>
                        <% } %>
                    </tbody>
                </table>
            </div>
        </div>
        
        <div class="data-table-container" style="margin-top: 20px;">
            <div class="table-header">
                <h3>Recent Transactions</h3>
            </div>
            
            <table class="data-table">
                <thead>
                    <tr>
                        <th>Transaction ID</th>
                        <th>Invoice</th>
                        <th>Job Order</th>
                        <th>Amount</th>
                        <th>Method</th>
                        <th>Date</th>
                        <th>Status</th>
                    </tr>
                </thead>
                <tbody>
                    <% if (recentTransactions.isEmpty()) { %>
                        <tr>
                            <td colspan="7" style="text-align: center; color: #999;">No recent transactions</td>
                        </tr>
                    <% } else { %>
                        <% for (Map<String, String> tx : recentTransactions) { %>
                            <tr>
                                <td><%= esc(nvl(tx.get("transactionId"))) %></td>
                                <td><%= esc(tx.get("invoiceId")) %></td>
                                <td><%= esc(nvl(tx.get("jobOrderId"))) %></td>
                                <td>RM <%= esc(nvl(tx.get("amount"))) %></td>
                                <td><%= esc(nvl(tx.get("method"))) %></td>
                                <td><%= esc(nvl(tx.get("paymentDate"))) %></td>
                                <td><span class="badge badge-success"><%= esc(nvl(tx.get("status"))) %></span></td>
                            </tr>
                        <% } %>
                    <% } %>
                </tbody>
            </table>
        </div>
    </div>

    <% for (Map<String, String> payment : payments) { %>
        <div class="modal-overlay" id="invoiceModal-<%= esc(payment.get("invId")) %>" style="display: none;">
            <div class="modal" style="max-width: 880px;">
                <div class="modal-header">
                    <h3>Invoice <%= esc(payment.get("invId")) %></h3>
                    <button class="modal-close" type="button" onclick="closeInvoiceModal('<%= esc(payment.get("invId")) %>')">&times;</button>
                </div>
                <div class="modal-body">
                    <div class="modal-grid">
                        <div class="invoice-card">
                            <h4>Invoice Details</h4>
                            <p><strong>Invoice ID:</strong> <%= esc(payment.get("invId")) %></p>
                            <p><strong>Job Order:</strong> <%= esc(nvl(payment.get("jobOrderId"))) %></p>
                            <p><strong>Booking ID:</strong> <%= esc(nvl(payment.get("bookingId"))) %></p>
                            <p><strong>Service:</strong> <%= esc(nvl(payment.get("serviceType"))) %></p>
                            <p><strong>Generated:</strong> <%= esc(nvl(payment.get("genDate"))) %> <%= payment.get("genTime") != null && payment.get("genTime").length() >= 5 ? esc(payment.get("genTime").substring(0, 5)) : "-" %></p>
                            <p><strong>Total Amount:</strong> RM <%= esc(nvl(payment.get("totalAmount"))) %></p>
                        </div>
                        <div class="invoice-card">
                            <h4>Customer & Payment</h4>
                            <p><strong>Customer:</strong> <%= esc(nvl(payment.get("customerName"))) %></p>
                            <p><strong>Phone:</strong> <%= esc(nvl(payment.get("phoneNumber"))) %></p>
                            <p><strong>Vehicle:</strong> <%= esc(nvl(payment.get("brandModel"))) %> (<%= esc(nvl(payment.get("licensePlate"))) %>)</p>
                            <p><strong>Status:</strong> <%= esc(nvl(payment.get("paymentStatus"))) %></p>
                            <p><strong>Payment Date:</strong> <%= esc(nvl(payment.get("paymentDate"))) %></p>
                            <p><strong>Payment Method:</strong> <%= esc(nvl(payment.get("paymentMethod"))) %></p>
                            <p><strong>Transaction ID:</strong> <%= esc(nvl(payment.get("transactionId"))) %></p>
                        </div>
                    </div>
                </div>
                <div class="modal-footer">
                    <% if (!"Paid".equals(payment.get("paymentStatus"))) { %>
                        <button class="btn btn-success" type="button" onclick="openMarkPaidModal('<%= esc(payment.get("invId")) %>')">Mark Paid</button>
                    <% } %>
                    <button class="btn btn-secondary" type="button" onclick="closeInvoiceModal('<%= esc(payment.get("invId")) %>')">Close</button>
                </div>
            </div>
        </div>

        <div class="modal-overlay" id="markPaidModal-<%= esc(payment.get("invId")) %>" style="display: none;">
            <div class="modal" style="max-width: 520px;">
                <div class="modal-header">
                    <h3>Mark Paid - <%= esc(payment.get("invId")) %></h3>
                    <button class="modal-close" type="button" onclick="closeMarkPaidModal('<%= esc(payment.get("invId")) %>')">&times;</button>
                </div>
                <div class="modal-body">
                    <form method="post" action="${pageContext.request.contextPath}/staff/payments.jsp">
                        <input type="hidden" name="action" value="markPaid">
                        <input type="hidden" name="invId" value="<%= esc(payment.get("invId")) %>">
                        <div class="form-group">
                            <label>Payment Method</label>
                            <select name="paymentMethod" class="form-control" required>
                                <option value="">Select method</option>
                                <option value="Cash">Cash</option>
                                <option value="Card">Card</option>
                                <option value="Online Transfer">Online Transfer</option>
                                <option value="E-Wallet">E-Wallet</option>
                            </select>
                        </div>
                        <div class="form-group">
                            <label>Transaction ID</label>
                            <input type="text" name="transactionId" class="form-control" placeholder="Optional for cash payments">
                        </div>
                        <div class="modal-footer">
                            <button class="btn btn-success" type="submit">Confirm Payment</button>
                            <button class="btn btn-secondary" type="button" onclick="closeMarkPaidModal('<%= esc(payment.get("invId")) %>')">Cancel</button>
                        </div>
                    </form>
                </div>
            </div>
        </div>
    <% } %>
    
    <script>
        function openInvoiceModal(invId) {
            const modal = document.getElementById('invoiceModal-' + invId);
            if (modal) {
                modal.style.display = 'flex';
            }
        }

        function closeInvoiceModal(invId) {
            const modal = document.getElementById('invoiceModal-' + invId);
            if (modal) {
                modal.style.display = 'none';
            }
        }

        function openMarkPaidModal(invId) {
            const modal = document.getElementById('markPaidModal-' + invId);
            if (modal) {
                modal.style.display = 'flex';
            }
        }

        function closeMarkPaidModal(invId) {
            const modal = document.getElementById('markPaidModal-' + invId);
            if (modal) {
                modal.style.display = 'none';
            }
        }

        window.onclick = function(event) {
            if (event.target && event.target.classList.contains('modal-overlay')) {
                event.target.style.display = 'none';
            }
        };
    </script>
</body>
</html>
<%
    } catch (Exception e) {
        throw new ServletException("Unable to load payment page", e);
    } finally {
        try {
            if (rs != null) rs.close();
            if (ps != null) ps.close();
            if (conn != null) conn.close();
        } catch (SQLException ignore) {
        }
    }
%>
