package util;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Duration;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import javax.servlet.http.HttpServletRequest;
import model.Payment;
import model.User;

public class ToyyibPayService {

    private static final String DEFAULT_TOYYIBPAY_USER_SECRET_KEY = "59dhopzh-3hnf-t0fp-rik7-rckp0fx72wla";
    private static final String DEFAULT_TOYYIBPAY_CATEGORY_CODE = "vunq15t9";
    private static final String DEFAULT_TOYYIBPAY_BASE_URL = "https://toyyibpay.com";
    private static final Pattern BILL_CODE_PATTERN = Pattern.compile("\"BillCode\"\\s*:\\s*\"([^\"]+)\"");
    private static final HttpClient HTTP_CLIENT = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(15))
            .build();

    public ToyyibPayBill createBill(Payment invoice, User user, String paymentMethod, HttpServletRequest request)
            throws IOException, InterruptedException {
        ToyyibPayConfig config = ToyyibPayConfig.fromEnvironment();

        Map<String, String> form = new LinkedHashMap<>();
        form.put("userSecretKey", config.getUserSecretKey());
        form.put("categoryCode", config.getCategoryCode());
        form.put("billName", sanitizeText("Invoice " + invoice.getInvId(), 30));
        form.put("billDescription", sanitizeText(invoice.getServiceType() + " " + invoice.getVehicleInfo(), 100));
        form.put("billPriceSetting", "1");
        form.put("billPayorInfo", "1");
        form.put("billAmount", String.valueOf(toAmountInCents(invoice.getTotalAmount())));
        form.put("billReturnUrl", buildAbsoluteUrl(request, "/customer/payment/return"));
        form.put("billCallbackUrl", buildAbsoluteUrl(request, "/customer/toyyibpay/callback"));
        form.put("billExternalReferenceNo", invoice.getInvId());
        form.put("billTo", trimToEmpty(user.getFullName()));
        form.put("billEmail", fallbackEmail(user));
        form.put("billPhone", trimToEmpty(user.getPhoneNumber()));
        form.put("billContentEmail", sanitizeText("Payment for " + invoice.getInvId(), 1000));
        form.put("billExpiryDays", "3");

        applyChannelSelection(form, paymentMethod);

        String responseBody = postForm(config.getApiBaseUrl() + "/index.php/api/createBill", form);
        String billCode = extractValue(responseBody, BILL_CODE_PATTERN);
        if (billCode == null || billCode.isEmpty()) {
            throw new IOException("ToyyibPay createBill failed: " + responseBody);
        }

        return new ToyyibPayBill(billCode, config.getApiBaseUrl() + "/" + billCode);
    }

    public ToyyibPayTransaction getSuccessfulTransaction(String billCode) throws IOException, InterruptedException {
        ToyyibPayConfig config = ToyyibPayConfig.fromEnvironment();

        Map<String, String> form = new LinkedHashMap<>();
        form.put("billCode", billCode);
        form.put("billpaymentStatus", "1");

        String responseBody = postForm(config.getApiBaseUrl() + "/index.php/api/getBillTransactions", form);
        if (responseBody == null || responseBody.trim().isEmpty() || "[]".equals(responseBody.trim())) {
            return null;
        }

        String externalReference = extractJsonValue(responseBody, "billExternalReferenceNo");
        String referenceNo = extractJsonValue(responseBody, "billpaymentInvoiceNo");
        String channel = extractJsonValue(responseBody, "billpaymentChannel");
        String amount = extractJsonValue(responseBody, "billpaymentAmount");

        if (externalReference == null || externalReference.trim().isEmpty()) {
            return null;
        }

        return new ToyyibPayTransaction(externalReference, referenceNo, channel, amount);
    }

    public boolean isValidCallback(String status, String orderId, String refNo, String receivedHash) {
        if (isBlank(status) || isBlank(orderId) || isBlank(refNo) || isBlank(receivedHash)) {
            return false;
        }

        ToyyibPayConfig config = ToyyibPayConfig.fromEnvironment();
        String source = config.getUserSecretKey() + status + orderId + refNo + "ok";
        return md5Hex(source).equalsIgnoreCase(receivedHash.trim());
    }

    private void applyChannelSelection(Map<String, String> form, String paymentMethod) {
        form.put("billPaymentChannel", "2");
    }

    private String postForm(String url, Map<String, String> form) throws IOException, InterruptedException {
        HttpRequest request = HttpRequest.newBuilder(URI.create(url))
                .timeout(Duration.ofSeconds(20))
                .header("Content-Type", "application/x-www-form-urlencoded")
                .POST(HttpRequest.BodyPublishers.ofString(toFormBody(form)))
                .build();

        HttpResponse<String> response = HTTP_CLIENT.send(request, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
        if (response.statusCode() < 200 || response.statusCode() >= 300) {
            throw new IOException("ToyyibPay HTTP " + response.statusCode() + ": " + response.body());
        }
        return response.body();
    }

    private String toFormBody(Map<String, String> form) {
        StringBuilder body = new StringBuilder();
        for (Map.Entry<String, String> entry : form.entrySet()) {
            if (body.length() > 0) {
                body.append('&');
            }
            body.append(urlEncode(entry.getKey()))
                    .append('=')
                    .append(urlEncode(entry.getValue()));
        }
        return body.toString();
    }

    private String urlEncode(String value) {
        return URLEncoder.encode(value == null ? "" : value, StandardCharsets.UTF_8);
    }

    private String extractValue(String source, Pattern pattern) {
        Matcher matcher = pattern.matcher(source == null ? "" : source);
        return matcher.find() ? matcher.group(1) : null;
    }

    private String extractJsonValue(String source, String key) {
        Pattern pattern = Pattern.compile("\"" + Pattern.quote(key) + "\"\\s*:\\s*\"([^\"]*)\"");
        return extractValue(source, pattern);
    }

    private int toAmountInCents(double amount) {
        return (int) Math.round(amount * 100.0d);
    }

    private String buildAbsoluteUrl(HttpServletRequest request, String relativePath) {
        String scheme = request.getScheme();
        String serverName = request.getServerName();
        int serverPort = request.getServerPort();
        String contextPath = request.getContextPath();

        StringBuilder url = new StringBuilder();
        url.append(scheme).append("://").append(serverName);
        boolean includePort = ("http".equalsIgnoreCase(scheme) && serverPort != 80)
                || ("https".equalsIgnoreCase(scheme) && serverPort != 443);
        if (includePort) {
            url.append(':').append(serverPort);
        }
        url.append(contextPath).append(relativePath);
        return url.toString();
    }

    private String sanitizeText(String value, int maxLength) {
        String sanitized = trimToEmpty(value).replaceAll("[^A-Za-z0-9 _]", "_").replaceAll("\\s+", " ").trim();
        if (sanitized.isEmpty()) {
            sanitized = "Payment";
        }
        return sanitized.length() > maxLength ? sanitized.substring(0, maxLength) : sanitized;
    }

    private String fallbackEmail(User user) {
        if (!isBlank(user.getEmail())) {
            return user.getEmail().trim();
        }
        return "customer-" + user.getUserId() + "@car2fix.local";
    }

    private String trimToEmpty(String value) {
        return value == null ? "" : value.trim();
    }

    private boolean isBlank(String value) {
        return value == null || value.trim().isEmpty();
    }

    private String md5Hex(String source) {
        try {
            MessageDigest digest = MessageDigest.getInstance("MD5");
            byte[] hash = digest.digest(source.getBytes(StandardCharsets.UTF_8));
            StringBuilder builder = new StringBuilder();
            for (byte b : hash) {
                builder.append(String.format("%02x", b));
            }
            return builder.toString();
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException("MD5 algorithm is not available", e);
        }
    }

    public static class ToyyibPayBill {
        private final String billCode;
        private final String paymentUrl;

        public ToyyibPayBill(String billCode, String paymentUrl) {
            this.billCode = billCode;
            this.paymentUrl = paymentUrl;
        }

        public String getBillCode() {
            return billCode;
        }

        public String getPaymentUrl() {
            return paymentUrl;
        }
    }

    public static class ToyyibPayTransaction {
        private final String externalReferenceNo;
        private final String invoiceReferenceNo;
        private final String paymentChannel;
        private final String paymentAmount;

        public ToyyibPayTransaction(String externalReferenceNo, String invoiceReferenceNo,
                String paymentChannel, String paymentAmount) {
            this.externalReferenceNo = externalReferenceNo;
            this.invoiceReferenceNo = invoiceReferenceNo;
            this.paymentChannel = paymentChannel;
            this.paymentAmount = paymentAmount;
        }

        public String getExternalReferenceNo() {
            return externalReferenceNo;
        }

        public String getInvoiceReferenceNo() {
            return invoiceReferenceNo;
        }

        public String getPaymentChannel() {
            return paymentChannel;
        }

        public String getPaymentAmount() {
            return paymentAmount;
        }
    }

    public static class ToyyibPayConfig {
        private final String apiBaseUrl;
        private final String userSecretKey;
        private final String categoryCode;

        private ToyyibPayConfig(String apiBaseUrl, String userSecretKey, String categoryCode) {
            this.apiBaseUrl = apiBaseUrl;
            this.userSecretKey = userSecretKey;
            this.categoryCode = categoryCode;
        }

        public static ToyyibPayConfig fromEnvironment() {
            String configuredBaseUrl = firstNonBlank(
                    System.getProperty("toyyibpay.baseUrl"),
                    System.getenv("TOYYIBPAY_BASE_URL"));
            String sandboxFlag = firstNonBlank(
                    System.getProperty("toyyibpay.sandbox"),
                    System.getenv("TOYYIBPAY_SANDBOX"));
            String apiBaseUrl = configuredBaseUrl;
            if (isBlankStatic(apiBaseUrl)) {
                apiBaseUrl = "true".equalsIgnoreCase(sandboxFlag)
                        ? "https://dev.toyyibpay.com"
                        : DEFAULT_TOYYIBPAY_BASE_URL;
            }

            String userSecretKey = firstNonBlank(
                    System.getProperty("toyyibpay.userSecretKey"),
                    System.getenv("TOYYIBPAY_USER_SECRET_KEY"),
                    DEFAULT_TOYYIBPAY_USER_SECRET_KEY);
            String categoryCode = firstNonBlank(
                    System.getProperty("toyyibpay.categoryCode"),
                    System.getenv("TOYYIBPAY_CATEGORY_CODE"),
                    DEFAULT_TOYYIBPAY_CATEGORY_CODE);

            return new ToyyibPayConfig(apiBaseUrl, userSecretKey, categoryCode);
        }

        public String getApiBaseUrl() {
            return apiBaseUrl;
        }

        public String getUserSecretKey() {
            return userSecretKey;
        }

        public String getCategoryCode() {
            return categoryCode;
        }

        private static String firstNonBlank(String... values) {
            for (String value : values) {
                if (!isBlankStatic(value)) {
                    return value.trim();
                }
            }
            return null;
        }

        private static boolean isBlankStatic(String value) {
            return value == null || value.trim().isEmpty();
        }
    }
}
