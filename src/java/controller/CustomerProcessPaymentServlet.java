package controller;

import dao.PaymentDAO;
import java.io.IOException;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import model.Payment;
import model.User;
import util.ToyyibPayService;

@WebServlet("/customer/processPayment")
public class CustomerProcessPaymentServlet extends HttpServlet {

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
        HttpSession session = request.getSession(false);
        User user = session == null ? null : (User) session.getAttribute("user");
        if (user == null || user.getRoleId() != 3) {
            response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
            return;
        }

        String invId = trim(request.getParameter("invId"));
        String paymentMethod = trim(request.getParameter("paymentMethod"));
        if (invId.isEmpty() || paymentMethod.isEmpty()) {
            session.setAttribute("paymentErrorMessage", "Please select a payment method before continuing.");
            response.sendRedirect(request.getContextPath() + "/customer/invoices");
            return;
        }

        if (!"toyyibpay".equals(paymentMethod) && !"cash".equals(paymentMethod)) {
            session.setAttribute("paymentErrorMessage", "Unsupported payment method selected.");
            response.sendRedirect(request.getContextPath() + "/customer/payment.jsp?invId=" + invId);
            return;
        }

        Payment invoice = paymentDAO.getInvoiceById(invId, user.getUserId());
        if (invoice == null) {
            session.setAttribute("paymentErrorMessage", "The selected invoice could not be found.");
            response.sendRedirect(request.getContextPath() + "/customer/invoices");
            return;
        }

        if (invoice.isPaid()) {
            session.setAttribute("paymentSuccessMessage", "This invoice has already been paid.");
            response.sendRedirect(request.getContextPath() + "/customer/invoices");
            return;
        }

        if ("cash".equals(paymentMethod)) {
            session.setAttribute("paymentSuccessMessage",
                    "Cash payment was left as pending. Please pay at the workshop counter for invoice " + invoice.getInvId() + ".");
            response.sendRedirect(request.getContextPath() + "/customer/invoices");
            return;
        }

        try {
            ToyyibPayService.ToyyibPayBill bill = toyyibPayService.createBill(invoice, user, paymentMethod, request);
            response.sendRedirect(bill.getPaymentUrl());
        } catch (Exception e) {
            e.printStackTrace();
            session.setAttribute("paymentErrorMessage",
                    "Unable to start ToyyibPay checkout: " + safeMessage(e));
            response.sendRedirect(request.getContextPath() + "/customer/payment.jsp?invId=" + invoice.getInvId());
        }
    }

    private String trim(String value) {
        return value == null ? "" : value.trim();
    }

    private String safeMessage(Exception e) {
        String message = e.getMessage();
        if (message == null || message.trim().isEmpty()) {
            return "unknown error";
        }
        return message.trim();
    }
}
