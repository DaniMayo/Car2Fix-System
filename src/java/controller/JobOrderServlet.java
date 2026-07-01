package controller;

import dao.FDPaymentDAO;
import dao.JobOrderDAO;
import dao.UserDAO;
import java.io.IOException;
import java.io.PrintWriter;
import java.math.BigDecimal;
import java.sql.Date;
import java.sql.Time;
import java.util.List;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import model.User;

@WebServlet("/frontdesk/jobs/*")
public class JobOrderServlet extends HttpServlet {

    private JobOrderDAO jobOrderDAO;
    private FDPaymentDAO paymentDAO;
    private UserDAO userDAO;

    @Override
    public void init() throws ServletException {
        jobOrderDAO = new JobOrderDAO();
        paymentDAO = new FDPaymentDAO();
        userDAO = new UserDAO();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        handleRequest(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        handleRequest(request, response);
    }

    private void handleRequest(HttpServletRequest request, HttpServletResponse response) throws IOException {
        String action = request.getParameter("action");

        if ("mechanics".equals(action)) {
            writeMechanicsJson(response);
            return;
        }

        String jobId = getJobId(request);
        if (action == null || jobId == null || jobId.trim().isEmpty()) {
            response.sendRedirect(request.getContextPath() + "/staff/joborders.jsp");
            return;
        }

        switch (action) {
            case "save":
                handleSave(request, jobId);
                break;
            case "assign":
                handleAssign(request, jobId);
                break;
            case "start":
                jobOrderDAO.startJob(jobId);
                break;
            case "updateStatus":
                handleUpdateStatus(request, jobId);
                break;
            case "complete":
                handleComplete(request, jobId);
                break;
            case "addPart":
                handleAddPart(request, jobId);
                break;
            case "removePart":
                handleRemovePart(request, jobId);
                break;
            case "generateInvoice":
                paymentDAO.generateInvoice(jobId);
                break;
            default:
                break;
        }

        response.sendRedirect(resolveReturnUrl(request));
    }

    private String getJobId(HttpServletRequest request) {
        String jobId = request.getParameter("jobId");
        if (jobId == null || jobId.trim().isEmpty()) {
            jobId = request.getParameter("jobOrderId");
        }
        return jobId;
    }

    private void handleAssign(HttpServletRequest request, String jobId) {
        String mechanicId = request.getParameter("mechanicId");
        if (mechanicId == null || mechanicId.trim().isEmpty()) {
            return;
        }

        try {
            jobOrderDAO.assignMechanic(jobId, Integer.parseInt(mechanicId));
        } catch (NumberFormatException e) {
            e.printStackTrace();
        }
    }

    private void handleSave(HttpServletRequest request, String jobId) {
        try {
            Integer mechanicId = parseInteger(request.getParameter("mechanicId"));
            String status = normalizeStatus(request.getParameter("status"));
            Date startDate = parseDate(request.getParameter("startDate"));
            Time startTime = parseTime(request.getParameter("startTime"));
            BigDecimal laborCost = parseBigDecimal(request.getParameter("laborCost"));
            String notes = request.getParameter("notes");

            jobOrderDAO.saveJobOrder(jobId, mechanicId, status, startDate, startTime, laborCost, notes);
        } catch (IllegalArgumentException e) {
            e.printStackTrace();
        }
    }

    private void handleUpdateStatus(HttpServletRequest request, String jobId) {
        String status = normalizeStatus(request.getParameter("status"));
        jobOrderDAO.updateJobStatus(jobId, status);
    }

    private void handleComplete(HttpServletRequest request, String jobId) {
        try {
            BigDecimal labor = parseBigDecimal(request.getParameter("laborCost"));
            String notes = request.getParameter("notes");
            if (jobOrderDAO.completeJob(jobId, labor, notes)) {
                paymentDAO.generateInvoice(jobId);
            }
        } catch (IllegalArgumentException e) {
            e.printStackTrace();
        }
    }

    private void handleAddPart(HttpServletRequest request, String jobId) {
        String partId = request.getParameter("partId");
        String quantity = request.getParameter("quantity");
        if (partId == null || partId.trim().isEmpty() || quantity == null || quantity.trim().isEmpty()) {
            return;
        }

        try {
            jobOrderDAO.addPartToJob(jobId, partId.trim().toUpperCase(), Integer.parseInt(quantity));
        } catch (NumberFormatException e) {
            e.printStackTrace();
        }
    }

    private void handleRemovePart(HttpServletRequest request, String jobId) {
        String partId = request.getParameter("partId");
        if (partId == null || partId.trim().isEmpty()) {
            return;
        }
        jobOrderDAO.removePartFromJob(jobId, partId.trim().toUpperCase());
    }

    private void writeMechanicsJson(HttpServletResponse response) throws IOException {
        List<User> mechanics = userDAO.getActiveMechanics();
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");

        try (PrintWriter out = response.getWriter()) {
            out.print("[");
            for (int i = 0; i < mechanics.size(); i++) {
                User mechanic = mechanics.get(i);
                if (i > 0) {
                    out.print(",");
                }
                out.print("{");
                out.print("\"user_id\":" + mechanic.getUserId() + ",");
                out.print("\"full_name\":\"" + escapeJson(mechanic.getFullName()) + "\",");
                out.print("\"phone_number\":\"" + escapeJson(mechanic.getPhoneNumber()) + "\"");
                out.print("}");
            }
            out.print("]");
        }
    }

    private String resolveReturnUrl(HttpServletRequest request) {
        String referer = request.getHeader("Referer");
        if (referer != null && !referer.trim().isEmpty()) {
            return referer;
        }
        return request.getContextPath() + "/staff/joborders.jsp";
    }

    private String escapeJson(String value) {
        if (value == null) {
            return "";
        }
        return value.replace("\\", "\\\\").replace("\"", "\\\"");
    }

    private Integer parseInteger(String value) {
        if (value == null || value.trim().isEmpty()) {
            return null;
        }
        return Integer.valueOf(value.trim());
    }

    private BigDecimal parseBigDecimal(String value) {
        if (value == null || value.trim().isEmpty()) {
            return BigDecimal.ZERO;
        }
        return new BigDecimal(value.trim());
    }

    private Date parseDate(String value) {
        if (value == null || value.trim().isEmpty()) {
            return null;
        }
        return Date.valueOf(value.trim());
    }

    private Time parseTime(String value) {
        if (value == null || value.trim().isEmpty()) {
            return null;
        }
        return Time.valueOf(value.trim() + ":00");
    }

    private String normalizeStatus(String value) {
        if (value == null || value.trim().isEmpty()) {
            return "Unassigned";
        }
        return value.trim();
    }
}
