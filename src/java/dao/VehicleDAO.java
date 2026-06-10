package dao;

import model.Vehicle;
import util.DBConnection;
import java.sql.*;
import java.util.ArrayList;
import java.util.List;

public class VehicleDAO {

    public boolean addVehicle(Vehicle vehicle) {
        Connection conn = null;
        PreparedStatement pstmt = null;
        boolean success = false;

        String query = "INSERT INTO vehicles (vehicle_id, license_plate, brand_model, "
                + "year_manufactured, user_id, car_photo, color, is_active) "
                + "VALUES (?, ?, ?, ?, ?, ?, ?, ?)";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, vehicle.getVehicleId());
            pstmt.setString(2, vehicle.getLicensePlate());
            pstmt.setString(3, vehicle.getBrandModel());
            pstmt.setInt(4, vehicle.getYearManufactured());
            pstmt.setInt(5, vehicle.getUserId());
            pstmt.setString(6, vehicle.getCarPhoto());
            pstmt.setString(7, vehicle.getColor());
            pstmt.setBoolean(8, vehicle.isActive());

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

    public List<Vehicle> getAllActiveVehiclesByUserId(int userId) {
        List<Vehicle> vehicles = new ArrayList<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT * FROM vehicles WHERE user_id = ? "
                + "AND (is_active = 1 OR is_active IS NULL) "
                + "AND deleted_at IS NULL "
                + "ORDER BY vehicle_id DESC";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);

            rs = pstmt.executeQuery();

            while (rs.next()) {
                vehicles.add(extractVehicleFromResultSet(rs));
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
        return vehicles;
    }

    public List<Vehicle> getDeletedVehiclesByUserId(int userId) {
        List<Vehicle> vehicles = new ArrayList<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT * FROM vehicles WHERE user_id = ? AND deleted_at IS NOT NULL "
                + "ORDER BY deleted_at DESC";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);

            rs = pstmt.executeQuery();

            while (rs.next()) {
                vehicles.add(extractVehicleFromResultSet(rs));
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
        return vehicles;
    }

    public List<Vehicle> getVehiclesByUserId(int userId) {
        List<Vehicle> vehicles = new ArrayList<>();
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT * FROM vehicles WHERE user_id = ? "
                + "AND (is_active = 1 OR is_active IS NULL) "
                + "AND deleted_at IS NULL "
                + "ORDER BY vehicle_id DESC";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);

            rs = pstmt.executeQuery();

            while (rs.next()) {
                Vehicle vehicle = extractVehicleFromResultSet(rs);
                vehicles.add(vehicle);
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
        return vehicles;
    }

    // Get vehicle by ID
    public Vehicle getVehicleById(String vehicleId, boolean includeDeleted) {
        Vehicle vehicle = null;
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT * FROM vehicles WHERE vehicle_id = ?";
        if (!includeDeleted) {
            query += " AND deleted_at IS NULL";
        }

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, vehicleId);

            rs = pstmt.executeQuery();

            if (rs.next()) {
                vehicle = extractVehicleFromResultSet(rs);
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
        return vehicle;
    }

    // Soft delete a vehicle
    public boolean softDeleteVehicle(String vehicleId, int deletedByUserId, String reason) {
        Connection conn = null;
        PreparedStatement pstmt = null;
        boolean success = false;

        String query = "UPDATE vehicles SET is_active = FALSE, deleted_at = NOW(), "
                + "deleted_by = ?, deletion_reason = ? WHERE vehicle_id = ?";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, deletedByUserId);
            pstmt.setString(2, reason);
            pstmt.setString(3, vehicleId);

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

// Restore a soft-deleted vehicle
    public boolean restoreVehicle(String vehicleId) {
        Connection conn = null;
        PreparedStatement pstmt = null;
        boolean success = false;

        String query = "UPDATE vehicles SET is_active = TRUE, deleted_at = NULL, "
                + "deleted_by = NULL, deletion_reason = NULL WHERE vehicle_id = ?";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, vehicleId);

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

    public boolean isLicensePlateExists(String licensePlate, int userId) {
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;
        boolean exists = false;

        String query = "SELECT COUNT(*) FROM vehicles WHERE license_plate = ? "
                + "AND user_id = ? AND deleted_at IS NULL";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, licensePlate);
            pstmt.setInt(2, userId);

