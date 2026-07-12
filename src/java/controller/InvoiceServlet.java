package controller;

import dao.PaymentDAO;
import model.User;
import model.Payment;
import javax.servlet.*;
import javax.servlet.http.*;
import javax.servlet.annotation.*;
import java.io.IOException;
import java.util.List;
import java.util.Map;

@WebServlet("/customer/invoices")
public class InvoiceServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private PaymentDAO paymentDAO;
    
    public void init() {
        paymentDAO = new PaymentDAO();
    }
    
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
        
        try {
            // Get filter and search parameters
            String filter = request.getParameter("filter");
            String search = request.getParameter("search");
            
            if (filter == null || filter.isEmpty()) {
                filter = "all"; // Default to all invoices
            }

            // Backfill invoice rows for completed jobs that do not have a payment record yet.
            paymentDAO.ensureInvoicesForUser(user.getUserId());
            
            // Get invoice summary
            Map<String, Object> summary = paymentDAO.getInvoiceSummary(user.getUserId());
            request.setAttribute("summary", summary);
            
            // Get last invoice
            Payment lastInvoice = paymentDAO.getLastInvoice(user.getUserId());
            request.setAttribute("lastInvoice", lastInvoice);
            
            // Get filtered invoices
            List<Payment> invoices = paymentDAO.getInvoicesByUserId(user.getUserId(), filter, search);
            request.setAttribute("invoices", invoices);
            request.setAttribute("currentFilter", filter);
            request.setAttribute("currentSearch", search);
            
            // Forward to invoice page
            RequestDispatcher dispatcher = request.getRequestDispatcher("/customer/invoices.jsp");
            dispatcher.forward(request, response);
            
        } catch (Exception e) {
            e.printStackTrace();
            session.setAttribute("errorMessage", "Error loading invoices.");
            response.sendRedirect(request.getContextPath() + "/customer/dashboard.jsp");
        }
    }
}
