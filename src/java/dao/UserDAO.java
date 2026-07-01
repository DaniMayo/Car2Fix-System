/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/Classes/Class.java to edit this template
 */
package dao;

import model.User;
import util.DBConnection;
import util.PasswordUtil;
import java.sql.*;
import java.util.ArrayList;
import java.util.List;

public class UserDAO {

    public User authenticate(String username, String password) {
        User user = null;
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;

        String query = "SELECT u.*, r.role_name FROM users u "
                + "JOIN roles r ON u.role_id = r.role_id "
                + "WHERE u.username = ? AND u.is_active = TRUE";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, username);

            rs = pstmt.executeQuery();

            if (rs.next() && PasswordUtil.matches(password, rs.getString("password"))) {
                user = new User();
                user.setUserId(rs.getInt("user_id"));
                user.setUsername(rs.getString("username"));
                user.setPassword(rs.getString("password"));
                user.setRoleId(rs.getInt("role_id"));
                user.setRoleName(rs.getString("role_name"));
                user.setFullName(rs.getString("full_name"));
                user.setPhoneNumber(rs.getString("phone_number"));
                user.setAddress(rs.getString("address"));
                user.setEmail(getStringIfPresent(rs, "email"));
                user.setCreatedAt(rs.getTimestamp("created_at"));
                user.setActive(rs.getBoolean("is_active"));

                if (PasswordUtil.needsMigration(rs.getString("password"))) {
                    String hashedPassword = PasswordUtil.hashPassword(password);
                    updateStoredPassword(conn, user.getUserId(), hashedPassword);
                    user.setPassword(hashedPassword);
                }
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
        return user;
    }

    private String getStringIfPresent(ResultSet rs, String columnName) throws SQLException {
        ResultSetMetaData metaData = rs.getMetaData();
        for (int i = 1; i <= metaData.getColumnCount(); i++) {
            if (columnName.equalsIgnoreCase(metaData.getColumnLabel(i))) {
                return rs.getString(columnName);
            }
        }
        return null;
    }

    public boolean registerCustomer(User user) {
        Connection conn = null;
        PreparedStatement pstmt = null;
        boolean success = false;

        String query = "INSERT INTO users (username, password, role_id, full_name, phone_number, address) "
                + "VALUES (?, ?, 3, ?, ?, ?)";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, user.getUsername());
            pstmt.setString(2, PasswordUtil.hashPassword(user.getPassword()));
            pstmt.setString(3, user.getFullName());
            pstmt.setString(4, user.getPhoneNumber());
            pstmt.setString(5, user.getAddress());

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

    public boolean isUsernameTaken(String username) {
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;
        boolean taken = false;

        String query = "SELECT COUNT(*) FROM users WHERE username = ?";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, username);

            rs = pstmt.executeQuery();
            if (rs.next() && rs.getInt(1) > 0) {
                taken = true;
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
        return taken;
    }

