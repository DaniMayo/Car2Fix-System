/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/JSP_Servlet/Servlet.java to edit this template
 */
package dao;

import model.Booking;
import util.DBConnection;
import java.sql.*;
import java.util.ArrayList;
import java.util.List;

public class FDBookingDAO {

    // Get all bookings with customer and vehicle details (JOIN Query)
    public List<Booking> getAllBookingsWithDetails() {
        List<Booking> list = new ArrayList<>();
        String sql = "SELECT b.*, u.full_name, u.phone_number, v.license_plate, v.brand_model, st.service_name " +
                     "FROM bookings b " +
                     "JOIN vehicles v ON b.vehicle_id = v.vehicle_id " +
                     "JOIN users u ON v.user_id = u.user_id " +
                     "LEFT JOIN service_types st ON b.service_type_id = st.service_id " +
                     "ORDER BY b.requested_date DESC, b.requested_time DESC";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                // Mapping logic here
            }
        } catch (SQLException e) { e.printStackTrace(); }
        return list;
    }

    // Update booking status after front desk review
    public boolean updateWorkshopStatus(String bookingId, String workshopStatus, String notes, int staffId) {
        String sql = "UPDATE bookings SET workshop_notes = ?, processed_by = ?, processed_at = NOW(), status = ? WHERE booking_id = ?";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {

            ps.setString(1, notes);
            ps.setInt(2, staffId);

            String mainStatus = "Pending";
            if ("accepted".equals(workshopStatus)) mainStatus = "Confirmed";
            else if ("rejected".equals(workshopStatus)) mainStatus = "Rejected";
            else if ("rescheduled".equals(workshopStatus)) mainStatus = "Pending";

            ps.setString(3, mainStatus);
            ps.setString(4, bookingId);
            
            return ps.executeUpdate() > 0;
        } catch (SQLException e) { e.printStackTrace(); }
        return false;
    }

    // Create Walk-in Booking (Auto-Accepted)
    public boolean createWalkInBooking(Booking booking) {
        String sql = "INSERT INTO bookings (booking_id, vehicle_id, service_type_id, requested_date, requested_time, status, notes, booked_at) " +
                     "VALUES (?, ?, ?, ?, ?, 'Confirmed', ?, NOW())";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            
            String newId = generateNextId();
            ps.setString(1, newId);
            ps.setString(2, booking.getVehicleId());
            ps.setInt(3, booking.getServiceTypeId());
            ps.setDate(4, new java.sql.Date(booking.getRequestedDate().getTime()));
            ps.setTime(5, booking.getRequestedTime());
            ps.setString(6, booking.getNotes());
            
            return ps.executeUpdate() > 0;
        } catch (SQLException e) { e.printStackTrace(); }
        return false;
    }

    private String generateNextId() {
        // Logic to get MAX(booking_id) and increment (e.g., B006)
        return "B006";
    }
}