            rs = pstmt.executeQuery();
            if (rs.next() && rs.getInt(1) > 0) {
                exists = true;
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
        return exists;
    }

// Helper method to extract vehicle data
    private Vehicle extractVehicleFromResultSet(ResultSet rs) throws SQLException {
        Vehicle vehicle = new Vehicle();
        vehicle.setVehicleId(rs.getString("vehicle_id"));
        vehicle.setLicensePlate(rs.getString("license_plate"));
        vehicle.setBrandModel(rs.getString("brand_model"));
        vehicle.setYearManufactured(rs.getInt("year_manufactured"));
        vehicle.setUserId(rs.getInt("user_id"));
        vehicle.setCarPhoto(rs.getString("car_photo"));
        vehicle.setColor(rs.getString("color"));
        vehicle.setActive(rs.getBoolean("is_active"));
        vehicle.setDeletedAt(rs.getTimestamp("deleted_at"));
        vehicle.setDeletedBy(rs.getInt("deleted_by"));
        if (rs.wasNull()) {
            vehicle.setDeletedBy(null);
        }
        vehicle.setDeletionReason(rs.getString("deletion_reason"));
        return vehicle;
    }

    // Update vehicle information
    public boolean updateVehicle(Vehicle vehicle) {
        Connection conn = null;
        PreparedStatement pstmt = null;
        boolean success = false;

        String query = "UPDATE vehicles SET license_plate = ?, brand_model = ?, "
                + "year_manufactured = ?, car_photo = ?, color = ?, is_active = ? "
                + "WHERE vehicle_id = ? AND deleted_at IS NULL";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, vehicle.getLicensePlate());
            pstmt.setString(2, vehicle.getBrandModel());
            pstmt.setInt(3, vehicle.getYearManufactured());
            pstmt.setString(4, vehicle.getCarPhoto());
            pstmt.setString(5, vehicle.getColor());
            pstmt.setBoolean(6, vehicle.isActive());
            pstmt.setString(7, vehicle.getVehicleId());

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

// Get vehicle by ID with user validation
    public Vehicle getVehicleByIdAndUserId(String vehicleId, int userId) {
        Vehicle vehicle = null;
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT * FROM vehicles WHERE vehicle_id = ? AND user_id = ? "
                + "AND (is_active = TRUE OR is_active IS NULL) "
                + "AND deleted_at IS NULL";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, vehicleId);
            pstmt.setInt(2, userId);

            rs = pstmt.executeQuery();

            if (rs.next()) {
                vehicle = extractVehicleFromResultSet(rs);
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
        return vehicle;
    }

    public String getNextVehicleId() {
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;
        String nextId = "V00001";

        try {
            conn = DBConnection.getConnection();

            // Get the maximum numeric part of vehicle_id
            String query = "SELECT MAX(CAST(SUBSTRING(vehicle_id, 2) AS UNSIGNED)) as max_id FROM vehicles";
            pstmt = conn.prepareStatement(query);
            rs = pstmt.executeQuery();

            if (rs.next()) {
                int maxId = rs.getInt("max_id");
                if (!rs.wasNull()) {
                    nextId = String.format("V%05d", maxId + 1);
                }
            }

        } catch (SQLException e) {
            e.printStackTrace();
            // Fall back to timestamp-based ID
            nextId = "V" + System.currentTimeMillis();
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

        return nextId;
    }

    public int getVehicleCountByUserId(int userId) {
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;
        int count = 0;

        String query = "SELECT COUNT(*) FROM vehicles WHERE user_id = ? "
                + "AND (is_active = 1 OR is_active IS NULL) "
                + "AND deleted_at IS NULL";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);

            rs = pstmt.executeQuery();
            if (rs.next()) {
                count = rs.getInt(1);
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

        return count;
    }
    
    public Vehicle getVehicleIncludingDeleted(String vehicleId) {
    Vehicle vehicle = null;
    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;
    
    String query = "SELECT * FROM vehicles WHERE vehicle_id = ?";
    
    try {
        conn = DBConnection.getConnection();
        pstmt = conn.prepareStatement(query);
        pstmt.setString(1, vehicleId);
        
        rs = pstmt.executeQuery();
        
        if (rs.next()) {
            vehicle = extractVehicleFromResultSet(rs);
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
    return vehicle;
}

}
