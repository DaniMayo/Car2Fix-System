package dao;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Time;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import util.DBConnection;

public class JobOrderDAO {

    private static final String DEFAULT_NEW_JOB_STATUS = "Unassigned";

    public boolean createJobOrderFromBooking(String bookingId) {
        try (Connection conn = DBConnection.getConnection()) {
            return ensureJobOrderForBooking(conn, bookingId) != null;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public String ensureJobOrderForBooking(Connection conn, String bookingId) throws SQLException {
        String existingJobId = getJobOrderIdByBooking(conn, bookingId);
        if (existingJobId != null && !existingJobId.trim().isEmpty()) {
            return existingJobId;
        }

        String insertSql = "INSERT INTO job_orders (job_order_id, booking_id, status) VALUES (?, ?, ?)";
        String newId = generateNextJobOrderId(conn);
        try (PreparedStatement insertPs = conn.prepareStatement(insertSql)) {
            insertPs.setString(1, newId);
            insertPs.setString(2, bookingId);
            insertPs.setString(3, DEFAULT_NEW_JOB_STATUS);
            insertPs.executeUpdate();
        }
        return newId;
    }

    public boolean syncJobOrderWithBooking(Connection conn, String bookingId, String bookingStatus,
            Date scheduledDate, Time scheduledTime) throws SQLException {
        if (bookingId == null || bookingId.trim().isEmpty() || bookingStatus == null || bookingStatus.trim().isEmpty()) {
            return false;
        }

        String normalizedStatus = bookingStatus.trim();
        String existingJobId = getJobOrderIdByBooking(conn, bookingId);
        String currentJobStatus = existingJobId != null ? getJobOrderStatus(conn, existingJobId) : null;

        if ("Confirmed".equals(normalizedStatus)) {
            String jobId = existingJobId != null ? existingJobId : ensureJobOrderForBooking(conn, bookingId);
            if (currentJobStatus == null || "Pending".equals(currentJobStatus) || "Unassigned".equals(currentJobStatus)) {
                updateJobOrderStatus(conn, jobId, DEFAULT_NEW_JOB_STATUS, scheduledDate, scheduledTime);
            }
            return true;
        }

        if ("In Progress".equals(normalizedStatus)) {
            String jobId = existingJobId != null ? existingJobId : ensureJobOrderForBooking(conn, bookingId);
            if (!"Completed".equals(currentJobStatus) && !"Cancelled".equals(currentJobStatus)) {
                updateJobOrderStatus(conn, jobId, "In Progress", scheduledDate, scheduledTime);
            }
            return true;
        }

        if ("Completed".equals(normalizedStatus)) {
            String jobId = existingJobId != null ? existingJobId : ensureJobOrderForBooking(conn, bookingId);
            updateJobOrderStatus(conn, jobId, "Completed", scheduledDate, scheduledTime);
            return true;
        }

        if (("Cancelled".equals(normalizedStatus) || "Rejected".equals(normalizedStatus)) && existingJobId != null) {
            if (!"Completed".equals(currentJobStatus)) {
                updateJobOrderStatus(conn, existingJobId, "Cancelled", scheduledDate, scheduledTime);
            }
            return true;
        }

        if ("Pending".equals(normalizedStatus) && existingJobId != null
                && currentJobStatus != null
                && !"Completed".equals(currentJobStatus)
                && !"Cancelled".equals(currentJobStatus)) {
            updateJobOrderStatus(conn, existingJobId, "Pending", scheduledDate, scheduledTime);
            return true;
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
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            String sql = "UPDATE job_orders SET status = 'In Progress', "
                    + "start_date = COALESCE(start_date, CURDATE()), "
                    + "start_time = COALESCE(start_time, CURTIME()) "
                    + "WHERE job_order_id = ?";
            int rowsUpdated;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setString(1, jobOrderId);
                rowsUpdated = ps.executeUpdate();
            }

            if (rowsUpdated <= 0) {
                conn.rollback();
                return false;
            }

            syncBookingStatus(conn, jobOrderId, "In Progress");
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

            Date effectiveStartDate = startDate;
            Time effectiveStartTime = startTime;
            if (("In Progress".equals(status) || "Completed".equals(status))
                    && (effectiveStartDate == null || effectiveStartTime == null)) {
                java.util.Date now = new java.util.Date();
                if (effectiveStartDate == null) {
                    effectiveStartDate = new Date(now.getTime());
                }
                if (effectiveStartTime == null) {
                    effectiveStartTime = new Time(now.getTime());
                }
            }

            StringBuilder sql = new StringBuilder("UPDATE job_orders SET mechanic_id = ?, status = ?, start_date = ?, start_time = ?, "
                    + "labor_cost = ?, service_notes = ?");
            if ("Completed".equals(status)) {
                sql.append(", completed_at = COALESCE(completed_at, NOW())");
            }
            sql.append(" WHERE job_order_id = ?");
            try (PreparedStatement ps = conn.prepareStatement(sql.toString())) {
                if (mechanicId != null) {
                    ps.setInt(1, mechanicId);
                } else {
                    ps.setNull(1, java.sql.Types.INTEGER);
                }
                ps.setString(2, status);
                ps.setDate(3, effectiveStartDate);
                ps.setTime(4, effectiveStartTime);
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
            } else if ("Completed".equals(status)) {
                sql.append(", completed_at = COALESCE(completed_at, NOW()), ")
                        .append("start_date = COALESCE(start_date, CURDATE()), start_time = COALESCE(start_time, CURTIME())");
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

    public boolean updatePartQuantityOnJob(String jobOrderId, String partId, int newQuantity) {
        if (newQuantity <= 0) {
            return false;
        }

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            int currentQty = 0;
            String findSql = "SELECT qty_used FROM job_order_parts WHERE job_order_id = ? AND part_id = ?";
            try (PreparedStatement ps = conn.prepareStatement(findSql)) {
                ps.setString(1, jobOrderId);
                ps.setString(2, partId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) {
                        conn.rollback();
                        return false;
                    }
                    currentQty = rs.getInt("qty_used");
                }
            }

            int delta = newQuantity - currentQty;
            if (delta > 0) {
                String stockSql = "SELECT quantity_on_hand FROM parts WHERE part_id = ?";
                try (PreparedStatement ps = conn.prepareStatement(stockSql)) {
                    ps.setString(1, partId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next() || rs.getInt("quantity_on_hand") < delta) {
                            conn.rollback();
                            return false;
                        }
                    }
                }
            }

            String updateJobPartSql = "UPDATE job_order_parts SET qty_used = ? WHERE job_order_id = ? AND part_id = ?";
            try (PreparedStatement ps = conn.prepareStatement(updateJobPartSql)) {
                ps.setInt(1, newQuantity);
                ps.setString(2, jobOrderId);
                ps.setString(3, partId);
                ps.executeUpdate();
            }

            if (delta != 0) {
                String stockAdjustSql = "UPDATE parts SET quantity_on_hand = quantity_on_hand - ? WHERE part_id = ?";
                try (PreparedStatement ps = conn.prepareStatement(stockAdjustSql)) {
                    ps.setInt(1, delta);
                    ps.setString(2, partId);
                    ps.executeUpdate();
                }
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
                    + "completed_at = COALESCE(completed_at, NOW()), "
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

    public Map<String, List<Map<String, Object>>> getJobMessagesByJobIds(List<String> jobOrderIds) {
        Map<String, List<Map<String, Object>>> messagesByJob = initializeGroupedMap(jobOrderIds);
        if (jobOrderIds == null || jobOrderIds.isEmpty()) {
            return messagesByJob;
        }

        String sql = "SELECT m.job_order_id, m.message_id, m.message_type, m.message_text, m.created_at, "
                + "u.user_id AS sender_user_id, u.full_name AS sender_name, r.role_name AS sender_role "
                + "FROM job_order_messages m "
                + "JOIN users u ON u.user_id = m.sender_user_id "
                + "LEFT JOIN roles r ON r.role_id = u.role_id "
                + "WHERE m.job_order_id IN (" + buildPlaceholders(jobOrderIds.size()) + ") "
                + "ORDER BY m.job_order_id ASC, m.created_at DESC, m.message_id DESC";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            bindJobOrderIds(ps, jobOrderIds);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    String jobOrderId = rs.getString("job_order_id");
                    List<Map<String, Object>> rows = messagesByJob.get(jobOrderId);
                    if (rows == null) {
                        rows = new ArrayList<>();
                        messagesByJob.put(jobOrderId, rows);
                    }

                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("message_id", rs.getInt("message_id"));
                    row.put("message_type", rs.getString("message_type"));
                    row.put("message_text", rs.getString("message_text"));
                    row.put("created_at", rs.getTimestamp("created_at"));
                    row.put("sender_user_id", rs.getInt("sender_user_id"));
                    row.put("sender_name", rs.getString("sender_name"));
                    row.put("sender_role", rs.getString("sender_role"));
                    rows.add(row);
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return messagesByJob;
    }

    public Map<String, List<Map<String, Object>>> getPartRequestsByJobIds(List<String> jobOrderIds) {
        Map<String, List<Map<String, Object>>> requestsByJob = initializeGroupedMap(jobOrderIds);
        if (jobOrderIds == null || jobOrderIds.isEmpty()) {
            return requestsByJob;
        }

        String sql = "SELECT pr.job_order_id, pr.request_id, pr.part_name, pr.category, pr.quantity_requested, pr.request_reason, "
                + "pr.status, pr.requested_at, pr.reviewed_at, pr.review_notes, "
                + "requester.full_name AS requested_by_name, reviewer.full_name AS reviewed_by_name "
                + "FROM part_requests pr "
                + "JOIN users requester ON requester.user_id = pr.requested_by "
                + "LEFT JOIN users reviewer ON reviewer.user_id = pr.reviewed_by "
                + "WHERE pr.job_order_id IN (" + buildPlaceholders(jobOrderIds.size()) + ") "
                + "ORDER BY pr.job_order_id ASC, pr.requested_at DESC, pr.request_id DESC";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            bindJobOrderIds(ps, jobOrderIds);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    String jobOrderId = rs.getString("job_order_id");
                    List<Map<String, Object>> rows = requestsByJob.get(jobOrderId);
                    if (rows == null) {
                        rows = new ArrayList<>();
                        requestsByJob.put(jobOrderId, rows);
                    }

                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("request_id", rs.getInt("request_id"));
                    row.put("part_name", rs.getString("part_name"));
                    row.put("category", rs.getString("category"));
                    row.put("quantity_requested", rs.getInt("quantity_requested"));
                    row.put("request_reason", rs.getString("request_reason"));
                    row.put("status", rs.getString("status"));
                    row.put("requested_at", rs.getTimestamp("requested_at"));
                    row.put("reviewed_at", rs.getTimestamp("reviewed_at"));
                    row.put("review_notes", rs.getString("review_notes"));
                    row.put("requested_by_name", rs.getString("requested_by_name"));
                    row.put("reviewed_by_name", rs.getString("reviewed_by_name"));
                    rows.add(row);
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return requestsByJob;
    }

    public Map<String, Map<String, Integer>> getCommunicationCountsByJobIds(List<String> jobOrderIds) {
        Map<String, Map<String, Integer>> countsByJob = new LinkedHashMap<>();
        if (jobOrderIds == null || jobOrderIds.isEmpty()) {
            return countsByJob;
        }

        for (String jobOrderId : jobOrderIds) {
            countsByJob.put(jobOrderId, createEmptyCommunicationCounts());
        }

        String messageSql = "SELECT m.job_order_id, "
                + "COUNT(*) AS total_messages, "
                + "SUM(CASE WHEN UPPER(COALESCE(m.message_type, '')) = 'ISSUE' THEN 1 ELSE 0 END) AS issue_messages "
                + "FROM job_order_messages m "
                + "WHERE m.job_order_id IN (" + buildPlaceholders(jobOrderIds.size()) + ") "
                + "GROUP BY m.job_order_id";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(messageSql)) {
            bindJobOrderIds(ps, jobOrderIds);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Integer> row = countsByJob.get(rs.getString("job_order_id"));
                    if (row == null) {
                        row = createEmptyCommunicationCounts();
                        countsByJob.put(rs.getString("job_order_id"), row);
                    }
                    row.put("messageCount", rs.getInt("total_messages"));
                    row.put("issueCount", rs.getInt("issue_messages"));
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        String requestSql = "SELECT pr.job_order_id, "
                + "COUNT(*) AS total_requests, "
                + "SUM(CASE WHEN UPPER(COALESCE(pr.status, 'PENDING')) IN ('PENDING', 'OPEN', 'REQUESTED') THEN 1 ELSE 0 END) AS pending_requests "
                + "FROM part_requests pr "
                + "WHERE pr.job_order_id IN (" + buildPlaceholders(jobOrderIds.size()) + ") "
                + "GROUP BY pr.job_order_id";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(requestSql)) {
            bindJobOrderIds(ps, jobOrderIds);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Integer> row = countsByJob.get(rs.getString("job_order_id"));
                    if (row == null) {
                        row = createEmptyCommunicationCounts();
                        countsByJob.put(rs.getString("job_order_id"), row);
                    }
                    row.put("partRequestCount", rs.getInt("total_requests"));
                    row.put("pendingPartRequestCount", rs.getInt("pending_requests"));
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return countsByJob;
    }

    private void syncBookingStatus(Connection conn, String jobOrderId, String jobStatus) throws SQLException {
        String bookingStatus;
        switch (jobStatus) {
            case "Pending":
            case "Assigned":
            case "Unassigned":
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

    private String getJobOrderIdByBooking(Connection conn, String bookingId) throws SQLException {
        String sql = "SELECT job_order_id FROM job_orders WHERE booking_id = ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return rs.getString("job_order_id");
                }
            }
        }
        return null;
    }

    private String getJobOrderStatus(Connection conn, String jobOrderId) throws SQLException {
        String sql = "SELECT status FROM job_orders WHERE job_order_id = ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, jobOrderId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return rs.getString("status");
                }
            }
        }
        return null;
    }

