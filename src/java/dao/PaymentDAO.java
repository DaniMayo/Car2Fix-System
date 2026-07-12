package dao;

import model.Payment;
import util.DBConnection;
import java.sql.*;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class PaymentDAO {

    public void ensureInvoicesForUser(int userId) {
        List<String> missingJobOrderIds = new ArrayList<>();
        String query = "SELECT j.job_order_id "
                + "FROM job_orders j "
                + "JOIN bookings b ON j.booking_id = b.booking_id "
                + "JOIN vehicles v ON b.vehicle_id = v.vehicle_id "
                + "LEFT JOIN payments p ON p.job_order_id = j.job_order_id "
                + "WHERE v.user_id = ? "
                + "AND j.status = 'Completed' "
                + "AND p.inv_id IS NULL";

        try (Connection conn = DBConnection.getConnection();
                PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setInt(1, userId);
            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    missingJobOrderIds.add(rs.getString("job_order_id"));
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
            return;
        }

        if (missingJobOrderIds.isEmpty()) {
            return;
        }

        FDPaymentDAO fdPaymentDAO = new FDPaymentDAO();
        for (String jobOrderId : missingJobOrderIds) {
            if (jobOrderId != null && !jobOrderId.trim().isEmpty()) {
                fdPaymentDAO.generateInvoice(jobOrderId.trim());
            }
        }
    }

    // Get all invoices for a specific user
    public List<Payment> getInvoicesByUserId(int userId, String filter, String search) {
        List<Payment> invoices = new ArrayList<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        StringBuilder query = new StringBuilder(
                "SELECT p.*, b.service_type, v.brand_model, v.license_plate, "
                + "CONCAT(u.full_name) as customer_name "
                + "FROM payments p "
                + "JOIN job_orders j ON p.job_order_id = j.job_order_id "
                + "JOIN bookings b ON j.booking_id = b.booking_id "
                + "JOIN vehicles v ON b.vehicle_id = v.vehicle_id "
                + "JOIN users u ON v.user_id = u.user_id "
                + "WHERE u.user_id = ? "
        );

        // Apply filter
        if (filter != null && !filter.isEmpty()) {
            switch (filter) {
                case "unpaid":
                    query.append("AND p.payment_status IN ('Pending', 'Overdue') ");
                    break;
                case "paid":
                    query.append("AND p.payment_status = 'Paid' ");
                    break;
                // "all" shows all invoices
            }
        }

        // Apply search
        if (search != null && !search.trim().isEmpty()) {
            query.append("AND (p.inv_id LIKE ? OR b.service_type LIKE ? OR "
                    + "v.brand_model LIKE ? OR v.license_plate LIKE ?) ");
        }

        query.append("ORDER BY p.gen_date DESC, p.gen_time DESC");

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query.toString());

            int paramIndex = 1;
            pstmt.setInt(paramIndex++, userId);

            if (search != null && !search.trim().isEmpty()) {
                String searchPattern = "%" + search.trim() + "%";
                for (int i = 0; i < 4; i++) {
                    pstmt.setString(paramIndex++, searchPattern);
                }
            }

            rs = pstmt.executeQuery();

            while (rs.next()) {
                Payment payment = extractPaymentFromResultSet(rs);
                invoices.add(payment);
            }

        } catch (SQLException e) {
            e.printStackTrace();
        } finally {
            try {
                if (rs != null) {
                    rs.close();
                }
                if (pstmt != null) {
                    pstmt.close();
                }
            } catch (SQLException e) {
                e.printStackTrace();
            }
        }
        return invoices;
    }

    // Get invoice summary for a user
    public Map<String, Object> getInvoiceSummary(int userId) {
        Map<String, Object> summary = new HashMap<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT "
                + "SUM(CASE WHEN payment_status = 'Paid' THEN total_amount ELSE 0 END) as total_spent, "
                + "SUM(CASE WHEN payment_status IN ('Pending', 'Overdue') THEN total_amount ELSE 0 END) as unpaid_balance, "
                + "COUNT(*) as total_invoices, "
                + "COUNT(CASE WHEN payment_status = 'Paid' THEN 1 END) as paid_count, "
                + "COUNT(CASE WHEN payment_status IN ('Pending', 'Overdue') THEN 1 END) as unpaid_count "
                + "FROM payments p "
                + "JOIN job_orders j ON p.job_order_id = j.job_order_id "
                + "JOIN bookings b ON j.booking_id = b.booking_id "
                + "JOIN vehicles v ON b.vehicle_id = v.vehicle_id "
                + "WHERE v.user_id = ?";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);

            rs = pstmt.executeQuery();

            if (rs.next()) {
                summary.put("totalSpent", rs.getDouble("total_spent"));
                summary.put("unpaidBalance", rs.getDouble("unpaid_balance"));
                summary.put("totalInvoices", rs.getInt("total_invoices"));
                summary.put("paidCount", rs.getInt("paid_count"));
                summary.put("unpaidCount", rs.getInt("unpaid_count"));
            }

        } catch (SQLException e) {
            e.printStackTrace();
        } finally {
            try {
                if (rs != null) {
                    rs.close();
                }
                if (pstmt != null) {
                    pstmt.close();
                }
            } catch (SQLException e) {
                e.printStackTrace();
            }
        }
        return summary;
    }

    // Get last invoice for a user
    public Payment getLastInvoice(int userId) {
        Payment lastInvoice = null;
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT p.*, b.service_type, v.brand_model, v.license_plate, "
                + "CONCAT(u.full_name) as customer_name "
                + "FROM payments p "
                + "JOIN job_orders j ON p.job_order_id = j.job_order_id "
                + "JOIN bookings b ON j.booking_id = b.booking_id "
                + "JOIN vehicles v ON b.vehicle_id = v.vehicle_id "
                + "JOIN users u ON v.user_id = u.user_id "
                + "WHERE u.user_id = ? "
                + "ORDER BY p.gen_date DESC, p.gen_time DESC "
                + "LIMIT 1";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);

            rs = pstmt.executeQuery();

            if (rs.next()) {
                lastInvoice = extractPaymentFromResultSet(rs);
            }

        } catch (SQLException e) {
            e.printStackTrace();
        } finally {
            try {
                if (rs != null) {
                    rs.close();
                }
                if (pstmt != null) {
                    pstmt.close();
                }
            } catch (SQLException e) {
                e.printStackTrace();
            }
        }
        return lastInvoice;
    }

    // Update payment status
    public boolean updatePaymentStatus(String invId, String status, String paymentMethod, String transactionId) {
        Connection conn = null;
        PreparedStatement pstmt = null;
        boolean success = false;

        String query = "UPDATE payments SET payment_status = ?, payment_method = ?, "
                + "transaction_id = ?, payment_date = NOW() WHERE inv_id = ?";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, status);
            pstmt.setString(2, paymentMethod);
            pstmt.setString(3, transactionId);
            pstmt.setString(4, invId);

            int rows = pstmt.executeUpdate();
            success = rows > 0;

        } catch (SQLException e) {
            e.printStackTrace();
        } finally {
            try {
                if (pstmt != null) {
                    pstmt.close();
                }
            } catch (SQLException e) {
                e.printStackTrace();
            }
        }
        return success;
    }

    public boolean updateGatewayPaymentStatus(String invId, String status, String paymentMethod, String transactionId) {
        String normalizedStatus = normalizeGatewayStatus(status);
        boolean markAsPaid = "Paid".equals(normalizedStatus);
        String query = markAsPaid
                ? "UPDATE payments SET payment_status = ?, payment_method = ?, transaction_id = ?, payment_date = NOW() WHERE inv_id = ?"
                : "UPDATE payments SET payment_status = ?, payment_method = ?, transaction_id = ? WHERE inv_id = ?";

        try (Connection conn = DBConnection.getConnection();
                PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setString(1, normalizedStatus);
            pstmt.setString(2, paymentMethod);
            pstmt.setString(3, transactionId);
            pstmt.setString(4, invId);
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    // Get invoice by ID
    public Payment getInvoiceById(String invId, int userId) {
        Payment payment = null;
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT p.*, b.service_type, v.brand_model, v.license_plate, "
                + "CONCAT(u.full_name) as customer_name "
                + "FROM payments p "
                + "JOIN job_orders j ON p.job_order_id = j.job_order_id "
                + "JOIN bookings b ON j.booking_id = b.booking_id "
                + "JOIN vehicles v ON b.vehicle_id = v.vehicle_id "
                + "JOIN users u ON v.user_id = u.user_id "
                + "WHERE p.inv_id = ? AND u.user_id = ?";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, invId);
            pstmt.setInt(2, userId);

            rs = pstmt.executeQuery();

            if (rs.next()) {
                payment = extractPaymentFromResultSet(rs);
            }

        } catch (SQLException e) {
            e.printStackTrace();
        } finally {
            try {
                if (rs != null) {
                    rs.close();
                }
                if (pstmt != null) {
                    pstmt.close();
                }
            } catch (SQLException e) {
                e.printStackTrace();
            }
        }
        return payment;
    }

    // Helper method to extract payment data
    private Payment extractPaymentFromResultSet(ResultSet rs) throws SQLException {
        Payment payment = new Payment();
        payment.setInvId(rs.getString("inv_id"));
        payment.setJobOrderId(rs.getString("job_order_id"));
        payment.setTotalAmount(rs.getDouble("total_amount"));
        payment.setPaymentStatus(rs.getString("payment_status"));
        payment.setGenDate(rs.getDate("gen_date"));
        payment.setGenTime(rs.getTime("gen_time"));
        payment.setPaymentDate(rs.getDate("payment_date"));
        payment.setPaymentMethod(rs.getString("payment_method"));
        payment.setTransactionId(rs.getString("transaction_id"));
        payment.setServiceType(rs.getString("service_type"));
        payment.setVehicleInfo(rs.getString("brand_model") + " (" + rs.getString("license_plate") + ")");
        payment.setCustomerName(rs.getString("customer_name"));
        return payment;
    }

    private String normalizeGatewayStatus(String status) {
        if (status == null) {
            return "Pending";
        }

        String trimmed = status.trim();
        if ("Paid".equalsIgnoreCase(trimmed) || "1".equals(trimmed)) {
            return "Paid";
        }
        if ("Pending".equalsIgnoreCase(trimmed) || "2".equals(trimmed)) {
            return "Pending";
        }
        return "Pending";
    }
}
