/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/Classes/Class.java to edit this template
 */
package util;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

public class DBConnection {
    private static Connection connection = null;
    private static final String DB_NAME = "car2fix_v6_seedcheck";
    
    public static Connection getConnection() {
        try {
            if (connection != null && connection.isClosed()) {
                connection = null;
            }
        } catch (SQLException e) {
            connection = null;
            e.printStackTrace();
        }

        if (connection == null) {
            try {
                Class.forName("com.mysql.cj.jdbc.Driver");
                String url = "jdbc:mysql://localhost:3306/" + DB_NAME + "?useSSL=false&serverTimezone=UTC";
                String username = "root";
                String password = "";
                
                connection = DriverManager.getConnection(url, username, password);
                System.out.println("Database connected successfully!");
                
            } catch (ClassNotFoundException e) {
                System.err.println("MySQL Driver not found!");
                e.printStackTrace();
            } catch (SQLException e) {
                System.err.println("Database connection failed!");
                e.printStackTrace();
            }
        }
        return connection;
    }
    
    public static void closeConnection() {
        try {
            if (connection != null && !connection.isClosed()) {
                connection.close();
                connection = null;
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
    }
}
