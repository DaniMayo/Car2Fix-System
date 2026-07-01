package model;

import java.sql.Date;
import java.sql.Time;
import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.List;

public class Booking {

    private String bookingId;
    private String vehicleId;
    private String serviceType;
    private Integer serviceTypeId;
    private Date requestedDate;
    private Time requestedTime;
    private String status;
    private String brandModel;
    private String licensePlate;
    private String jobOrderId;
    private String jobStatus;
    private double totalAmount;
    private Timestamp bookedAt;
    private Timestamp confirmedAt;
    private Timestamp completedAt;
    private Integer estimatedDuration;
    private String notes;
    private String staffNotes;
    private List<Integer> serviceTypeIds = new ArrayList<>();
    private List<String> serviceTypeNames = new ArrayList<>();

    // Getters and Setters
    public String getBookingId() {
        return bookingId;
    }

    public void setBookingId(String bookingId) {
        this.bookingId = bookingId;
    }

    public String getVehicleId() {
        return vehicleId;
    }

    public void setVehicleId(String vehicleId) {
        this.vehicleId = vehicleId;
    }

    public String getServiceType() {
        return serviceType;
    }

    public void setServiceType(String serviceType) {
        this.serviceType = serviceType;
    }

    public Integer getServiceTypeId() {
        return serviceTypeId;
    }

    public void setServiceTypeId(Integer serviceTypeId) {
        this.serviceTypeId = serviceTypeId;
    }

    public Date getRequestedDate() {
        return requestedDate;
    }

    public void setRequestedDate(Date requestedDate) {
        this.requestedDate = requestedDate;
    }

    public Time getRequestedTime() {
        return requestedTime;
    }

    public void setRequestedTime(Time requestedTime) {
        this.requestedTime = requestedTime;
    }

    public String getStatus() {
        return status;
    }

    public void setStatus(String status) {
        this.status = status;
    }

    public String getBrandModel() {
        return brandModel;
    }

    public void setBrandModel(String brandModel) {
        this.brandModel = brandModel;
    }

    public String getLicensePlate() {
        return licensePlate;
    }

    public void setLicensePlate(String licensePlate) {
        this.licensePlate = licensePlate;
    }

    public String getJobOrderId() {
        return jobOrderId;
    }

    public void setJobOrderId(String jobOrderId) {
        this.jobOrderId = jobOrderId;
    }

    public String getJobStatus() {
        return jobStatus;
    }

    public void setJobStatus(String jobStatus) {
        this.jobStatus = jobStatus;
    }

    public double getTotalAmount() {
        return totalAmount;
    }

    public void setTotalAmount(double totalAmount) {
        this.totalAmount = totalAmount;
    }

    public Timestamp getBookedAt() {
        return bookedAt;
    }

    public void setBookedAt(Timestamp bookedAt) {
        this.bookedAt = bookedAt;
    }

    public Timestamp getConfirmedAt() {
        return confirmedAt;
    }

    public void setConfirmedAt(Timestamp confirmedAt) {
        this.confirmedAt = confirmedAt;
    }

    public Timestamp getCompletedAt() {
        return completedAt;
    }

    public void setCompletedAt(Timestamp completedAt) {
        this.completedAt = completedAt;
    }

    public Integer getEstimatedDuration() {
        return estimatedDuration;
    }

    public void setEstimatedDuration(Integer estimatedDuration) {
        this.estimatedDuration = estimatedDuration;
    }

    public String getNotes() {
        return notes;
    }

    public void setNotes(String notes) {
        this.notes = notes;
    }

    public String getStaffNotes() {
        return staffNotes;
    }

    public void setStaffNotes(String staffNotes) {
        this.staffNotes = staffNotes;
    }

    public List<Integer> getServiceTypeIds() {
        return serviceTypeIds;
    }

    public void setServiceTypeIds(List<Integer> serviceTypeIds) {
        this.serviceTypeIds = serviceTypeIds;
    }

    public List<String> getServiceTypeNames() {
        return serviceTypeNames;
    }

    public void setServiceTypeNames(List<String> serviceTypeNames) {
        this.serviceTypeNames = serviceTypeNames;
    }

    // Helper methods
    public String getFormattedDate() {
        if (requestedDate == null) {
            return "N/A";
        }
        return requestedDate.toString();
    }

    public String getFormattedTime() {
        if (requestedTime == null) {
            return "";
        }
        return requestedTime.toString().substring(0, 5);
    }

    public String getFormattedBookedAt() {
        if (bookedAt == null) {
            return "";
        }
        return bookedAt.toString().substring(0, 16);
    }

    public String getFormattedCompletedAt() {
        if (completedAt == null) {
            return "";
        }
        return completedAt.toString().substring(0, 16);
    }

    public String getStatusColor() {
        switch (status) {
            case "Pending":
                return "#ffc107"; // Yellow
            case "Confirmed":
                return "#17a2b8"; // Teal
            case "In Progress":
                return "#007bff"; // Blue
            case "Completed":
                return "#28a745"; // Green
            case "Cancelled":
                return "#dc3545"; // Red
            case "Rejected":
                return "#6c757d"; // Gray
            default:
                return "#6c757d";
        }
    }

    public String getStatusIcon() {
        switch (status) {
            case "Pending":
                return "⏳";
            case "Confirmed":
                return "✓";
            case "In Progress":
                return "🔧";
            case "Completed":
                return "✅";
            case "Cancelled":
                return "❌";
            case "Rejected":
                return "🚫";
            default:
                return "📝";
        }
    }
}
