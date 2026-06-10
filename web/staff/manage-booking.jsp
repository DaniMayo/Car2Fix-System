<%-- 
    Document   : manage-booking
    Created on : 21 Jan 2026, 4:04:04 PM
    Author     : Danish
--%>

<%-- staff/manage-bookings.jsp --%>
<!-- This would be in the staff section where they can:
1. See all pending bookings
2. Accept bookings (set workshop_status = 'accepted')
3. Reject bookings with reason (set workshop_status = 'rejected')
4. Reschedule bookings (set workshop_status = 'rescheduled')
5. Add workshop notes
-->

<!-- Sample booking action form for staff -->
<div class="booking-actions-staff">
    <form method="post" action="updateBookingStatus">
        <input type="hidden" name="bookingId" value="<%= booking.getBookingId() %>">
        
        <div class="form-group">
            <label>Update Status:</label>
            <select name="workshopStatus" class="form-control">
                <option value="accepted">Accept Booking</option>
                <option value="rejected">Reject Booking</option>
                <option value="rescheduled">Reschedule</option>
            </select>
        </div>
        
        <div class="form-group">
            <label>Notes to Customer:</label>
            <textarea name="workshopNotes" class="form-control" rows="3" 
                     placeholder="Add notes for the customer..."></textarea>
        </div>
        
        <button type="submit" class="btn btn-primary">Update Status</button>
    </form>
</div>
