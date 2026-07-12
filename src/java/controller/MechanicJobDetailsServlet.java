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

@WebServlet("/mechanic/job-details")
public class MechanicJobDetailsServlet extends HttpServlet {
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

        String jobOrderId = trimToNull(request.getParameter("jobOrderId"));
        if (jobOrderId == null) {
            response.sendRedirect(request.getContextPath() + "/mechanic/jobs");
            return;
        }

        Map<String, Object> selectedJob = mechanicDashboardDAO.getJobDetail(mechanic.getUserId(), jobOrderId);
        if (selectedJob == null) {
            HttpSession session = request.getSession();
            session.setAttribute("errorMessage", "Job not found or you do not have access to it.");
            response.sendRedirect(request.getContextPath() + "/mechanic/jobs");
            return;
        }

        List<Map<String, Object>> jobMessages = mechanicDashboardDAO.getJobMessages(jobOrderId);
        List<Map<String, Object>> selectedJobParts = mechanicDashboardDAO.getJobParts(jobOrderId);
        List<Map<String, Object>> vehicleHistory = java.util.Collections.emptyList();
        Object vehicleId = selectedJob.get("vehicle_id");
        if (vehicleId != null) {
            vehicleHistory = mechanicDashboardDAO.getVehicleHistory(String.valueOf(vehicleId));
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

        request.setAttribute("selectedJob", selectedJob);
        request.setAttribute("selectedJobId", jobOrderId);
        request.setAttribute("jobMessages", jobMessages);
        request.setAttribute("selectedJobParts", selectedJobParts);
        request.setAttribute("vehicleHistory", vehicleHistory);

        request.getRequestDispatcher("/mechanic/job-details.jsp").forward(request, response);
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
            redirectToDetails(request, response, jobOrderId);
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
            session.setAttribute("errorMessage", "Completed jobs are locked and can no longer be updated.");
            redirectToDetails(request, response, jobOrderId);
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

        redirectToDetails(request, response, jobOrderId);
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

    private void redirectToDetails(HttpServletRequest request, HttpServletResponse response, String jobOrderId)
            throws IOException {
        StringBuilder redirect = new StringBuilder(request.getContextPath()).append("/mechanic/job-details");
        if (jobOrderId != null && !jobOrderId.trim().isEmpty()) {
            redirect.append("?jobOrderId=").append(jobOrderId);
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
