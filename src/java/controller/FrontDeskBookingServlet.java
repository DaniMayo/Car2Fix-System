package controller;

import dao.BookingDAO;
import dao.JobOrderDAO;
import java.io.IOException;
import java.sql.Date;
import java.sql.Time;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/frontdesk/bookings/*")
public class FrontDeskBookingServlet extends HttpServlet {

    private BookingDAO bookingDAO;
    private JobOrderDAO jobOrderDAO;

    @Override
    public void init() throws ServletException {
        bookingDAO = new BookingDAO();
        jobOrderDAO = new JobOrderDAO();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        handleBookingAction(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        handleBookingAction(request, response);
    }

    private void handleBookingAction(HttpServletRequest request, HttpServletResponse response) throws IOException {
        HttpSession session = request.getSession();
        String action = request.getParameter("action");
        String bookingId = request.getParameter("bookingId");

        if (action == null || bookingId == null || bookingId.trim().isEmpty()) {
            response.sendRedirect(request.getContextPath() + "/staff/bookings.jsp");
            return;
        }

        try {
            switch (action) {
                case "save":
                    handleSave(request, bookingId);
                    break;
                case "confirm":
                case "accept":
                    bookingDAO.updateBookingStatusWithJobOrderSync(bookingId, "Confirmed", request.getParameter("staffNotes"));
                    break;
                case "reject":
                    bookingDAO.updateBookingStatusWithJobOrderSync(bookingId, "Rejected",
                            combineNotes(request.getParameter("reason"), request.getParameter("staffNotes")));
                    break;
                case "cancel":
                    bookingDAO.updateBookingStatusWithJobOrderSync(bookingId, "Cancelled",
                            combineNotes(request.getParameter("reason"), request.getParameter("staffNotes")));
                    break;
                case "complete":
                    bookingDAO.updateBookingStatusWithJobOrderSync(bookingId, "Completed", request.getParameter("staffNotes"));
                    break;
                case "updateStatus":
                    handleUpdateStatus(request, bookingId);
                    break;
                case "edit":
                    handleEdit(request, bookingId);
                    break;
                case "createJobOrder":
                    bookingDAO.updateBookingStatusWithJobOrderSync(bookingId, "Confirmed", request.getParameter("staffNotes"));
                    break;
                default:
                    break;
            }
        } catch (IllegalStateException e) {
            session.setAttribute("frontdeskBookingError", e.getMessage());
        }

        response.sendRedirect(resolveReturnUrl(request));
    }

    private void handleUpdateStatus(HttpServletRequest request, String bookingId) {
        String status = request.getParameter("status");
        if (status == null || status.trim().isEmpty()) {
            return;
        }
        bookingDAO.updateBookingStatusWithJobOrderSync(bookingId, status.trim(), request.getParameter("staffNotes"));
    }

    private void handleEdit(HttpServletRequest request, String bookingId) {
        handleSave(request, bookingId);
    }

    private void handleSave(HttpServletRequest request, String bookingId) {
        String requestedDate = request.getParameter("requestedDate");
        String requestedTime = request.getParameter("requestedTime");
        String serviceTypeId = request.getParameter("serviceTypeId");
        String serviceType = request.getParameter("serviceType");
        String status = request.getParameter("status");

        if (requestedDate == null || requestedDate.trim().isEmpty()
                || requestedTime == null || requestedTime.trim().isEmpty()) {
            return;
        }

        Integer parsedServiceTypeId = null;
        if (serviceTypeId != null && !serviceTypeId.trim().isEmpty()) {
            parsedServiceTypeId = Integer.parseInt(serviceTypeId);
        }

        bookingDAO.saveFrontDeskBooking(
                bookingId,
                parsedServiceTypeId,
                serviceType,
                Date.valueOf(requestedDate),
                Time.valueOf(requestedTime + ":00"),
                request.getParameter("notes"),
                request.getParameter("staffNotes"),
                status
        );
    }

    private String combineNotes(String first, String second) {
        String left = first != null ? first.trim() : "";
        String right = second != null ? second.trim() : "";

        if (left.isEmpty()) {
            return right.isEmpty() ? null : right;
        }
        if (right.isEmpty()) {
            return left;
        }
        return left + " | " + right;
    }

    private String resolveReturnUrl(HttpServletRequest request) {
        String referer = request.getHeader("Referer");
        if (referer != null && !referer.trim().isEmpty()) {
            return referer;
        }
        return request.getContextPath() + "/staff/bookings.jsp";
    }
}
