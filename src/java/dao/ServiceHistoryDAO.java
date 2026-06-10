package dao;

import model.ServiceHistory;
import util.DBConnection;
import java.sql.*;
import java.util.ArrayList;
import java.util.List;

public class ServiceHistoryDAO {
    
    public List<ServiceHistory> getServiceHistoryByVehicleId(String vehicleId) {
        List<ServiceHistory> history = new ArrayList<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;
        
        String query = "SELECT " +
                      "b.booking_id, " +
                      "b.service_type, " +
                      "b.requested_date, " +
                      "b.requested_time, " +
                      "b.status as booking_status, " +
                      "v.brand_model, " +
                      "v.license_plate, " +
                      "j.job_order_id, " +
                      "j.status as job_status, " +
                      "j.service_notes, " +
                      "p.inv_id, " +
                      "p.total_amount, " +
                      "p.payment_status " +
                      "FROM vehicles v " +
                      "LEFT JOIN bookings b ON v.vehicle_id = b.vehicle_id " +
                      "LEFT JOIN job_orders j ON b.booking_id = j.booking_id " +
                      "LEFT JOIN payments p ON j.job_order_id = p.job_order_id " +
                      "WHERE v.vehicle_id = ? " +
                      "ORDER BY b.requested_date DESC, b.requested_time DESC";
        
        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, vehicleId);
            rs = pstmt.executeQuery();
            
            while (rs.next()) {
                ServiceHistory service = new ServiceHistory();
                service.setBookingId(rs.getString("booking_id"));
                service.setServiceType(rs.getString("service_type"));
                service.setServiceDate(rs.getDate("requested_date"));
                service.setServiceTime(rs.getTime("requested_time"));
                
                // Determine status
                String paymentStatus = rs.getString("payment_status");
                String jobStatus = rs.getString("job_status");
                String bookingStatus = rs.getString("booking_status");
                
                if (paymentStatus != null && paymentStatus.equals("Paid")) {
                    service.setStatus("Completed");
                } else if (jobStatus != null && jobStatus.equals("Completed")) {
                    service.setStatus("Completed");
                } else {
                    service.setStatus(bookingStatus != null ? bookingStatus : "Pending");
                }
                
                service.setVehicleId(vehicleId);
                service.setVehicleModel(rs.getString("brand_model"));
                service.setLicensePlate(rs.getString("license_plate"));
                service.setTotalAmount(rs.getDouble("total_amount"));
                service.setInvoiceId(rs.getString("inv_id"));
                service.setServiceNotes(rs.getString("service_notes"));
                service.setJobOrderId(rs.getString("job_order_id"));
                
                // Only add if there's a booking
                if (service.getBookingId() != null) {
                    history.add(service);
                }
            }
            
        } catch (SQLException e) {
            e.printStackTrace();
        } finally {
            try {
                if (rs != null) rs.close();
                if (pstmt != null) pstmt.close();
            } catch (SQLException e) {
                e.printStackTrace();
            }
        }
        return history;
    }
    
    public List<ServiceHistory> getServiceHistoryByUserId(int userId) {
        List<ServiceHistory> history = new ArrayList<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;
        
        String query = "SELECT " +
                      "b.booking_id, " +
                      "b.service_type, " +
                      "b.requested_date, " +
                      "b.requested_time, " +
                      "b.status as booking_status, " +
                      "v.vehicle_id, " +
                      "v.brand_model, " +
                      "v.license_plate, " +
                      "j.job_order_id, " +
                      "j.status as job_status, " +
                      "j.service_notes, " +
                      "p.inv_id, " +
                      "p.total_amount, " +
                      "p.payment_status " +
                      "FROM vehicles v " +
                      "LEFT JOIN bookings b ON v.vehicle_id = b.vehicle_id " +
                      "LEFT JOIN job_orders j ON b.booking_id = j.booking_id " +
                      "LEFT JOIN payments p ON j.job_order_id = p.job_order_id " +
                      "WHERE v.user_id = ? " +
                      "ORDER BY b.requested_date DESC, b.requested_time DESC";
        
        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);
            rs = pstmt.executeQuery();
            
            while (rs.next()) {
                ServiceHistory service = new ServiceHistory();
                service.setBookingId(rs.getString("booking_id"));
                service.setServiceType(rs.getString("service_type"));
                service.setServiceDate(rs.getDate("requested_date"));
                service.setServiceTime(rs.getTime("requested_time"));
                
                // Determine status
                String paymentStatus = rs.getString("payment_status");
                String jobStatus = rs.getString("job_status");
                String bookingStatus = rs.getString("booking_status");
                
                if (paymentStatus != null && paymentStatus.equals("Paid")) {
                    service.setStatus("Completed");
                } else if (jobStatus != null && jobStatus.equals("Completed")) {
                    service.setStatus("Completed");
                } else {
                    service.setStatus(bookingStatus != null ? bookingStatus : "Pending");
                }
                
                service.setVehicleId(rs.getString("vehicle_id"));
                service.setVehicleModel(rs.getString("brand_model"));
                service.setLicensePlate(rs.getString("license_plate"));
                service.setTotalAmount(rs.getDouble("total_amount"));
                service.setInvoiceId(rs.getString("inv_id"));
                service.setServiceNotes(rs.getString("service_notes"));
                service.setJobOrderId(rs.getString("job_order_id"));
                
                // Only add if there's a booking
                if (service.getBookingId() != null) {
                    history.add(service);
                }
            }
            
        } catch (SQLException e) {
            e.printStackTrace();
        } finally {
            try {
                if (rs != null) rs.close();
                if (pstmt != null) pstmt.close();
            } catch (SQLException e) {
                e.printStackTrace();
            }
        }
        return history;
    }
}