package controller;

import dao.PaymentDAO;
import java.io.IOException;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import model.User;
import util.ToyyibPayService;

@WebServlet("/customer/payment/return")
public class ToyyibPayReturnServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private PaymentDAO paymentDAO;
    private ToyyibPayService toyyibPayService;

    @Override
    public void init() {
        paymentDAO = new PaymentDAO();
        toyyibPayService = new ToyyibPayService();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        HttpSession session = request.getSession(false);
        User user = session == null ? null : (User) session.getAttribute("user");
        if (user == null || user.getRoleId() != 3) {
            response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
            return;
        }

        String statusId = trim(request.getParameter("status_id"));
        String orderId = trim(request.getParameter("order_id"));
        String billCode = trim(request.getParameter("billcode"));

        if (orderId.isEmpty()) {
            session.setAttribute("paymentErrorMessage", "ToyyibPay returned without a valid invoice reference.");
            response.sendRedirect(request.getContextPath() + "/customer/invoices");
            return;
        }

        try {
            if ("1".equals(statusId) && !billCode.isEmpty()) {
                ToyyibPayService.ToyyibPayTransaction transaction = toyyibPayService.getSuccessfulTransaction(billCode);
                if (transaction != null && orderId.equals(transaction.getExternalReferenceNo())) {
                    paymentDAO.updateGatewayPaymentStatus(
                            orderId,
                            "Paid",
                            "ToyyibPay " + safeLabel(transaction.getPaymentChannel(), "Online Payment"),
                            safeLabel(transaction.getInvoiceReferenceNo(), billCode));
                    session.setAttribute("paymentSuccessMessage", "Payment completed successfully for invoice " + orderId + ".");
                } else {
                    session.setAttribute("paymentErrorMessage",
                            "ToyyibPay returned success, but the transaction could not be verified yet. Please refresh invoices shortly.");
                }
            } else if ("2".equals(statusId)) {
                session.setAttribute("paymentErrorMessage", "Your payment is still pending. Please check again in a moment.");
            } else {
                session.setAttribute("paymentErrorMessage", "Payment was not completed. You can try again from the invoice list.");
            }
        } catch (Exception e) {
            e.printStackTrace();
            session.setAttribute("paymentErrorMessage",
                    "ToyyibPay returned to the app, but payment verification failed. Please confirm the bill from ToyyibPay and try again.");
        }

        response.sendRedirect(request.getContextPath() + "/customer/invoices");
    }

    private String trim(String value) {
        return value == null ? "" : value.trim();
    }

    private String safeLabel(String value, String fallback) {
        return value == null || value.trim().isEmpty() ? fallback : value.trim();
    }
}
