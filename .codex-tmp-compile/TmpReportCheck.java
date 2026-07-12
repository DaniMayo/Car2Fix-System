import java.sql.*;
import util.DBConnection;
public class TmpReportCheck {
  public static void main(String[] args) throws Exception {
    try (Connection c = DBConnection.getConnection()) {
      String[] queries = {
        "SELECT YEAR(COALESCE(DATE(payment_date), gen_date)) y, MONTH(COALESCE(DATE(payment_date), gen_date)) m, COUNT(*) cnt, COALESCE(SUM(total_amount),0) amt FROM payments GROUP BY y,m ORDER BY y,m",
        "SELECT payment_status, YEAR(COALESCE(DATE(payment_date), gen_date)) y, MONTH(COALESCE(DATE(payment_date), gen_date)) m, COUNT(*) cnt FROM payments GROUP BY payment_status,y,m ORDER BY y,m,payment_status",
        "SELECT YEAR(completed_at) y, MONTH(completed_at) m, COUNT(*) cnt FROM job_orders WHERE completed_at IS NOT NULL GROUP BY y,m ORDER BY y,m"
      };
      for (String q : queries) {
        System.out.println("QUERY: " + q);
        try (PreparedStatement ps = c.prepareStatement(q); ResultSet rs = ps.executeQuery()) {
          ResultSetMetaData md = rs.getMetaData();
          int cols = md.getColumnCount();
          while (rs.next()) {
            for (int i=1;i<=cols;i++) {
              System.out.print(md.getColumnLabel(i)+"="+rs.getString(i)+" ");
            }
            System.out.println();
          }
        }
        System.out.println();
      }
    }
  }
}
