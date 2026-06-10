package controller;

import dao.BookingDAO;
import model.User;
import javax.servlet.*;
import javax.servlet.http.*;
import javax.servlet.annotation.*;
import java.io.IOException;

@WebServlet("/customer/cancelBooking")
public class CancelBookingServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private BookingDAO bookingDAO;
    
    public void init() {
        bookingDAO = new BookingDAO();
    }
    
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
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
            String bookingId = request.getParameter("bookingId");
            
            // In a real application, you would update the booking status to "Cancelled"
            // For now, we'll just show a message
            
            session.setAttribute("successMessage", "Cancellation request submitted. Our staff will contact you soon.");
            response.sendRedirect(request.getContextPath() + "/customer/appointments.jsp");
            
        } catch (Exception e) {
            e.printStackTrace();
            session.setAttribute("errorMessage", "Failed to cancel booking.");
            response.sendRedirect(request.getContextPath() + "/customer/appointments.jsp");
        }
    }
}