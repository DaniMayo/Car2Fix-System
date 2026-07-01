package controller;

import dao.PaymentDAO;
import java.io.IOException;
import javax.servlet.RequestDispatcher;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import model.Payment;
import model.User;

@WebServlet(urlPatterns = {"/customer/downloadInvoice", "/customer/viewInvoice"})
public class CustomerInvoicePdfServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    private PaymentDAO paymentDAO;

    @Override
    public void init() {
        paymentDAO = new PaymentDAO();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        HttpSession session = request.getSession(false);
        if (session == null) {
            response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
            return;
        }

        User user = (User) session.getAttribute("user");
        if (user == null || user.getRoleId() != 3) {
            response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
            return;
        }

        String invId = request.getParameter("invId");
        if (invId == null || invId.trim().isEmpty()) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST, "Missing invoice ID.");
            return;
        }

        Payment payment = paymentDAO.getInvoiceById(invId.trim(), user.getUserId());
        if (payment == null) {
            response.sendError(HttpServletResponse.SC_NOT_FOUND, "Invoice not found.");
            return;
        }

        boolean autoPrint = request.getServletPath() != null
                && request.getServletPath().endsWith("/downloadInvoice");

        request.setAttribute("invoice", payment);
        request.setAttribute("invoiceUser", user);
        request.setAttribute("autoPrint", autoPrint);

        RequestDispatcher dispatcher = request.getRequestDispatcher("/customer/invoice-view.jsp");
        dispatcher.forward(request, response);
    }
}
