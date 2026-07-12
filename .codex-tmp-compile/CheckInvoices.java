import java.sql.*;
public class CheckInvoices {
  public static void main(String[] args) throws Exception {
    Class.forName("com.mysql.cj.jdbc.Driver");
    try (Connection c = DriverManager.getConnection("jdbc:mysql://localhost:3306/car2fix_v6_seedcheck?useSSL=false&serverTimezone=UTC", "root", "")) {
      System.out.println("-- completed jobs --");
      try (PreparedStatement ps = c.prepareStatement("SELECT job_order_id, booking_id, status, labor_cost, completed_at FROM job_orders ORDER BY completed_at DESC LIMIT 10"); ResultSet rs = ps.executeQuery()) {
        while (rs.next()) {
          System.out.println(rs.getString(1)+" | "+rs.getString(2)+" | "+rs.getString(3)+" | "+rs.getString(4)+" | "+rs.getString(5));
        }
      }
      System.out.println("-- payments --");
      try (PreparedStatement ps = c.prepareStatement("SELECT inv_id, job_order_id, total_amount, payment_status, gen_date, gen_time FROM payments ORDER BY gen_date DESC, gen_time DESC LIMIT 10"); ResultSet rs = ps.executeQuery()) {
        while (rs.next()) {
          System.out.println(rs.getString(1)+" | "+rs.getString(2)+" | "+rs.getString(3)+" | "+rs.getString(4)+" | "+rs.getString(5)+" | "+rs.getString(6));
        }
      }
      System.out.println("-- completed jobs joined to payments --");
      try (PreparedStatement ps = c.prepareStatement("SELECT j.job_order_id, j.status, b.booking_id, v.user_id, u.full_name, p.inv_id, p.payment_status FROM job_orders j LEFT JOIN bookings b ON j.booking_id=b.booking_id LEFT JOIN vehicles v ON b.vehicle_id=v.vehicle_id LEFT JOIN users u ON v.user_id=u.user_id LEFT JOIN payments p ON p.job_order_id=j.job_order_id WHERE j.status='Completed' ORDER BY j.completed_at DESC LIMIT 20"); ResultSet rs = ps.executeQuery()) {
        while (rs.next()) {
          System.out.println(rs.getString(1)+" | "+rs.getString(2)+" | "+rs.getString(3)+" | user="+rs.getString(4)+" | "+rs.getString(5)+" | invoice="+rs.getString(6)+" | pay="+rs.getString(7));
        }
      }
    }
  }
}
