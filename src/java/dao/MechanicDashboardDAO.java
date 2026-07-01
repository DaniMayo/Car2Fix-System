package dao;

import util.DBConnection;
import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Time;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class MechanicDashboardDAO {

    public Map<String, Integer> getQuickStats(int mechanicId) {
        Map<String, Integer> stats = new HashMap<>();
        stats.put("assignedToday", 0);
        stats.put("inProgress", 0);
        stats.put("completedToday", 0);
        stats.put("awaitingParts", 0);

        String sql = "SELECT "
                + "SUM(CASE WHEN b.requested_date = CURDATE() THEN 1 ELSE 0 END) AS assigned_today, "
                + "SUM(CASE WHEN j.status = 'In Progress' THEN 1 ELSE 0 END) AS in_progress_count, "
                + "SUM(CASE WHEN j.completed_at IS NOT NULL AND DATE(j.completed_at) = CURDATE() THEN 1 ELSE 0 END) AS completed_today, "
                + "SUM(CASE WHEN j.status = 'Awaiting Parts' THEN 1 ELSE 0 END) AS awaiting_parts_count "
                + "FROM job_orders j "
                + "JOIN bookings b ON b.booking_id = j.booking_id "
                + "WHERE j.mechanic_id = ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, mechanicId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    stats.put("assignedToday", rs.getInt("assigned_today"));
                    stats.put("inProgress", rs.getInt("in_progress_count"));
                    stats.put("completedToday", rs.getInt("completed_today"));
                    stats.put("awaitingParts", rs.getInt("awaiting_parts_count"));
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return stats;
    }

    public Map<String, Integer> getPerformanceSummary(int mechanicId) {
        Map<String, Integer> summary = new HashMap<>();
        summary.put("completedThisWeek", 0);
        summary.put("completedThisMonth", 0);

        String sql = "SELECT "
                + "SUM(CASE WHEN j.completed_at IS NOT NULL AND YEARWEEK(j.completed_at, 1) = YEARWEEK(CURDATE(), 1) THEN 1 ELSE 0 END) AS completed_week, "
                + "SUM(CASE WHEN j.completed_at IS NOT NULL AND YEAR(j.completed_at) = YEAR(CURDATE()) AND MONTH(j.completed_at) = MONTH(CURDATE()) THEN 1 ELSE 0 END) AS completed_month "
                + "FROM job_orders j "
                + "JOIN bookings b ON b.booking_id = j.booking_id "
                + "WHERE j.mechanic_id = ? AND j.status = 'Completed'";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, mechanicId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    summary.put("completedThisWeek", rs.getInt("completed_week"));
                    summary.put("completedThisMonth", rs.getInt("completed_month"));
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return summary;
    }

    public List<Map<String, Object>> getTodaysAssignedJobs(int mechanicId) {
        String sql = "SELECT j.job_order_id, j.booking_id, j.status, j.start_date, j.start_time, "
                + "u.full_name AS customer_name, u.phone_number, "
                + "v.vehicle_id, v.license_plate, v.brand_model, "
                + "b.service_type, b.requested_date, b.requested_time, b.notes AS customer_notes, b.staff_notes, b.workshop_notes "
                + "FROM job_orders j "
                + "JOIN bookings b ON b.booking_id = j.booking_id "
                + "JOIN vehicles v ON v.vehicle_id = b.vehicle_id "
                + "JOIN users u ON u.user_id = v.user_id "
                + "WHERE j.mechanic_id = ? AND b.requested_date = CURDATE() "
                + "ORDER BY b.requested_time ASC, j.job_order_id ASC";
        return getJobList(sql, mechanicId, null, null);
    }

    public List<Map<String, Object>> getMyJobs(int mechanicId, String statusFilter, String search) {
        String sql = "SELECT j.job_order_id, j.booking_id, j.status, j.start_date, j.start_time, j.completed_at, j.labor_cost, "
                + "u.full_name AS customer_name, u.phone_number, "
                + "v.vehicle_id, v.license_plate, v.brand_model, v.year_manufactured, v.color, "
                + "b.service_type, b.requested_date, b.requested_time, b.booked_at, "
                + "b.notes AS customer_notes, b.staff_notes "
                + "FROM job_orders j "
                + "JOIN bookings b ON b.booking_id = j.booking_id "
                + "JOIN vehicles v ON v.vehicle_id = b.vehicle_id "
                + "JOIN users u ON u.user_id = v.user_id "
                + "WHERE j.mechanic_id = ? "
                + "AND (? IS NULL OR ? = '' "
                + "OR (? = 'Assigned' AND (j.status = 'Assigned' OR j.status = 'Pending')) "
                + "OR j.status = ?) "
                + "AND (? IS NULL OR ? = '' OR j.job_order_id LIKE CONCAT('%', ?, '%') "
                + "OR j.booking_id LIKE CONCAT('%', ?, '%') OR u.full_name LIKE CONCAT('%', ?, '%')) "
                + "ORDER BY FIELD(j.status, 'In Progress', 'Assigned', 'Awaiting Parts', 'Quality Check', 'Completed'), "
                + "b.requested_date DESC, b.requested_time DESC";

        List<Map<String, Object>> jobs = new ArrayList<>();
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, mechanicId);
            ps.setString(2, statusFilter);
            ps.setString(3, statusFilter);
            ps.setString(4, statusFilter);
            ps.setString(5, statusFilter);
            ps.setString(6, search);
            ps.setString(7, search);
            ps.setString(8, search);
            ps.setString(9, search);
            ps.setString(10, search);

            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    jobs.add(mapJobRow(rs));
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return jobs;
    }

    public List<Map<String, Object>> getDailySchedule(int mechanicId) {
        String sql = "SELECT j.job_order_id, j.status, v.license_plate, v.brand_model, b.service_type, b.requested_time "
                + "FROM job_orders j "
                + "JOIN bookings b ON b.booking_id = j.booking_id "
                + "JOIN vehicles v ON v.vehicle_id = b.vehicle_id "
                + "WHERE j.mechanic_id = ? AND b.requested_date = CURDATE() "
                + "ORDER BY b.requested_time ASC, j.job_order_id ASC";

        List<Map<String, Object>> items = new ArrayList<>();
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, mechanicId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("job_order_id", rs.getString("job_order_id"));
                    row.put("status", normalizeStatus(rs.getString("status")));
                    row.put("license_plate", rs.getString("license_plate"));
                    row.put("brand_model", rs.getString("brand_model"));
                    row.put("service_type", rs.getString("service_type"));
                    row.put("requested_time", formatTime(rs.getTime("requested_time")));
                    items.add(row);
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return items;
    }

    public Map<String, Object> getJobDetail(int mechanicId, String jobOrderId) {
        String sql = "SELECT j.job_order_id, j.booking_id, j.mechanic_id, j.status, j.start_date, j.start_time, j.completed_at, j.labor_cost, j.service_notes, "
                + "u.full_name AS customer_name, u.phone_number, "
                + "v.vehicle_id, v.license_plate, v.brand_model, v.year_manufactured, v.color, "
                + "b.service_type, b.requested_date, b.requested_time, b.booked_at, st.base_price AS estimated_labor_cost, "
                + "b.notes AS customer_notes, b.staff_notes "
                + "FROM job_orders j "
                + "JOIN bookings b ON b.booking_id = j.booking_id "
                + "LEFT JOIN service_types st ON st.service_id = b.service_type_id "
                + "JOIN vehicles v ON v.vehicle_id = b.vehicle_id "
                + "JOIN users u ON u.user_id = v.user_id "
                + "WHERE j.job_order_id = ? AND j.mechanic_id = ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, jobOrderId);
            ps.setInt(2, mechanicId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    Map<String, Object> job = mapJobRow(rs);
                    Time requestedTime = rs.getTime("requested_time");
                    job.put("customer_notes", rs.getString("customer_notes"));
                    job.put("staff_notes", rs.getString("staff_notes"));
                    job.put("service_notes", rs.getString("service_notes"));
                    job.put("phone_number", rs.getString("phone_number"));
                    job.put("estimated_labor_cost", rs.getBigDecimal("estimated_labor_cost"));
                    job.put("requested_time", formatTime(requestedTime));
                    job.put("estimated_duration", "Not available");
                    job.put("actual_duration", buildActualDuration(rs.getDate("start_date"), rs.getTime("start_time"), rs.getTimestamp("completed_at")));
                    return job;
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return null;
    }

    public List<Map<String, Object>> getJobParts(String jobOrderId) {
        String sql = "SELECT p.part_id, p.part_name, p.category, p.unit_price, jop.qty_used "
                + "FROM job_order_parts jop "
                + "JOIN parts p ON p.part_id = jop.part_id "
                + "WHERE jop.job_order_id = ? "
                + "ORDER BY p.part_name ASC";

        List<Map<String, Object>> parts = new ArrayList<>();
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, jobOrderId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    BigDecimal unitPrice = rs.getBigDecimal("unit_price");
                    int qty = rs.getInt("qty_used");
                    BigDecimal subtotal = unitPrice != null ? unitPrice.multiply(BigDecimal.valueOf(qty)) : BigDecimal.ZERO;
                    row.put("part_id", rs.getString("part_id"));
                    row.put("part_name", rs.getString("part_name"));
                    row.put("category", rs.getString("category"));
                    row.put("qty_used", qty);
                    row.put("unit_price", unitPrice);
                    row.put("subtotal", subtotal);
                    parts.add(row);
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return parts;
    }

    public List<Map<String, Object>> searchParts(String keyword, String stockFilter) {
        String sql = "SELECT part_id, part_name, category, unit_price, quantity_on_hand, min_threshold "
                + "FROM parts "
                + "WHERE (? IS NULL OR ? = '' OR part_name LIKE CONCAT('%', ?, '%') OR category LIKE CONCAT('%', ?, '%')) "
                + "AND (? IS NULL OR ? = '' "
                + "OR (? = 'available' AND quantity_on_hand > min_threshold) "
                + "OR (? = 'low' AND quantity_on_hand > 0 AND quantity_on_hand <= min_threshold) "
                + "OR (? = 'out' AND quantity_on_hand <= 0)) "
                + "ORDER BY quantity_on_hand ASC, part_name ASC "
                + "LIMIT 12";

        List<Map<String, Object>> parts = new ArrayList<>();
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, keyword);
            ps.setString(2, keyword);
            ps.setString(3, keyword);
            ps.setString(4, keyword);
            ps.setString(5, stockFilter);
            ps.setString(6, stockFilter);
            ps.setString(7, stockFilter);
            ps.setString(8, stockFilter);
            ps.setString(9, stockFilter);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("part_id", rs.getString("part_id"));
                    row.put("part_name", rs.getString("part_name"));
                    row.put("category", rs.getString("category"));
                    row.put("unit_price", rs.getBigDecimal("unit_price"));
                    row.put("quantity_on_hand", rs.getInt("quantity_on_hand"));
                    row.put("min_threshold", rs.getInt("min_threshold"));
                    parts.add(row);
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return parts;
    }

    public List<Map<String, Object>> getLowInventoryAlerts() {
        String sql = "SELECT part_id, part_name, category, unit_price, quantity_on_hand, min_threshold "
                + "FROM parts WHERE quantity_on_hand <= min_threshold "
                + "ORDER BY quantity_on_hand ASC, part_name ASC LIMIT 8";

        List<Map<String, Object>> parts = new ArrayList<>();
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                Map<String, Object> row = new LinkedHashMap<>();
                row.put("part_id", rs.getString("part_id"));
                row.put("part_name", rs.getString("part_name"));
                row.put("category", rs.getString("category"));
                row.put("quantity_on_hand", rs.getInt("quantity_on_hand"));
                row.put("min_threshold", rs.getInt("min_threshold"));
                parts.add(row);
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return parts;
    }

    public Map<String, Object> getLowInventoryPartById(String partId) {
        String sql = "SELECT part_id, part_name, category, unit_price, quantity_on_hand, min_threshold "
                + "FROM parts WHERE part_id = ? AND quantity_on_hand <= min_threshold";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, partId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("part_id", rs.getString("part_id"));
                    row.put("part_name", rs.getString("part_name"));
                    row.put("category", rs.getString("category"));
                    row.put("unit_price", rs.getBigDecimal("unit_price"));
                    row.put("quantity_on_hand", rs.getInt("quantity_on_hand"));
                    row.put("min_threshold", rs.getInt("min_threshold"));
                    return row;
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return null;
    }

    public List<Map<String, Object>> getVehicleHistory(String vehicleId) {
        String sql = "SELECT b.booking_id, b.service_type, b.requested_date, b.status, j.job_order_id, j.service_notes, "
                + "COALESCE(GROUP_CONCAT(CONCAT(p.part_name, ' x', jop.qty_used) ORDER BY p.part_name SEPARATOR ', '), '') AS parts_used_summary "
                + "FROM bookings b "
                + "LEFT JOIN job_orders j ON j.booking_id = b.booking_id "
                + "LEFT JOIN job_order_parts jop ON jop.job_order_id = j.job_order_id "
                + "LEFT JOIN parts p ON p.part_id = jop.part_id "
                + "WHERE b.vehicle_id = ? "
                + "GROUP BY b.booking_id, b.service_type, b.requested_date, b.status, j.job_order_id, j.service_notes, b.booked_at "
                + "ORDER BY b.requested_date DESC, b.booked_at DESC LIMIT 8";

        List<Map<String, Object>> history = new ArrayList<>();
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, vehicleId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("booking_id", rs.getString("booking_id"));
                    row.put("service_type", rs.getString("service_type"));
                    row.put("requested_date", rs.getDate("requested_date"));
                    row.put("status", rs.getString("status"));
                    row.put("job_order_id", rs.getString("job_order_id"));
                    row.put("service_notes", rs.getString("service_notes"));
                    row.put("parts_used_summary", rs.getString("parts_used_summary"));
                    history.add(row);
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return history;
    }

    public boolean isJobAssignedToMechanic(String jobOrderId, int mechanicId) {
        String sql = "SELECT 1 FROM job_orders WHERE job_order_id = ? AND mechanic_id = ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, jobOrderId);
            ps.setInt(2, mechanicId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public boolean updateServiceNotesAndLabor(String jobOrderId, int mechanicId, String serviceNotes, BigDecimal laborCost) {
        String sql = "UPDATE job_orders SET service_notes = ?, labor_cost = ? WHERE job_order_id = ? AND mechanic_id = ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, serviceNotes);
            if (laborCost != null) {
                ps.setBigDecimal(2, laborCost);
            } else {
                ps.setNull(2, java.sql.Types.DECIMAL);
            }
            ps.setString(3, jobOrderId);
            ps.setInt(4, mechanicId);
            return ps.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public boolean addJobMessage(String jobOrderId, int senderUserId, String messageType, String note) {
        String verifySql = "SELECT 1 FROM job_orders WHERE job_order_id = ? AND mechanic_id = ?";
        String insertSql = "INSERT INTO job_order_messages (job_order_id, sender_user_id, message_type, message_text) "
                + "VALUES (?, ?, ?, ?)";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement verifyPs = conn.prepareStatement(verifySql)) {
            verifyPs.setString(1, jobOrderId);
            verifyPs.setInt(2, senderUserId);
            try (ResultSet rs = verifyPs.executeQuery()) {
                if (!rs.next()) {
                    return false;
                }
            }

            try (PreparedStatement insertPs = conn.prepareStatement(insertSql)) {
                insertPs.setString(1, jobOrderId);
                insertPs.setInt(2, senderUserId);
                insertPs.setString(3, messageType);
                insertPs.setString(4, note.trim());
                return insertPs.executeUpdate() > 0;
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public List<Map<String, Object>> getJobMessages(String jobOrderId) {
        String sql = "SELECT m.message_id, m.message_type, m.message_text, m.created_at, "
                + "u.user_id AS sender_user_id, u.full_name AS sender_name, r.role_name AS sender_role "
                + "FROM job_order_messages m "
                + "JOIN users u ON u.user_id = m.sender_user_id "
                + "LEFT JOIN roles r ON r.role_id = u.role_id "
                + "WHERE m.job_order_id = ? "
                + "ORDER BY m.created_at DESC, m.message_id DESC";

        List<Map<String, Object>> messages = new ArrayList<>();
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, jobOrderId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("message_id", rs.getInt("message_id"));
                    row.put("message_type", rs.getString("message_type"));
                    row.put("message_text", rs.getString("message_text"));
                    row.put("created_at", rs.getTimestamp("created_at"));
                    row.put("sender_user_id", rs.getInt("sender_user_id"));
                    row.put("sender_name", rs.getString("sender_name"));
                    row.put("sender_role", rs.getString("sender_role"));
                    messages.add(row);
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return messages;
    }

    public boolean createPartRequest(String jobOrderId, int requestedBy, String partName, String category,
            int quantityRequested, String reason) {
        if (partName == null || partName.trim().isEmpty() || quantityRequested <= 0) {
            return false;
        }

        String verifySql = "SELECT 1 FROM job_orders WHERE job_order_id = ? AND mechanic_id = ?";
        String insertSql = "INSERT INTO part_requests (job_order_id, requested_by, part_name, category, quantity_requested, request_reason) "
                + "VALUES (?, ?, ?, ?, ?, ?)";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement verifyPs = conn.prepareStatement(verifySql)) {
            verifyPs.setString(1, jobOrderId);
            verifyPs.setInt(2, requestedBy);
            try (ResultSet rs = verifyPs.executeQuery()) {
                if (!rs.next()) {
                    return false;
                }
            }

            try (PreparedStatement insertPs = conn.prepareStatement(insertSql)) {
                insertPs.setString(1, jobOrderId);
                insertPs.setInt(2, requestedBy);
                insertPs.setString(3, partName.trim());
                insertPs.setString(4, category != null && !category.trim().isEmpty() ? category.trim() : null);
                insertPs.setInt(5, quantityRequested);
                insertPs.setString(6, reason != null && !reason.trim().isEmpty() ? reason.trim() : null);
                return insertPs.executeUpdate() > 0;
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public List<Map<String, Object>> getPartRequests(String jobOrderId) {
        String sql = "SELECT pr.request_id, pr.part_name, pr.category, pr.quantity_requested, pr.request_reason, "
                + "pr.status, pr.requested_at, pr.reviewed_at, pr.review_notes, "
                + "requester.full_name AS requested_by_name, reviewer.full_name AS reviewed_by_name "
                + "FROM part_requests pr "
                + "JOIN users requester ON requester.user_id = pr.requested_by "
                + "LEFT JOIN users reviewer ON reviewer.user_id = pr.reviewed_by "
                + "WHERE pr.job_order_id = ? "
                + "ORDER BY pr.requested_at DESC, pr.request_id DESC";

        List<Map<String, Object>> requests = new ArrayList<>();
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, jobOrderId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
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
                    requests.add(row);
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return requests;
    }

    private List<Map<String, Object>> getJobList(String sql, int mechanicId, String statusFilter, String search) {
        List<Map<String, Object>> jobs = new ArrayList<>();
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, mechanicId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    jobs.add(mapJobRow(rs));
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return jobs;
    }

    private Map<String, Object> mapJobRow(ResultSet rs) throws SQLException {
        Map<String, Object> row = new LinkedHashMap<>();
        row.put("job_order_id", rs.getString("job_order_id"));
        row.put("booking_id", rs.getString("booking_id"));
        row.put("status", normalizeStatus(rs.getString("status")));
        row.put("customer_name", rs.getString("customer_name"));
        row.put("phone_number", getStringIfPresent(rs, "phone_number"));
        row.put("vehicle_id", rs.getString("vehicle_id"));
        row.put("license_plate", rs.getString("license_plate"));
        row.put("brand_model", rs.getString("brand_model"));
        row.put("year_manufactured", getObjectIfPresent(rs, "year_manufactured"));
        row.put("color", getStringIfPresent(rs, "color"));
        row.put("service_type", rs.getString("service_type"));
        row.put("requested_date", getObjectIfPresent(rs, "requested_date"));
        row.put("requested_time", formatTime(getTimeIfPresent(rs, "requested_time")));
        row.put("assigned_date", getObjectIfPresent(rs, "booked_at"));
        row.put("due_datetime", buildDueDateTime(getObjectIfPresent(rs, "requested_date"), getTimeIfPresent(rs, "requested_time")));
        row.put("completed_at", getObjectIfPresent(rs, "completed_at"));
        row.put("start_date", getObjectIfPresent(rs, "start_date"));
        row.put("start_time", formatTime(getTimeIfPresent(rs, "start_time")));
        row.put("labor_cost", getObjectIfPresent(rs, "labor_cost"));
        row.put("customer_notes", getStringIfPresent(rs, "customer_notes"));
        row.put("staff_notes", getStringIfPresent(rs, "staff_notes"));
        row.put("service_notes", getStringIfPresent(rs, "service_notes"));
        return row;
    }

    private String normalizeStatus(String status) {
        if (status == null || status.trim().isEmpty() || "Pending".equalsIgnoreCase(status)) {
            return "Assigned";
        }
        return status;
    }

    private String buildDueDateTime(Object requestedDate, Time requestedTime) {
        StringBuilder builder = new StringBuilder();
        if (requestedDate != null) {
            builder.append(String.valueOf(requestedDate));
        }
        if (requestedTime != null) {
            if (builder.length() > 0) {
                builder.append(" ");
            }
            builder.append(formatTime(requestedTime));
        }
        return builder.length() > 0 ? builder.toString() : "-";
    }

    private String buildActualDuration(java.sql.Date startDate, Time startTime, java.sql.Timestamp completedAt) {
        if (startDate == null || startTime == null) {
            return "Not started";
        }
        if (completedAt == null) {
            return "In progress";
        }

        long startMillis = java.sql.Timestamp.valueOf(startDate.toLocalDate().atTime(startTime.toLocalTime())).getTime();
        long durationMinutes = Math.max(0, (completedAt.getTime() - startMillis) / 60000);
        long hours = durationMinutes / 60;
        long minutes = durationMinutes % 60;
        if (hours > 0) {
            return hours + "h " + minutes + "m";
        }
        return minutes + "m";
    }

    private String formatTime(Time time) {
        if (time == null) {
            return "-";
        }
        return time.toLocalTime().withSecond(0).withNano(0).toString();
    }

    private Object getObjectIfPresent(ResultSet rs, String columnName) throws SQLException {
        try {
            return rs.getObject(columnName);
        } catch (SQLException e) {
            return null;
        }
    }

    private String getStringIfPresent(ResultSet rs, String columnName) throws SQLException {
        try {
            return rs.getString(columnName);
        } catch (SQLException e) {
            return null;
        }
    }

    private Time getTimeIfPresent(ResultSet rs, String columnName) throws SQLException {
        try {
            return rs.getTime(columnName);
        } catch (SQLException e) {
            return null;
        }
    }
}
