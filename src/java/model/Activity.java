package model;

import java.sql.Date;
import java.sql.Time;

public class Activity {

    private String bookingId;
    private String serviceType;
    private Date requestedDate;
    private Time requestedTime;
    private String status;
    private String vehicleName;
    private double price;

    // Constructors
    public Activity() {
    }

    public Activity(String serviceType, String status, String vehicleName) {
        this.serviceType = serviceType;
        this.status = status;
        this.vehicleName = vehicleName;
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

    public String getVehicleName() {
        return vehicleName;
    }

    public void setVehicleName(String vehicleName) {
        this.vehicleName = vehicleName;
    }

    public double getPrice() {
        return price;
    }

    public void setPrice(double price) {
        this.price = price;
    }

    // Helper methods
    public String getFormattedDate() {
        if (requestedDate != null) {
            java.util.Date utilDate = new java.util.Date(requestedDate.getTime());
            java.text.SimpleDateFormat sdf = new java.text.SimpleDateFormat("MMM dd, yyyy");
            return sdf.format(utilDate);
        }
        return "";
    }

    public String getFormattedTime() {
        if (requestedTime != null) {
            return requestedTime.toString().substring(0, 5); // HH:mm format
        }
        return "";
    }

    public String getFormattedPrice() {
        return String.format("$%.2f", price);
    }

    public boolean isCompleted() {
        return "Completed".equalsIgnoreCase(status) || "Paid".equalsIgnoreCase(status);
    }

    public boolean isPending() {
        return "Pending".equalsIgnoreCase(status) || "Scheduled".equalsIgnoreCase(status);
    }
}
