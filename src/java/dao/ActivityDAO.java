package dao;

import model.Activity;
import util.DBConnection;
import java.sql.*;
import java.util.ArrayList;
import java.util.List;

public class ActivityDAO {
    
    public List<Activity> getRecentActivitiesByUserId(int userId) {
        List<Activity> activities = new ArrayList<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;
        
        String query = "SELECT " +
                      "b.booking_id, " +
                      "b.service_type, " +
                      "b.requested_date, " +
                      "b.requested_time, " +
                      "b.status, " +
                      "v.brand_model as vehicle_name, " +
                      "j.labor_cost, " +
                      "p.total_amount " +
                      "FROM bookings b " +
                      "JOIN vehicles v ON b.vehicle_id = v.vehicle_id " +
                      "LEFT JOIN job_orders j ON b.booking_id = j.booking_id " +
                      "LEFT JOIN payments p ON j.job_order_id = p.job_order_id " +
                      "WHERE v.user_id = ? " +
                      "ORDER BY b.requested_date DESC, b.requested_time DESC " +
                      "LIMIT 5";
        
        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);
            rs = pstmt.executeQuery();
            
            while (rs.next()) {
                Activity activity = new Activity();
                activity.setBookingId(rs.getString("booking_id"));
                activity.setServiceType(rs.getString("service_type"));
                activity.setRequestedDate(rs.getDate("requested_date"));
                activity.setRequestedTime(rs.getTime("requested_time"));
                activity.setStatus(rs.getString("status"));
                activity.setVehicleName(rs.getString("vehicle_name"));
                
                Double laborCost = rs.getDouble("labor_cost");
                Double totalAmount = rs.getDouble("total_amount");
                
                // Calculate price
                if (!rs.wasNull()) {
                    if (totalAmount > 0) {
                        activity.setPrice(totalAmount);
                    } else if (laborCost > 0) {
                        activity.setPrice(laborCost);
                    }
                }
                
                activities.add(activity);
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
        return activities;
    }
}