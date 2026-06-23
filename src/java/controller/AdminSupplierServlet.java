package controller;

import dao.SupplierDAO;
import java.io.IOException;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import model.Supplier;
import model.User;

@WebServlet(urlPatterns = {
    "/admin/suppliers/new",
    "/admin/suppliers/edit",
    "/admin/suppliers/delete"
})
public class AdminSupplierServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private SupplierDAO supplierDAO;

    @Override
    public void init() {
        supplierDAO = new SupplierDAO();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        User admin = requireAdmin(request, response);
        if (admin == null) {
            return;
        }

        String servletPath = request.getServletPath();
        if ("/admin/suppliers/edit".equals(servletPath)) {
            Integer supplierId = parseInteger(request.getParameter("id"));
            if (supplierId == null) {
                request.getSession().setAttribute("adminFlashMessage", "Supplier record could not be found.");
                response.sendRedirect(request.getContextPath() + "/admin/suppliers");
                return;
            }

            Supplier supplier = supplierDAO.getSupplierById(supplierId);
            if (supplier == null) {
                request.getSession().setAttribute("adminFlashMessage", "Supplier record could not be found.");
                response.sendRedirect(request.getContextPath() + "/admin/suppliers");
                return;
            }

            prepareEditForm(request, supplier);
        } else {
            prepareCreateForm(request);
        }

        request.getRequestDispatcher("/admin/supplier-form.jsp").forward(request, response);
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
            case "/admin/suppliers/new":
                handleCreate(request, response);
                break;
            case "/admin/suppliers/edit":
                handleUpdate(request, response);
                break;
            case "/admin/suppliers/delete":
                handleDelete(request, response);
                break;
            default:
                response.sendRedirect(request.getContextPath() + "/admin/suppliers");
                break;
        }
    }

    private void handleCreate(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        Supplier supplier = buildSupplierFromRequest(request, null);
        prepareCreateForm(request);
        populateForm(request, supplier);

        String validationError = validate(supplier);
        if (validationError != null) {
            request.setAttribute("errorMessage", validationError);
            request.getRequestDispatcher("/admin/supplier-form.jsp").forward(request, response);
            return;
        }

        if (!supplierDAO.createSupplier(supplier)) {
            request.setAttribute("errorMessage", "Unable to create the supplier right now.");
            request.getRequestDispatcher("/admin/supplier-form.jsp").forward(request, response);
            return;
        }

        request.getSession().setAttribute("adminFlashMessage", "Supplier created successfully: " + supplier.getSupplierName() + ".");
        response.sendRedirect(request.getContextPath() + "/admin/suppliers");
    }

    private void handleUpdate(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        Integer supplierId = parseInteger(request.getParameter("supplierId"));
        if (supplierId == null) {
            request.getSession().setAttribute("adminFlashMessage", "Supplier record could not be found.");
            response.sendRedirect(request.getContextPath() + "/admin/suppliers");
            return;
        }

        Supplier existing = supplierDAO.getSupplierById(supplierId);
        if (existing == null) {
            request.getSession().setAttribute("adminFlashMessage", "Supplier record could not be found.");
            response.sendRedirect(request.getContextPath() + "/admin/suppliers");
            return;
        }

        Supplier supplier = buildSupplierFromRequest(request, supplierId);
        prepareEditForm(request, supplier);

        String validationError = validate(supplier);
        if (validationError != null) {
            request.setAttribute("errorMessage", validationError);
            request.getRequestDispatcher("/admin/supplier-form.jsp").forward(request, response);
            return;
        }

        if (!supplierDAO.updateSupplier(supplier)) {
            request.setAttribute("errorMessage", "Unable to update the supplier right now.");
            request.getRequestDispatcher("/admin/supplier-form.jsp").forward(request, response);
            return;
        }

        request.getSession().setAttribute("adminFlashMessage", "Supplier updated successfully: " + supplier.getSupplierName() + ".");
        response.sendRedirect(request.getContextPath() + "/admin/suppliers");
    }

    private void handleDelete(HttpServletRequest request, HttpServletResponse response)
            throws IOException {
        Integer supplierId = parseInteger(request.getParameter("supplierId"));
        if (supplierId == null) {
            request.getSession().setAttribute("adminFlashMessage", "Supplier record could not be found.");
            response.sendRedirect(request.getContextPath() + "/admin/suppliers");
            return;
        }

        Supplier supplier = supplierDAO.getSupplierById(supplierId);
        if (supplier == null) {
            request.getSession().setAttribute("adminFlashMessage", "Supplier record could not be found.");
            response.sendRedirect(request.getContextPath() + "/admin/suppliers");
            return;
        }

        if (supplierDAO.isSupplierLinkedToParts(supplierId)) {
            request.getSession().setAttribute("adminFlashMessage",
                    "Cannot delete supplier \"" + supplier.getSupplierName() + "\" because parts are still linked to it.");
            response.sendRedirect(request.getContextPath() + "/admin/suppliers");
            return;
        }

        if (supplierDAO.deleteSupplier(supplierId)) {
            request.getSession().setAttribute("adminFlashMessage", "Supplier deleted successfully: " + supplier.getSupplierName() + ".");
        } else {
            request.getSession().setAttribute("adminFlashMessage", "Unable to delete the supplier right now.");
        }
        response.sendRedirect(request.getContextPath() + "/admin/suppliers");
    }

    private Supplier buildSupplierFromRequest(HttpServletRequest request, Integer supplierId) {
        Supplier supplier = new Supplier();
        supplier.setSupplierId(supplierId);
        supplier.setSupplierName(trim(request.getParameter("supplierName")));
        supplier.setSupplierContactInfo(trim(request.getParameter("supplierContactInfo")));
        return supplier;
    }

    private String validate(Supplier supplier) {
        if (supplier.getSupplierName() == null || supplier.getSupplierName().trim().isEmpty()) {
            return "Supplier name is required.";
        }
        return null;
    }

    private void prepareCreateForm(HttpServletRequest request) {
        request.setAttribute("pageMode", "create");
    }

    private void prepareEditForm(HttpServletRequest request, Supplier supplier) {
        request.setAttribute("pageMode", "edit");
        request.setAttribute("supplierId", supplier.getSupplierId());
        populateForm(request, supplier);
    }

    private void populateForm(HttpServletRequest request, Supplier supplier) {
        request.setAttribute("formSupplierName", supplier.getSupplierName());
        request.setAttribute("formSupplierContactInfo", supplier.getSupplierContactInfo());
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

    private String trim(String value) {
        return value == null ? "" : value.trim();
    }
}
