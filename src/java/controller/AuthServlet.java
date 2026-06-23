package controller;

import dao.UserDAO;
import model.User;
import java.io.IOException;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.*;

@WebServlet("/auth")
public class AuthServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private UserDAO userDAO;
    
    public void init() {
        userDAO = new UserDAO();
    }
    
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        
        String action = request.getParameter("action");
        
        if ("login".equals(action)) {
            handleLogin(request, response);
        } else if ("register".equals(action)) {
            handleRegister(request, response);
        } else if ("logout".equals(action)) {
            handleLogout(request, response);
        }
    }
    
    private void handleLogin(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        
        String username = request.getParameter("username");
        String password = request.getParameter("password");
        String userType = request.getParameter("userType");
        
        User user = userDAO.authenticate(username, password);
        
        if (user != null) {
            // Check if user type matches
            boolean validLogin = false;
            String redirectPage = "";
            
            if ("customer".equals(userType) && user.getRoleId() == 3) {
                validLogin = true;
                redirectPage = "/customer/dashboard";
            } else if ("staff".equals(userType) && (user.getRoleId() == 1 || user.getRoleId() == 2 || user.getRoleId() == 4)) {
                validLogin = true;
                if (user.getRoleId() == 1) {
                    redirectPage = "/admin/dashboard";
                } else if (user.getRoleId() == 4) {
                    redirectPage = "/mechanic/dashboard";
                } else {
                    redirectPage = "/staff/dashboard.jsp";
                }
            }
            
            if (validLogin) {
                HttpSession session = request.getSession();
                session.setAttribute("user", user);
                session.setAttribute("username", user.getUsername());
                session.setAttribute("role", user.getRoleName());
                session.setAttribute("fullName", user.getFullName());
                
                response.sendRedirect(request.getContextPath() + redirectPage);
            } else {
                String errorPage = "/customer/login.jsp".equals(userType) ? 
                                  "/customer/login.jsp" : "/staff/login.jsp";
                request.setAttribute("error", "Invalid credentials for selected user type");
                request.getRequestDispatcher(errorPage).forward(request, response);
            }
        } else {
            String errorPage = "customer".equals(userType) ? 
                              "/customer/login.jsp" : "/staff/login.jsp";
            request.setAttribute("error", "Invalid username or password");
            request.getRequestDispatcher(errorPage).forward(request, response);
        }
    }
    
    private void handleRegister(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        
        String username = request.getParameter("username");
        String password = request.getParameter("password");
        String fullName = request.getParameter("fullName");
        String phoneNumber = request.getParameter("phoneNumber");
        String address = request.getParameter("address");
        
        // Check if username exists
        if (userDAO.isUsernameTaken(username)) {
            request.setAttribute("error", "Username already taken");
            request.getRequestDispatcher("/customer/register.jsp").forward(request, response);
            return;
        }
        
        User user = new User(username, password, 3);
        user.setFullName(fullName);
        user.setPhoneNumber(phoneNumber);
        user.setAddress(address);
        
        if (userDAO.registerCustomer(user)) {
            request.setAttribute("success", "Registration successful! Please login.");
            request.getRequestDispatcher("/customer/login.jsp").forward(request, response);
        } else {
            request.setAttribute("error", "Registration failed. Please try again.");
            request.getRequestDispatcher("/customer/register.jsp").forward(request, response);
        }
    }
    
    private void handleLogout(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        HttpSession session = request.getSession(false);
        if (session != null) {
            session.invalidate();
        }
        response.sendRedirect(request.getContextPath() + "/index.jsp");
    }
    
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.sendRedirect(request.getContextPath() + "/index.jsp");
    }
}