    // Update user profile information
    public boolean updateUserProfile(User user) {
        Connection conn = null;
        PreparedStatement pstmt = null;
        boolean success = false;

        String query = "UPDATE users SET full_name = ?, phone_number = ?, address = ? "
                + "WHERE user_id = ?";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, user.getFullName());
            pstmt.setString(2, user.getPhoneNumber());
            pstmt.setString(3, user.getAddress());
            pstmt.setInt(4, user.getUserId());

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

// Update password
    public boolean updatePassword(int userId, String newPassword) {
        Connection conn = null;
        PreparedStatement pstmt = null;
        boolean success = false;

        String query = "UPDATE users SET password = ? WHERE user_id = ?";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setString(1, PasswordUtil.hashPassword(newPassword));
            pstmt.setInt(2, userId);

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

// Verify current password
    public boolean verifyPassword(int userId, String currentPassword) {
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;
        boolean verified = false;

        String query = "SELECT password FROM users WHERE user_id = ?";

        try {
            conn = DBConnection.getConnection();
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, userId);

            rs = pstmt.executeQuery();

            if (rs.next()) {
                String storedPassword = rs.getString("password");
                verified = PasswordUtil.matches(currentPassword, storedPassword);
                if (verified && PasswordUtil.needsMigration(storedPassword)) {
                    updateStoredPassword(conn, userId, PasswordUtil.hashPassword(currentPassword));
                }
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
        return verified;
    }

    private void updateStoredPassword(Connection conn, int userId, String hashedPassword) throws SQLException {
        try (PreparedStatement updateStmt = conn.prepareStatement(
                "UPDATE users SET password = ? WHERE user_id = ?")) {
            updateStmt.setString(1, hashedPassword);
            updateStmt.setInt(2, userId);
            updateStmt.executeUpdate();
        }
    }

    public List<User> getActiveMechanics() {
        List<User> mechanics = new ArrayList<>();
        String query = "SELECT u.user_id, u.username, u.full_name, u.phone_number "
                + "FROM users u "
                + "WHERE u.role_id = 4 AND u.is_active = TRUE "
                + "ORDER BY u.full_name ASC";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query);
             ResultSet rs = pstmt.executeQuery()) {

            while (rs.next()) {
                User user = new User();
                user.setUserId(rs.getInt("user_id"));
                user.setUsername(rs.getString("username"));
                user.setFullName(rs.getString("full_name"));
                user.setPhoneNumber(rs.getString("phone_number"));
                mechanics.add(user);
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return mechanics;
    }

    public boolean createStaffUser(User user, int roleId, String rawPassword) {
        String query = "INSERT INTO users (username, password, role_id, full_name, phone_number, address, is_active) "
                + "VALUES (?, ?, ?, ?, ?, ?, ?)";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setString(1, user.getUsername());
            pstmt.setString(2, PasswordUtil.hashPassword(rawPassword));
            pstmt.setInt(3, roleId);
            pstmt.setString(4, user.getFullName());
            pstmt.setString(5, user.getPhoneNumber());
            pstmt.setString(6, user.getAddress());
            pstmt.setBoolean(7, true);
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return false;
    }

    public User getStaffUserById(int userId) {
        String query = "SELECT u.user_id, u.username, u.role_id, u.full_name, u.phone_number, u.address, "
                + "u.created_at, u.is_active, r.role_name "
                + "FROM users u "
                + "JOIN roles r ON r.role_id = u.role_id "
                + "WHERE u.user_id = ? AND u.deleted_at IS NULL AND u.role_id IN (1, 2, 4)";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setInt(1, userId);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    User user = new User();
                    user.setUserId(rs.getInt("user_id"));
                    user.setUsername(rs.getString("username"));
                    user.setRoleId(rs.getInt("role_id"));
                    user.setRoleName(rs.getString("role_name"));
                    user.setFullName(rs.getString("full_name"));
                    user.setPhoneNumber(rs.getString("phone_number"));
                    user.setAddress(rs.getString("address"));
                    user.setCreatedAt(rs.getTimestamp("created_at"));
                    user.setActive(rs.getBoolean("is_active"));
                    return user;
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return null;
    }

    public boolean isUsernameTakenByOthers(String username, int excludedUserId) {
        String query = "SELECT COUNT(*) FROM users WHERE username = ? AND user_id <> ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setString(1, username);
            pstmt.setInt(2, excludedUserId);
            try (ResultSet rs = pstmt.executeQuery()) {
                return rs.next() && rs.getInt(1) > 0;
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return false;
    }

    public boolean updateStaffUser(User user, int roleId, String rawPassword) {
        StringBuilder query = new StringBuilder("UPDATE users SET username = ?, role_id = ?, full_name = ?, "
                + "phone_number = ?, address = ?");
        boolean updatePassword = rawPassword != null && !rawPassword.trim().isEmpty();
        if (updatePassword) {
            query.append(", password = ?");
        }
        query.append(" WHERE user_id = ? AND deleted_at IS NULL AND role_id IN (1, 2, 4)");

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query.toString())) {
            int index = 1;
            pstmt.setString(index++, user.getUsername());
            pstmt.setInt(index++, roleId);
            pstmt.setString(index++, user.getFullName());
            pstmt.setString(index++, user.getPhoneNumber());
            pstmt.setString(index++, user.getAddress());
            if (updatePassword) {
                pstmt.setString(index++, PasswordUtil.hashPassword(rawPassword));
            }
            pstmt.setInt(index, user.getUserId());
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return false;
    }

    public boolean updateStaffPhoneNumber(int userId, String phoneNumber) {
        String query = "UPDATE users SET phone_number = ? "
                + "WHERE user_id = ? AND deleted_at IS NULL AND role_id IN (2, 4)";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setString(1, phoneNumber);
            pstmt.setInt(2, userId);
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return false;
    }

    public boolean updateStaffStatus(int userId, boolean active) {
        String query = "UPDATE users SET is_active = ? WHERE user_id = ? AND deleted_at IS NULL AND role_id IN (1, 2, 4)";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setBoolean(1, active);
            pstmt.setInt(2, userId);
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return false;
    }

    public boolean softDeleteStaffUser(int userId) {
        String query = "UPDATE users SET is_active = 0, deleted_at = NOW() "
                + "WHERE user_id = ? AND deleted_at IS NULL AND role_id IN (1, 2, 4)";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(query)) {
            pstmt.setInt(1, userId);
            return pstmt.executeUpdate() > 0;
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return false;
    }
}
