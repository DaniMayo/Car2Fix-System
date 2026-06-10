/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/JSP_Servlet/Servlet.java to edit this template
 */
package dao;

import model.Payment;
import util.DBConnection;
import java.sql.*;
import java.math.BigDecimal;

public class FDPaymentDAO {

    public boolean hasInvoice(String jobOrderId) {
        String sql = "SELECT COUNT(*) FROM payments WHERE job_order_id = ?";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, jobOrderId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() && rs.getInt(1) > 0;
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    // Generate Invoice after Job Completion
    public boolean generateInvoice(String jobOrderId) {
        if (hasInvoice(jobOrderId)) {
            return true;
        }
        String sql = "INSERT INTO payments (inv_id, job_order_id, total_amount, payment_status, gen_date, gen_time) " +
                     "SELECT ?, j.job_order_id, " +
                     "(COALESCE(j.labor_cost, 0) + COALESCE(SUM(p.unit_price * jop.qty_used), 0)) as total, " +
                     "'Pending', CURDATE(), CURTIME() " +
                     "FROM job_orders j " +
                     "LEFT JOIN job_order_parts jop ON j.job_order_id = jop.job_order_id " +
                     "LEFT JOIN parts p ON jop.part_id = p.part_id " +
                     "WHERE j.job_order_id = ? " +
                     "GROUP BY j.job_order_id";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            
            String invId = "INV-" + System.currentTimeMillis();
            ps.setString(1, invId);
            ps.setString(2, jobOrderId);
            
            return ps.executeUpdate() > 0;
        } catch (SQLException e) { e.printStackTrace(); }
        return false;
    }

    // Mark Payment as Paid
    public boolean markAsPaid(String invId, String method, String transId) {
        String sql = "UPDATE payments SET payment_status = 'Paid', payment_date = NOW(), payment_method = ?, transaction_id = ? WHERE inv_id = ?";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, method);
            ps.setString(2, transId);
            ps.setString(3, invId);
            return ps.executeUpdate() > 0;
        } catch (SQLException e) { e.printStackTrace(); }
        return false;
    }
}
