package controller;

import dao.MechanicDashboardDAO;
import model.User;
import java.io.IOException;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/mechanic/vehicle-history")
public class MechanicVehicleHistoryServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private MechanicDashboardDAO mechanicDashboardDAO;

    @Override
    public void init() {
        mechanicDashboardDAO = new MechanicDashboardDAO();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        User mechanic = requireMechanic(request, response);
        if (mechanic == null) {
            return;
        }

        String selectedJobId = trimToNull(request.getParameter("jobOrderId"));

        List<Map<String, Object>> allJobs = mechanicDashboardDAO.getMyJobs(mechanic.getUserId(), null, null);
        Map<String, Integer> stats = mechanicDashboardDAO.getQuickStats(mechanic.getUserId());

        if (selectedJobId == null) {
            selectedJobId = chooseDefaultJob(allJobs);
        }

        Map<String, Object> selectedJob = null;
        List<Map<String, Object>> selectedVehicleHistory = Collections.emptyList();
        if (selectedJobId != null) {
            selectedJob = mechanicDashboardDAO.getJobDetail(mechanic.getUserId(), selectedJobId);
            if (selectedJob != null) {
                Object vehicleId = selectedJob.get("vehicle_id");
                if (vehicleId != null) {
                    selectedVehicleHistory = mechanicDashboardDAO.getVehicleHistory(String.valueOf(vehicleId));
                }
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
        request.setAttribute("selectedJobId", selectedJobId);
        request.setAttribute("selectedJob", selectedJob);
        request.setAttribute("selectedVehicleHistory", selectedVehicleHistory);

        request.getRequestDispatcher("/mechanic/vehicle-history.jsp").forward(request, response);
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

    private String trimToNull(String value) {
        if (value == null) {
            return null;
        }
        String trimmed = value.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }
}
