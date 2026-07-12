package dao;

import util.DBConnection;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Date;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class AdminDashboardDAO {

    public Map<String, Object> getOverviewStats() {
        Map<String, Object> stats = new HashMap<>();
        stats.put("totalUsers", 0);
        stats.put("totalVehicles", 0);
        stats.put("totalBookingsThisMonth", 0);
        stats.put("totalRevenueThisMonth", BigDecimal.ZERO);
        stats.put("totalRevenueAllTime", BigDecimal.ZERO);
        stats.put("previousMonthRevenue", BigDecimal.ZERO);
        stats.put("pendingBookings", 0);
        stats.put("activeMechanicsOnDuty", 0);
        stats.put("lowStockParts", 0);
        stats.put("jobsCompletedThisMonth", 0);
        stats.put("inventoryValue", BigDecimal.ZERO);
        stats.put("outOfStockParts", 0);
        stats.put("revenueDeltaPercent", BigDecimal.ZERO);

        String sql = "SELECT "
                + "(SELECT COUNT(*) FROM users WHERE deleted_at IS NULL) AS total_users, "
                + "(SELECT COUNT(*) FROM vehicles WHERE deleted_at IS NULL) AS total_vehicles, "
                + "(SELECT COUNT(*) FROM bookings "
                + " WHERE YEAR(booked_at) = YEAR(CURDATE()) "
                + " AND MONTH(booked_at) = MONTH(CURDATE())) AS month_bookings, "
                + "(SELECT COALESCE(SUM(total_amount), 0) FROM payments "
                + " WHERE payment_status = 'Paid' "
                + " AND YEAR(COALESCE(DATE(payment_date), gen_date)) = YEAR(CURDATE()) "
                + " AND MONTH(COALESCE(DATE(payment_date), gen_date)) = MONTH(CURDATE())) AS month_revenue, "
                + "(SELECT COALESCE(SUM(total_amount), 0) FROM payments "
                + " WHERE payment_status = 'Paid') AS all_time_revenue, "
                + "(SELECT COALESCE(SUM(total_amount), 0) FROM payments "
                + " WHERE payment_status = 'Paid' "
                + " AND YEAR(COALESCE(DATE(payment_date), gen_date)) = YEAR(DATE_SUB(CURDATE(), INTERVAL 1 MONTH)) "
                + " AND MONTH(COALESCE(DATE(payment_date), gen_date)) = MONTH(DATE_SUB(CURDATE(), INTERVAL 1 MONTH))) AS previous_month_revenue, "
                + "(SELECT COUNT(*) FROM bookings WHERE status = 'Pending') AS pending_bookings, "
                + "(SELECT COUNT(DISTINCT j.mechanic_id) FROM job_orders j "
                + " JOIN users u ON u.user_id = j.mechanic_id "
                + " LEFT JOIN bookings b ON b.booking_id = j.booking_id "
                + " WHERE u.role_id = 4 AND u.is_active = TRUE "
                + " AND (j.status = 'In Progress' OR b.requested_date = CURDATE())) AS active_mechanics, "
                + "(SELECT COUNT(*) FROM parts WHERE quantity_on_hand <= min_threshold AND quantity_on_hand > 0) AS low_stock_parts, "
                + "(SELECT COUNT(*) FROM parts WHERE quantity_on_hand <= 0) AS out_of_stock_parts, "
                + "(SELECT COUNT(*) FROM bookings "
                + " WHERE status = 'Completed' "
                + " AND YEAR(COALESCE(completed_at, booked_at)) = YEAR(CURDATE()) "
                + " AND MONTH(COALESCE(completed_at, booked_at)) = MONTH(CURDATE())) AS completed_jobs, "
                + "(SELECT COALESCE(SUM(unit_price * quantity_on_hand), 0) FROM parts) AS inventory_value";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            if (rs.next()) {
                BigDecimal monthRevenue = valueOrZero(rs.getBigDecimal("month_revenue"));
                BigDecimal allTimeRevenue = valueOrZero(rs.getBigDecimal("all_time_revenue"));
                BigDecimal previousMonthRevenue = valueOrZero(rs.getBigDecimal("previous_month_revenue"));

                stats.put("totalUsers", rs.getInt("total_users"));
                stats.put("totalVehicles", rs.getInt("total_vehicles"));
                stats.put("totalBookingsThisMonth", rs.getInt("month_bookings"));
                stats.put("totalRevenueThisMonth", monthRevenue);
                stats.put("totalRevenueAllTime", allTimeRevenue);
                stats.put("previousMonthRevenue", previousMonthRevenue);
                stats.put("pendingBookings", rs.getInt("pending_bookings"));
                stats.put("activeMechanicsOnDuty", rs.getInt("active_mechanics"));
                stats.put("lowStockParts", rs.getInt("low_stock_parts"));
                stats.put("jobsCompletedThisMonth", rs.getInt("completed_jobs"));
                stats.put("inventoryValue", valueOrZero(rs.getBigDecimal("inventory_value")));
                stats.put("outOfStockParts", rs.getInt("out_of_stock_parts"));
                stats.put("revenueDeltaPercent", calculatePercentDelta(monthRevenue, previousMonthRevenue));
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return stats;
    }

    public Map<String, Object> getStaffOverview() {
        Map<String, Object> stats = new HashMap<>();
        stats.put("totalStaff", 0);
        stats.put("totalMechanics", 0);
        stats.put("totalFrontDesk", 0);
        stats.put("inactiveStaff", 0);

        String sql = "SELECT "
                + "SUM(CASE WHEN role_id IN (1, 2, 4) THEN 1 ELSE 0 END) AS total_staff, "
                + "SUM(CASE WHEN role_id = 4 AND is_active = TRUE THEN 1 ELSE 0 END) AS total_mechanics, "
                + "SUM(CASE WHEN role_id = 2 AND is_active = TRUE THEN 1 ELSE 0 END) AS total_front_desk, "
                + "SUM(CASE WHEN role_id IN (1, 2, 4) AND is_active = FALSE THEN 1 ELSE 0 END) AS inactive_staff "
                + "FROM users "
                + "WHERE deleted_at IS NULL";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            if (rs.next()) {
                stats.put("totalStaff", rs.getInt("total_staff"));
                stats.put("totalMechanics", rs.getInt("total_mechanics"));
                stats.put("totalFrontDesk", rs.getInt("total_front_desk"));
                stats.put("inactiveStaff", rs.getInt("inactive_staff"));
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return stats;
    }

    public Map<String, Object> getInventoryOverview() {
        Map<String, Object> stats = new HashMap<>();
        stats.put("totalSkus", 0);
        stats.put("lowStockCount", 0);
        stats.put("inventoryValue", BigDecimal.ZERO);
        stats.put("activeSuppliers", 0);

        String sql = "SELECT "
                + "COUNT(*) AS total_skus, "
                + "SUM(CASE WHEN quantity_on_hand <= min_threshold AND quantity_on_hand > 0 THEN 1 ELSE 0 END) AS low_stock_count, "
                + "COALESCE(SUM(unit_price * quantity_on_hand), 0) AS inventory_value, "
                + "COUNT(DISTINCT CASE WHEN supplier_id IS NOT NULL THEN supplier_id END) AS active_suppliers "
                + "FROM parts";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            if (rs.next()) {
                stats.put("totalSkus", rs.getInt("total_skus"));
                stats.put("lowStockCount", rs.getInt("low_stock_count"));
                stats.put("inventoryValue", valueOrZero(rs.getBigDecimal("inventory_value")));
                stats.put("activeSuppliers", rs.getInt("active_suppliers"));
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return stats;
    }

    public Map<String, Object> getSupplierOverview() {
        Map<String, Object> stats = new HashMap<>();
        stats.put("totalSuppliers", 0);
        stats.put("linkedSuppliers", 0);
        stats.put("suppliedInventoryValue", BigDecimal.ZERO);

        String sql = "SELECT "
                + "COUNT(*) AS total_suppliers, "
                + "SUM(CASE WHEN supplier_parts.linked_parts > 0 THEN 1 ELSE 0 END) AS linked_suppliers, "
                + "COALESCE(SUM(supplier_parts.inventory_value), 0) AS supplied_inventory_value "
                + "FROM suppliers s "
                + "LEFT JOIN ("
                + " SELECT supplier_id, COUNT(*) AS linked_parts, COALESCE(SUM(unit_price * quantity_on_hand), 0) AS inventory_value "
                + " FROM parts "
                + " GROUP BY supplier_id"
                + ") supplier_parts ON supplier_parts.supplier_id = s.supplier_id";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            if (rs.next()) {
                stats.put("totalSuppliers", rs.getInt("total_suppliers"));
                stats.put("linkedSuppliers", rs.getInt("linked_suppliers"));
                stats.put("suppliedInventoryValue", valueOrZero(rs.getBigDecimal("supplied_inventory_value")));
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return stats;
    }

    public Map<String, Object> getFinancialSummary() {
        LocalDate today = LocalDate.now();
        return getFinancialSummary(today.getYear(), today.getMonthValue());
    }

    public Map<String, Object> getFinancialSummary(int year, int month) {
        Map<String, Object> stats = new HashMap<>();
        stats.put("grossRevenue", BigDecimal.ZERO);
        stats.put("partsCost", BigDecimal.ZERO);
        stats.put("laborRevenue", BigDecimal.ZERO);
        stats.put("netProfit", BigDecimal.ZERO);
        stats.put("profitMargin", BigDecimal.ZERO);
        stats.put("revenueDeltaPercent", BigDecimal.ZERO);

        String sql = "SELECT "
                + "COALESCE(SUM(p.total_amount), 0) AS gross_revenue, "
                + "COALESCE(SUM(CASE "
                + "    WHEN j.labor_cost IS NOT NULL THEN j.labor_cost "
                + "    ELSE GREATEST(p.total_amount - COALESCE(parts_cost.total_parts_cost, 0), 0) "
                + "END), 0) AS labor_revenue, "
                + "COALESCE(SUM(COALESCE(parts_cost.total_parts_cost, 0)), 0) AS parts_cost "
                + "FROM payments p "
                + "LEFT JOIN job_orders j ON j.job_order_id = p.job_order_id "
                + "LEFT JOIN ("
                + " SELECT jop.job_order_id, SUM(jop.qty_used * pr.unit_price) AS total_parts_cost "
                + " FROM job_order_parts jop "
                + " JOIN parts pr ON pr.part_id = jop.part_id "
                + " GROUP BY jop.job_order_id"
                + ") parts_cost ON parts_cost.job_order_id = p.job_order_id "
                + "WHERE p.payment_status = 'Paid' "
                + "AND YEAR(COALESCE(DATE(p.payment_date), p.gen_date)) = ? "
                + "AND MONTH(COALESCE(DATE(p.payment_date), p.gen_date)) = ?";

        String previousSql = "SELECT COALESCE(SUM(total_amount), 0) AS previous_revenue "
                + "FROM payments "
                + "WHERE payment_status = 'Paid' "
                + "AND YEAR(COALESCE(DATE(payment_date), gen_date)) = ? "
                + "AND MONTH(COALESCE(DATE(payment_date), gen_date)) = ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             PreparedStatement previousPs = conn.prepareStatement(previousSql)) {
            YearMonth previousMonth = YearMonth.of(year, month).minusMonths(1);
            ps.setInt(1, year);
            ps.setInt(2, month);
            previousPs.setInt(1, previousMonth.getYear());
            previousPs.setInt(2, previousMonth.getMonthValue());
            BigDecimal previousRevenue = BigDecimal.ZERO;
            try (ResultSet previousRs = previousPs.executeQuery()) {
                if (previousRs.next()) {
                    previousRevenue = valueOrZero(previousRs.getBigDecimal("previous_revenue"));
                }
            }

            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    BigDecimal grossRevenue = valueOrZero(rs.getBigDecimal("gross_revenue"));
                    BigDecimal partsCost = valueOrZero(rs.getBigDecimal("parts_cost"));
                    BigDecimal laborRevenue = valueOrZero(rs.getBigDecimal("labor_revenue"));
                    BigDecimal netProfit = grossRevenue.subtract(partsCost);

                    stats.put("grossRevenue", grossRevenue);
                    stats.put("partsCost", partsCost);
                    stats.put("laborRevenue", laborRevenue);
                    stats.put("netProfit", netProfit);
                    stats.put("profitMargin", calculateMargin(netProfit, grossRevenue));
                    stats.put("revenueDeltaPercent", calculatePercentDelta(grossRevenue, previousRevenue));
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return stats;
    }

    public List<Map<String, Object>> getRecentActivities() {
        String sql = "SELECT * FROM ("
                + "SELECT booked_at AS activity_time, 'booking' AS activity_type, "
                + "CONCAT('New booking ', b.booking_id, ' created for ', COALESCE(u.full_name, 'customer')) AS activity_text, "
                + "b.status AS activity_meta "
                + "FROM bookings b "
                + "JOIN vehicles v ON v.vehicle_id = b.vehicle_id "
                + "LEFT JOIN users u ON u.user_id = v.user_id "
                + "WHERE b.booked_at IS NOT NULL "
                + "UNION ALL "
                + "SELECT b.completed_at AS activity_time, 'job_completed' AS activity_type, "
                + "CONCAT('Service completed for booking ', b.booking_id, ' (', COALESCE(b.service_type, 'Service'), ')') AS activity_text, "
                + "b.status AS activity_meta "
                + "FROM bookings b "
                + "WHERE b.completed_at IS NOT NULL "
                + "UNION ALL "
                + "SELECT u.created_at AS activity_time, 'staff' AS activity_type, "
                + "CONCAT('User registered: ', u.full_name) AS activity_text, "
                + "r.role_name AS activity_meta "
                + "FROM users u "
                + "LEFT JOIN roles r ON r.role_id = u.role_id "
                + "WHERE u.created_at IS NOT NULL AND u.role_id IN (1, 2, 3, 4) "
                + "UNION ALL "
                + "SELECT NOW() AS activity_time, 'low_stock' AS activity_type, "
                + "CONCAT('Low stock alert: ', p.part_name, ' has ', p.quantity_on_hand, ' left') AS activity_text, "
                + "COALESCE(p.category, 'Uncategorized') AS activity_meta "
                + "FROM parts p "
                + "WHERE p.quantity_on_hand <= p.min_threshold "
                + "UNION ALL "
                + "SELECT COALESCE(payment_date, TIMESTAMP(gen_date, gen_time)) AS activity_time, 'payment' AS activity_type, "
                + "CONCAT('Payment received for invoice ', inv_id) AS activity_text, "
                + "payment_status AS activity_meta "
                + "FROM payments "
                + "WHERE payment_status = 'Paid'"
                + ") activity_feed "
                + "WHERE activity_time IS NOT NULL "
                + "ORDER BY activity_time DESC "
                + "LIMIT 10";

        List<Map<String, Object>> activities = new ArrayList<>();
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                Map<String, Object> row = new LinkedHashMap<>();
                row.put("activity_time", rs.getTimestamp("activity_time"));
                row.put("activity_type", rs.getString("activity_type"));
                row.put("activity_text", rs.getString("activity_text"));
                row.put("activity_meta", rs.getString("activity_meta"));
                activities.add(row);
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return activities;
    }

    public List<Map<String, Object>> getBookingTrendLast30Days() {
        String sql = "SELECT DATE(booked_at) AS day_label, COUNT(*) AS total_count "
                + "FROM bookings "
                + "WHERE booked_at >= DATE_SUB(CURDATE(), INTERVAL 29 DAY) "
                + "GROUP BY DATE(booked_at) "
                + "ORDER BY day_label ASC";
        return getTrendRows(sql, "day_label", "total_count");
    }

    public List<Map<String, Object>> getRevenueTrendLast30Days() {
        String sql = "SELECT DATE(COALESCE(payment_date, TIMESTAMP(gen_date, gen_time))) AS day_label, "
                + "COALESCE(SUM(total_amount), 0) AS total_amount "
                + "FROM payments "
                + "WHERE payment_status = 'Paid' "
                + "AND DATE(COALESCE(payment_date, TIMESTAMP(gen_date, gen_time))) >= DATE_SUB(CURDATE(), INTERVAL 29 DAY) "
                + "GROUP BY DATE(COALESCE(payment_date, TIMESTAMP(gen_date, gen_time))) "
                + "ORDER BY day_label ASC";
        return getTrendRows(sql, "day_label", "total_amount");
    }

    public List<Map<String, Object>> getRevenueTrendByMonth(int months) {
        LocalDate today = LocalDate.now();
        return getRevenueTrendByMonth(months, today.getYear(), today.getMonthValue());
    }

    public List<Map<String, Object>> getRevenueTrendByMonth(int months, int year, int month) {
        YearMonth endMonth = YearMonth.of(year, month);
        LocalDate startDate = endMonth.minusMonths(Math.max(months - 1, 0)).atDay(1);
        LocalDate endDate = endMonth.atEndOfMonth();
        String sql = "SELECT DATE_FORMAT(COALESCE(DATE(payment_date), gen_date), '%b') AS month_label, "
                + "COALESCE(SUM(total_amount), 0) AS total_amount "
                + "FROM payments "
                + "WHERE payment_status = 'Paid' "
                + "AND COALESCE(DATE(payment_date), gen_date) BETWEEN ? AND ? "
                + "GROUP BY YEAR(COALESCE(DATE(payment_date), gen_date)), MONTH(COALESCE(DATE(payment_date), gen_date)), DATE_FORMAT(COALESCE(DATE(payment_date), gen_date), '%b') "
                + "ORDER BY YEAR(COALESCE(DATE(payment_date), gen_date)) ASC, MONTH(COALESCE(DATE(payment_date), gen_date)) ASC";
        return getTrendRows(sql, "month_label", "total_amount", Date.valueOf(startDate), Date.valueOf(endDate));
    }

    public List<Map<String, Object>> getExpenseTrendByMonth(int months) {
        LocalDate today = LocalDate.now();
        return getExpenseTrendByMonth(months, today.getYear(), today.getMonthValue());
    }

    public List<Map<String, Object>> getExpenseTrendByMonth(int months, int year, int month) {
        YearMonth endMonth = YearMonth.of(year, month);
        LocalDate startDate = endMonth.minusMonths(Math.max(months - 1, 0)).atDay(1);
        LocalDate endDate = endMonth.atEndOfMonth();
        String sql = "SELECT DATE_FORMAT(COALESCE(DATE(p.payment_date), p.gen_date), '%b') AS month_label, "
                + "COALESCE(SUM(COALESCE(parts_cost.total_parts_cost, 0)), 0) AS total_cost "
                + "FROM payments p "
                + "LEFT JOIN ("
                + " SELECT jop.job_order_id, SUM(jop.qty_used * pr.unit_price) AS total_parts_cost "
                + " FROM job_order_parts jop "
                + " JOIN parts pr ON pr.part_id = jop.part_id "
                + " GROUP BY jop.job_order_id"
                + ") parts_cost ON parts_cost.job_order_id = p.job_order_id "
                + "WHERE p.payment_status = 'Paid' "
                + "AND COALESCE(DATE(p.payment_date), p.gen_date) BETWEEN ? AND ? "
                + "GROUP BY YEAR(COALESCE(DATE(p.payment_date), p.gen_date)), MONTH(COALESCE(DATE(p.payment_date), p.gen_date)), DATE_FORMAT(COALESCE(DATE(p.payment_date), p.gen_date), '%b') "
                + "ORDER BY YEAR(COALESCE(DATE(p.payment_date), p.gen_date)) ASC, MONTH(COALESCE(DATE(p.payment_date), p.gen_date)) ASC";
        return getTrendRows(sql, "month_label", "total_cost", Date.valueOf(startDate), Date.valueOf(endDate));
    }

    public List<Map<String, Object>> getTopServices() {
        String sql = "SELECT COALESCE(service_type, 'Unknown Service') AS label_name, COUNT(*) AS total_count "
                + "FROM bookings "
                + "GROUP BY service_type "
                + "ORDER BY total_count DESC, service_type ASC "
                + "LIMIT 5";
        return getTrendRows(sql, "label_name", "total_count");
    }

    public List<Map<String, Object>> getServiceRevenueBreakdown() {
        LocalDate today = LocalDate.now();
        return getServiceRevenueBreakdown(today.getYear(), today.getMonthValue());
    }

    public List<Map<String, Object>> getServiceRevenueBreakdown(int year, int month) {
        String sql = "SELECT COALESCE(b.service_type, 'Unknown Service') AS label_name, "
                + "COALESCE(SUM(p.total_amount), 0) AS total_amount "
                + "FROM payments p "
                + "LEFT JOIN job_orders j ON j.job_order_id = p.job_order_id "
                + "LEFT JOIN bookings b ON b.booking_id = j.booking_id "
                + "WHERE p.payment_status = 'Paid' "
                + "AND YEAR(COALESCE(DATE(p.payment_date), p.gen_date)) = ? "
                + "AND MONTH(COALESCE(DATE(p.payment_date), p.gen_date)) = ? "
                + "GROUP BY b.service_type "
                + "ORDER BY total_amount DESC, label_name ASC "
                + "LIMIT 6";
        return getTrendRows(sql, "label_name", "total_amount", year, month);
    }

    public Map<String, Object> getSalesReportSummary() {
        LocalDate today = LocalDate.now();
        return getSalesReportSummary(today.getYear(), today.getMonthValue());
    }

    public Map<String, Object> getSalesReportSummary(int year, int month) {
        Map<String, Object> summary = new HashMap<>();
        summary.put("totalSales", BigDecimal.ZERO);
        summary.put("paidInvoices", 0);
        summary.put("averageSale", BigDecimal.ZERO);
        summary.put("completedJobs", 0);
        summary.put("partsUnitsUsed", 0);
        summary.put("topMechanic", "No data");
        summary.put("topMechanicJobs", 0);
        summary.put("topService", "No data");
        summary.put("topServiceRevenue", BigDecimal.ZERO);

        String sql = "SELECT "
                + "COALESCE(SUM(p.total_amount), 0) AS total_sales, "
                + "COUNT(*) AS paid_invoices, "
                + "COUNT(DISTINCT p.job_order_id) AS completed_jobs, "
                + "COALESCE(SUM(parts_usage.qty_used_total), 0) AS parts_units_used "
                + "FROM payments p "
                + "LEFT JOIN ("
                + " SELECT job_order_id, SUM(qty_used) AS qty_used_total "
                + " FROM job_order_parts "
                + " GROUP BY job_order_id"
                + ") parts_usage ON parts_usage.job_order_id = p.job_order_id "
                + "WHERE p.payment_status = 'Paid' "
                + "AND YEAR(COALESCE(DATE(p.payment_date), p.gen_date)) = ? "
                + "AND MONTH(COALESCE(DATE(p.payment_date), p.gen_date)) = ?";

        String topMechanicSql = "SELECT u.full_name AS mechanic_name, COUNT(*) AS jobs_count "
                + "FROM payments p "
                + "JOIN job_orders j ON j.job_order_id = p.job_order_id "
                + "JOIN users u ON u.user_id = j.mechanic_id "
                + "WHERE p.payment_status = 'Paid' "
                + "AND YEAR(COALESCE(DATE(p.payment_date), p.gen_date)) = ? "
                + "AND MONTH(COALESCE(DATE(p.payment_date), p.gen_date)) = ? "
                + "GROUP BY u.user_id, u.full_name "
                + "ORDER BY jobs_count DESC, u.full_name ASC "
                + "LIMIT 1";

        String topServiceSql = "SELECT COALESCE(b.service_type, 'Unknown Service') AS service_name, "
                + "COALESCE(SUM(p.total_amount), 0) AS service_revenue "
                + "FROM payments p "
                + "JOIN job_orders j ON j.job_order_id = p.job_order_id "
                + "JOIN bookings b ON b.booking_id = j.booking_id "
                + "WHERE p.payment_status = 'Paid' "
                + "AND YEAR(COALESCE(DATE(p.payment_date), p.gen_date)) = ? "
                + "AND MONTH(COALESCE(DATE(p.payment_date), p.gen_date)) = ? "
                + "GROUP BY b.service_type "
                + "ORDER BY service_revenue DESC, service_name ASC "
                + "LIMIT 1";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             PreparedStatement topMechanicPs = conn.prepareStatement(topMechanicSql);
             PreparedStatement topServicePs = conn.prepareStatement(topServiceSql)) {
            setParameters(ps, year, month);
            setParameters(topMechanicPs, year, month);
            setParameters(topServicePs, year, month);

            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    BigDecimal totalSales = valueOrZero(rs.getBigDecimal("total_sales"));
                    int paidInvoices = rs.getInt("paid_invoices");
                    summary.put("totalSales", totalSales);
                    summary.put("paidInvoices", paidInvoices);
                    summary.put("averageSale", paidInvoices > 0
                            ? totalSales.divide(BigDecimal.valueOf(paidInvoices), 2, RoundingMode.HALF_UP)
                            : BigDecimal.ZERO);
                    summary.put("completedJobs", rs.getInt("completed_jobs"));
                    summary.put("partsUnitsUsed", rs.getInt("parts_units_used"));
                }
            }

            try (ResultSet topMechanicRs = topMechanicPs.executeQuery()) {
                if (topMechanicRs.next()) {
                    summary.put("topMechanic", topMechanicRs.getString("mechanic_name"));
                    summary.put("topMechanicJobs", topMechanicRs.getInt("jobs_count"));
                }
            }

            try (ResultSet topServiceRs = topServicePs.executeQuery()) {
                if (topServiceRs.next()) {
                    summary.put("topService", topServiceRs.getString("service_name"));
                    summary.put("topServiceRevenue", valueOrZero(topServiceRs.getBigDecimal("service_revenue")));
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return summary;
    }

    public Map<String, Object> getPaymentReportSummary() {
        LocalDate today = LocalDate.now();
        return getPaymentReportSummary(today.getYear(), today.getMonthValue());
    }

    public Map<String, Object> getPaymentReportSummary(int year, int month) {
        Map<String, Object> summary = new HashMap<>();
        summary.put("paidInvoices", 0);
        summary.put("unpaidInvoices", 0);
        summary.put("totalCollected", BigDecimal.ZERO);
        summary.put("outstandingBalance", BigDecimal.ZERO);

        String sql = "SELECT "
                + "SUM(CASE WHEN payment_status = 'Paid' THEN 1 ELSE 0 END) AS paid_invoices, "
                + "SUM(CASE WHEN payment_status <> 'Paid' THEN 1 ELSE 0 END) AS unpaid_invoices, "
                + "COALESCE(SUM(CASE WHEN payment_status = 'Paid' THEN total_amount ELSE 0 END), 0) AS total_collected, "
                + "COALESCE(SUM(CASE WHEN payment_status <> 'Paid' THEN total_amount ELSE 0 END), 0) AS outstanding_balance "
                + "FROM payments "
                + "WHERE YEAR(COALESCE(DATE(payment_date), gen_date)) = ? "
                + "AND MONTH(COALESCE(DATE(payment_date), gen_date)) = ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            setParameters(ps, year, month);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    summary.put("paidInvoices", rs.getInt("paid_invoices"));
                    summary.put("unpaidInvoices", rs.getInt("unpaid_invoices"));
                    summary.put("totalCollected", valueOrZero(rs.getBigDecimal("total_collected")));
                    summary.put("outstandingBalance", valueOrZero(rs.getBigDecimal("outstanding_balance")));
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        return summary;
    }

    public List<Map<String, Object>> getMechanicProductivityReport() {
        LocalDate today = LocalDate.now();
        return getMechanicProductivityReport(today.getYear(), today.getMonthValue());
    }

    public List<Map<String, Object>> getMechanicProductivityReport(int year, int month) {
        String sql = "SELECT "
                + "u.full_name AS mechanic_name, "
                + "COUNT(DISTINCT CASE WHEN j.status = 'Completed' "
                + " AND j.completed_at IS NOT NULL "
                + " AND YEAR(j.completed_at) = ? "
                + " AND MONTH(j.completed_at) = ? "
                + " THEN j.job_order_id END) AS completed_jobs, "
                + "COUNT(DISTINCT CASE WHEN j.status IN ('Assigned', 'In Progress', 'Awaiting Parts', 'Quality Check') "
                + " AND j.start_date IS NOT NULL "
                + " AND YEAR(j.start_date) = ? "
                + " AND MONTH(j.start_date) = ? "
                + " THEN j.job_order_id END) AS open_jobs, "
                + "COALESCE(SUM(CASE WHEN p.payment_status = 'Paid' "
                + " AND YEAR(COALESCE(DATE(p.payment_date), p.gen_date)) = ? "
                + " AND MONTH(COALESCE(DATE(p.payment_date), p.gen_date)) = ? "
                + " THEN p.total_amount ELSE 0 END), 0) AS sales_generated, "
                + "AVG(CASE WHEN j.completed_at IS NOT NULL AND j.start_date IS NOT NULL AND j.start_time IS NOT NULL "
                + " AND YEAR(j.completed_at) = ? "
                + " AND MONTH(j.completed_at) = ? "
                + " THEN TIMESTAMPDIFF(MINUTE, TIMESTAMP(j.start_date, j.start_time), j.completed_at) END) AS avg_completion_minutes "
                + "FROM users u "
                + "LEFT JOIN job_orders j ON j.mechanic_id = u.user_id "
                + "LEFT JOIN payments p ON p.job_order_id = j.job_order_id "
                + "WHERE u.role_id = 4 AND u.deleted_at IS NULL "
                + "GROUP BY u.user_id, u.full_name "
                + "HAVING completed_jobs > 0 "
                + "OR open_jobs > 0 "
                + "OR sales_generated > 0 "
                + "OR avg_completion_minutes IS NOT NULL "
                + "ORDER BY sales_generated DESC, completed_jobs DESC, u.full_name ASC";
        return runQuery(sql, year, month, year, month, year, month, year, month);
    }

    public List<Map<String, Object>> getPartUsageReport() {
        LocalDate today = LocalDate.now();
        return getPartUsageReport(today.getYear(), today.getMonthValue());
    }

    public List<Map<String, Object>> getPartUsageReport(int year, int month) {
        String sql = "SELECT "
                + "p.part_name, "
                + "COALESCE(NULLIF(p.category, ''), 'Uncategorized') AS category, "
                + "SUM(jop.qty_used) AS total_qty_used, "
                + "COUNT(DISTINCT jop.job_order_id) AS jobs_touched, "
                + "COALESCE(SUM(jop.qty_used * p.unit_price), 0) AS usage_value "
                + "FROM job_order_parts jop "
                + "JOIN parts p ON p.part_id = jop.part_id "
                + "JOIN job_orders j ON j.job_order_id = jop.job_order_id "
                + "LEFT JOIN payments pay ON pay.job_order_id = j.job_order_id "
                + "WHERE pay.payment_status = 'Paid' "
                + "AND YEAR(COALESCE(DATE(pay.payment_date), pay.gen_date)) = ? "
                + "AND MONTH(COALESCE(DATE(pay.payment_date), pay.gen_date)) = ? "
                + "GROUP BY p.part_id, p.part_name, p.category "
                + "ORDER BY total_qty_used DESC, usage_value DESC, p.part_name ASC "
                + "LIMIT 8";
        return runQuery(sql, year, month);
    }

    public List<Map<String, Object>> getSalesByServiceReport() {
        LocalDate today = LocalDate.now();
        return getSalesByServiceReport(today.getYear(), today.getMonthValue());
    }

    public List<Map<String, Object>> getSalesByServiceReport(int year, int month) {
        String sql = "SELECT "
                + "COALESCE(b.service_type, 'Unknown Service') AS service_name, "
                + "COUNT(*) AS invoice_count, "
                + "COALESCE(SUM(p.total_amount), 0) AS total_sales, "
                + "COALESCE(AVG(p.total_amount), 0) AS average_sale "
                + "FROM payments p "
                + "JOIN job_orders j ON j.job_order_id = p.job_order_id "
                + "JOIN bookings b ON b.booking_id = j.booking_id "
                + "WHERE p.payment_status = 'Paid' "
                + "AND YEAR(COALESCE(DATE(p.payment_date), p.gen_date)) = ? "
                + "AND MONTH(COALESCE(DATE(p.payment_date), p.gen_date)) = ? "
                + "GROUP BY b.service_type "
                + "ORDER BY total_sales DESC, service_name ASC";
        return runQuery(sql, year, month);
    }

    public List<Map<String, Object>> getMechanicWorkload() {
        String sql = "SELECT u.full_name AS label_name, "
                + "SUM(CASE WHEN j.status IN ('Assigned', 'In Progress', 'Awaiting Parts', 'Quality Check') THEN 1 ELSE 0 END) AS total_count "
                + "FROM users u "
                + "LEFT JOIN job_orders j ON j.mechanic_id = u.user_id "
                + "WHERE u.role_id = 4 AND u.deleted_at IS NULL "
                + "GROUP BY u.user_id, u.full_name "
                + "ORDER BY total_count DESC, u.full_name ASC";
        return getTrendRows(sql, "label_name", "total_count");
    }

    public List<Map<String, Object>> getLowStockAlerts(int limit) {
        String sql = "SELECT p.part_id, p.part_name, p.category, p.quantity_on_hand, p.min_threshold, "
                + "p.unit_price, s.supplier_name "
                + "FROM parts p "
                + "LEFT JOIN suppliers s ON s.supplier_id = p.supplier_id "
                + "WHERE p.quantity_on_hand <= p.min_threshold "
                + "ORDER BY p.quantity_on_hand ASC, p.part_name ASC "
                + "LIMIT ?";
        return runQuery(sql, limit);
    }

    public List<Map<String, Object>> getRecentCompletedServices(int limit) {
        String sql = "SELECT b.booking_id, b.service_type, b.completed_at, "
                + "u.full_name AS customer_name, v.license_plate, v.brand_model "
                + "FROM bookings b "
                + "JOIN vehicles v ON v.vehicle_id = b.vehicle_id "
                + "LEFT JOIN users u ON u.user_id = v.user_id "
                + "WHERE b.status = 'Completed' OR b.completed_at IS NOT NULL "
                + "ORDER BY COALESCE(b.completed_at, b.booked_at) DESC "
                + "LIMIT ?";
        return runQuery(sql, limit);
    }

    public List<Map<String, Object>> getStaffMembers(String roleFilter, String searchTerm) {
        StringBuilder sql = new StringBuilder(
                "SELECT u.user_id, u.username, u.full_name, u.phone_number, u.address, u.is_active, u.created_at, "
                + "r.role_name, CONCAT('EMP-', LPAD(u.user_id, 3, '0')) AS employee_code "
                + "FROM users u "
                + "JOIN roles r ON r.role_id = u.role_id "
                + "WHERE u.deleted_at IS NULL AND u.role_id IN (1, 2, 4)");

        List<Object> params = new ArrayList<>();
        if (roleFilter != null && !roleFilter.trim().isEmpty() && !"all".equalsIgnoreCase(roleFilter)) {
            String normalized = roleFilter.trim().toLowerCase();
            if ("mechanic".equals(normalized)) {
                sql.append(" AND u.role_id = 4");
            } else if ("staff".equals(normalized) || "frontdesk".equals(normalized)) {
                sql.append(" AND u.role_id = 2");
            } else if ("admin".equals(normalized)) {
                sql.append(" AND u.role_id = 1");
            }
        }
        if (searchTerm != null && !searchTerm.trim().isEmpty()) {
            sql.append(" AND (LOWER(u.full_name) LIKE ? OR LOWER(u.username) LIKE ?)");
            String like = "%" + searchTerm.trim().toLowerCase() + "%";
            params.add(like);
            params.add(like);
        }

        sql.append(" ORDER BY u.is_active DESC, u.role_id ASC, u.full_name ASC");
        return runQuery(sql.toString(), params.toArray());
    }

    public List<Map<String, Object>> getInventoryItems(String stockFilter, String searchTerm) {
        StringBuilder sql = new StringBuilder(
                "SELECT p.part_id, p.part_name, p.category, p.unit_price, p.quantity_on_hand, p.min_threshold, "
                + "s.supplier_name, (p.unit_price * p.quantity_on_hand) AS stock_value "
                + "FROM parts p "
                + "LEFT JOIN suppliers s ON s.supplier_id = p.supplier_id "
                + "WHERE 1 = 1");

        List<Object> params = new ArrayList<>();
        if ("low".equalsIgnoreCase(stockFilter)) {
            sql.append(" AND p.quantity_on_hand <= p.min_threshold AND p.quantity_on_hand > 0");
        } else if ("out".equalsIgnoreCase(stockFilter)) {
            sql.append(" AND p.quantity_on_hand <= 0");
        }
        if (searchTerm != null && !searchTerm.trim().isEmpty()) {
            sql.append(" AND (LOWER(p.part_name) LIKE ? OR LOWER(p.part_id) LIKE ? OR LOWER(COALESCE(s.supplier_name, '')) LIKE ?)");
            String like = "%" + searchTerm.trim().toLowerCase() + "%";
            params.add(like);
            params.add(like);
            params.add(like);
        }

        sql.append(" ORDER BY (p.quantity_on_hand <= p.min_threshold) DESC, p.quantity_on_hand ASC, p.part_name ASC");
        return runQuery(sql.toString(), params.toArray());
    }

    public List<Map<String, Object>> getSuppliers(String searchTerm) {
        StringBuilder sql = new StringBuilder(
                "SELECT s.supplier_id, s.supplier_name, s.supplier_contact_info, "
                + "COUNT(p.part_id) AS linked_parts, "
                + "COALESCE(SUM(p.unit_price * p.quantity_on_hand), 0) AS inventory_value, "
                + "COALESCE(SUM(CASE WHEN p.quantity_on_hand <= p.min_threshold THEN 1 ELSE 0 END), 0) AS low_stock_items, "
                + "GROUP_CONCAT(DISTINCT COALESCE(NULLIF(p.category, ''), 'Uncategorized') ORDER BY COALESCE(NULLIF(p.category, ''), 'Uncategorized') SEPARATOR ', ') AS categories "
                + "FROM suppliers s "
                + "LEFT JOIN parts p ON p.supplier_id = s.supplier_id "
                + "WHERE 1 = 1");

        List<Object> params = new ArrayList<>();
        if (searchTerm != null && !searchTerm.trim().isEmpty()) {
            sql.append(" AND (LOWER(s.supplier_name) LIKE ? OR LOWER(COALESCE(s.supplier_contact_info, '')) LIKE ?)");
            String like = "%" + searchTerm.trim().toLowerCase() + "%";
            params.add(like);
            params.add(like);
        }

        sql.append(" GROUP BY s.supplier_id, s.supplier_name, s.supplier_contact_info ");
        sql.append(" ORDER BY s.supplier_name ASC");
        return runQuery(sql.toString(), params.toArray());
    }

    public List<Map<String, Object>> getUsersPreview() {
        return getStaffMembers("all", null);
    }

    public List<Map<String, Object>> getVehiclesPreview() {
        String sql = "SELECT v.vehicle_id, v.license_plate, v.brand_model, v.is_active, v.deleted_at, v.deletion_reason, "
                + "u.full_name AS customer_name "
                + "FROM vehicles v "
                + "LEFT JOIN users u ON u.user_id = v.user_id "
                + "ORDER BY CASE WHEN v.deleted_at IS NULL THEN 0 ELSE 1 END, v.vehicle_id DESC "
                + "LIMIT 12";
        return runQuery(sql);
    }

    public List<Map<String, Object>> getServiceTypesPreview() {
        String sql = "SELECT service_id, service_name, description, base_price, category "
                + "FROM service_types "
                + "ORDER BY category ASC, service_name ASC "
                + "LIMIT 12";
        return runQuery(sql);
    }

    public List<Map<String, Object>> getPartsPreview() {
        return getInventoryItems(null, null);
    }

    public List<Map<String, Object>> getSuppliersPreview() {
        return getSuppliers(null);
    }

    public List<Map<String, Object>> getBookingsPreview() {
        String sql = "SELECT b.booking_id, b.service_type, b.requested_date, b.requested_time, b.status, "
                + "u.full_name AS customer_name, v.license_plate "
                + "FROM bookings b "
                + "JOIN vehicles v ON v.vehicle_id = b.vehicle_id "
                + "LEFT JOIN users u ON u.user_id = v.user_id "
                + "ORDER BY b.booked_at DESC, b.requested_date DESC "
                + "LIMIT 12";
        return runQuery(sql);
    }

    public List<Map<String, Object>> getJobOrdersPreview() {
        String sql = "SELECT j.job_order_id, j.booking_id, j.status, j.start_date, j.start_time, j.labor_cost, "
                + "mechanic.full_name AS mechanic_name, b.service_type, v.license_plate "
                + "FROM job_orders j "
                + "LEFT JOIN users mechanic ON mechanic.user_id = j.mechanic_id "
                + "LEFT JOIN bookings b ON b.booking_id = j.booking_id "
                + "LEFT JOIN vehicles v ON v.vehicle_id = b.vehicle_id "
                + "ORDER BY j.job_order_id DESC "
                + "LIMIT 12";
        return runQuery(sql);
    }

    public List<Map<String, Object>> getPaymentsPreview() {
        return getTransactionLog(12);
    }

    public List<Map<String, Object>> getTransactionLog(int limit) {
        LocalDate today = LocalDate.now();
        return getTransactionLog(limit, today.getYear(), today.getMonthValue());
    }

    public List<Map<String, Object>> getTransactionLog(int limit, int year, int month) {
        String sql = "SELECT p.inv_id, p.job_order_id, p.total_amount, p.payment_status, p.payment_method, p.gen_date, p.payment_date, "
                + "b.service_type, u.full_name AS customer_name "
                + "FROM payments p "
                + "LEFT JOIN job_orders j ON j.job_order_id = p.job_order_id "
                + "LEFT JOIN bookings b ON b.booking_id = j.booking_id "
                + "LEFT JOIN vehicles v ON v.vehicle_id = b.vehicle_id "
                + "LEFT JOIN users u ON u.user_id = v.user_id "
                + "WHERE YEAR(COALESCE(DATE(p.payment_date), p.gen_date)) = ? "
                + "AND MONTH(COALESCE(DATE(p.payment_date), p.gen_date)) = ? "
                + "ORDER BY COALESCE(p.payment_date, TIMESTAMP(p.gen_date, p.gen_time)) DESC "
                + "LIMIT ?";
        return runQuery(sql, year, month, limit);
    }

    public List<Map<String, Object>> getRolesPreview() {
        String sql = "SELECT r.role_id, r.role_name, COUNT(u.user_id) AS user_count "
                + "FROM roles r "
                + "LEFT JOIN users u ON u.role_id = r.role_id AND u.deleted_at IS NULL "
                + "GROUP BY r.role_id, r.role_name "
                + "ORDER BY r.role_id ASC";
        return runQuery(sql);
    }

    public List<Map<String, Object>> getDeletionReasonsPreview() {
        String sql = "SELECT reason_id, reason_code, reason_description, category "
                + "FROM deletion_reasons "
                + "ORDER BY category ASC, reason_code ASC";
        return runQuery(sql);
    }

    private List<Map<String, Object>> getTrendRows(String sql, String labelColumn, String valueColumn, Object... params) {
        List<Map<String, Object>> rows = new ArrayList<>();
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            setParameters(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("label", rs.getObject(labelColumn));
                    row.put("value", rs.getObject(valueColumn));
                    rows.add(row);
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return rows;
    }

    private List<Map<String, Object>> runQuery(String sql, Object... params) {
        List<Map<String, Object>> rows = new ArrayList<>();
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            setParameters(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    rows.add(resultSetRow(rs));
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return rows;
    }

    private void setParameters(PreparedStatement ps, Object... params) throws SQLException {
        if (params == null) {
            return;
        }
        for (int i = 0; i < params.length; i++) {
            ps.setObject(i + 1, params[i]);
        }
    }

    private BigDecimal valueOrZero(BigDecimal value) {
        return value == null ? BigDecimal.ZERO : value;
    }

    private BigDecimal calculatePercentDelta(BigDecimal current, BigDecimal previous) {
        current = valueOrZero(current);
        previous = valueOrZero(previous);
        if (previous.compareTo(BigDecimal.ZERO) == 0) {
            return current.compareTo(BigDecimal.ZERO) > 0 ? BigDecimal.valueOf(100) : BigDecimal.ZERO;
        }
        return current.subtract(previous)
                .multiply(BigDecimal.valueOf(100))
                .divide(previous, 2, RoundingMode.HALF_UP);
    }

    private BigDecimal calculateMargin(BigDecimal amount, BigDecimal revenue) {
        amount = valueOrZero(amount);
        revenue = valueOrZero(revenue);
        if (revenue.compareTo(BigDecimal.ZERO) == 0) {
            return BigDecimal.ZERO;
        }
        return amount.multiply(BigDecimal.valueOf(100))
                .divide(revenue, 2, RoundingMode.HALF_UP);
    }

    private Map<String, Object> resultSetRow(ResultSet rs) throws SQLException {
        Map<String, Object> row = new LinkedHashMap<>();
        for (int i = 1; i <= rs.getMetaData().getColumnCount(); i++) {
            row.put(rs.getMetaData().getColumnLabel(i), rs.getObject(i));
        }
        return row;
    }
}
