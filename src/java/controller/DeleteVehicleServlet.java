package controller;

import dao.VehicleDAO;
import model.User;
import javax.servlet.*;
import javax.servlet.http.*;
import javax.servlet.annotation.*;
import java.io.IOException;

@WebServlet("/customer/deleteVehicle")
public class DeleteVehicleServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private VehicleDAO vehicleDAO;
    
    public void init() {
        vehicleDAO = new VehicleDAO();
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
            String vehicleId = request.getParameter("vehicleId");
            String reason = request.getParameter("reason");
            String customReason = request.getParameter("customReason");
            
            // Validate reason
            String deletionReason = customReason != null && !customReason.trim().isEmpty() 
                ? customReason : reason;
            
            if (deletionReason == null || deletionReason.trim().isEmpty()) {
                deletionReason = "USER_REQUEST";
            }
            
            // Check if vehicle has active bookings
            // You might want to prevent deletion if there are pending services
            
            // Perform soft delete
            boolean success = vehicleDAO.softDeleteVehicle(vehicleId, user.getUserId(), deletionReason);
            
            if (success) {
                session.setAttribute("successMessage", "Vehicle removed successfully. Data preserved for records.");
            } else {
                session.setAttribute("errorMessage", "Failed to remove vehicle. Please try again.");
            }
            
            response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
            
        } catch (Exception e) {
            e.printStackTrace();
            session.setAttribute("errorMessage", "Error removing vehicle.");
            response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
        }
    }
}