    private void updateJobOrderStatus(Connection conn, String jobOrderId, String status,
            Date scheduledDate, Time scheduledTime) throws SQLException {
        StringBuilder sql = new StringBuilder("UPDATE job_orders SET status = ?");

        if ("In Progress".equals(status)) {
            sql.append(", start_date = COALESCE(start_date, ?), start_time = COALESCE(start_time, ?)");
        } else if ("Completed".equals(status)) {
            sql.append(", completed_at = COALESCE(completed_at, NOW())");
            sql.append(", start_date = COALESCE(start_date, ?), start_time = COALESCE(start_time, ?)");
        }

        sql.append(" WHERE job_order_id = ?");

        try (PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            int index = 1;
            ps.setString(index++, status);

            if ("In Progress".equals(status) || "Completed".equals(status)) {
                if (scheduledDate != null) {
                    ps.setDate(index++, scheduledDate);
                } else {
                    ps.setDate(index++, new Date(System.currentTimeMillis()));
                }

                if (scheduledTime != null) {
                    ps.setTime(index++, scheduledTime);
                } else {
                    ps.setTime(index++, new Time(System.currentTimeMillis()));
                }
            }

            ps.setString(index, jobOrderId);
            ps.executeUpdate();
        }
    }

    private Map<String, List<Map<String, Object>>> initializeGroupedMap(List<String> jobOrderIds) {
        Map<String, List<Map<String, Object>>> grouped = new LinkedHashMap<>();
        if (jobOrderIds == null) {
            return grouped;
        }

        for (String jobOrderId : jobOrderIds) {
            grouped.put(jobOrderId, new ArrayList<Map<String, Object>>());
        }
        return grouped;
    }

    private Map<String, Integer> createEmptyCommunicationCounts() {
        Map<String, Integer> row = new LinkedHashMap<>();
        row.put("messageCount", 0);
        row.put("issueCount", 0);
        row.put("partRequestCount", 0);
        row.put("pendingPartRequestCount", 0);
        return row;
    }

    private void bindJobOrderIds(PreparedStatement ps, List<String> jobOrderIds) throws SQLException {
        for (int i = 0; i < jobOrderIds.size(); i++) {
            ps.setString(i + 1, jobOrderIds.get(i));
        }
    }

    private String buildPlaceholders(int size) {
        StringBuilder builder = new StringBuilder();
        for (int i = 0; i < size; i++) {
            if (i > 0) {
                builder.append(", ");
            }
            builder.append("?");
        }
        return builder.toString();
    }
}
