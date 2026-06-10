package dao;

import model.Booking;
import util.DBConnection;
import java.sql.*;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class BookingDAO {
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
        PreparedStatement pstmt = null;
        boolean success = false;

        // Generate booking ID
        String bookingId = generateBookingId();
        booking.setBookingId(bookingId);

        try {
            conn = DBConnection.getConnection();
            String query = "INSERT INTO bookings (booking_id, vehicle_id, service_type_id, service_type, "
                    + "requested_date, requested_time, status, notes, booked_at, is_active) "
                    + "VALUES (?, ?, ?, ?, ?, ?, 'Pending', ?, NOW(), 1)";
            pstmt = conn.prepareStatement(query);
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
        return hasBookingConflict(vehicleId, requestedDate, requestedTime, 60);
    }

    // Check for booking conflicts using the requested service duration in minutes
    public boolean hasBookingConflict(String vehicleId, Date requestedDate, Time requestedTime, int requestedDuration) {
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;
        boolean hasConflict = false;
        String query = "SELECT COUNT(*) FROM bookings "
                + "WHERE vehicle_id = ? "
                + "AND requested_date = ? "
                + "AND requested_time = ? "
                + "AND status IN ('Pending', 'Confirmed', 'In Progress')";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, vehicleId);
            pstmt.setDate(2, requestedDate);
            pstmt.setTime(3, requestedTime);

            rs = pstmt.executeQuery();
            if (rs.next() && rs.getInt(1) > 0) {
                hasConflict = true;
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
        return hasConflict;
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
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        // Generate all possible time slots
        String[] allSlots = {"09:00", "09:30", "10:00", "10:30", "11:00", "11:30",
            "14:00", "14:30", "15:00", "15:30", "16:00", "16:30"};

        try {
            conn = DBConnection.getConnection();
            String query = "SELECT COUNT(*) FROM bookings "
                    + "WHERE vehicle_id = ? "
                    + "AND requested_date = ? "
                    + "AND requested_time = ? "
                    + "AND status IN ('Pending', 'Confirmed', 'In Progress')";

            // Check each slot for conflicts
            for (String slot : allSlots) {
                Time slotTime = Time.valueOf(slot + ":00");

                pstmt = conn.prepareStatement(query);
                pstmt.setString(1, vehicleId);
                pstmt.setDate(2, date);
                pstmt.setTime(3, slotTime);

                rs = pstmt.executeQuery();
                if (rs.next() && rs.getInt(1) == 0) {
                    availableSlots.add(slot);
                }

                rs.close();
                pstmt.close();
            }

        } catch (SQLException e) {
            e.printStackTrace();
        } finally {
            try {
                if (conn != null) {
                    conn.close();
                }
            } catch (SQLException e) {
                e.printStackTrace();
            }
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
}
