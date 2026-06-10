package dao;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Time;
import util.DBConnection;

public class JobOrderDAO {

    public boolean createJobOrderFromBooking(String bookingId) {
        String checkSql = "SELECT job_order_id FROM job_orders WHERE booking_id = ?";
        String insertSql = "INSERT INTO job_orders (job_order_id, booking_id, status) VALUES (?, ?, 'Assigned')";

        try (Connection conn = DBConnection.getConnection()) {
            try (PreparedStatement checkPs = conn.prepareStatement(checkSql)) {
                checkPs.setString(1, bookingId);
                try (ResultSet rs = checkPs.executeQuery()) {
                    if (rs.next()) {
                        return true;
                    }
                }
            }

            try (PreparedStatement insertPs = conn.prepareStatement(insertSql)) {
                String newId = generateNextJobOrderId(conn);
                insertPs.setString(1, newId);
                insertPs.setString(2, bookingId);
                return insertPs.executeUpdate() > 0;
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    private String generateNextJobOrderId(Connection conn) throws SQLException {
        String sql = "SELECT job_order_id FROM job_orders WHERE job_order_id LIKE 'JO-%' "
                + "ORDER BY CAST(SUBSTRING(job_order_id, 4) AS UNSIGNED) DESC LIMIT 1";
        try (PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            int nextNumber = 1;
            if (rs.next()) {
                String lastId = rs.getString("job_order_id");
                if (lastId != null && lastId.startsWith("JO-")) {
                    nextNumber = Integer.parseInt(lastId.substring(3)) + 1;
                }
            }
            return String.format("JO-%04d", nextNumber);
        }
    }

    public boolean startJob(String jobOrderId) {
        String sql = "UPDATE job_orders SET status = 'In Progress', "
                + "start_date = COALESCE(start_date, CURDATE()), "
                + "start_time = COALESCE(start_time, CURTIME()) "
                + "WHERE job_order_id = ?";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, jobOrderId);
            return ps.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public boolean assignMechanic(String jobOrderId, int mechanicId) {
        String sql = "UPDATE job_orders SET mechanic_id = ? WHERE job_order_id = ?";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, mechanicId);
            ps.setString(2, jobOrderId);
            return ps.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public boolean saveJobOrder(String jobOrderId, Integer mechanicId, String status,
            Date startDate, Time startTime, BigDecimal laborCost, String serviceNotes) {
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            String sql = "UPDATE job_orders SET mechanic_id = ?, status = ?, start_date = ?, start_time = ?, "
                    + "labor_cost = ?, service_notes = ? WHERE job_order_id = ?";
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                if (mechanicId != null) {
                    ps.setInt(1, mechanicId);
                } else {
                    ps.setNull(1, java.sql.Types.INTEGER);
                }
                ps.setString(2, status);
                ps.setDate(3, startDate);
                ps.setTime(4, startTime);
                ps.setBigDecimal(5, laborCost);
                ps.setString(6, serviceNotes);
                ps.setString(7, jobOrderId);
                ps.executeUpdate();
            }

            syncBookingStatus(conn, jobOrderId, status);
            conn.commit();
            return true;
        } catch (SQLException e) {
            if (conn != null) {
                try {
                    conn.rollback();
                } catch (SQLException ex) {
                    ex.printStackTrace();
                }
            }
            e.printStackTrace();
        } finally {
            if (conn != null) {
                try {
                    conn.setAutoCommit(true);
                    conn.close();
                } catch (SQLException e) {
                    e.printStackTrace();
                }
            }
        }
        return false;
    }

    public boolean updateJobStatus(String jobOrderId, String status) {
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            StringBuilder sql = new StringBuilder("UPDATE job_orders SET status = ?");
            if ("In Progress".equals(status)) {
                sql.append(", start_date = COALESCE(start_date, CURDATE()), start_time = COALESCE(start_time, CURTIME())");
            }
            sql.append(" WHERE job_order_id = ?");

            try (PreparedStatement ps = conn.prepareStatement(sql.toString())) {
                ps.setString(1, status);
                ps.setString(2, jobOrderId);
                ps.executeUpdate();
            }

            syncBookingStatus(conn, jobOrderId, status);
            conn.commit();
            return true;
        } catch (SQLException e) {
            if (conn != null) {
                try {
                    conn.rollback();
                } catch (SQLException ex) {
                    ex.printStackTrace();
                }
            }
            e.printStackTrace();
        } finally {
            if (conn != null) {
                try {
                    conn.setAutoCommit(true);
                    conn.close();
                } catch (SQLException e) {
                    e.printStackTrace();
                }
            }
        }
        return false;
    }

    public boolean addPartToJob(String jobOrderId, String partId, int quantity) {
        if (quantity <= 0) {
            return false;
        }

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            int qtyOnHand = 0;
            String stockSql = "SELECT quantity_on_hand FROM parts WHERE part_id = ?";
            try (PreparedStatement ps = conn.prepareStatement(stockSql)) {
                ps.setString(1, partId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) {
                        conn.rollback();
                        return false;
                    }
                    qtyOnHand = rs.getInt("quantity_on_hand");
                }
            }

            if (qtyOnHand < quantity) {
                conn.rollback();
                return false;
            }

