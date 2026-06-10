<%-- 
    Document   : analytics
    Created on : 21 Jan 2026, 12:30:05 PM
    Author     : Danish
--%>

<%@ page import="dao.VehicleDAO, model.Vehicle, java.util.List" %>
<%
    // Admin/staff only page
    VehicleDAO vehicleDAO = new VehicleDAO();
    
    // Get analytics data
    int totalVehicles = vehicleDAO.getTotalVehicleCount();
    int activeVehicles = vehicleDAO.getActiveVehicleCount();
    int deletedVehicles = vehicleDAO.getDeletedVehicleCount();
    
    // Get deletion statistics
    Map<String, Integer> deletionStats = vehicleDAO.getDeletionReasonStats();
    List<Vehicle> recentDeletions = vehicleDAO.getRecentlyDeletedVehicles(50);
%>

<div class="analytics-dashboard">
    <h2>Vehicle Analytics</h2>
    
    <div class="stats-cards">
        <div class="stat-card">
            <h3><%= totalVehicles %></h3>
            <p>Total Vehicles (All Time)</p>
        </div>
        <div class="stat-card">
            <h3><%= activeVehicles %></h3>
            <p>Currently Active</p>
        </div>
        <div class="stat-card">
            <h3><%= deletedVehicles %></h3>
            <p>Removed Vehicles</p>
        </div>
        <div class="stat-card">
            <h3><%= String.format("%.1f", (deletedVehicles * 100.0 / totalVehicles)) %>%</h3>
            <p>Removal Rate</p>
        </div>
    </div>
    
    <div class="analytics-section">
        <h3>Deletion Reasons</h3>
        <div class="reason-chart">
            <% for (Map.Entry<String, Integer> entry : deletionStats.entrySet()) { %>
                <div class="reason-item">
                    <span class="reason-label"><%= entry.getKey() %></span>
                    <div class="reason-bar">
                        <div class="bar-fill" style="width: <%= (entry.getValue() * 100.0 / deletedVehicles) %>%"></div>
                    </div>
                    <span class="reason-count"><%= entry.getValue() %></span>
                </div>
            <% } %>
        </div>
    </div>
    
    <div class="analytics-section">
        <h3>Recently Removed Vehicles</h3>
        <table class="deleted-table">
            <thead>
                <tr>
                    <th>Vehicle</th>
                    <th>Owner</th>
                    <th>Removed On</th>
                    <th>Reason</th>
                    <th>Removed By</th>
                </tr>
            </thead>
            <tbody>
                <% for (Vehicle vehicle : recentDeletions) { %>
                    <tr>
                        <td><%= vehicle.getBrandModel() %> (<%= vehicle.getLicensePlate() %>)</td>
                        <td>User ID: <%= vehicle.getUserId() %></td>
                        <td><%= vehicle.getDeletedAt() %></td>
                        <td><%= vehicle.getDeletionReason() %></td>
                        <td><%= vehicle.getDeletedBy() != null ? "User " + vehicle.getDeletedBy() : "System" %></td>
                    </tr>
                <% } %>
            </tbody>
        </table>
    </div>
</div>
