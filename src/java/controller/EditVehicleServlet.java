package controller;

import dao.VehicleDAO;
import model.Vehicle;
import model.User;
import util.FileUploadUtil;
import javax.servlet.*;
import javax.servlet.http.*;
import javax.servlet.annotation.*;
import java.io.IOException;

@WebServlet("/customer/editVehicle") 
@MultipartConfig(
    fileSizeThreshold = 1024 * 1024, // 1MB
    maxFileSize = 1024 * 1024 * 5,   // 5MB
    maxRequestSize = 1024 * 1024 * 10 // 10MB
)
public class EditVehicleServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private VehicleDAO vehicleDAO;
    
    public void init() {
        vehicleDAO = new VehicleDAO();
    }
    
    // Handle GET request (display edit form)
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
            String vehicleId = request.getParameter("id");
            
            if (vehicleId == null || vehicleId.trim().isEmpty()) {
                session.setAttribute("errorMessage", "Vehicle ID is required.");
                response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
                return;
            }
            
            // Get vehicle and verify ownership
            Vehicle vehicle = vehicleDAO.getVehicleByIdAndUserId(vehicleId, user.getUserId());
            
            if (vehicle == null) {
                session.setAttribute("errorMessage", "Vehicle not found or you don't have permission to edit it.");
                response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
                return;
            }
            
            // Set vehicle in request attribute
            request.setAttribute("vehicle", vehicle);
            
            // Forward to edit page
            RequestDispatcher dispatcher = request.getRequestDispatcher("/customer/edit-vehicle.jsp");
            dispatcher.forward(request, response);
            
        } catch (Exception e) {
            e.printStackTrace();
            session.setAttribute("errorMessage", "Error loading vehicle details.");
            response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
        }
    }
    
    // Handle POST request (update vehicle)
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
            String licensePlate = request.getParameter("licensePlate");
            String brandModel = request.getParameter("brandModel");
            int yearManufactured = Integer.parseInt(request.getParameter("yearManufactured"));
            String color = request.getParameter("color");
            String existingPhoto = request.getParameter("existingPhoto");
            
            // Handle file upload
            Part filePart = request.getPart("carPhoto");
            String carPhoto = existingPhoto; // Keep existing photo by default
            
            if (filePart != null && filePart.getSize() > 0) {
                // New photo uploaded
                String realPath = getServletContext().getRealPath("/");
                carPhoto = FileUploadUtil.saveFile(filePart, realPath);
                
                // Delete old photo if exists and is not the default
                if (existingPhoto != null && !existingPhoto.isEmpty() && 
                    !existingPhoto.equals("vehicle_photos/default-car.png")) {
                    FileUploadUtil.deleteFile(existingPhoto, realPath);
                }
            }
            
            // Verify vehicle ownership before update
            Vehicle existingVehicle = vehicleDAO.getVehicleByIdAndUserId(vehicleId, user.getUserId());
            if (existingVehicle == null) {
                session.setAttribute("errorMessage", "Vehicle not found or you don't have permission to edit it.");
                response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
                return;
            }
            
            // Update vehicle
            Vehicle vehicle = new Vehicle();
            vehicle.setVehicleId(vehicleId);
            vehicle.setLicensePlate(licensePlate);
            vehicle.setBrandModel(brandModel);
            vehicle.setYearManufactured(yearManufactured);
            vehicle.setColor(color);
            vehicle.setCarPhoto(carPhoto);
            vehicle.setUserId(user.getUserId());
            vehicle.setActive(existingVehicle.isActive());
            
            boolean success = vehicleDAO.updateVehicle(vehicle);
            
            if (success) {
                session.setAttribute("successMessage", "Vehicle updated successfully!");
            } else {
                session.setAttribute("errorMessage", "Failed to update vehicle. Please try again.");
            }
            
            response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
            
        } catch (IOException e) {
            e.printStackTrace();
            session.setAttribute("errorMessage", e.getMessage());
            response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
        } catch (Exception e) {
            e.printStackTrace();
            session.setAttribute("errorMessage", "Invalid input. Please check your data.");
            response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
        }
    }
}
