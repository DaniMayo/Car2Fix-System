package model;

import java.sql.Date;
import java.sql.Time;

public class Payment {

    private String invId;
    private String jobOrderId;
    private double totalAmount;
    private String paymentStatus;
    private Date genDate;
    private Time genTime;
    private Date paymentDate;
    private String paymentMethod;
    private String transactionId;
    private String serviceType;
    private String vehicleInfo;
    private String customerName;

    // Getters and Setters
    public String getInvId() {
        return invId;
    }

    public void setInvId(String invId) {
        this.invId = invId;
    }

    public String getJobOrderId() {
        return jobOrderId;
    }

    public void setJobOrderId(String jobOrderId) {
        this.jobOrderId = jobOrderId;
    }

    public double getTotalAmount() {
        return totalAmount;
    }

    public void setTotalAmount(double totalAmount) {
        this.totalAmount = totalAmount;
    }

    public String getPaymentStatus() {
        return paymentStatus;
    }

    public void setPaymentStatus(String paymentStatus) {
        this.paymentStatus = paymentStatus;
    }

    public Date getGenDate() {
        return genDate;
    }

    public void setGenDate(Date genDate) {
        this.genDate = genDate;
    }

    public Time getGenTime() {
        return genTime;
    }

    public void setGenTime(Time genTime) {
        this.genTime = genTime;
    }

    public Date getPaymentDate() {
        return paymentDate;
    }

    public void setPaymentDate(Date paymentDate) {
        this.paymentDate = paymentDate;
    }

    public String getPaymentMethod() {
        return paymentMethod;
    }

    public void setPaymentMethod(String paymentMethod) {
        this.paymentMethod = paymentMethod;
    }

    public String getTransactionId() {
        return transactionId;
    }

    public void setTransactionId(String transactionId) {
        this.transactionId = transactionId;
    }

    public String getServiceType() {
        return serviceType;
    }

    public void setServiceType(String serviceType) {
        this.serviceType = serviceType;
    }

    public String getVehicleInfo() {
        return vehicleInfo;
    }

    public void setVehicleInfo(String vehicleInfo) {
        this.vehicleInfo = vehicleInfo;
    }

    public String getCustomerName() {
        return customerName;
    }

    public void setCustomerName(String customerName) {
        this.customerName = customerName;
    }

    // Helper methods
    public String getFormattedDate() {
        if (genDate == null) {
            return "N/A";
        }
        return genDate.toString();
    }

    public String getFormattedAmount() {
        return String.format("RM %.2f", totalAmount);
    }

    public boolean isPaid() {
        return "Paid".equals(paymentStatus);
    }
}
