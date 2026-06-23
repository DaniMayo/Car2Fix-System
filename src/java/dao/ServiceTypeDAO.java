package dao;

import model.ServiceType;
import util.DBConnection;
import java.sql.*;
import java.util.ArrayList;
import java.util.List;

public class ServiceTypeDAO {

    public List<ServiceType> getAllServiceTypes() {
        List<ServiceType> serviceTypes = new ArrayList<>();
        Connection conn = null;
        Statement stmt = null;
        ResultSet rs = null;

        String query = "SELECT * FROM service_types ORDER BY category, service_name";

        try {
            conn = DBConnection.getConnection();
            stmt = conn.createStatement();
            rs = stmt.executeQuery(query);

            while (rs.next()) {
                ServiceType service = new ServiceType();
                service.setServiceId(rs.getInt("service_id"));
                service.setServiceName(rs.getString("service_name"));
                service.setDescription(rs.getString("description"));
                service.setBasePrice(rs.getDouble("base_price"));
                service.setCategory(rs.getString("category"));
                service.setEstimatedDuration(readEstimatedDuration(rs));
                serviceTypes.add(service);
            }

        } catch (SQLException e) {
            e.printStackTrace();
        } finally {
            try {
                if (rs != null) {
                    rs.close();
                }
                if (stmt != null) {
                    stmt.close();
                }
            } catch (SQLException e) {
                e.printStackTrace();
            }
        }
        return serviceTypes;
    }

    public ServiceType getServiceTypeById(int serviceId) {
        ServiceType serviceType = null;
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT * FROM service_types WHERE service_id = ?";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, serviceId);

            rs = pstmt.executeQuery();

            if (rs.next()) {
                serviceType = new ServiceType();
                serviceType.setServiceId(rs.getInt("service_id"));
                serviceType.setServiceName(rs.getString("service_name"));
                serviceType.setDescription(rs.getString("description"));
                serviceType.setBasePrice(rs.getDouble("base_price"));
                serviceType.setCategory(rs.getString("category"));
                serviceType.setEstimatedDuration(readEstimatedDuration(rs));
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
        return serviceType;
    }

    public List<String> getServiceCategories() {
        List<String> categories = new ArrayList<>();
        Connection conn = null;
        Statement stmt = null;
        ResultSet rs = null;

        String query = "SELECT DISTINCT category FROM service_types WHERE category IS NOT NULL";

        try {
            conn = DBConnection.getConnection();
            stmt = conn.createStatement();
            rs = stmt.executeQuery(query);

            while (rs.next()) {
                categories.add(rs.getString("category"));
            }

        } catch (SQLException e) {
            e.printStackTrace();
        } finally {
            try {
                if (rs != null) {
                    rs.close();
                }
                if (stmt != null) {
                    stmt.close();
                }
            } catch (SQLException e) {
                e.printStackTrace();
            }
        }
        return categories;
    }

    public boolean createServiceType(ServiceType serviceType) {
        String query = "INSERT INTO service_types (service_name, description, base_price, category) "
                + "VALUES (?, ?, ?, ?)";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setString(1, serviceType.getServiceName());
            pstmt.setString(2, serviceType.getDescription());
            pstmt.setDouble(3, serviceType.getBasePrice());
            pstmt.setString(4, emptyToNull(serviceType.getCategory()));
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public boolean updateServiceType(ServiceType serviceType) {
        String query = "UPDATE service_types SET service_name = ?, description = ?, base_price = ?, category = ? "
                + "WHERE service_id = ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setString(1, serviceType.getServiceName());
            pstmt.setString(2, serviceType.getDescription());
            pstmt.setDouble(3, serviceType.getBasePrice());
            pstmt.setString(4, emptyToNull(serviceType.getCategory()));
            pstmt.setInt(5, serviceType.getServiceId());
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public boolean deleteServiceType(int serviceId) {
        String query = "DELETE FROM service_types WHERE service_id = ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setInt(1, serviceId);
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return false;
    }

    public boolean isServiceTypeInUse(int serviceId) {
        String query = "SELECT COUNT(*) FROM bookings WHERE service_type_id = ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setInt(1, serviceId);
            try (ResultSet rs = pstmt.executeQuery()) {
                return rs.next() && rs.getInt(1) > 0;
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return true;
    }

    private Integer readEstimatedDuration(ResultSet rs) throws SQLException {
        Integer duration = getOptionalInt(rs, "estimated_duration");
        if (duration != null) {
            return duration;
        }

        duration = getOptionalInt(rs, "duration_minutes");
        if (duration != null) {
            return duration;
        }

        duration = getOptionalInt(rs, "estimated_minutes");
        if (duration != null) {
            return duration;
        }

        return getOptionalInt(rs, "service_duration");
    }

    private Integer getOptionalInt(ResultSet rs, String columnName) throws SQLException {
        if (!hasColumn(rs, columnName)) {
            return null;
        }

        int value = rs.getInt(columnName);
        return rs.wasNull() ? null : value;
    }

    private boolean hasColumn(ResultSet rs, String columnName) throws SQLException {
        ResultSetMetaData metaData = rs.getMetaData();
        for (int i = 1; i <= metaData.getColumnCount(); i++) {
            if (columnName.equalsIgnoreCase(metaData.getColumnLabel(i))
                    || columnName.equalsIgnoreCase(metaData.getColumnName(i))) {
                return true;
            }
        }
        return false;
    }

    private String emptyToNull(String value) {
        return value == null || value.trim().isEmpty() ? null : value.trim();
    }

}
