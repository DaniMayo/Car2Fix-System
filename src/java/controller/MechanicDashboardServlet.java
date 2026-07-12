package controller;

import dao.FDPaymentDAO;
import dao.JobOrderDAO;
import dao.MechanicDashboardDAO;
import model.User;
import java.io.IOException;
import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/mechanic/dashboard")
public class MechanicDashboardServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private MechanicDashboardDAO mechanicDashboardDAO;
    private JobOrderDAO jobOrderDAO;
    private FDPaymentDAO paymentDAO;

    @Override
    public void init() {
        mechanicDashboardDAO = new MechanicDashboardDAO();
        jobOrderDAO = new JobOrderDAO();
        paymentDAO = new FDPaymentDAO();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        User mechanic = requireMechanic(request, response);
        if (mechanic == null) {
            return;
        }

        String status = trimToNull(request.getParameter("status"));
        String search = trimToNull(request.getParameter("search"));
        String partSearch = trimToNull(request.getParameter("partSearch"));
        String selectedJobId = trimToNull(request.getParameter("selectedJobId"));

        List<Map<String, Object>> todayJobs = mechanicDashboardDAO.getTodaysAssignedJobs(mechanic.getUserId());
        List<Map<String, Object>> allJobs = mechanicDashboardDAO.getMyJobs(mechanic.getUserId(), status, search);
        Map<String, Integer> stats = mechanicDashboardDAO.getQuickStats(mechanic.getUserId());
        Map<String, Integer> performance = mechanicDashboardDAO.getPerformanceSummary(mechanic.getUserId());
        List<Map<String, Object>> schedule = mechanicDashboardDAO.getDailySchedule(mechanic.getUserId());
        List<Map<String, Object>> lowInventory = mechanicDashboardDAO.getLowInventoryAlerts();

        if (selectedJobId == null) {
            if (!todayJobs.isEmpty()) {
                selectedJobId = String.valueOf(todayJobs.get(0).get("job_order_id"));
            } else if (!allJobs.isEmpty()) {
                selectedJobId = String.valueOf(allJobs.get(0).get("job_order_id"));
            }
        }

        Map<String, Object> selectedJob = null;
        List<Map<String, Object>> selectedJobParts = java.util.Collections.emptyList();
        List<Map<String, Object>> selectedVehicleHistory = java.util.Collections.emptyList();
        List<Map<String, Object>> partResults = java.util.Collections.emptyList();
        if (selectedJobId != null) {
            selectedJob = mechanicDashboardDAO.getJobDetail(mechanic.getUserId(), selectedJobId);
            if (selectedJob != null) {
                selectedJobParts = mechanicDashboardDAO.getJobParts(selectedJobId);
                Object vehicleId = selectedJob.get("vehicle_id");
                if (vehicleId != null) {
                    selectedVehicleHistory = mechanicDashboardDAO.getVehicleHistory(String.valueOf(vehicleId));
                }
                partResults = mechanicDashboardDAO.searchParts(partSearch, null);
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

        request.setAttribute("todayJobs", todayJobs);
        request.setAttribute("allJobs", allJobs);
        request.setAttribute("stats", stats);
        request.setAttribute("performance", performance);
        request.setAttribute("schedule", schedule);
        request.setAttribute("lowInventory", lowInventory);
        request.setAttribute("selectedJobId", selectedJobId);
        request.setAttribute("selectedJob", selectedJob);
        request.setAttribute("selectedJobParts", selectedJobParts);
        request.setAttribute("selectedVehicleHistory", selectedVehicleHistory);
        request.setAttribute("partResults", partResults);
        request.setAttribute("statusFilter", status);
        request.setAttribute("searchQuery", search);
        request.setAttribute("partSearch", partSearch);

        request.getRequestDispatcher("/mechanic/dashboard.jsp").forward(request, response);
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
        HttpSession session = request.getSession();

        if (action == null || jobOrderId == null) {
            session.setAttribute("errorMessage", "Job action could not be completed.");
            redirectToDashboard(request, response, jobOrderId);
            return;
        }

        if (!mechanicDashboardDAO.isJobAssignedToMechanic(jobOrderId, mechanic.getUserId())) {
            session.setAttribute("errorMessage", "You do not have access to that job.");
            response.sendRedirect(request.getContextPath() + "/mechanic/jobs");
            return;
        }

        boolean success = false;
        String successMessage = "Update saved.";
        String errorMessage = "Unable to complete the action.";

        switch (action) {
            case "startJob":
                success = jobOrderDAO.startJob(jobOrderId);
                successMessage = "Job started successfully.";
                errorMessage = "Unable to start this job.";
                break;
            case "updateStatus":
                String status = trimToNull(request.getParameter("status"));
                if (status != null) {
                    success = jobOrderDAO.updateJobStatus(jobOrderId, status);
                    if (success && "Completed".equalsIgnoreCase(status)) {
                        paymentDAO.generateInvoice(jobOrderId);
                    }
                    successMessage = "Job status updated to " + status + ".";
                    errorMessage = "Unable to update job status.";
                }
                break;
            case "saveNotes":
                String serviceNotes = trimToEmpty(request.getParameter("serviceNotes"));
                success = mechanicDashboardDAO.updateServiceNotesAndLabor(
                        jobOrderId,
                        mechanic.getUserId(),
                        serviceNotes,
                        parseMoney(request.getParameter("laborCost"))
                );
                successMessage = serviceNotes.isEmpty() ? "Labor details updated." : "Service notes saved.";
                errorMessage = "Unable to save service notes.";
                break;
            case "completeJob":
                String completionNotes = trimToEmpty(request.getParameter("serviceNotes"));
                if (completionNotes.isEmpty()) {
                    errorMessage = "Add service notes before completing the job.";
                } else {
                    success = jobOrderDAO.completeJob(
                            jobOrderId,
                            parseMoney(request.getParameter("laborCost")),
                            completionNotes
                    );
                    if (success) {
                        paymentDAO.generateInvoice(jobOrderId);
                    }
                    successMessage = "Job completed successfully.";
                    errorMessage = "Unable to complete the job.";
                }
                break;
            case "addPart":
                String partId = trimToNull(request.getParameter("partId"));
                int quantity = parseInt(request.getParameter("quantity"), 0);
                if (partId != null && quantity > 0) {
                    success = jobOrderDAO.addPartToJob(jobOrderId, partId, quantity);
                    successMessage = "Part added to the job.";
                    errorMessage = "Unable to add that part. Please check stock quantity.";
                } else {
                    errorMessage = "Enter a valid inventory quantity before adding it.";
                }
                break;
            case "requestPart":
                String requestPartName = trimToNull(request.getParameter("requestPartName"));
                String requestCategory = trimToNull(request.getParameter("requestCategory"));
                String requestReason = trimToNull(request.getParameter("requestReason"));
                int requestQuantity = parseInt(request.getParameter("requestQuantity"), 1);
                if (requestPartName != null) {
                    success = mechanicDashboardDAO.createPartRequest(
                            jobOrderId,
                            mechanic.getUserId(),
                            requestPartName,
                            requestCategory,
                            requestQuantity,
                            requestReason
                    );
                    successMessage = "Part request sent to front desk.";
                    errorMessage = "Unable to send the part request.";
                } else {
                    errorMessage = "Enter the inventory item name before sending a request.";
                }
                break;
            case "reportIssue":
                String issue = trimToNull(request.getParameter("issueNote"));
                if (issue != null) {
                    success = mechanicDashboardDAO.addJobMessage(jobOrderId, mechanic.getUserId(), "ISSUE", issue);
                    successMessage = "Issue reported to front desk.";
                    errorMessage = "Unable to report the issue.";
                } else {
                    errorMessage = "Add an issue note before sending it.";
                }
                break;
            case "quickNote":
                String note = trimToNull(request.getParameter("frontDeskNote"));
                if (note != null) {
                    success = mechanicDashboardDAO.addJobMessage(jobOrderId, mechanic.getUserId(), "GENERAL", note);
                    successMessage = "Note sent to front desk.";
                    errorMessage = "Unable to send the note.";
                } else {
                    errorMessage = "Add a note before sending it.";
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

        redirectToDashboard(request, response, jobOrderId);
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

    private void redirectToDashboard(HttpServletRequest request, HttpServletResponse response, String jobOrderId)
            throws IOException {
        StringBuilder redirect = new StringBuilder(request.getContextPath()).append("/mechanic/dashboard");
        if (jobOrderId != null && !jobOrderId.trim().isEmpty()) {
            redirect.append("?selectedJobId=").append(jobOrderId);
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

    private String trimToEmpty(String value) {
        return value == null ? "" : value.trim();
    }

    private BigDecimal parseMoney(String value) {
        String trimmed = trimToNull(value);
        if (trimmed == null) {
            return null;
        }
        try {
            return new BigDecimal(trimmed);
        } catch (NumberFormatException e) {
            return null;
        }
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
