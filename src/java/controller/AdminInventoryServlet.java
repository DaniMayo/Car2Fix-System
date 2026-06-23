package controller;

import dao.PartDAO;
import java.io.IOException;
import java.math.BigDecimal;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import model.Part;
import model.User;

@WebServlet(urlPatterns = {
    "/admin/inventory/new",
    "/admin/inventory/edit",
    "/admin/inventory/delete"
})
public class AdminInventoryServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private PartDAO partDAO;

    @Override
    public void init() {
        partDAO = new PartDAO();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        User admin = requireAdmin(request, response);
        if (admin == null) {
            return;
        }

        String servletPath = request.getServletPath();
        if ("/admin/inventory/edit".equals(servletPath)) {
            String partId = trim(request.getParameter("id"));
            Part part = partDAO.getPartById(partId);
            if (part == null) {
                request.getSession().setAttribute("adminFlashMessage", "Inventory record could not be found.");
                response.sendRedirect(request.getContextPath() + "/admin/inventory");
                return;
            }
            prepareEditForm(request, part);
        } else {
            prepareCreateForm(request);
        }

        request.getRequestDispatcher("/admin/part-form.jsp").forward(request, response);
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
            case "/admin/inventory/new":
                handleCreate(request, response);
                break;
            case "/admin/inventory/edit":
                handleUpdate(request, response);
                break;
            case "/admin/inventory/delete":
                handleDelete(request, response);
                break;
            default:
                response.sendRedirect(request.getContextPath() + "/admin/inventory");
                break;
        }
    }

    private void handleCreate(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        Part part = buildPartFromRequest(request, null);
        prepareCreateForm(request);
        populateForm(request, part);

        String validationError = validate(part);
        if (validationError != null) {
            request.setAttribute("errorMessage", validationError);
            request.getRequestDispatcher("/admin/part-form.jsp").forward(request, response);
            return;
        }

        if (!partDAO.createPart(part)) {
            request.setAttribute("errorMessage", "Unable to create the inventory item right now.");
            request.getRequestDispatcher("/admin/part-form.jsp").forward(request, response);
            return;
        }

        request.getSession().setAttribute("adminFlashMessage", "Inventory item created successfully: " + part.getPartName() + ".");
        response.sendRedirect(request.getContextPath() + "/admin/inventory");
    }

    private void handleUpdate(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String partId = trim(request.getParameter("partId"));
        Part existing = partDAO.getPartById(partId);
        if (existing == null) {
            request.getSession().setAttribute("adminFlashMessage", "Inventory record could not be found.");
            response.sendRedirect(request.getContextPath() + "/admin/inventory");
            return;
        }

        Part part = buildPartFromRequest(request, partId);
        prepareEditForm(request, part);

        String validationError = validate(part);
        if (validationError != null) {
            request.setAttribute("errorMessage", validationError);
            request.getRequestDispatcher("/admin/part-form.jsp").forward(request, response);
            return;
        }

        if (!partDAO.updatePart(part)) {
            request.setAttribute("errorMessage", "Unable to update the inventory item right now.");
            request.getRequestDispatcher("/admin/part-form.jsp").forward(request, response);
            return;
        }

        request.getSession().setAttribute("adminFlashMessage", "Inventory item updated successfully: " + part.getPartName() + ".");
        response.sendRedirect(request.getContextPath() + "/admin/inventory");
    }

    private void handleDelete(HttpServletRequest request, HttpServletResponse response)
            throws IOException {
        String partId = trim(request.getParameter("partId"));
        Part part = partDAO.getPartById(partId);
        if (part == null) {
            request.getSession().setAttribute("adminFlashMessage", "Inventory record could not be found.");
            response.sendRedirect(request.getContextPath() + "/admin/inventory");
            return;
        }

        if (partDAO.isPartInUse(partId)) {
            request.getSession().setAttribute("adminFlashMessage",
                    "Cannot delete part \"" + part.getPartName() + "\" because it is already used in job orders.");
            response.sendRedirect(request.getContextPath() + "/admin/inventory");
            return;
        }

        if (partDAO.deletePart(partId)) {
            request.getSession().setAttribute("adminFlashMessage", "Inventory item deleted successfully: " + part.getPartName() + ".");
        } else {
            request.getSession().setAttribute("adminFlashMessage", "Unable to delete the inventory item right now.");
        }
        response.sendRedirect(request.getContextPath() + "/admin/inventory");
    }

    private Part buildPartFromRequest(HttpServletRequest request, String partId) {
        Part part = new Part();
        part.setPartId(partId);
        part.setPartName(trim(request.getParameter("partName")));
        part.setCategory(trim(request.getParameter("category")));
        part.setUnitPrice(parseBigDecimal(request.getParameter("unitPrice")));
        part.setQuantityOnHand(parseInteger(request.getParameter("quantityOnHand")));
        part.setMinThreshold(parseInteger(request.getParameter("minThreshold")));
        part.setSupplierId(parseInteger(request.getParameter("supplierId")));
        return part;
    }

    private String validate(Part part) {
        if (part.getPartName() == null || part.getPartName().trim().isEmpty()) {
            return "Part name is required.";
        }
        if (part.getUnitPrice() == null || part.getUnitPrice().compareTo(BigDecimal.ZERO) < 0) {
            return "Unit price must be zero or higher.";
        }
        if (part.getQuantityOnHand() == null || part.getQuantityOnHand() < 0) {
            return "Quantity on hand must be zero or higher.";
        }
        if (part.getMinThreshold() == null || part.getMinThreshold() < 0) {
            return "Minimum threshold must be zero or higher.";
        }
        return null;
    }

    private void prepareCreateForm(HttpServletRequest request) {
        request.setAttribute("pageMode", "create");
        attachReferenceData(request);
    }

    private void prepareEditForm(HttpServletRequest request, Part part) {
        request.setAttribute("pageMode", "edit");
        request.setAttribute("partId", part.getPartId());
        attachReferenceData(request);
        populateForm(request, part);
    }

    private void populateForm(HttpServletRequest request, Part part) {
        request.setAttribute("formPartName", part.getPartName());
        request.setAttribute("formCategory", part.getCategory());
        request.setAttribute("formUnitPrice", part.getUnitPrice());
        request.setAttribute("formQuantityOnHand", part.getQuantityOnHand());
        request.setAttribute("formMinThreshold", part.getMinThreshold());
        request.setAttribute("formSupplierId", part.getSupplierId());
    }

    private void attachReferenceData(HttpServletRequest request) {
        List<String> categories = partDAO.getPartCategories();
        List<Map<String, Object>> suppliers = partDAO.getSupplierOptions();
        request.setAttribute("partCategories", categories != null ? categories : Collections.emptyList());
        request.setAttribute("supplierOptions", suppliers != null ? suppliers : Collections.emptyList());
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

    private BigDecimal parseBigDecimal(String value) {
        try {
            return value == null || value.trim().isEmpty() ? null : new BigDecimal(value.trim());
        } catch (NumberFormatException ex) {
            return BigDecimal.valueOf(-1);
        }
    }

    private String trim(String value) {
        return value == null ? "" : value.trim();
    }
}
