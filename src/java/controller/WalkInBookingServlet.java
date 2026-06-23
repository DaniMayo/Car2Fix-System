package controller;

import dao.BookingDAO;
import dao.JobOrderDAO;
import java.io.IOException;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.sql.Time;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import util.DBConnection;
import util.PasswordUtil;

@WebServlet("/frontdesk/walkin-booking")
public class WalkInBookingServlet extends HttpServlet {
    private final BookingDAO bookingDAO = new BookingDAO();
    private final JobOrderDAO jobOrderDAO = new JobOrderDAO();

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession();

        String customerName = trim(request.getParameter("customerName"));
        String phoneNumber = trim(request.getParameter("phoneNumber"));
        String address = trim(request.getParameter("address"));
        String existingUserIdRaw = trim(request.getParameter("existingUserId"));
        String licensePlate = normalizePlate(request.getParameter("licensePlate"));
        String brandModel = trim(request.getParameter("brandModel"));
        String yearManufacturedRaw = trim(request.getParameter("yearManufactured"));
        String color = trim(request.getParameter("color"));
        String serviceTypeIdRaw = trim(request.getParameter("serviceTypeId"));
        String requestedDateRaw = trim(request.getParameter("requestedDate"));
        String requestedTimeRaw = trim(request.getParameter("requestedTime"));
        String status = trim(request.getParameter("status"));
        String notes = trim(request.getParameter("notes"));
        String staffNotes = trim(request.getParameter("staffNotes"));

        if (isBlank(customerName) || isBlank(phoneNumber) || isBlank(licensePlate)
                || isBlank(brandModel) || isBlank(serviceTypeIdRaw)
                || isBlank(requestedDateRaw) || isBlank(requestedTimeRaw)) {
            session.setAttribute("walkinError", "Please complete the required customer, vehicle, and booking details.");
            response.sendRedirect(request.getContextPath() + "/staff/walkin.jsp");
            return;
        }

        if (!"Pending".equals(status) && !"Confirmed".equals(status) && !"In Progress".equals(status)) {
            status = "Confirmed";
        }

