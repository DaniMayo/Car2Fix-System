package dao;

import model.Booking;
import util.DBConnection;
import java.sql.*;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class BookingDAO {
    private static final int DEFAULT_ESTIMATED_DURATION_MINUTES = 60;
    private final JobOrderDAO jobOrderDAO = new JobOrderDAO();

    // Get recent bookings for a user
    public List<Booking> getRecentBookingsByUserId(int userId, int limit) {
        List<Booking> bookings = new ArrayList<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT b.*, v.brand_model, v.license_plate "
                + "FROM bookings b "
                + "JOIN vehicles v ON b.vehicle_id = v.vehicle_id "
                + "WHERE v.user_id = ? AND v.is_active = TRUE "
                + "ORDER BY b.requested_date DESC, b.requested_time DESC "
                + "LIMIT ?";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);
            pstmt.setInt(2, limit);

            rs = pstmt.executeQuery();

            while (rs.next()) {
                Booking booking = extractBookingFromResultSet(rs);
                bookings.add(booking);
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
        return bookings;
    }

    // Get live updates (active bookings) for a user
    public List<Booking> getLiveUpdatesByUserId(int userId) {
        List<Booking> liveUpdates = new ArrayList<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT b.*, v.brand_model, v.license_plate, j.job_order_id, j.status as job_status "
                + "FROM bookings b "
                + "JOIN vehicles v ON b.vehicle_id = v.vehicle_id "
                + "LEFT JOIN job_orders j ON b.booking_id = j.booking_id "
                + "WHERE v.user_id = ? AND v.is_active = TRUE "
                + "AND (j.status = 'In Progress' OR b.status = 'Pending') "
                + "ORDER BY b.requested_date DESC, b.requested_time DESC "
                + "LIMIT 5";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);

            rs = pstmt.executeQuery();

            while (rs.next()) {
                Booking booking = extractBookingFromResultSet(rs);
                booking.setJobOrderId(rs.getString("job_order_id"));
                booking.setJobStatus(rs.getString("job_status"));
                liveUpdates.add(booking);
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
        return liveUpdates;
    }

    // Get upcoming bookings for a specific vehicle
    public List<Booking> getUpcomingBookingsByVehicleId(String vehicleId) {
        List<Booking> bookings = new ArrayList<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT b.*, v.brand_model, v.license_plate, j.job_order_id, j.status as job_status "
                + "FROM bookings b "
                + "JOIN vehicles v ON b.vehicle_id = v.vehicle_id "
                + "LEFT JOIN job_orders j ON b.booking_id = j.booking_id "
                + "WHERE b.vehicle_id = ? "
                + "AND (b.status != 'Completed' OR j.status != 'Completed') "
                + "ORDER BY b.requested_date ASC, b.requested_time ASC";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, vehicleId);

            rs = pstmt.executeQuery();

            while (rs.next()) {
                Booking booking = extractBookingFromResultSet(rs);
                booking.setJobOrderId(rs.getString("job_order_id"));
                booking.setJobStatus(rs.getString("job_status"));
                bookings.add(booking);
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
        return bookings;
    }

    // Get vehicle statuses for a user
    public Map<String, String> getVehicleStatusesByUserId(int userId) {
        Map<String, String> vehicleStatuses = new HashMap<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT v.vehicle_id, "
                + "MAX(CASE WHEN j.status = 'In Progress' THEN 'In Service' "
                + "         WHEN b.status = 'Pending' AND b.requested_date >= CURDATE() THEN 'Scheduled' "
                + "         ELSE 'Available' END) as vehicle_status "
                + "FROM vehicles v "
                + "LEFT JOIN bookings b ON v.vehicle_id = b.vehicle_id "
                + "LEFT JOIN job_orders j ON b.booking_id = j.booking_id "
                + "WHERE v.user_id = ? AND v.is_active = TRUE "
                + "GROUP BY v.vehicle_id";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);

            rs = pstmt.executeQuery();

            while (rs.next()) {
                String vehicleId = rs.getString("vehicle_id");
                String status = rs.getString("vehicle_status");
                vehicleStatuses.put(vehicleId, status != null ? status : "Available");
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
        return vehicleStatuses;
    }

    private String generateBookingId() {
        String sql = "SELECT MAX(CAST(SUBSTRING(booking_id, 2) AS UNSIGNED)) as max_id "
                + "FROM bookings WHERE booking_id REGEXP '^B[0-9]+$'";

        try (Statement stmt = DBConnection.getConnection().createStatement();
                ResultSet rs = stmt.executeQuery(sql)) {

            if (rs.next()) {
                int count = rs.getInt("max_id") + 1;
                // Format: B001, B002, etc.
                return String.format("B%03d", count);
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return "B" + System.currentTimeMillis();
    }

    // Create a new booking
    public boolean createBooking(Booking booking) {
        Connection conn = null;
        boolean success = false;

        // Generate booking ID
        String bookingId = generateBookingId();
        booking.setBookingId(bookingId);

        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            String query = "INSERT INTO bookings (booking_id, vehicle_id, service_type_id, service_type, "
                    + "requested_date, requested_time, status, notes, booked_at, is_active) "
                    + "VALUES (?, ?, ?, ?, ?, ?, 'Pending', ?, NOW(), 1)";
            try (PreparedStatement pstmt = conn.prepareStatement(query)) {
                pstmt.setString(1, bookingId);
                pstmt.setString(2, booking.getVehicleId());
                if (booking.getServiceTypeId() != null) {
                    pstmt.setInt(3, booking.getServiceTypeId());
                } else {
                    pstmt.setNull(3, Types.INTEGER);
                }
                pstmt.setString(4, booking.getServiceType());
                pstmt.setDate(5, booking.getRequestedDate());
                pstmt.setTime(6, booking.getRequestedTime());
                pstmt.setString(7, booking.getNotes());
                success = pstmt.executeUpdate() > 0;
            }

            if (success) {
                saveBookingServices(conn, bookingId, booking.getServiceTypeIds());
                conn.commit();
            } else {
                conn.rollback();
            }

        } catch (SQLException e) {
            if (conn != null) {
                try {
                    conn.rollback();
                } catch (SQLException rollbackEx) {
                    rollbackEx.printStackTrace();
                }
            }
            e.printStackTrace();
        } finally {
            try {
                if (conn != null) {
                    conn.setAutoCommit(true);
                    conn.close();
                }
            } catch (SQLException e) {
                e.printStackTrace();
            }
        }
        return success;
    }

    // Get all bookings for a user
    public List<Booking> getAllBookingsByUserId(int userId) {
        List<Booking> bookings = new ArrayList<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT b.*, v.brand_model, v.license_plate, " +
               "j.job_order_id, j.status as job_status, " +
               "p.total_amount " +
               "FROM bookings b " +
               "JOIN vehicles v ON b.vehicle_id = v.vehicle_id " +
               "LEFT JOIN job_orders j ON b.booking_id = j.booking_id " +
               "LEFT JOIN payments p ON b.booking_id = p.job_order_id " +  // Check this join!
               "WHERE v.user_id = ? AND v.is_active = TRUE " +
               "ORDER BY b.requested_date DESC, b.requested_time DESC";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);

            rs = pstmt.executeQuery();

            while (rs.next()) {
                Booking booking = extractBookingFromResultSet(rs);
                booking.setStaffNotes(rs.getString("staff_notes"));
                bookings.add(booking);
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
        return bookings;
    }

    // Get booking by ID with user verification
    public Booking getBookingByIdAndUserId(String bookingId, int userId) {
        Booking booking = null;
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT b.*, v.brand_model, v.license_plate, j.job_order_id, j.status as job_status, "
                + "p.total_amount, b.booked_at, b.confirmed_at, b.completed_at, b.staff_notes "
                + "FROM bookings b "
                + "JOIN vehicles v ON b.vehicle_id = v.vehicle_id "
                + "LEFT JOIN job_orders j ON b.booking_id = j.booking_id "
                + "LEFT JOIN payments p ON j.job_order_id = p.job_order_id "
                + "WHERE b.booking_id = ? AND v.user_id = ? AND v.is_active = TRUE";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, bookingId);
            pstmt.setInt(2, userId);

            rs = pstmt.executeQuery();

            if (rs.next()) {
                booking = extractBookingFromResultSet(rs);
                booking.setStaffNotes(rs.getString("staff_notes"));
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
        return booking;
    }

    // Check for booking conflicts
    public boolean hasBookingConflict(String vehicleId, Date requestedDate, Time requestedTime) {
        return hasBookingConflict(vehicleId, requestedDate, requestedTime, DEFAULT_ESTIMATED_DURATION_MINUTES);
    }

    // Check for booking conflicts using the requested service duration in minutes
    public boolean hasBookingConflict(String vehicleId, Date requestedDate, Time requestedTime, int requestedDuration) {
        try (Connection conn = DBConnection.getConnection()) {
            return hasBookingConflict(conn, vehicleId, requestedDate, requestedTime, requestedDuration, null);
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    // Get booking statistics for a user
    public Map<String, Integer> getBookingStatistics(int userId) {
        Map<String, Integer> stats = new HashMap<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT "
                + "COUNT(*) as total, "
                + "SUM(CASE WHEN b.status = 'Pending' THEN 1 ELSE 0 END) as pending, "
                + "SUM(CASE WHEN b.status = 'Confirmed' THEN 1 ELSE 0 END) as confirmed, "
                + "SUM(CASE WHEN b.status = 'In Progress' THEN 1 ELSE 0 END) as in_progress, "
                + "SUM(CASE WHEN b.status = 'Completed' THEN 1 ELSE 0 END) as completed, "
                + "SUM(CASE WHEN b.status = 'Cancelled' THEN 1 ELSE 0 END) as cancelled, "
                + "SUM(CASE WHEN b.status = 'Rejected' THEN 1 ELSE 0 END) as rejected "
                + "FROM bookings b "
                + "JOIN vehicles v ON b.vehicle_id = v.vehicle_id "
                + "WHERE v.user_id = ? AND v.is_active = TRUE";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);

            rs = pstmt.executeQuery();

            if (rs.next()) {
                stats.put("total", rs.getInt("total"));
                stats.put("pending", rs.getInt("pending"));
                stats.put("confirmed", rs.getInt("confirmed"));
                stats.put("in_progress", rs.getInt("in_progress"));
                stats.put("completed", rs.getInt("completed"));
                stats.put("cancelled", rs.getInt("cancelled"));
                stats.put("rejected", rs.getInt("rejected"));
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
        return stats;
    }

    // Update booking status (for staff use)
    public boolean updateBookingStatus(String bookingId, String status, String staffNotes) {
        Connection conn = null;
        PreparedStatement pstmt = null;
        boolean success = false;

        StringBuilder query = new StringBuilder("UPDATE bookings SET status = ?, staff_notes = ?");
        if ("Confirmed".equals(status)) {
            query.append(", confirmed_at = NOW()");
        }
        if ("Completed".equals(status)) {
            query.append(", completed_at = NOW()");
        }
        query.append(" WHERE booking_id = ?");

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query.toString());
            pstmt.setString(1, status);
            pstmt.setString(2, staffNotes);
            pstmt.setString(3, bookingId);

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

    public boolean updateBookingDetails(String bookingId, Integer serviceTypeId, String serviceType,
            Date requestedDate, Time requestedTime, String notes, String staffNotes) {
        Connection conn = null;
        PreparedStatement pstmt = null;
        boolean success = false;

        String query = "UPDATE bookings SET service_type_id = ?, service_type = ?, requested_date = ?, "
                + "requested_time = ?, notes = ?, staff_notes = ? WHERE booking_id = ?";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            if (serviceTypeId != null) {
                pstmt.setInt(1, serviceTypeId);
            } else {
                pstmt.setNull(1, Types.INTEGER);
            }
            pstmt.setString(2, serviceType);
            pstmt.setDate(3, requestedDate);
            pstmt.setTime(4, requestedTime);
            pstmt.setString(5, notes);
            pstmt.setString(6, staffNotes);
            pstmt.setString(7, bookingId);

            success = pstmt.executeUpdate() > 0;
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

    public boolean updateBookingStatusWithJobOrderSync(String bookingId, String status, String staffNotes) {
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            BookingContext context = getBookingContext(conn, bookingId);
            if (context == null) {
                conn.rollback();
                return false;
            }

            updateBookingRecord(conn, bookingId, context.serviceTypeId, context.serviceType,
                    context.requestedDate, context.requestedTime, context.notes, staffNotes, status);
            jobOrderDAO.syncJobOrderWithBooking(conn, bookingId, status, context.requestedDate, context.requestedTime);

            conn.commit();
            return true;
        } catch (SQLException e) {
            rollbackQuietly(conn);
            e.printStackTrace();
        } finally {
            resetAutoCommitAndClose(conn);
        }
        return false;
    }

    public boolean saveFrontDeskBooking(String bookingId, Integer serviceTypeId, String serviceType,
            Date requestedDate, Time requestedTime, String notes, String staffNotes, String status) {
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            BookingContext current = getBookingContext(conn, bookingId);
            if (current == null) {
                conn.rollback();
                return false;
            }

            Integer effectiveServiceTypeId = serviceTypeId != null ? serviceTypeId : current.serviceTypeId;
            String effectiveServiceType = serviceType != null && !serviceType.trim().isEmpty()
                    ? serviceType.trim() : current.serviceType;
            Date effectiveDate = requestedDate != null ? requestedDate : current.requestedDate;
            Time effectiveTime = requestedTime != null ? requestedTime : current.requestedTime;
            String effectiveNotes = notes != null ? notes : current.notes;
            String effectiveStaffNotes = staffNotes != null ? staffNotes : current.staffNotes;
            String effectiveStatus = status != null && !status.trim().isEmpty() ? status.trim() : current.status;

            int requestedDuration = resolveEstimatedDuration(conn, effectiveServiceTypeId);
            if (hasBookingConflict(conn, current.vehicleId, effectiveDate, effectiveTime, requestedDuration, bookingId)) {
                conn.rollback();
                throw new IllegalStateException("This booking overlaps another active booking for the same vehicle.");
            }

            updateBookingRecord(conn, bookingId, effectiveServiceTypeId, effectiveServiceType,
                    effectiveDate, effectiveTime, effectiveNotes, effectiveStaffNotes, effectiveStatus);
            jobOrderDAO.syncJobOrderWithBooking(conn, bookingId, effectiveStatus, effectiveDate, effectiveTime);

            conn.commit();
            return true;
        } catch (SQLException e) {
            rollbackQuietly(conn);
            e.printStackTrace();
        } finally {
            resetAutoCommitAndClose(conn);
        }
        return false;
    }

    // Cancel a booking
    public boolean cancelBooking(String bookingId, String reason) {
        Connection conn = null;
        PreparedStatement pstmt = null;
        boolean success = false;

        String query = "UPDATE bookings SET status = 'Cancelled', staff_notes = CONCAT(IFNULL(staff_notes, ''), '\nCancellation: ', ?) "
                + "WHERE booking_id = ?";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, reason);
            pstmt.setString(2, bookingId);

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

    // Get bookings by status
    public List<Booking> getBookingsByStatus(int userId, String status) {
        List<Booking> bookings = new ArrayList<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT b.*, v.brand_model, v.license_plate, j.job_order_id, j.status as job_status, "
                + "p.total_amount, b.booked_at, b.confirmed_at, b.completed_at "
                + "FROM bookings b "
                + "JOIN vehicles v ON b.vehicle_id = v.vehicle_id "
                + "LEFT JOIN job_orders j ON b.booking_id = j.booking_id "
                + "LEFT JOIN payments p ON j.job_order_id = p.job_order_id "
                + "WHERE v.user_id = ? AND v.is_active = TRUE AND b.status = ? "
                + "ORDER BY b.requested_date ASC, b.requested_time ASC";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);
            pstmt.setString(2, status);

            rs = pstmt.executeQuery();

            while (rs.next()) {
                Booking booking = extractBookingFromResultSet(rs);
                bookings.add(booking);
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
        return bookings;
    }

    // Get bookings within a date range
    public List<Booking> getBookingsByDateRange(int userId, Date startDate, Date endDate) {
        List<Booking> bookings = new ArrayList<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT b.*, v.brand_model, v.license_plate, j.job_order_id, j.status as job_status, "
                + "p.total_amount, b.booked_at, b.confirmed_at, b.completed_at "
                + "FROM bookings b "
                + "JOIN vehicles v ON b.vehicle_id = v.vehicle_id "
                + "LEFT JOIN job_orders j ON b.booking_id = j.booking_id "
                + "LEFT JOIN payments p ON j.job_order_id = p.job_order_id "
                + "WHERE v.user_id = ? AND v.is_active = TRUE "
                + "AND b.requested_date BETWEEN ? AND ? "
                + "ORDER BY b.requested_date ASC, b.requested_time ASC";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);
            pstmt.setDate(2, startDate);
            pstmt.setDate(3, endDate);

            rs = pstmt.executeQuery();

            while (rs.next()) {
                Booking booking = extractBookingFromResultSet(rs);
                bookings.add(booking);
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
        return bookings;
    }

    // Get service history summary
    public Map<String, Object> getServiceHistorySummary(int userId) {
        Map<String, Object> summary = new HashMap<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT "
                + "COUNT(*) as total_services, "
                + "SUM(p.total_amount) as total_spent, "
                + "MIN(b.requested_date) as first_service, "
                + "MAX(b.requested_date) as last_service, "
                + "AVG(p.total_amount) as avg_service_cost "
                + "FROM bookings b "
                + "JOIN vehicles v ON b.vehicle_id = v.vehicle_id "
                + "LEFT JOIN job_orders j ON b.booking_id = j.booking_id "
                + "LEFT JOIN payments p ON j.job_order_id = p.job_order_id "
                + "WHERE v.user_id = ? AND v.is_active = TRUE "
                + "AND b.status = 'Completed'";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);

            rs = pstmt.executeQuery();

            if (rs.next()) {
                summary.put("total_services", rs.getInt("total_services"));
                summary.put("total_spent", rs.getDouble("total_spent"));
                summary.put("first_service", rs.getDate("first_service"));
                summary.put("last_service", rs.getDate("last_service"));
                summary.put("avg_service_cost", rs.getDouble("avg_service_cost"));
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

    // Helper method to extract booking data from ResultSet
    private Booking extractBookingFromResultSet(ResultSet rs) throws SQLException {
        Booking booking = new Booking();
        booking.setBookingId(rs.getString("booking_id"));
        booking.setVehicleId(rs.getString("vehicle_id"));
        booking.setServiceType(rs.getString("service_type"));
        booking.setServiceTypeId(getOptionalInt(rs, "service_type_id"));
        booking.setRequestedDate(rs.getDate("requested_date"));
        booking.setRequestedTime(rs.getTime("requested_time"));
        booking.setStatus(rs.getString("status"));
        booking.setBrandModel(rs.getString("brand_model"));
        booking.setLicensePlate(rs.getString("license_plate"));
        booking.setJobOrderId(rs.getString("job_order_id"));
        booking.setJobStatus(rs.getString("job_status"));
        Double totalAmount = getOptionalDouble(rs, "total_amount");
        booking.setTotalAmount(totalAmount != null ? totalAmount : 0.0);
        booking.setBookedAt(rs.getTimestamp("booked_at"));
        booking.setConfirmedAt(rs.getTimestamp("confirmed_at"));
        booking.setCompletedAt(rs.getTimestamp("completed_at"));
        booking.setEstimatedDuration(0);
        booking.setNotes(rs.getString("notes"));

        return booking;
    }

    // Additional helper method for extracting with additional fields
    private Booking extractBookingFromResultSetWithStaffNotes(ResultSet rs) throws SQLException {
        Booking booking = extractBookingFromResultSet(rs);
        booking.setStaffNotes(rs.getString("staff_notes"));
        return booking;
    }

    // Get available time slots for a specific date
    public List<String> getAvailableTimeSlots(String vehicleId, Date date, int serviceDuration) {
        List<String> availableSlots = new ArrayList<>();
        String[] allSlots = {"09:00", "09:30", "10:00", "10:30", "11:00", "11:30",
            "14:00", "14:30", "15:00", "15:30", "16:00", "16:30"};

        try (Connection conn = DBConnection.getConnection()) {
            for (String slot : allSlots) {
                Time slotTime = Time.valueOf(slot + ":00");
                if (!hasBookingConflict(conn, vehicleId, date, slotTime, serviceDuration, null)) {
                    availableSlots.add(slot);
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return availableSlots;
    }

    // Get most frequent service types for a user
    public Map<String, Integer> getMostFrequentServices(int userId) {
        Map<String, Integer> frequentServices = new HashMap<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT b.service_type, COUNT(*) as service_count "
                + "FROM bookings b "
                + "JOIN vehicles v ON b.vehicle_id = v.vehicle_id "
                + "WHERE v.user_id = ? AND v.is_active = TRUE "
                + "GROUP BY b.service_type "
                + "ORDER BY service_count DESC "
                + "LIMIT 5";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);

            rs = pstmt.executeQuery();

            while (rs.next()) {
                frequentServices.put(rs.getString("service_type"), rs.getInt("service_count"));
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
        return frequentServices;
    }

    private Integer getOptionalInt(ResultSet rs, String columnName) throws SQLException {
        if (!hasResultColumn(rs, columnName)) {
            return null;
        }

        int value = rs.getInt(columnName);
        return rs.wasNull() ? null : value;
    }

    private Double getOptionalDouble(ResultSet rs, String columnName) throws SQLException {
        if (!hasResultColumn(rs, columnName)) {
            return null;
        }

        double value = rs.getDouble(columnName);
        return rs.wasNull() ? null : value;
    }

    private boolean hasResultColumn(ResultSet rs, String columnName) throws SQLException {
        ResultSetMetaData metaData = rs.getMetaData();
        for (int i = 1; i <= metaData.getColumnCount(); i++) {
            if (columnName.equalsIgnoreCase(metaData.getColumnLabel(i))
                    || columnName.equalsIgnoreCase(metaData.getColumnName(i))) {
                return true;
            }
        }
        return false;
    }

    private boolean hasBookingConflict(Connection conn, String vehicleId, Date requestedDate, Time requestedTime,
            int requestedDuration, String excludeBookingId) throws SQLException {
        if (vehicleId == null || requestedDate == null || requestedTime == null) {
            return false;
        }

        StringBuilder query = new StringBuilder("SELECT b.booking_id, b.requested_time, b.service_type_id, st.* "
                + "FROM bookings b "
                + "LEFT JOIN service_types st ON b.service_type_id = st.service_id "
                + "WHERE b.vehicle_id = ? "
                + "AND b.requested_date = ? "
                + "AND b.status IN ('Pending', 'Confirmed', 'In Progress')");
        if (excludeBookingId != null && !excludeBookingId.trim().isEmpty()) {
            query.append(" AND b.booking_id <> ?");
        }

        long requestedStart = requestedTime.getTime();
        long requestedEnd = requestedStart + (long) Math.max(requestedDuration, DEFAULT_ESTIMATED_DURATION_MINUTES) * 60000L;

        try (PreparedStatement pstmt = conn.prepareStatement(query.toString())) {
            int index = 1;
            pstmt.setString(index++, vehicleId);
            pstmt.setDate(index++, requestedDate);
            if (excludeBookingId != null && !excludeBookingId.trim().isEmpty()) {
                pstmt.setString(index++, excludeBookingId);
            }

            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    Time existingTime = rs.getTime("requested_time");
                    if (existingTime == null) {
                        continue;
                    }

                    int existingDuration = resolveEstimatedDuration(rs);
                    long existingStart = existingTime.getTime();
                    long existingEnd = existingStart + (long) existingDuration * 60000L;
                    if (requestedStart < existingEnd && existingStart < requestedEnd) {
                        return true;
                    }
                }
            }
        }

        return false;
    }

    private int resolveEstimatedDuration(Connection conn, Integer serviceTypeId) throws SQLException {
        if (serviceTypeId == null) {
            return DEFAULT_ESTIMATED_DURATION_MINUTES;
        }

        String query = "SELECT * FROM service_types WHERE service_id = ?";
        try (PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setInt(1, serviceTypeId);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    return resolveEstimatedDuration(rs);
                }
            }
        }

        return DEFAULT_ESTIMATED_DURATION_MINUTES;
    }

    private int resolveEstimatedDuration(ResultSet rs) throws SQLException {
        Integer duration = getOptionalInt(rs, "estimated_duration");
        if (duration != null && duration > 0) {
            return duration;
        }

        duration = getOptionalInt(rs, "duration_minutes");
        if (duration != null && duration > 0) {
            return duration;
        }

        duration = getOptionalInt(rs, "estimated_minutes");
        if (duration != null && duration > 0) {
            return duration;
        }

        duration = getOptionalInt(rs, "service_duration");
        if (duration != null && duration > 0) {
            return duration;
        }

        return DEFAULT_ESTIMATED_DURATION_MINUTES;
    }

    private BookingContext getBookingContext(Connection conn, String bookingId) throws SQLException {
        String query = "SELECT booking_id, vehicle_id, service_type_id, service_type, requested_date, requested_time, "
                + "status, notes, staff_notes "
                + "FROM bookings WHERE booking_id = ?";

        try (PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setString(1, bookingId);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    BookingContext context = new BookingContext();
                    context.bookingId = rs.getString("booking_id");
                    context.vehicleId = rs.getString("vehicle_id");
                    context.serviceTypeId = getOptionalInt(rs, "service_type_id");
                    context.serviceType = rs.getString("service_type");
                    context.requestedDate = rs.getDate("requested_date");
                    context.requestedTime = rs.getTime("requested_time");
                    context.status = rs.getString("status");
                    context.notes = rs.getString("notes");
                    context.staffNotes = rs.getString("staff_notes");
                    return context;
                }
            }
        }
        return null;
    }

    private void updateBookingRecord(Connection conn, String bookingId, Integer serviceTypeId, String serviceType,
            Date requestedDate, Time requestedTime, String notes, String staffNotes, String status) throws SQLException {
        StringBuilder query = new StringBuilder("UPDATE bookings SET service_type_id = ?, service_type = ?, requested_date = ?, "
                + "requested_time = ?, notes = ?, staff_notes = ?, status = ?");

        if ("Confirmed".equals(status) || "In Progress".equals(status) || "Completed".equals(status)) {
            query.append(", confirmed_at = COALESCE(confirmed_at, NOW())");
        }
        if ("Completed".equals(status)) {
            query.append(", completed_at = NOW()");
        }
        query.append(" WHERE booking_id = ?");

        try (PreparedStatement pstmt = conn.prepareStatement(query.toString())) {
            if (serviceTypeId != null) {
                pstmt.setInt(1, serviceTypeId);
            } else {
                pstmt.setNull(1, Types.INTEGER);
            }
            pstmt.setString(2, serviceType);
            pstmt.setDate(3, requestedDate);
            pstmt.setTime(4, requestedTime);
            pstmt.setString(5, notes);
            pstmt.setString(6, staffNotes);
            pstmt.setString(7, status);
            pstmt.setString(8, bookingId);
            pstmt.executeUpdate();
        }
    }

    private void rollbackQuietly(Connection conn) {
        if (conn == null) {
            return;
        }
        try {
            conn.rollback();
        } catch (SQLException e) {
            e.printStackTrace();
        }
    }

    private void resetAutoCommitAndClose(Connection conn) {
        if (conn == null) {
            return;
        }
        try {
            conn.setAutoCommit(true);
            conn.close();
        } catch (SQLException e) {
            e.printStackTrace();
        }
    }

    private static class BookingContext {
        private String bookingId;
        private String vehicleId;
        private Integer serviceTypeId;
        private String serviceType;
        private Date requestedDate;
        private Time requestedTime;
        private String status;
        private String notes;
        private String staffNotes;
    }

    private void saveBookingServices(Connection conn, String bookingId, List<Integer> serviceTypeIds) throws SQLException {
        if (serviceTypeIds == null || serviceTypeIds.isEmpty()) {
            return;
        }

        String insertSql = "INSERT INTO booking_services (booking_id, service_type_id) VALUES (?, ?)";
        try (PreparedStatement pstmt = conn.prepareStatement(insertSql)) {
            for (Integer serviceTypeId : serviceTypeIds) {
                if (serviceTypeId == null) {
                    continue;
                }
                pstmt.setString(1, bookingId);
                pstmt.setInt(2, serviceTypeId);
                pstmt.addBatch();
            }
            pstmt.executeBatch();
        }
    }
}
