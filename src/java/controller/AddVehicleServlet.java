package controller;

import dao.VehicleDAO;
import model.Vehicle;
import model.User;
import util.FileUploadUtil;
import javax.servlet.*;
import javax.servlet.http.*;
import javax.servlet.annotation.*;
import java.io.IOException;

@WebServlet(name = "AddVehicleServlet", urlPatterns = {"/customer/addVehicle"})
@MultipartConfig(
    fileSizeThreshold = 1024 * 1024, // 1MB
    maxFileSize = 1024 * 1024 * 5,   // 5MB
    maxRequestSize = 1024 * 1024 * 10 // 10MB
)
public class AddVehicleServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private VehicleDAO vehicleDAO;
    
    public void init() {
        vehicleDAO = new VehicleDAO();
        System.out.println("AddVehicleServlet initialized");
    }
    
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        
        System.out.println("=== AddVehicleServlet.doPost() called ===");
        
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
            String licensePlate = request.getParameter("licensePlate").trim().toUpperCase();
            String brandModel = request.getParameter("brandModel").trim();
            String yearStr = request.getParameter("yearManufactured");
            String color = request.getParameter("color");
            
            // Validate required fields
            if (licensePlate.isEmpty() || brandModel.isEmpty() || yearStr == null || yearStr.isEmpty() || color == null || color.isEmpty()) {
                session.setAttribute("errorMessage", "All required fields must be filled.");
                response.sendRedirect(request.getContextPath() + "/customer/add-vehicle.jsp");
                return;
            }
            
            int yearManufactured = Integer.parseInt(yearStr);
            
            // Check if license plate already exists for this user
            if (vehicleDAO.isLicensePlateExists(licensePlate, user.getUserId())) {
                session.setAttribute("errorMessage", "A vehicle with license plate '" + licensePlate + "' already exists in your garage.");
                response.sendRedirect(request.getContextPath() + "/customer/add-vehicle.jsp");
                return;
            }
            
            // Handle file upload
            Part filePart = request.getPart("carPhoto");
            String carPhoto = null;
            
            if (filePart != null && filePart.getSize() > 0) {
                String realPath = getServletContext().getRealPath("/");
                carPhoto = FileUploadUtil.saveFile(filePart, realPath);
            }
            
            String vehicleId = vehicleDAO.getNextVehicleId();
            System.out.println("Generated vehicle ID: " + vehicleId + " (length: " + vehicleId.length() + ")");
            
            Vehicle vehicle = new Vehicle();
            vehicle.setVehicleId(vehicleId);
            vehicle.setLicensePlate(licensePlate);
            vehicle.setBrandModel(brandModel);
            vehicle.setYearManufactured(yearManufactured);
            vehicle.setUserId(user.getUserId());
            vehicle.setColor(color);
            vehicle.setCarPhoto(carPhoto);
            vehicle.setActive(true);
            
            boolean success = vehicleDAO.addVehicle(vehicle);
            
            if (success) {
                session.setAttribute("successMessage", "Vehicle added successfully! Vehicle ID: " + vehicleId);
            } else {
                session.setAttribute("errorMessage", "Failed to add vehicle. Please try again.");
            }
            
            response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
            
        } catch (NumberFormatException e) {
            session.setAttribute("errorMessage", "Invalid year format. Please enter a valid year.");
            response.sendRedirect(request.getContextPath() + "/customer/add-vehicle.jsp");
        } catch (IOException e) {
            e.printStackTrace();
            session.setAttribute("errorMessage", e.getMessage());
            response.sendRedirect(request.getContextPath() + "/customer/add-vehicle.jsp");
        } catch (Exception e) {
            e.printStackTrace();
            session.setAttribute("errorMessage", "Error: " + e.getMessage() + ". Please check server logs.");
            response.sendRedirect(request.getContextPath() + "/customer/add-vehicle.jsp");
        }
    }
    
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.sendRedirect(request.getContextPath() + "/customer/add-vehicle.jsp");
    }
}