        try {
            int yearManufactured = parseYear(yearManufacturedRaw);
            int serviceTypeId = Integer.parseInt(serviceTypeIdRaw);
            Date requestedDate = Date.valueOf(requestedDateRaw);
            Time requestedTime = Time.valueOf(requestedTimeRaw + ":00");

            createWalkInBooking(existingUserIdRaw, customerName, phoneNumber, address, licensePlate, brandModel,
                    yearManufactured, color, serviceTypeId, requestedDate, requestedTime,
                    status, notes, staffNotes, session);

            response.sendRedirect(request.getContextPath() + "/staff/walkin.jsp");
        } catch (IllegalArgumentException e) {
            session.setAttribute("walkinError", e.getMessage());
            response.sendRedirect(request.getContextPath() + "/staff/walkin.jsp");
        } catch (Exception e) {
            e.printStackTrace();
            session.setAttribute("walkinError", "Unable to create the walk-in booking right now.");
            response.sendRedirect(request.getContextPath() + "/staff/walkin.jsp");
        }
    }

    private void createWalkInBooking(String existingUserIdRaw, String customerName, String phoneNumber, String address,
            String licensePlate, String brandModel, int yearManufactured, String color,
            int serviceTypeId, Date requestedDate, Time requestedTime, String status,
            String notes, String staffNotes, HttpSession session) throws SQLException {

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            CustomerRecord customer = null;
            Integer existingUserId = null;
            if (!isBlank(existingUserIdRaw)) {
                existingUserId = Integer.valueOf(existingUserIdRaw);
                customer = findCustomerById(conn, existingUserId);
                if (customer == null) {
                    throw new IllegalArgumentException("Selected customer could not be found.");
                }
            } else {
                customer = findCustomerByPhone(conn, phoneNumber);
            }
            VehicleRecord vehicle = findVehicleByLicensePlate(conn, licensePlate);

            if (vehicle != null && customer != null && vehicle.userId != customer.userId) {
                throw new IllegalArgumentException("This license plate is already registered under another customer.");
            }
            if (vehicle != null && customer == null) {
                throw new IllegalArgumentException("This license plate already exists. Use the registered customer phone number for this vehicle.");
            }

            if (customer == null) {
                customer = createCustomer(conn, customerName, phoneNumber, address);
            } else if (existingUserId == null) {
                updateCustomerIfNeeded(conn, customer.userId, customerName, phoneNumber, address);
            }

            if (vehicle == null) {
                vehicle = createVehicle(conn, customer.userId, licensePlate, brandModel, yearManufactured, color);
            } else {
                updateVehicleIfNeeded(conn, vehicle.vehicleId, brandModel, yearManufactured, color);
            }

            ServiceTypeRecord serviceType = getServiceType(conn, serviceTypeId);
            if (serviceType == null) {
                throw new IllegalArgumentException("Please select a valid service type.");
            }

            if (bookingDAO.hasBookingConflict(vehicle.vehicleId, requestedDate, requestedTime, serviceType.estimatedDuration)) {
                throw new IllegalArgumentException("This walk-in overlaps another active booking for the same vehicle.");
            }

            String bookingId = createBooking(conn, vehicle.vehicleId, serviceType, requestedDate, requestedTime,
                    status, notes, mergeWalkInNotes(staffNotes));
            jobOrderDAO.syncJobOrderWithBooking(conn, bookingId, status, requestedDate, requestedTime);

            conn.commit();
            session.setAttribute("walkinSuccess", "Walk-in booking " + bookingId + " created successfully.");
        } catch (SQLException | IllegalArgumentException ex) {
            if (conn != null) {
                conn.rollback();
            }
            throw ex;
        } finally {
            if (conn != null) {
                try {
                    conn.setAutoCommit(true);
                    conn.close();
                } catch (SQLException ignore) {
                }
            }
        }
    }

    private CustomerRecord findCustomerByPhone(Connection conn, String phoneNumber) throws SQLException {
        String sql = "SELECT user_id, full_name, phone_number, address "
                + "FROM users WHERE role_id = 3 AND deleted_at IS NULL AND is_active = 1 AND phone_number = ? "
                + "ORDER BY user_id DESC LIMIT 1";

        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, phoneNumber);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    CustomerRecord record = new CustomerRecord();
                    record.userId = rs.getInt("user_id");
                    record.fullName = rs.getString("full_name");
                    record.phoneNumber = rs.getString("phone_number");
                    record.address = rs.getString("address");
                    return record;
                }
            }
        }
        return null;
    }

    private CustomerRecord findCustomerById(Connection conn, int userId) throws SQLException {
        String sql = "SELECT user_id, full_name, phone_number, address "
                + "FROM users WHERE user_id = ? AND role_id = 3 AND deleted_at IS NULL";

        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    CustomerRecord record = new CustomerRecord();
                    record.userId = rs.getInt("user_id");
                    record.fullName = rs.getString("full_name");
                    record.phoneNumber = rs.getString("phone_number");
                    record.address = rs.getString("address");
                    return record;
                }
            }
        }
        return null;
    }

    private VehicleRecord findVehicleByLicensePlate(Connection conn, String licensePlate) throws SQLException {
        String sql = "SELECT vehicle_id, user_id, brand_model, year_manufactured, color "
                + "FROM vehicles WHERE deleted_at IS NULL AND (is_active = 1 OR is_active IS NULL) AND UPPER(license_plate) = ? "
                + "ORDER BY vehicle_id DESC LIMIT 1";

        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, licensePlate);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    VehicleRecord record = new VehicleRecord();
                    record.vehicleId = rs.getString("vehicle_id");
                    record.userId = rs.getInt("user_id");
                    record.brandModel = rs.getString("brand_model");
                    record.yearManufactured = rs.getInt("year_manufactured");
                    record.color = rs.getString("color");
                    return record;
                }
            }
        }
        return null;
    }

    private CustomerRecord createCustomer(Connection conn, String customerName, String phoneNumber, String address) throws SQLException {
        String username = generateUniqueUsername(conn, customerName, phoneNumber);
        String password = PasswordUtil.hashPassword("walkin123");
        String sql = "INSERT INTO users (username, password, role_id, full_name, phone_number, address, is_active) "
                + "VALUES (?, ?, 3, ?, ?, ?, 1)";

        try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
            ps.setString(1, username);
            ps.setString(2, password);
            ps.setString(3, customerName);
            ps.setString(4, phoneNumber);
            ps.setString(5, emptyToNull(address));
            ps.executeUpdate();

            try (ResultSet keys = ps.getGeneratedKeys()) {
                if (keys.next()) {
                    CustomerRecord record = new CustomerRecord();
                    record.userId = keys.getInt(1);
                    record.fullName = customerName;
                    record.phoneNumber = phoneNumber;
                    record.address = address;
                    return record;
                }
            }
        }

        throw new SQLException("Unable to create customer record.");
    }

    private void updateCustomerIfNeeded(Connection conn, int userId, String customerName, String phoneNumber, String address) throws SQLException {
        String sql = "UPDATE users SET full_name = ?, phone_number = ?, address = COALESCE(?, address) WHERE user_id = ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, customerName);
            ps.setString(2, phoneNumber);
            ps.setString(3, emptyToNull(address));
            ps.setInt(4, userId);
            ps.executeUpdate();
        }
    }

    private VehicleRecord createVehicle(Connection conn, int userId, String licensePlate,
            String brandModel, int yearManufactured, String color) throws SQLException {
        String vehicleId = generateNextPrefixedId(conn, "vehicles", "vehicle_id", "V", 5);
        String sql = "INSERT INTO vehicles (vehicle_id, license_plate, brand_model, year_manufactured, user_id, car_photo, color, is_active) "
                + "VALUES (?, ?, ?, ?, ?, '', ?, 1)";

        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, vehicleId);
            ps.setString(2, licensePlate);
            ps.setString(3, brandModel);
            if (yearManufactured > 0) {
                ps.setInt(4, yearManufactured);
            } else {
                ps.setNull(4, java.sql.Types.INTEGER);
            }
            ps.setInt(5, userId);
            ps.setString(6, emptyToNull(color));
            ps.executeUpdate();
        }

        VehicleRecord record = new VehicleRecord();
        record.vehicleId = vehicleId;
        record.userId = userId;
        record.brandModel = brandModel;
        record.yearManufactured = yearManufactured;
        record.color = color;
        return record;
    }

    private void updateVehicleIfNeeded(Connection conn, String vehicleId, String brandModel,
            int yearManufactured, String color) throws SQLException {
        String sql = "UPDATE vehicles SET brand_model = ?, year_manufactured = ?, color = ? WHERE vehicle_id = ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, brandModel);
            if (yearManufactured > 0) {
                ps.setInt(2, yearManufactured);
            } else {
                ps.setNull(2, java.sql.Types.INTEGER);
            }
            ps.setString(3, emptyToNull(color));
            ps.setString(4, vehicleId);
            ps.executeUpdate();
        }
    }

    private ServiceTypeRecord getServiceType(Connection conn, int serviceTypeId) throws SQLException {
        String sql = "SELECT * FROM service_types WHERE service_id = ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, serviceTypeId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    ServiceTypeRecord record = new ServiceTypeRecord();
                    record.serviceId = rs.getInt("service_id");
                    record.serviceName = rs.getString("service_name");
                    record.estimatedDuration = resolveEstimatedDuration(rs);
                    return record;
                }
            }
        }
        return null;
    }

    private String createBooking(Connection conn, String vehicleId, ServiceTypeRecord serviceType,
            Date requestedDate, Time requestedTime, String status, String notes, String staffNotes) throws SQLException {
        String bookingId = generateNextPrefixedId(conn, "bookings", "booking_id", "B", 3);
        String sql = "INSERT INTO bookings (booking_id, vehicle_id, service_type_id, service_type, requested_date, "
                + "requested_time, status, notes, staff_notes, booked_at, confirmed_at, is_active) "
                + "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, NOW(), ?, 1)";

        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, bookingId);
            ps.setString(2, vehicleId);
            ps.setInt(3, serviceType.serviceId);
            ps.setString(4, serviceType.serviceName);
            ps.setDate(5, requestedDate);
            ps.setTime(6, requestedTime);
            ps.setString(7, status);
            ps.setString(8, emptyToNull(notes));
            ps.setString(9, emptyToNull(staffNotes));
            if ("Confirmed".equals(status) || "In Progress".equals(status)) {
                ps.setTimestamp(10, new java.sql.Timestamp(System.currentTimeMillis()));
            } else {
                ps.setNull(10, java.sql.Types.TIMESTAMP);
            }
            ps.executeUpdate();
        }
        return bookingId;
    }

    private String generateUniqueUsername(Connection conn, String customerName, String phoneNumber) throws SQLException {
        String digits = phoneNumber.replaceAll("[^0-9]", "");
        String namePart = customerName.toLowerCase().replaceAll("[^a-z0-9]+", "");
        if (namePart.isEmpty()) {
            namePart = "walkin";
        }
        String base = "walkin_" + namePart;
        if (!digits.isEmpty()) {
            base += "_" + digits.substring(Math.max(0, digits.length() - 4));
        }

        String candidate = base;
        int counter = 1;
        while (usernameExists(conn, candidate)) {
            candidate = base + "_" + counter++;
        }
        return candidate;
    }

    private boolean usernameExists(Connection conn, String username) throws SQLException {
        String sql = "SELECT COUNT(*) FROM users WHERE username = ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, username);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() && rs.getInt(1) > 0;
            }
        }
    }

    private String generateNextPrefixedId(Connection conn, String tableName, String columnName,
            String prefix, int digits) throws SQLException {
        String sql = "SELECT MAX(CAST(SUBSTRING(" + columnName + ", " + (prefix.length() + 1) + ") AS UNSIGNED)) AS max_id "
                + "FROM " + tableName + " WHERE " + columnName + " REGEXP ?";

        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, "^" + prefix + "[0-9]+$");
            try (ResultSet rs = ps.executeQuery()) {
                int nextNumber = 1;
                if (rs.next()) {
                    nextNumber = rs.getInt("max_id") + 1;
                    if (rs.wasNull()) {
                        nextNumber = 1;
                    }
                }
                return String.format(prefix + "%0" + digits + "d", nextNumber);
            }
        }
    }

    private int parseYear(String rawYear) {
        if (isBlank(rawYear)) {
            return 0;
        }
        int year = Integer.parseInt(rawYear);
        if (year < 1950 || year > 2100) {
            throw new IllegalArgumentException("Please enter a valid manufactured year.");
        }
        return year;
    }

    private String mergeWalkInNotes(String staffNotes) {
        if (isBlank(staffNotes)) {
            return "Created by front desk as walk-in booking.";
        }
        return "Created by front desk as walk-in booking. | " + staffNotes;
    }

    private String normalizePlate(String plate) {
        String value = trim(plate);
        return value != null ? value.toUpperCase() : null;
    }

    private String trim(String value) {
        return value == null ? null : value.trim();
    }

    private boolean isBlank(String value) {
        return value == null || value.trim().isEmpty();
    }

    private String emptyToNull(String value) {
        return isBlank(value) ? null : value.trim();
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

        return 60;
    }

    private Integer getOptionalInt(ResultSet rs, String columnName) {
        try {
            int value = rs.getInt(columnName);
            return rs.wasNull() ? null : value;
        } catch (SQLException e) {
            return null;
        }
    }

    private static class CustomerRecord {
        int userId;
        String fullName;
        String phoneNumber;
        String address;
    }

    private static class VehicleRecord {
        String vehicleId;
        int userId;
        String brandModel;
        int yearManufactured;
        String color;
    }

    private static class ServiceTypeRecord {
        int serviceId;
        String serviceName;
        int estimatedDuration;
    }
}
