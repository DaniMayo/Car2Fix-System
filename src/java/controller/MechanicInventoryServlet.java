package controller;

import dao.JobOrderDAO;
import dao.MechanicDashboardDAO;
import dao.PartDAO;
import model.User;
import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/mechanic/inventory")
public class MechanicInventoryServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private MechanicDashboardDAO mechanicDashboardDAO;
    private JobOrderDAO jobOrderDAO;
    private PartDAO partDAO;

    @Override
    public void init() {
        mechanicDashboardDAO = new MechanicDashboardDAO();
        jobOrderDAO = new JobOrderDAO();
        partDAO = new PartDAO();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        User mechanic = requireMechanic(request, response);
        if (mechanic == null) {
            return;
        }

        String partSearch = trimToNull(request.getParameter("partSearch"));
        String stockFilter = trimToNull(request.getParameter("stockFilter"));
        String selectedJobId = trimToNull(request.getParameter("jobOrderId"));

        List<Map<String, Object>> allJobs = mechanicDashboardDAO.getMyJobs(mechanic.getUserId(), null, null);
        Map<String, Integer> stats = mechanicDashboardDAO.getQuickStats(mechanic.getUserId());
        List<Map<String, Object>> lowInventory = mechanicDashboardDAO.getLowInventoryAlerts();
        List<Map<String, Object>> partResults = mechanicDashboardDAO.searchParts(partSearch, stockFilter);
        List<String> partCategories = partDAO.getPartCategories();

        if (selectedJobId == null) {
            selectedJobId = chooseDefaultJob(allJobs);
        }

        Map<String, Object> selectedJob = null;
        List<Map<String, Object>> selectedJobParts = Collections.emptyList();
        List<Map<String, Object>> partRequests = Collections.emptyList();
        if (selectedJobId != null) {
            selectedJob = mechanicDashboardDAO.getJobDetail(mechanic.getUserId(), selectedJobId);
            if (selectedJob != null) {
                selectedJobParts = mechanicDashboardDAO.getJobParts(selectedJobId);
                partRequests = mechanicDashboardDAO.getPartRequests(selectedJobId);
            } else {
                selectedJobId = null;
            }
        }

        HttpSession session = request.getSession(false);
        if (session != null) {
            Object successMessage = session.getAttribute("successMessage");
            Object errorMessage = session.getAttribute("errorMessage");
            if (successMessage != null) {
                request.setAttribute("successMessage", successMessage);
                session.removeAttribute("successMessage");
            }
            if (errorMessage != null) {
                request.setAttribute("errorMessage", errorMessage);
                session.removeAttribute("errorMessage");
            }
        }

        request.setAttribute("allJobs", allJobs);
        request.setAttribute("stats", stats);
        request.setAttribute("lowInventory", lowInventory);
        request.setAttribute("partResults", partResults);
        request.setAttribute("selectedJobId", selectedJobId);
        request.setAttribute("selectedJob", selectedJob);
        request.setAttribute("selectedJobParts", selectedJobParts);
        request.setAttribute("partRequests", partRequests);
        request.setAttribute("partSearch", partSearch);
        request.setAttribute("stockFilter", stockFilter);
        request.setAttribute("partCategories", partCategories);

        request.getRequestDispatcher("/mechanic/inventory.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        User mechanic = requireMechanic(request, response);
        if (mechanic == null) {
            return;
        }

        String action = trimToNull(request.getParameter("action"));
        String jobOrderId = trimToNull(request.getParameter("jobOrderId"));
        String partSearch = trimToNull(request.getParameter("partSearch"));
        String stockFilter = trimToNull(request.getParameter("stockFilter"));
        HttpSession session = request.getSession();

        if (action == null || jobOrderId == null) {
            session.setAttribute("errorMessage", "Inventory action could not be completed.");
            redirectToInventory(request, response, jobOrderId, partSearch, stockFilter);
            return;
        }

        if (!mechanicDashboardDAO.isJobAssignedToMechanic(jobOrderId, mechanic.getUserId())) {
            session.setAttribute("errorMessage", "You do not have access to that job.");
            response.sendRedirect(request.getContextPath() + "/mechanic/jobs");
            return;
        }

        Map<String, Object> selectedJob = mechanicDashboardDAO.getJobDetail(mechanic.getUserId(), jobOrderId);
        if (selectedJob == null) {
            session.setAttribute("errorMessage", "Job not found or you do not have access to it.");
            response.sendRedirect(request.getContextPath() + "/mechanic/jobs");
            return;
        }

        String currentStatus = selectedJob.get("status") == null ? "" : String.valueOf(selectedJob.get("status")).trim();
        if ("Completed".equalsIgnoreCase(currentStatus)) {
            session.setAttribute("errorMessage", "Completed jobs are locked and inventory can no longer be changed.");
            redirectToInventory(request, response, jobOrderId, partSearch, stockFilter);
            return;
        }

        boolean success = false;
        String successMessage = "Inventory updated.";
        String errorMessage = "Unable to complete the inventory action.";

        switch (action) {
            case "addPart":
                String partId = trimToNull(request.getParameter("partId"));
                int quantity = parseInt(request.getParameter("quantity"), 0);
                if (partId != null && quantity > 0) {
                    success = jobOrderDAO.addPartToJob(jobOrderId, partId, quantity);
                    successMessage = "Inventory item added to the job.";
                    errorMessage = "Unable to add that inventory item. Please check stock quantity.";
                } else {
                    errorMessage = "Enter a valid inventory quantity before adding it.";
                }
                break;
            case "updateJobPart":
                String usedPartId = trimToNull(request.getParameter("partId"));
                int newUsedQuantity = parseInt(request.getParameter("quantity"), 0);
                if (usedPartId != null && newUsedQuantity > 0) {
                    success = jobOrderDAO.updatePartQuantityOnJob(jobOrderId, usedPartId, newUsedQuantity);
                    successMessage = "Part usage updated for this job.";
                    errorMessage = "Unable to update the used quantity. Please check available stock.";
                } else {
                    errorMessage = "Enter a valid used quantity before saving.";
                }
                break;
            case "removeJobPart":
                String removePartId = trimToNull(request.getParameter("partId"));
                if (removePartId != null) {
                    success = jobOrderDAO.removePartFromJob(jobOrderId, removePartId);
                    successMessage = "Part removed from this job and stock restored.";
                    errorMessage = "Unable to remove that part from the job.";
                } else {
                    errorMessage = "Select a valid part to remove.";
                }
                break;
            case "requestPart":
                String requestPartId = trimToNull(request.getParameter("requestPartId"));
                String customPartName = trimToNull(request.getParameter("customPartName"));
                String customCategory = trimToNull(request.getParameter("customCategory"));
                String requestReason = trimToNull(request.getParameter("requestReason"));
                int requestQuantity = parseInt(request.getParameter("requestQuantity"), 1);
                if ("OTHER".equalsIgnoreCase(requestPartId)) {
                    if (customPartName != null && customCategory != null) {
                        success = mechanicDashboardDAO.createPartRequest(
                                jobOrderId,
                                mechanic.getUserId(),
                                customPartName,
                                customCategory,
                                requestQuantity,
                                requestReason
                        );
                        successMessage = "Custom inventory request sent to front desk.";
                        errorMessage = "Unable to send the custom inventory request.";
                    } else {
                        errorMessage = "Enter the part name and choose a category for other inventory requests.";
                    }
                } else if (requestPartId != null) {
                    Map<String, Object> lowInventoryPart = mechanicDashboardDAO.getLowInventoryPartById(requestPartId);
                    if (lowInventoryPart != null) {
                        String requestPartName = lowInventoryPart.get("part_name") != null
                                ? String.valueOf(lowInventoryPart.get("part_name")) : null;
                        String requestCategory = lowInventoryPart.get("category") != null
                                ? String.valueOf(lowInventoryPart.get("category")) : null;
                        success = mechanicDashboardDAO.createPartRequest(
                                jobOrderId,
                                mechanic.getUserId(),
                                requestPartName,
                                requestCategory,
                                requestQuantity,
                                requestReason
                        );
                        successMessage = "Inventory request sent to front desk.";
                        errorMessage = "Unable to send the inventory request.";
                    } else {
                        errorMessage = "Select a valid low-stock inventory item before sending a request.";
                    }
                } else {
                    errorMessage = "Select a low-stock inventory item before sending a request.";
                }
                break;
            default:
                break;
        }

        if (success) {
            session.setAttribute("successMessage", successMessage);
        } else {
            session.setAttribute("errorMessage", errorMessage);
        }

        redirectToInventory(request, response, jobOrderId, partSearch, stockFilter);
    }

    private String chooseDefaultJob(List<Map<String, Object>> allJobs) {
        if (allJobs == null || allJobs.isEmpty()) {
            return null;
        }

        for (Map<String, Object> job : allJobs) {
            String status = job.get("status") == null ? "" : String.valueOf(job.get("status"));
            if (!"Completed".equalsIgnoreCase(status)) {
                return String.valueOf(job.get("job_order_id"));
            }
        }

        return String.valueOf(allJobs.get(0).get("job_order_id"));
    }

    private User requireMechanic(HttpServletRequest request, HttpServletResponse response) throws IOException {
        HttpSession session = request.getSession(false);
        if (session == null) {
            response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
            return null;
        }

        User user = (User) session.getAttribute("user");
        if (user == null || user.getRoleId() != 4) {
            response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
            return null;
        }
        return user;
    }

    private void redirectToInventory(HttpServletRequest request, HttpServletResponse response, String jobOrderId, String partSearch, String stockFilter)
            throws IOException {
        StringBuilder redirect = new StringBuilder(request.getContextPath()).append("/mechanic/inventory");
        boolean hasQuery = false;
        if (jobOrderId != null && !jobOrderId.trim().isEmpty()) {
            redirect.append("?jobOrderId=").append(URLEncoder.encode(jobOrderId, StandardCharsets.UTF_8.name()));
            hasQuery = true;
        }
        if (partSearch != null && !partSearch.trim().isEmpty()) {
            redirect.append(hasQuery ? "&" : "?")
                    .append("partSearch=")
                    .append(URLEncoder.encode(partSearch, StandardCharsets.UTF_8.name()));
            hasQuery = true;
        }
        if (stockFilter != null && !stockFilter.trim().isEmpty()) {
            redirect.append(hasQuery ? "&" : "?")
                    .append("stockFilter=")
                    .append(URLEncoder.encode(stockFilter, StandardCharsets.UTF_8.name()));
        }
        response.sendRedirect(redirect.toString());
    }

    private String trimToNull(String value) {
        if (value == null) {
            return null;
        }
        String trimmed = value.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }

    private int parseInt(String value, int defaultValue) {
        String trimmed = trimToNull(value);
        if (trimmed == null) {
            return defaultValue;
        }
        try {
            return Integer.parseInt(trimmed);
        } catch (NumberFormatException e) {
            return defaultValue;
        }
    }

}
