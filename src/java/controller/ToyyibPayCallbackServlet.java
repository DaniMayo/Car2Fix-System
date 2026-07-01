package controller;

import dao.PaymentDAO;
import java.io.IOException;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import util.ToyyibPayService;

@WebServlet("/customer/toyyibpay/callback")
public class ToyyibPayCallbackServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private PaymentDAO paymentDAO;
    private ToyyibPayService toyyibPayService;

    @Override
    public void init() {
        paymentDAO = new PaymentDAO();
        toyyibPayService = new ToyyibPayService();
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String status = request.getParameter("status");
        String orderId = request.getParameter("order_id");
        String refNo = request.getParameter("refno");
        String hash = request.getParameter("hash");

        if (!toyyibPayService.isValidCallback(status, orderId, refNo, hash)) {
            response.sendError(HttpServletResponse.SC_FORBIDDEN, "Invalid ToyyibPay callback signature.");
            return;
        }

        String localStatus = "1".equals(status) ? "Paid" : "Pending";
        String paymentMethod = "ToyyibPay";
        paymentDAO.updateGatewayPaymentStatus(orderId, localStatus, paymentMethod, refNo);

        response.setContentType("text/plain");
        response.getWriter().write("OK");
    }
}
