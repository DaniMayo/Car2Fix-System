package controller;

import dao.ServiceTypeDAO;
import model.ServiceType;
import model.User;
import java.io.IOException;
import java.util.List;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet(urlPatterns = {
    "/admin/services/new",
    "/admin/services/edit",
    "/admin/services/delete"
})
public class AdminServiceServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private ServiceTypeDAO serviceTypeDAO;

    @Override
    public void init() {
        serviceTypeDAO = new ServiceTypeDAO();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        User admin = requireAdmin(request, response);
        if (admin == null) {
            return;
        }

        String servletPath = request.getServletPath();
        if ("/admin/services/edit".equals(servletPath)) {
            Integer serviceId = parseInteger(request.getParameter("id"));
            if (serviceId == null) {
                request.getSession().setAttribute("adminFlashMessage", "Service record could not be found.");
                response.sendRedirect(request.getContextPath() + "/admin/services");
                return;
            }

            ServiceType serviceType = serviceTypeDAO.getServiceTypeById(serviceId);
            if (serviceType == null) {
                request.getSession().setAttribute("adminFlashMessage", "Service record could not be found.");
                response.sendRedirect(request.getContextPath() + "/admin/services");
                return;
            }

            prepareEditForm(request, serviceType);
        } else {
            prepareCreateForm(request);
        }

        request.getRequestDispatcher("/admin/service-form.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        User admin = requireAdmin(request, response);
        if (admin == null) {
            return;
        }

        String servletPath = request.getServletPath();
        switch (servletPath) {
            case "/admin/services/new":
                handleCreate(request, response);
                break;
            case "/admin/services/edit":
                handleUpdate(request, response);
                break;
            case "/admin/services/delete":
                handleDelete(request, response);
                break;
            default:
                response.sendRedirect(request.getContextPath() + "/admin/services");
                break;
        }
    }

    private void handleCreate(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        ServiceType serviceType = buildServiceTypeFromRequest(request, null);
        prepareCreateForm(request);
        populateForm(request, serviceType);

        String validationError = validate(serviceType);
        if (validationError != null) {
            request.setAttribute("errorMessage", validationError);
            request.getRequestDispatcher("/admin/service-form.jsp").forward(request, response);
            return;
        }

        if (!serviceTypeDAO.createServiceType(serviceType)) {
            request.setAttribute("errorMessage", "Unable to create the service type right now.");
            request.getRequestDispatcher("/admin/service-form.jsp").forward(request, response);
            return;
        }

        request.getSession().setAttribute("adminFlashMessage", "Service created successfully: " + serviceType.getServiceName() + ".");
        response.sendRedirect(request.getContextPath() + "/admin/services");
    }

    private void handleUpdate(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        Integer serviceId = parseInteger(request.getParameter("serviceId"));
        if (serviceId == null) {
            request.getSession().setAttribute("adminFlashMessage", "Service record could not be found.");
            response.sendRedirect(request.getContextPath() + "/admin/services");
            return;
        }

        ServiceType existing = serviceTypeDAO.getServiceTypeById(serviceId);
        if (existing == null) {
            request.getSession().setAttribute("adminFlashMessage", "Service record could not be found.");
            response.sendRedirect(request.getContextPath() + "/admin/services");
            return;
        }

        ServiceType serviceType = buildServiceTypeFromRequest(request, serviceId);
        prepareEditForm(request, serviceType);

        String validationError = validate(serviceType);
        if (validationError != null) {
            request.setAttribute("errorMessage", validationError);
            request.getRequestDispatcher("/admin/service-form.jsp").forward(request, response);
            return;
        }

        if (!serviceTypeDAO.updateServiceType(serviceType)) {
            request.setAttribute("errorMessage", "Unable to update the service type right now.");
            request.getRequestDispatcher("/admin/service-form.jsp").forward(request, response);
            return;
        }

        request.getSession().setAttribute("adminFlashMessage", "Service updated successfully: " + serviceType.getServiceName() + ".");
        response.sendRedirect(request.getContextPath() + "/admin/services");
    }

    private void handleDelete(HttpServletRequest request, HttpServletResponse response)
            throws IOException {
        Integer serviceId = parseInteger(request.getParameter("serviceId"));
        if (serviceId == null) {
            request.getSession().setAttribute("adminFlashMessage", "Service record could not be found.");
            response.sendRedirect(request.getContextPath() + "/admin/services");
            return;
        }

        ServiceType serviceType = serviceTypeDAO.getServiceTypeById(serviceId);
        if (serviceType == null) {
            request.getSession().setAttribute("adminFlashMessage", "Service record could not be found.");
            response.sendRedirect(request.getContextPath() + "/admin/services");
            return;
        }

        if (serviceTypeDAO.isServiceTypeInUse(serviceId)) {
            request.getSession().setAttribute("adminFlashMessage",
                    "Cannot delete service \"" + serviceType.getServiceName() + "\" because it is already used in bookings.");
            response.sendRedirect(request.getContextPath() + "/admin/services");
            return;
        }

        if (serviceTypeDAO.deleteServiceType(serviceId)) {
            request.getSession().setAttribute("adminFlashMessage", "Service deleted successfully: " + serviceType.getServiceName() + ".");
        } else {
            request.getSession().setAttribute("adminFlashMessage", "Unable to delete the service type right now.");
        }
        response.sendRedirect(request.getContextPath() + "/admin/services");
    }

    private ServiceType buildServiceTypeFromRequest(HttpServletRequest request, Integer serviceId) {
        ServiceType serviceType = new ServiceType();
        if (serviceId != null) {
            serviceType.setServiceId(serviceId);
        }
        serviceType.setServiceName(trim(request.getParameter("serviceName")));
        serviceType.setCategory(trim(request.getParameter("category")));
        serviceType.setDescription(trim(request.getParameter("description")));
        serviceType.setBasePrice(parseDouble(request.getParameter("basePrice")));
        return serviceType;
    }

    private String validate(ServiceType serviceType) {
        if (serviceType.getServiceName() == null || serviceType.getServiceName().trim().isEmpty()) {
            return "Service name is required.";
        }
        if (serviceType.getBasePrice() < 0) {
            return "Base price must be zero or higher.";
        }
        return null;
    }

    private void prepareCreateForm(HttpServletRequest request) {
        request.setAttribute("pageMode", "create");
        request.setAttribute("serviceCategories", serviceTypeDAO.getServiceCategories());
    }

    private void prepareEditForm(HttpServletRequest request, ServiceType serviceType) {
        request.setAttribute("pageMode", "edit");
        request.setAttribute("serviceId", serviceType.getServiceId());
        request.setAttribute("serviceCategories", serviceTypeDAO.getServiceCategories());
        populateForm(request, serviceType);
    }

    private void populateForm(HttpServletRequest request, ServiceType serviceType) {
        request.setAttribute("formServiceName", serviceType.getServiceName());
        request.setAttribute("formCategory", serviceType.getCategory());
        request.setAttribute("formDescription", serviceType.getDescription());
        request.setAttribute("formBasePrice", serviceType.getBasePrice());
    }

    private User requireAdmin(HttpServletRequest request, HttpServletResponse response) throws IOException {
        HttpSession session = request.getSession(false);
        if (session == null) {
            response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
            return null;
        }

        User user = (User) session.getAttribute("user");
        if (user == null || user.getRoleId() != 1) {
            response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
            return null;
        }
        return user;
    }

    private Integer parseInteger(String value) {
        try {
            return value == null || value.trim().isEmpty() ? null : Integer.valueOf(value.trim());
        } catch (NumberFormatException ex) {
            return null;
        }
    }

    private double parseDouble(String value) {
        try {
            return value == null || value.trim().isEmpty() ? 0.0 : Double.parseDouble(value.trim());
        } catch (NumberFormatException ex) {
            return -1;
        }
    }

    private String trim(String value) {
        return value == null ? "" : value.trim();
    }
}
