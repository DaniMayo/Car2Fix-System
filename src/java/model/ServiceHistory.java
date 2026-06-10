package model;

import java.sql.Date;
import java.sql.Time;

public class ServiceHistory {

    private String bookingId;
    private String serviceType;
    private Date serviceDate;
    private Time serviceTime;
    private String status;
    private String vehicleId;
    private String vehicleModel;
    private String licensePlate;
    private double totalAmount;
    private String invoiceId;
    private String serviceNotes;
    private String jobOrderId;

    // Constructors
    public ServiceHistory() {
    }

    public ServiceHistory(String serviceType, Date serviceDate, String status, double totalAmount) {
        this.serviceType = serviceType;
        this.serviceDate = serviceDate;
        this.status = status;
        this.totalAmount = totalAmount;
    }

    // Getters and Setters
    public String getBookingId() {
        return bookingId;
    }

    public void setBookingId(String bookingId) {
        this.bookingId = bookingId;
    }

    public String getServiceType() {
        return serviceType;
    }

    public void setServiceType(String serviceType) {
        this.serviceType = serviceType;
    }

    public Date getServiceDate() {
        return serviceDate;
    }

    public void setServiceDate(Date serviceDate) {
        this.serviceDate = serviceDate;
    }

    public Time getServiceTime() {
        return serviceTime;
    }

    public void setServiceTime(Time serviceTime) {
        this.serviceTime = serviceTime;
    }

    public String getStatus() {
        return status;
    }

    public void setStatus(String status) {
        this.status = status;
    }

    public String getVehicleId() {
        return vehicleId;
    }

    public void setVehicleId(String vehicleId) {
        this.vehicleId = vehicleId;
    }

    public String getVehicleModel() {
        return vehicleModel;
    }

    public void setVehicleModel(String vehicleModel) {
        this.vehicleModel = vehicleModel;
    }

    public String getLicensePlate() {
        return licensePlate;
    }

    public void setLicensePlate(String licensePlate) {
        this.licensePlate = licensePlate;
    }

    public double getTotalAmount() {
        return totalAmount;
    }

    public void setTotalAmount(double totalAmount) {
        this.totalAmount = totalAmount;
    }

    public String getInvoiceId() {
        return invoiceId;
    }

    public void setInvoiceId(String invoiceId) {
        this.invoiceId = invoiceId;
    }

    public String getServiceNotes() {
        return serviceNotes;
    }

    public void setServiceNotes(String serviceNotes) {
        this.serviceNotes = serviceNotes;
    }

    public String getJobOrderId() {
        return jobOrderId;
    }

    public void setJobOrderId(String jobOrderId) {
        this.jobOrderId = jobOrderId;
    }

    // Helper methods
    public String getFormattedDate() {
        if (serviceDate != null) {
            java.util.Date utilDate = new java.util.Date(serviceDate.getTime());
            java.text.SimpleDateFormat sdf = new java.text.SimpleDateFormat("MMM dd, yyyy");
            return sdf.format(utilDate);
        }
        return "";
    }

    public String getFormattedTime() {
        if (serviceTime != null) {
            return serviceTime.toString().substring(0, 5); // HH:mm format
        }
        return "";
    }

    public String getFormattedAmount() {
        return String.format("$%.2f", totalAmount);
    }

    public boolean isCompleted() {
        return "Completed".equalsIgnoreCase(status) || "Paid".equalsIgnoreCase(status);
    }

    public boolean isPending() {
        return "Pending".equalsIgnoreCase(status) || "Scheduled".equalsIgnoreCase(status);
    }
}
