import dao.PaymentDAO;
public class BackfillTest {
  public static void main(String[] args) {
    PaymentDAO dao = new PaymentDAO();
    dao.ensureInvoicesForUser(3);
    dao.ensureInvoicesForUser(4);
    dao.ensureInvoicesForUser(16);
    System.out.println("backfill complete");
  }
}
