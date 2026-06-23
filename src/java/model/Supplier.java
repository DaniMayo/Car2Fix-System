package model;

public class Supplier {
    private Integer supplierId;
    private String supplierName;
    private String supplierContactInfo;

    public Integer getSupplierId() {
        return supplierId;
    }

    public void setSupplierId(Integer supplierId) {
        this.supplierId = supplierId;
    }

    public String getSupplierName() {
        return supplierName;
    }

    public void setSupplierName(String supplierName) {
        this.supplierName = supplierName;
    }

    public String getSupplierContactInfo() {
        return supplierContactInfo;
    }

    public void setSupplierContactInfo(String supplierContactInfo) {
        this.supplierContactInfo = supplierContactInfo;
    }
}
