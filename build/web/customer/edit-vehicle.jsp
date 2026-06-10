<%-- 
    Document   : edit-vehicle
    Created on : 21 Jan 2026, 1:46:03 PM
    Author     : Danish
--%>

<%@ page import="model.User, model.Vehicle" %>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 3) {
        response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
        return;
    }

    Vehicle vehicle = (Vehicle) request.getAttribute("vehicle");
    if (vehicle == null) {
        response.sendRedirect(request.getContextPath() + "/customer/garage.jsp");
        return;
    }

    String errorMessage = (String) session.getAttribute("errorMessage");
    String successMessage = (String) session.getAttribute("successMessage");
    session.removeAttribute("errorMessage");
    session.removeAttribute("successMessage");
%>
<!DOCTYPE html>
<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Edit Vehicle - Car2Fix</title>
        <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
        <style>
            * {
                margin: 0;
                padding: 0;
                box-sizing: border-box;
                font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Oxygen, Ubuntu, sans-serif;
            }

            body {
                display: flex;
                background: #f8f9fa;
                color: #333;
            }

            /* Sidebar Styles (same as other pages) */
            .sidebar {
                width: 250px;
                background: #1a1a2e;
                color: white;
                height: 100vh;
                position: fixed;
                padding: 30px 0;
                transition: all 0.3s;
            }

            .logo {
                text-align: center;
                margin-bottom: 40px;
                padding: 0 20px;
            }

            .logo h1 {
                font-size: 24px;
                color: #4e54c8;
                display: flex;
                align-items: center;
                justify-content: center;
                gap: 10px;
            }

            .nav-menu {
                list-style: none;
                padding: 0 20px;
            }

            .nav-item {
                margin-bottom: 10px;
            }

            .nav-link {
                display: flex;
                align-items: center;
                gap: 12px;
                padding: 14px 16px;
                color: #b0b3b8;
                text-decoration: none;
                border-radius: 8px;
                transition: all 0.3s;
            }

            .nav-link:hover, .nav-link.active {
                background: #4e54c8;
                color: white;
            }

            .nav-link i {
                width: 20px;
                text-align: center;
            }

            .user-profile {
                position: absolute;
                bottom: 30px;
                left: 0;
                right: 0;
                padding: 20px;
                border-top: 1px solid #2d3748;
                text-align: center;
            }

            /* Main Content Styles */
            .main-content {
                flex: 1;
                margin-left: 250px;
                padding: 30px;
                min-height: 100vh;
            }

            .header {
                display: flex;
                justify-content: space-between;
                align-items: center;
                margin-bottom: 30px;
            }

            .header h2 {
                font-size: 28px;
                font-weight: 600;
                color: #1a1a2e;
            }

            .back-btn {
                background: none;
                border: 1px solid #4e54c8;
                color: #4e54c8;
                padding: 10px 20px;
                border-radius: 6px;
                cursor: pointer;
                text-decoration: none;
                display: flex;
                align-items: center;
                gap: 8px;
                font-size: 14px;
                transition: all 0.3s;
            }

            .back-btn:hover {
                background: #4e54c8;
                color: white;
            }

            /* Form Container */
            .form-container {
                max-width: 800px;
                margin: 0 auto;
            }

            .form-card {
                background: white;
                border-radius: 12px;
                padding: 40px;
                box-shadow: 0 4px 12px rgba(0,0,0,0.05);
            }

            .form-header {
                text-align: center;
                margin-bottom: 40px;
            }

            .form-header h3 {
                font-size: 24px;
                color: #1a1a2e;
                margin-bottom: 10px;
            }

            .form-header p {
                color: #666;
            }

            .form-grid {
                display: grid;
                grid-template-columns: 1fr 1fr;
                gap: 30px;
                margin-bottom: 30px;
            }

            .form-group {
                margin-bottom: 25px;
            }

            .form-group.full-width {
                grid-column: 1 / -1;
            }

            .form-label {
                display: block;
                margin-bottom: 8px;
                color: #555;
                font-weight: 500;
                font-size: 14px;
            }

            .form-label .required {
                color: #ff4757;
            }

            .form-control {
                width: 100%;
                padding: 14px;
                border: 2px solid #e2e8f0;
                border-radius: 8px;
                font-size: 16px;
                transition: all 0.3s;
                background: white;
            }

            .form-control:focus {
                outline: none;
                border-color: #4e54c8;
                box-shadow: 0 0 0 3px rgba(78, 84, 200, 0.1);
            }

            select.form-control {
                appearance: none;
                background-image: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='16' height='16' fill='%236b7280' viewBox='0 0 16 16'%3E%3Cpath d='M7.247 11.14L2.451 5.658C1.885 5.013 2.345 4 3.204 4h9.592a1 1 0 0 1 .753 1.659l-4.796 5.48a1 1 0 0 1-1.506 0z'/%3E%3C/svg%3E");
                background-repeat: no-repeat;
                background-position: right 15px center;
                background-size: 16px;
                padding-right: 45px;
            }

            .file-upload {
                position: relative;
                border: 2px dashed #e2e8f0;
                border-radius: 8px;
                padding: 30px;
                text-align: center;
                cursor: pointer;
                transition: all 0.3s;
            }

            .file-upload:hover {
                border-color: #4e54c8;
                background: #f8f9ff;
            }

            .file-upload input[type="file"] {
                position: absolute;
                top: 0;
                left: 0;
                width: 100%;
                height: 100%;
                opacity: 0;
                cursor: pointer;
            }

            .file-upload-icon {
                font-size: 48px;
                color: #4e54c8;
                margin-bottom: 15px;
            }

            .file-upload-text {
                color: #666;
                margin-bottom: 10px;
            }

            .file-upload-hint {
                color: #999;
                font-size: 12px;
            }

            .current-photo {
                text-align: center;
                margin-top: 15px;
            }

            .current-photo img {
                max-width: 200px;
                max-height: 150px;
                border-radius: 8px;
                border: 2px solid #e2e8f0;
                margin-bottom: 10px;
            }

            .color-preview {
                width: 40px;
                height: 40px;
                border-radius: 6px;
                margin-top: 10px;
                border: 2px solid #e2e8f0;
            }

            .form-actions {
                display: flex;
                justify-content: space-between;
                gap: 15px;
                margin-top: 40px;
                padding-top: 30px;
                border-top: 1px solid #e2e8f0;
            }

            .btn {
                padding: 14px 30px;
                border-radius: 8px;
                font-size: 16px;
                font-weight: 500;
                cursor: pointer;
                transition: all 0.3s;
                border: none;
                text-decoration: none;
                display: inline-flex;
                align-items: center;
                justify-content: center;
                gap: 8px;
            }

            .btn-cancel {
                background: #f8f9fa;
                color: #666;
                border: 2px solid #e2e8f0;
            }

            .btn-cancel:hover {
                background: #e9ecef;
                border-color: #d1d5db;
            }

            .btn-delete {
                background: #ff6b6b;
                color: white;
            }

            .btn-delete:hover {
                background: #ff4757;
            }

            .btn-update {
                background: #4e54c8;
                color: white;
            }

            .btn-update:hover {
                background: #3a3fa0;
                box-shadow: 0 4px 12px rgba(78, 84, 200, 0.2);
            }

            .preview-container {
                grid-column: 2;
                grid-row: 1 / span 3;
                display: flex;
                flex-direction: column;
                align-items: center;
                justify-content: center;
                border: 2px dashed #e2e8f0;
                border-radius: 8px;
                padding: 20px;
                text-align: center;
            }

            .vehicle-preview {
                width: 200px;
                height: 150px;
                background: #f8f9fa;
                border-radius: 8px;
                display: flex;
                align-items: center;
                justify-content: center;
                margin-bottom: 20px;
                overflow: hidden;
            }

            .vehicle-preview img {
                max-width: 100%;
                max-height: 100%;
                object-fit: cover;
            }

            .preview-placeholder {
                color: #999;
                font-size: 48px;
            }

            .preview-details {
                text-align: center;
            }

            .preview-details h4 {
                margin-bottom: 5px;
                color: #1a1a2e;
            }

            .preview-details p {
                color: #666;
                font-size: 14px;
                margin-bottom: 5px;
            }

            /* Message Styles */
            .message {
                padding: 15px;
                border-radius: 8px;
                margin-bottom: 30px;
                text-align: center;
            }

            .error-message {
                background-color: #ffebee;
                color: #c62828;
                border: 1px solid #ffcdd2;
            }

            .success-message {
                background-color: #e8f5e8;
                color: #2e7d32;
                border: 1px solid #c8e6c9;
            }

            /* Responsive Design */
            @media (max-width: 1024px) {
                .form-grid {
                    grid-template-columns: 1fr;
                }

                .preview-container {
                    grid-column: 1;
                    grid-row: auto;
                    margin-top: 20px;
                }
            }

            @media (max-width: 768px) {
                .sidebar {
                    width: 70px;
                    padding: 20px 0;
                }

                .logo h1 span,
                .nav-link span,
                .user-profile span {
                    display: none;
                }

                .logo h1 {
                    justify-content: center;
                }

                .nav-link {
                    justify-content: center;
                    padding: 15px;
                }

                .nav-link i {
                    font-size: 18px;
                }

                .main-content {
                    margin-left: 70px;
                }

                .form-card {
                    padding: 25px;
                }

                .form-actions {
                    flex-direction: column;
                }

                .btn {
                    width: 100%;
                }
            }
        </style>
    </head>
    <body>
        <!-- Sidebar -->
        <!-- Sidebar -->
        <div class="sidebar">
            <div class="logo">
                <h1><i class="fas fa-car"></i> <span>Car2Fix</span></h1>
            </div>

            <ul class="nav-menu">
                <li class="nav-item">
                    <a href="${pageContext.request.contextPath}/customer/dashboard" class="nav-link">
                        <i class="fas fa-tachometer-alt"></i>
                        <span>Dashboard</span>
                    </a>
                </li>
                <li class="nav-item">
                    <a href="${pageContext.request.contextPath}/customer/garage.jsp" class="nav-link">
                        <i class="fas fa-car"></i>
                        <span>My Garage</span>
                    </a>
                </li>
                <li class="nav-item">
                    <a href="${pageContext.request.contextPath}/customer/add-vehicle.jsp" class="nav-link">
                        <i class="fas fa-plus-circle"></i>
                        <span>Add Vehicle</span>
                    </a>
                </li>
                <li class="nav-item">
                    <a href="${pageContext.request.contextPath}/customer/booking" class="nav-link">
                        <i class="fas fa-calendar-alt"></i>
                        <span>Appointments</span>
                    </a>
                </li>
                <li class="nav-item">
                    <a href="${pageContext.request.contextPath}/customer/invoices" class="nav-link">
                        <i class="fas fa-file-invoice-dollar"></i>
                        <span>Invoices</span>
                    </a>
                </li>
                <li class="nav-item">
                    <a href="${pageContext.request.contextPath}/customer/settings" class="nav-link">
                        <i class="fas fa-cog"></i>
                        <span>Settings</span>
                    </a>
                </li>
            </ul>

            <div class="user-profile">
                <div style="display: flex; align-items: center; justify-content: center; gap: 15px; margin-bottom: 15px;">
                    <i class="fas fa-user-circle" style="font-size: 40px; color: #4e54c8;"></i>
                    <div style="text-align: left;">
                        <h4 style="margin: 0; font-size: 14px;"><%= user.getFullName()%></h4>
                        <p style="margin: 0; font-size: 12px; color: #b0b3b8;">Customer</p>
                    </div>
                </div>

                <form action="${pageContext.request.contextPath}/auth" method="post" style="margin-top: 10px;">
                    <input type="hidden" name="action" value="logout">
                    <button type="submit" style="background: none; border: 1px solid #4e54c8; color: white;
                            padding: 8px 16px; border-radius: 6px; cursor: pointer; width: 100%;
                            display: flex; align-items: center; justify-content: center; gap: 8px;">
                        <i class="fas fa-sign-out-alt"></i> Logout
                    </button>
                </form>
            </div>
        </div>

        <!-- Main Content -->
        <div class="main-content">
            <div class="header">
                <h2>Edit Vehicle</h2>
                <a href="${pageContext.request.contextPath}/customer/garage.jsp" class="back-btn">
                    <i class="fas fa-arrow-left"></i>
                    Back to Garage
                </a>
            </div>

            <div class="form-container">
                <% if (errorMessage != null) {%>
                <div class="message error-message">
                    <%= errorMessage%>
                </div>
                <% } %>

                <% if (successMessage != null) {%>
                <div class="message success-message">
                    <%= successMessage%>
                </div>
                <% }%>

                <div class="form-card">
                    <div class="form-header">
                        <h3>Edit Vehicle Information</h3>
                        <p>Update your vehicle details below</p>
                    </div>

                    <form id="editVehicleForm" action="${pageContext.request.contextPath}/customer/editVehicle" method="post" enctype="multipart/form-data">
                        <input type="hidden" name="vehicleId" value="<%= vehicle.getVehicleId()%>">
                        <input type="hidden" name="existingPhoto" value="<%= vehicle.getCarPhoto() != null ? vehicle.getCarPhoto() : ""%>">

                        <div class="form-grid">
                            <!-- Left Column: Form Fields -->
                            <div>
                                <div class="form-group">
                                    <label class="form-label">
                                        License Plate Number <span class="required">*</span>
                                    </label>
                                    <input type="text" name="licensePlate" class="form-control" required
                                           value="<%= vehicle.getLicensePlate()%>"
                                           placeholder="e.g., ABC 1234" maxlength="20">
                                </div>

                                <div class="form-group">
                                    <label class="form-label">
                                        Brand & Model <span class="required">*</span>
                                    </label>
                                    <input type="text" name="brandModel" class="form-control" required
                                           value="<%= vehicle.getBrandModel()%>"
                                           placeholder="e.g., Toyota Camry, Honda Civic">
                                </div>

                                <div class="form-group">
                                    <label class="form-label">
                                        Year Manufactured <span class="required">*</span>
                                    </label>
                                    <select name="yearManufactured" class="form-control" required onchange="updateFormPreview()">
                                        <option value="">Select Year</option>
                                        <% for (int year = 2025; year >= 1990; year--) {%>
                                        <option value="<%= year%>" <%= year == vehicle.getYearManufactured() ? "selected" : ""%>>
                                            <%= year%>
                                        </option>
                                        <% } %>
                                    </select>
                                </div>

                                <div class="form-group">
                                    <label class="form-label">
                                        Color <span class="required">*</span>
                                    </label>
                                    <select name="color" class="form-control" required onchange="updateColorPreview(this.value); updateFormPreview();">
                                        <option value="">Select Color</option>
                                        <%
                                            String[] colors = {"Black", "White", "Silver", "Gray", "Blue", "Red", "Green", "Yellow", "Brown", "Orange", "Purple", "Gold", "Beige"};
                                            for (String colorOption : colors) {
                                        %>
                                        <option value="<%= colorOption%>" <%= colorOption.equals(vehicle.getColor()) ? "selected" : ""%>>
                                            <%= colorOption%>
                                        </option>
                                        <% }%>
                                    </select>
                                    <div id="colorPreview" class="color-preview" 
                                         style="background-color: <%= getColorHex(vehicle.getColor())%>;"></div>
                                </div>
                            </div>

                            <!-- Right Column: Preview -->
                            <div class="preview-container">
                                <div class="vehicle-preview" id="vehiclePreview">
                                    <% if (vehicle.getCarPhoto() != null && !vehicle.getCarPhoto().isEmpty()) {
                                            String photoPath = request.getContextPath() + "/" + vehicle.getCarPhoto();
                                    %>
                                    <img id="previewImage" src="<%= photoPath%>" alt="<%= vehicle.getBrandModel()%>">
                                    <i class="fas fa-car preview-placeholder" id="previewPlaceholder" style="display: none;"></i>
                                    <% } else { %>
                                    <i class="fas fa-car preview-placeholder" id="previewPlaceholder"></i>
                                    <img id="previewImage" style="display: none;">
                                    <% }%>
                                </div>
                                <div class="preview-details">
                                    <h4 id="previewModel"><%= vehicle.getBrandModel()%></h4>
                                    <p id="previewDetails"><%= vehicle.getYearManufactured()%> • <%= vehicle.getLicensePlate()%></p>
                                    <p id="previewColor">Color: <%= vehicle.getColor() != null ? vehicle.getColor() : "Not specified"%></p>
                                </div>

                                <!-- Current Photo -->
                                <% if (vehicle.getCarPhoto() != null && !vehicle.getCarPhoto().isEmpty()) {
                                        String photoPath = request.getContextPath() + "/" + vehicle.getCarPhoto();
                                %>
                                <div class="current-photo">
                                    <p><strong>Current Photo:</strong></p>
                                    <img src="<%= photoPath%>" alt="Current vehicle photo">
                                    <p style="font-size: 12px; color: #666;">Upload new photo to replace this one</p>
                                </div>
                                <% }%>
                            </div>

                            <!-- Full Width: File Upload -->
                            <div class="form-group full-width">
                                <label class="form-label">
                                    Car Photo <small>(Optional - Max 5MB)</small>
                                </label>
                                <div class="file-upload">
                                    <input type="file" name="carPhoto" id="carPhoto" accept="image/*" 
                                           onchange="previewImage(this)">
                                    <div class="file-upload-icon">
                                        <i class="fas fa-cloud-upload-alt"></i>
                                    </div>
                                    <div class="file-upload-text">
                                        Click to upload new vehicle photo
                                    </div>
                                    <div class="file-upload-hint">
                                        JPG, PNG, or GIF • Maximum 5MB
                                    </div>
                                </div>
                                <p style="font-size: 12px; color: #666; margin-top: 5px;">
                                    Leave empty to keep current photo
                                </p>
                            </div>
                        </div>

                        <div class="form-actions">
                            <a href="${pageContext.request.contextPath}/customer/garage.jsp" class="btn btn-cancel">
                                <i class="fas fa-times"></i> Cancel
                            </a>

                            <div style="display: flex; gap: 15px;">
                                <a href="#" class="btn btn-delete" onclick="showDeleteModal('<%= vehicle.getVehicleId()%>', '<%= vehicle.getBrandModel()%>')">
                                    <i class="fas fa-trash-alt"></i> Remove Vehicle
                                </a>
                                <button type="submit" class="btn btn-update">
                                    <i class="fas fa-save"></i> Update Vehicle
                                </button>
                            </div>
                        </div>
                    </form>
                </div>
            </div>
        </div>

        <!-- Delete Confirmation Modal (Reuse from garage.jsp) -->
        <div id="deleteModal" class="modal" style="display: none;">
            <div class="modal-content">
                <div class="modal-header">
                    <h3>Remove Vehicle</h3>
                    <button class="close-btn" onclick="hideDeleteModal()">&times;</button>
                </div>
                <div class="modal-body">
                    <p>Are you sure you want to remove <strong id="vehicleName"></strong> from your garage?</p>
                    <p class="note">Note: Your service history and data will be preserved for records.</p>

                    <div class="reason-section">
                        <label>Reason for removal:</label>
                        <select id="deleteReason" class="form-control" onchange="toggleCustomReason()">
                            <option value="VEHICLE_SOLD">Vehicle sold/traded in</option>
                            <option value="VEHICLE_SCRAPPED">Vehicle scrapped/destroyed</option>
                            <option value="DATA_CORRECTION">Incorrect information</option>
                            <option value="DUPLICATE_ENTRY">Duplicate entry</option>
                            <option value="TEMPORARY_VEHICLE">Temporary/rental vehicle</option>
                            <option value="OTHER">Other reason</option>
                        </select>

                        <div id="customReasonContainer" style="display: none; margin-top: 10px;">
                            <label>Please specify:</label>
                            <textarea id="customReason" class="form-control" rows="3" 
                                      placeholder="Please provide details..."></textarea>
                        </div>
                    </div>

                    <div class="warning-box">
                        <i class="fas fa-exclamation-triangle"></i>
                        <span>This action cannot be undone. The vehicle will be hidden but data preserved.</span>
                    </div>
                </div>
                <div class="modal-footer">
                    <button class="btn btn-cancel" onclick="hideDeleteModal()">Cancel</button>
                    <form id="deleteForm" method="post" action="${pageContext.request.contextPath}/customer/deleteVehicle" style="display: inline;">
                        <input type="hidden" name="vehicleId" id="deleteVehicleId">
                        <input type="hidden" name="reason" id="deleteReasonInput">
                        <input type="hidden" name="customReason" id="deleteCustomReason">
                        <button type="submit" class="btn btn-delete">Remove Vehicle</button>
                    </form>
                </div>
            </div>
        </div>

        <%!
            // Helper method to get color hex code
            public String getColorHex(String color) {
                if (color == null) {
                    return "#f8f9fa";
                }
                switch (color) {
                    case "Black":
                        return "#000000";
                    case "White":
                        return "#ffffff";
                    case "Silver":
                        return "#c0c0c0";
                    case "Gray":
                        return "#808080";
                    case "Blue":
                        return "#0000ff";
                    case "Red":
                        return "#ff0000";
                    case "Green":
                        return "#008000";
                    case "Yellow":
                        return "#ffff00";
                    case "Brown":
                        return "#a52a2a";
                    case "Orange":
                        return "#ffa500";
                    case "Purple":
                        return "#800080";
                    case "Gold":
                        return "#ffd700";
                    case "Beige":
                        return "#f5f5dc";
                    default:
                        return "#f8f9fa";
                }
            }
        %>

        <script>
            // Color preview mapping
            const colorMap = {
                'Black': '#000000',
                'White': '#ffffff',
                'Silver': '#c0c0c0',
                'Gray': '#808080',
                'Blue': '#0000ff',
                'Red': '#ff0000',
                'Green': '#008000',
                'Yellow': '#ffff00',
                'Brown': '#a52a2a',
                'Orange': '#ffa500',
                'Purple': '#800080',
                'Gold': '#ffd700',
                'Beige': '#f5f5dc'
            };

            // Update form preview
            function updateFormPreview() {
                const licensePlate = document.querySelector('input[name="licensePlate"]').value;
                const brandModel = document.querySelector('input[name="brandModel"]').value;
                const year = document.querySelector('select[name="yearManufactured"]').value;
                const color = document.querySelector('select[name="color"]').value;

                // Update preview text
                if (brandModel) {
                    document.getElementById('previewModel').textContent = brandModel;
                }

                let details = [];
                if (year)
                    details.push(year);
                if (licensePlate)
                    details.push(licensePlate);

                document.getElementById('previewDetails').textContent =
                        details.length > 0 ? details.join(' • ') : 'Update details to see preview';

                if (color) {
                    document.getElementById('previewColor').textContent = 'Color: ' + color;
                }
            }

            // Update color preview
            function updateColorPreview(color) {
                const preview = document.getElementById('colorPreview');
                if (color && colorMap[color]) {
                    preview.style.backgroundColor = colorMap[color];
                    preview.style.display = 'block';
                } else {
                    preview.style.display = 'none';
                }
            }

            // Preview uploaded image
            function previewImage(input) {
                const preview = document.getElementById('previewImage');
                const placeholder = document.getElementById('previewPlaceholder');

                if (input.files && input.files[0]) {
                    const reader = new FileReader();

                    reader.onload = function (e) {
                        preview.src = e.target.result;
                        preview.style.display = 'block';
                        placeholder.style.display = 'none';
                    }

                    reader.readAsDataURL(input.files[0]);
                } else {
                    // If no new image, show current or placeholder
            <% if (vehicle.getCarPhoto() != null && !vehicle.getCarPhoto().isEmpty()) { %>
                    preview.style.display = 'block';
                    placeholder.style.display = 'none';
            <% } else { %>
                    preview.style.display = 'none';
                    placeholder.style.display = 'block';
            <% }%>
                }
            }

            // Delete modal functions
            let currentVehicleId = '';
            let currentVehicleName = '';

            function showDeleteModal(vehicleId, vehicleName) {
                currentVehicleId = vehicleId;
                currentVehicleName = vehicleName;

                document.getElementById('vehicleName').textContent = vehicleName;
                document.getElementById('deleteVehicleId').value = vehicleId;
                document.getElementById('deleteModal').style.display = 'flex';
            }

            function hideDeleteModal() {
                document.getElementById('deleteModal').style.display = 'none';
                currentVehicleId = '';
                currentVehicleName = '';
                document.getElementById('customReasonContainer').style.display = 'none';
                document.getElementById('deleteReason').value = 'VEHICLE_SOLD';
                document.getElementById('customReason').value = '';
            }

            function toggleCustomReason() {
                const reason = document.getElementById('deleteReason').value;
                const container = document.getElementById('customReasonContainer');
                container.style.display = reason === 'OTHER' ? 'block' : 'none';
            }

            // Update delete form on submit
            document.getElementById('deleteForm').addEventListener('submit', function (e) {
                const reason = document.getElementById('deleteReason').value;
                const customReason = document.getElementById('customReason').value;

                document.getElementById('deleteReasonInput').value = reason;
                document.getElementById('deleteCustomReason').value = customReason;
            });

            // Form validation
            document.getElementById('editVehicleForm').addEventListener('submit', function (e) {
                const licensePlate = document.querySelector('input[name="licensePlate"]').value.trim();
                const brandModel = document.querySelector('input[name="brandModel"]').value.trim();
                const year = document.querySelector('select[name="yearManufactured"]').value;
                const color = document.querySelector('select[name="color"]').value;

                if (!licensePlate || !brandModel || !year || !color) {
                    e.preventDefault();
                    alert('Please fill in all required fields.');
                    return;
                }

                // License plate validation
                if (licensePlate.length < 3) {
                    e.preventDefault();
                    alert('License plate must be at least 3 characters.');
                    return;
                }

                // File size validation
                const fileInput = document.getElementById('carPhoto');
                if (fileInput.files.length > 0) {
                    const fileSize = fileInput.files[0].size; // in bytes
                    const maxSize = 5 * 1024 * 1024; // 5MB

                    if (fileSize > maxSize) {
                        e.preventDefault();
                        alert('File size exceeds 5MB limit. Please choose a smaller file.');
                        return;
                    }
                }
            });

            // Add event listeners for real-time preview
            document.addEventListener('DOMContentLoaded', function () {
                // Listen for input changes
                document.querySelector('input[name="licensePlate"]').addEventListener('input', updateFormPreview);
                document.querySelector('input[name="brandModel"]').addEventListener('input', updateFormPreview);
                document.querySelector('select[name="yearManufactured"]').addEventListener('change', updateFormPreview);

                // Close modal when clicking outside
                document.getElementById('deleteModal').addEventListener('click', function (e) {
                    if (e.target === this) {
                        hideDeleteModal();
                    }
                });
            });
        </script>
    </body>
</html>