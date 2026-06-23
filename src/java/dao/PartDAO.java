package dao;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import model.Part;
import util.DBConnection;

public class PartDAO {

    public Part getPartById(String partId) {
        String query = "SELECT part_id, part_name, category, unit_price, quantity_on_hand, min_threshold, supplier_id "
                + "FROM parts WHERE part_id = ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setString(1, partId);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    return mapPart(rs);
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return null;
    }

    public boolean createPart(Part part) {
        String query = "INSERT INTO parts (part_id, part_name, category, unit_price, quantity_on_hand, min_threshold, supplier_id) "
                + "VALUES (?, ?, ?, ?, ?, ?, ?)";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setString(1, generateNextPartId(conn));
            pstmt.setString(2, part.getPartName());
            pstmt.setString(3, emptyToNull(part.getCategory()));
            pstmt.setBigDecimal(4, valueOrZero(part.getUnitPrice()));
            pstmt.setInt(5, valueOrZero(part.getQuantityOnHand()));
            pstmt.setInt(6, valueOrZero(part.getMinThreshold()));
            setNullableInt(pstmt, 7, part.getSupplierId());
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return false;
    }

    public boolean updatePart(Part part) {
        String query = "UPDATE parts SET part_name = ?, category = ?, unit_price = ?, quantity_on_hand = ?, "
                + "min_threshold = ?, supplier_id = ? WHERE part_id = ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setString(1, part.getPartName());
            pstmt.setString(2, emptyToNull(part.getCategory()));
            pstmt.setBigDecimal(3, valueOrZero(part.getUnitPrice()));
            pstmt.setInt(4, valueOrZero(part.getQuantityOnHand()));
            pstmt.setInt(5, valueOrZero(part.getMinThreshold()));
            setNullableInt(pstmt, 6, part.getSupplierId());
            pstmt.setString(7, part.getPartId());
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return false;
    }

    public boolean deletePart(String partId) {
        String query = "DELETE FROM parts WHERE part_id = ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setString(1, partId);
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return false;
    }

    public boolean isPartInUse(String partId) {
        String query = "SELECT COUNT(*) FROM job_order_parts WHERE part_id = ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setString(1, partId);
            try (ResultSet rs = pstmt.executeQuery()) {
                return rs.next() && rs.getInt(1) > 0;
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return true;
    }

    public List<String> getPartCategories() {
        List<String> categories = new ArrayList<>();
        String query = "SELECT DISTINCT category FROM parts WHERE category IS NOT NULL AND TRIM(category) <> '' ORDER BY category ASC";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query);
             ResultSet rs = pstmt.executeQuery()) {
            while (rs.next()) {
                categories.add(rs.getString("category"));
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return categories;
    }

    public List<Map<String, Object>> getSupplierOptions() {
        List<Map<String, Object>> rows = new ArrayList<>();
        String query = "SELECT supplier_id, supplier_name FROM suppliers ORDER BY supplier_name ASC";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query);
             ResultSet rs = pstmt.executeQuery()) {
            while (rs.next()) {
                Map<String, Object> row = new LinkedHashMap<>();
                row.put("supplier_id", rs.getInt("supplier_id"));
                row.put("supplier_name", rs.getString("supplier_name"));
                rows.add(row);
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return rows;
    }

    private Part mapPart(ResultSet rs) throws SQLException {
        Part part = new Part();
        part.setPartId(rs.getString("part_id"));
        part.setPartName(rs.getString("part_name"));
        part.setCategory(rs.getString("category"));
        part.setUnitPrice(rs.getBigDecimal("unit_price"));
        part.setQuantityOnHand(getOptionalInt(rs, "quantity_on_hand"));
        part.setMinThreshold(getOptionalInt(rs, "min_threshold"));
        part.setSupplierId(getOptionalInt(rs, "supplier_id"));
        return part;
    }

    private String generateNextPartId(Connection conn) throws SQLException {
        String sql = "SELECT MAX(CAST(SUBSTRING(part_id, 2) AS UNSIGNED)) AS max_id "
                + "FROM parts WHERE part_id REGEXP '^P[0-9]+$'";

        try (PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {
            int nextNumber = 1;
            if (rs.next()) {
                nextNumber = rs.getInt("max_id") + 1;
                if (rs.wasNull()) {
                    nextNumber = 1;
                }
            }
            return String.format("P%03d", nextNumber);
        }
    }

    private Integer getOptionalInt(ResultSet rs, String columnName) throws SQLException {
        int value = rs.getInt(columnName);
        return rs.wasNull() ? null : value;
    }

    private void setNullableInt(PreparedStatement pstmt, int index, Integer value) throws SQLException {
        if (value == null) {
            pstmt.setNull(index, java.sql.Types.INTEGER);
        } else {
            pstmt.setInt(index, value);
        }
    }

    private BigDecimal valueOrZero(BigDecimal value) {
        return value == null ? BigDecimal.ZERO : value;
    }

    private int valueOrZero(Integer value) {
        return value == null ? 0 : value;
    }

    private String emptyToNull(String value) {
        return value == null || value.trim().isEmpty() ? null : value.trim();
    }
}
