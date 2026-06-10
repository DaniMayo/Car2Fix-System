package controller;

import dao.VehicleDAO;
import model.User;
import model.Vehicle;
import util.DBConnection;
import javax.servlet.*;
import javax.servlet.http.*;
import javax.servlet.annotation.*;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;

@WebServlet("/customer/restoreVehicle")
public class RestoreVehicleServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private VehicleDAO vehicleDAO;
    
    public void init() {
        vehicleDAO = new VehicleDAO();
        System.out.println("RestoreVehicleServlet initialized");
    }
    
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        
        System.out.println("=== RestoreVehicleServlet.doPost() called ===");
        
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
            System.out.println("Attempting to restore vehicle: " + vehicleId);
            
            if (vehicleId == null || vehicleId.trim().isEmpty()) {
                session.setAttribute("errorMessage", "Vehicle ID is required.");
                response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
                return;
            }
            
            // Check if vehicle exists (including deleted vehicles)
            Vehicle vehicle = vehicleDAO.getVehicleIncludingDeleted(vehicleId);
            
            if (vehicle == null) {
                session.setAttribute("errorMessage", "Vehicle not found.");
                response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
                return;
            }
            
            // Check if vehicle belongs to user
            if (vehicle.getUserId() != user.getUserId()) {
                session.setAttribute("errorMessage", "You don't have permission to restore this vehicle.");
                response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
                return;
            }
            
            // Check if vehicle is already active and not deleted
            if (vehicle.isActive() && vehicle.getDeletedAt() == null) {
                session.setAttribute("errorMessage", "Vehicle is already active.");
                response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
                return;
            }
            
            // Restore vehicle
            boolean success = vehicleDAO.restoreVehicle(vehicleId);
            System.out.println("Restore operation result: " + success);
            
            if (success) {
                session.setAttribute("successMessage", "Vehicle restored successfully!");
            } else {
                session.setAttribute("errorMessage", "Failed to restore vehicle. Please try again.");
            }
            
            response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
            
        } catch (Exception e) {
            System.err.println("Error in RestoreVehicleServlet: " + e.getMessage());
            e.printStackTrace();
            session.setAttribute("errorMessage", "Error restoring vehicle: " + e.getMessage());
            response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
        }
    }
    
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
    }
}