            String existingSql = "SELECT qty_used FROM job_order_parts WHERE job_order_id = ? AND part_id = ?";
            boolean partExists = false;
            int existingQty = 0;
            try (PreparedStatement ps = conn.prepareStatement(existingSql)) {
                ps.setString(1, jobOrderId);
                ps.setString(2, partId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        partExists = true;
                        existingQty = rs.getInt("qty_used");
                    }
                }
            }

            if (partExists) {
                String updatePartSql = "UPDATE job_order_parts SET qty_used = ? WHERE job_order_id = ? AND part_id = ?";
                try (PreparedStatement ps = conn.prepareStatement(updatePartSql)) {
                    ps.setInt(1, existingQty + quantity);
                    ps.setString(2, jobOrderId);
                    ps.setString(3, partId);
                    ps.executeUpdate();
                }
            } else {
                String insertPartSql = "INSERT INTO job_order_parts (job_order_id, part_id, qty_used) VALUES (?, ?, ?)";
                try (PreparedStatement ps = conn.prepareStatement(insertPartSql)) {
                    ps.setString(1, jobOrderId);
                    ps.setString(2, partId);
                    ps.setInt(3, quantity);
                    ps.executeUpdate();
                }
            }

            String updateStockSql = "UPDATE parts SET quantity_on_hand = quantity_on_hand - ? WHERE part_id = ?";
            try (PreparedStatement ps = conn.prepareStatement(updateStockSql)) {
                ps.setInt(1, quantity);
                ps.setString(2, partId);
                ps.executeUpdate();
            }

            conn.commit();
            return true;
        } catch (SQLException e) {
            if (conn != null) {
                try {
                    conn.rollback();
                } catch (SQLException ex) {
                    ex.printStackTrace();
                }
            }
            e.printStackTrace();
        } finally {
            if (conn != null) {
                try {
                    conn.setAutoCommit(true);
                    conn.close();
                } catch (SQLException e) {
                    e.printStackTrace();
                }
            }
        }
        return false;
    }

    public boolean removePartFromJob(String jobOrderId, String partId) {
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            int usedQty = 0;
            String findSql = "SELECT qty_used FROM job_order_parts WHERE job_order_id = ? AND part_id = ?";
            try (PreparedStatement ps = conn.prepareStatement(findSql)) {
                ps.setString(1, jobOrderId);
                ps.setString(2, partId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) {
                        conn.rollback();
                        return false;
                    }
                    usedQty = rs.getInt("qty_used");
                }
            }

            String deleteSql = "DELETE FROM job_order_parts WHERE job_order_id = ? AND part_id = ?";
            try (PreparedStatement ps = conn.prepareStatement(deleteSql)) {
                ps.setString(1, jobOrderId);
                ps.setString(2, partId);
                ps.executeUpdate();
            }

            String restoreSql = "UPDATE parts SET quantity_on_hand = quantity_on_hand + ? WHERE part_id = ?";
            try (PreparedStatement ps = conn.prepareStatement(restoreSql)) {
                ps.setInt(1, usedQty);
                ps.setString(2, partId);
                ps.executeUpdate();
            }

            conn.commit();
            return true;
        } catch (SQLException e) {
            if (conn != null) {
                try {
                    conn.rollback();
                } catch (SQLException ex) {
                    ex.printStackTrace();
                }
            }
            e.printStackTrace();
        } finally {
            if (conn != null) {
                try {
                    conn.setAutoCommit(true);
                    conn.close();
                } catch (SQLException e) {
                    e.printStackTrace();
                }
            }
        }
        return false;
    }

    public boolean completeJob(String jobOrderId, BigDecimal laborCost, String notes) {
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            String updateJob = "UPDATE job_orders SET status = 'Completed', labor_cost = ?, service_notes = ?, "
                    + "start_date = COALESCE(start_date, CURDATE()), start_time = COALESCE(start_time, CURTIME()) "
                    + "WHERE job_order_id = ?";
            try (PreparedStatement ps = conn.prepareStatement(updateJob)) {
                ps.setBigDecimal(1, laborCost);
                ps.setString(2, notes);
                ps.setString(3, jobOrderId);
                ps.executeUpdate();
            }

            syncBookingStatus(conn, jobOrderId, "Completed");
            conn.commit();
            return true;
        } catch (SQLException e) {
            if (conn != null) {
                try {
                    conn.rollback();
                } catch (SQLException ex) {
                    ex.printStackTrace();
                }
            }
            e.printStackTrace();
        } finally {
            if (conn != null) {
                try {
                    conn.setAutoCommit(true);
                    conn.close();
                } catch (SQLException e) {
                    e.printStackTrace();
                }
            }
        }
        return false;
    }

    private void syncBookingStatus(Connection conn, String jobOrderId, String jobStatus) throws SQLException {
        String bookingStatus;
        switch (jobStatus) {
            case "Assigned":
                bookingStatus = "Confirmed";
                break;
            case "In Progress":
            case "Awaiting Parts":
            case "Quality Check":
                bookingStatus = "In Progress";
                break;
            case "Completed":
                bookingStatus = "Completed";
                break;
            case "Cancelled":
                bookingStatus = "Cancelled";
                break;
            default:
                bookingStatus = "Confirmed";
                break;
        }

        StringBuilder updateBooking = new StringBuilder("UPDATE bookings b JOIN job_orders j ON b.booking_id = j.booking_id "
                + "SET b.status = ?");
        if ("Completed".equals(bookingStatus)) {
            updateBooking.append(", b.completed_at = NOW()");
        }
        updateBooking.append(" WHERE j.job_order_id = ?");

        try (PreparedStatement ps = conn.prepareStatement(updateBooking.toString())) {
            ps.setString(1, bookingStatus);
            ps.setString(2, jobOrderId);
            ps.executeUpdate();
        }
    }
}
