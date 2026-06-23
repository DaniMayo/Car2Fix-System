<%-- 
    Document   : db-test
    Created on : Jan 24, 2026, 4:58:19 PM
    Author     : Danish
--%>

<%@page import="java.sql.*"%>
<%@page contentType="text/html" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html>
<head>
    <title>Database Test</title>
</head>
<body>
    <h2>Database Connection Test</h2>
    
    <%
        String dbName = "car2fix_v6_seedcheck";
        Connection conn = null;
        try {
            // Test 1: Load Driver
            out.println("<h3>1. Testing MySQL Driver</h3>");
            Class.forName("com.mysql.cj.jdbc.Driver");
            out.println("<p style='color:green'>✓ MySQL Driver loaded successfully</p>");
            
            // Test 2: Connection
            out.println("<h3>2. Testing Connection to " + dbName + "</h3>");
            String url = "jdbc:mysql://localhost:3306/" + dbName + "?useSSL=false&serverTimezone=UTC";
            String user = "root";
            String password = "";
            
            out.println("<p>URL: " + url + "</p>");
            out.println("<p>User: " + user + "</p>");
            out.println("<p>Password: " + (password.isEmpty() ? "(empty)" : "***") + "</p>");
            
            conn = DriverManager.getConnection(url, user, password);
            out.println("<p style='color:green'>✓ Connected to database successfully!</p>");
            
            // Test 3: Check vehicles table structure
            out.println("<h3>3. Checking Vehicles Table</h3>");
            DatabaseMetaData meta = conn.getMetaData();
            ResultSet tables = meta.getTables(null, null, "vehicles", null);
            
            if (tables.next()) {
                out.println("<p style='color:green'>✓ 'vehicles' table exists</p>");
                
                // Show table structure
                out.println("<h4>Table Structure:</h4>");
                ResultSet columns = meta.getColumns(null, null, "vehicles", null);
                out.println("<table border='1' cellpadding='5'>");
                out.println("<tr><th>Column</th><th>Type</th><th>Nullable</th><th>Default</th></tr>");
                while (columns.next()) {
                    out.println("<tr>");
                    out.println("<td>" + columns.getString("COLUMN_NAME") + "</td>");
                    out.println("<td>" + columns.getString("TYPE_NAME") + "</td>");
                    out.println("<td>" + (columns.getString("IS_NULLABLE").equals("YES") ? "YES" : "NO") + "</td>");
                    out.println("<td>" + columns.getString("COLUMN_DEF") + "</td>");
                    out.println("</tr>");
                }
                out.println("</table>");
                columns.close();
                
                // Try to insert a test record
                out.println("<h3>4. Testing INSERT Operation</h3>");
                try {
                    String testId = "TEST" + System.currentTimeMillis();
                    String sql = "INSERT INTO vehicles (vehicle_id, license_plate, brand_model, " +
                                "year_manufactured, user_id, color, is_active) " +
                                "VALUES (?, ?, ?, ?, ?, ?, ?)";
                    
                    PreparedStatement pstmt = conn.prepareStatement(sql);
                    pstmt.setString(1, testId);
                    pstmt.setString(2, "TEST123");
                    pstmt.setString(3, "Test Car");
                    pstmt.setInt(4, 2023);
                    pstmt.setInt(5, 3); // user_id 3 (customer)
                    pstmt.setString(6, "Black");
                    pstmt.setInt(7, 1);
                    
                    int rows = pstmt.executeUpdate();
                    out.println("<p style='color:green'>✓ Test INSERT successful! Rows affected: " + rows + "</p>");
                    
                    // Clean up test record
                    pstmt = conn.prepareStatement("DELETE FROM vehicles WHERE vehicle_id = ?");
                    pstmt.setString(1, testId);
                    pstmt.executeUpdate();
                    out.println("<p>✓ Test record cleaned up</p>");
                    
                } catch (SQLException e) {
                    out.println("<p style='color:red'>✗ INSERT failed: " + e.getMessage() + "</p>");
                    out.println("<pre>");
                    e.printStackTrace(new java.io.PrintWriter(out));
                    out.println("</pre>");
                }
                
            } else {
                out.println("<p style='color:red'>✗ 'vehicles' table NOT found!</p>");
                out.println("<p>Please run the SQL script to create the table.</p>");
            }
            tables.close();
            
        } catch (ClassNotFoundException e) {
            out.println("<p style='color:red'>✗ MySQL Driver not found!</p>");
            out.println("<p>Make sure mysql-connector-java-8.x.x.jar is in WEB-INF/lib folder</p>");
        } catch (SQLException e) {
            out.println("<p style='color:red'>✗ Connection failed!</p>");
            out.println("<p>Error Code: " + e.getErrorCode() + "</p>");
            out.println("<p>SQL State: " + e.getSQLState() + "</p>");
            out.println("<p>Message: " + e.getMessage() + "</p>");
            out.println("<pre>");
            e.printStackTrace(new java.io.PrintWriter(out));
            out.println("</pre>");
        } finally {
            if (conn != null) {
                try { conn.close(); } catch (SQLException e) {}
            }
        }
    %>
    
    <hr>
    <h3>Common Solutions:</h3>
    <ol>
        <li>Make sure MySQL is running in XAMPP</li>
        <li>Verify database name is 'car2fix_v6_seedcheck'</li>
        <li>Check if 'vehicles' table exists with correct structure</li>
        <li>Default XAMPP: username='root', password='' (empty)</li>
        <li>Check MySQL port (default: 3306)</li>
    </ol>
</body>
</html>
