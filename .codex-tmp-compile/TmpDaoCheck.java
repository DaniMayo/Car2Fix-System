import dao.AdminDashboardDAO;
import java.util.*;
public class TmpDaoCheck {
  public static void main(String[] args) {
    AdminDashboardDAO dao = new AdminDashboardDAO();
    int[][] months = {{2026,6},{2026,7}};
    for (int[] ym : months) {
      int y=ym[0], m=ym[1];
      System.out.println("=== "+y+"-"+m+" ===");
      System.out.println("financial=" + dao.getFinancialSummary(y,m));
      System.out.println("sales=" + dao.getSalesReportSummary(y,m));
      System.out.println("payment=" + dao.getPaymentReportSummary(y,m));
      System.out.println("tx=" + dao.getTransactionLog(20,y,m));
      System.out.println("mechanic=" + dao.getMechanicProductivityReport(y,m));
      System.out.println("parts=" + dao.getPartUsageReport(y,m));
      System.out.println("service=" + dao.getSalesByServiceReport(y,m));
      System.out.println();
    }
  }
}
