package controller;

import dao.PaymentDAO;
import model.Payment;
import model.User;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.pdmodel.PDPage;
import org.apache.pdfbox.pdmodel.PDPageContentStream;
import org.apache.pdfbox.pdmodel.common.PDRectangle;
import org.apache.pdfbox.pdmodel.font.PDFont;
import org.apache.pdfbox.pdmodel.font.PDType1Font;
import org.apache.pdfbox.pdmodel.font.Standard14Fonts;

@WebServlet(urlPatterns = {"/customer/downloadInvoice", "/customer/viewInvoice"})
public class CustomerInvoicePdfServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;
    private static final float RECEIPT_WIDTH = 226f;
    private static final float RECEIPT_MARGIN = 12f;
    private static final float LINE_HEIGHT = 12f;
    private static final int MAX_TEXT_CHARS = 28;
    private static final DateTimeFormatter DATE_FORMAT = DateTimeFormatter.ofPattern("dd MMM yyyy");
    private static final DateTimeFormatter TIME_FORMAT = DateTimeFormatter.ofPattern("hh:mm a");
    private static final PDFont FONT_REGULAR = new PDType1Font(Standard14Fonts.FontName.COURIER);
    private static final PDFont FONT_BOLD = new PDType1Font(Standard14Fonts.FontName.COURIER_BOLD);

    private PaymentDAO paymentDAO;

    @Override
    public void init() {
        paymentDAO = new PaymentDAO();
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        HttpSession session = request.getSession(false);
        if (session == null) {
            response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
            return;
        }

        User user = (User) session.getAttribute("user");
        if (user == null || user.getRoleId() != 3) {
            response.sendRedirect(request.getContextPath() + "/customer/login.jsp");
            return;
        }

        String invId = request.getParameter("invId");
        if (invId == null || invId.trim().isEmpty()) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST, "Missing invoice ID.");
            return;
        }

        Payment payment = paymentDAO.getInvoiceById(invId.trim(), user.getUserId());
        if (payment == null) {
            response.sendError(HttpServletResponse.SC_NOT_FOUND, "Invoice not found.");
            return;
        }

        boolean download = request.getServletPath() != null
                && request.getServletPath().endsWith("/downloadInvoice");
        byte[] pdfBytes = buildReceiptPdf(payment, user);

        response.setContentType("application/pdf");
        response.setContentLength(pdfBytes.length);
        String disposition = download ? "attachment" : "inline";
        response.setHeader("Content-Disposition", disposition + "; filename=\"" + payment.getInvId() + "-receipt.pdf\"");
        response.getOutputStream().write(pdfBytes);
    }

    private byte[] buildReceiptPdf(Payment payment, User user) throws IOException {
        List<ReceiptLine> lines = new ArrayList<>();
        String customerName = safeValue(payment.getCustomerName(), user.getFullName());
        String paymentDate = payment.getPaymentDate() != null
                ? payment.getPaymentDate().toLocalDate().format(DATE_FORMAT)
                : "Not paid yet";
        String issuedDate = payment.getGenDate() != null
                ? payment.getGenDate().toLocalDate().format(DATE_FORMAT)
                : LocalDate.now().format(DATE_FORMAT);
        String issuedTime = payment.getGenTime() != null
                ? payment.getGenTime().toLocalTime().format(TIME_FORMAT)
                : LocalTime.now().format(TIME_FORMAT);

        lines.add(new ReceiptLine("CAR SERVICE SYSTEM", 12, "F2", Alignment.CENTER));
        lines.add(new ReceiptLine("Customer Receipt", 9, "F1", Alignment.CENTER));
        lines.add(new ReceiptLine(repeat('-', MAX_TEXT_CHARS), 9, "F1", Alignment.LEFT));
        lines.addAll(wrapLabelValue("Invoice", payment.getInvId()));
        lines.addAll(wrapLabelValue("Job Order", safeValue(payment.getJobOrderId(), "-")));
        lines.addAll(wrapLabelValue("Issued", issuedDate + " " + issuedTime));
        lines.addAll(wrapLabelValue("Status", safeValue(payment.getPaymentStatus(), "-")));
        lines.addAll(wrapLabelValue("Customer", customerName));
        lines.addAll(wrapLabelValue("Vehicle", safeValue(payment.getVehicleInfo(), "-")));
        lines.add(new ReceiptLine(repeat('-', MAX_TEXT_CHARS), 9, "F1", Alignment.LEFT));
        lines.add(new ReceiptLine("ITEMS", 10, "F2", Alignment.LEFT));
        lines.addAll(wrapPlainText("1 x " + safeValue(payment.getServiceType(), "Service charge")));
        lines.add(new ReceiptLine(formatAmountLine("TOTAL", payment.getFormattedAmount()), 10, "F2", Alignment.LEFT));
        lines.add(new ReceiptLine(repeat('-', MAX_TEXT_CHARS), 9, "F1", Alignment.LEFT));
        lines.addAll(wrapLabelValue("Payment", safeValue(payment.getPaymentMethod(), payment.isPaid() ? "Counter" : "Pending")));
        lines.addAll(wrapLabelValue("Paid On", paymentDate));
        if (payment.getTransactionId() != null && !payment.getTransactionId().trim().isEmpty()) {
            lines.addAll(wrapLabelValue("Txn Ref", payment.getTransactionId().trim()));
        }
        lines.add(new ReceiptLine(repeat('-', MAX_TEXT_CHARS), 9, "F1", Alignment.LEFT));
        lines.add(new ReceiptLine("Thank you for your visit.", 9, "F1", Alignment.CENTER));
        lines.add(new ReceiptLine("Please keep this receipt.", 9, "F1", Alignment.CENTER));

        float pageHeight = Math.max(220f, (lines.size() * LINE_HEIGHT) + (RECEIPT_MARGIN * 2f) + 18f);
        return buildPdfDocument(lines, RECEIPT_WIDTH, pageHeight);
    }

    private byte[] buildPdfDocument(List<ReceiptLine> lines, float pageWidth, float pageHeight) throws IOException {
        try (PDDocument document = new PDDocument();
                ByteArrayOutputStream output = new ByteArrayOutputStream()) {
            PDPage page = new PDPage(new PDRectangle(pageWidth, pageHeight));
            document.addPage(page);

            try (PDPageContentStream content = new PDPageContentStream(document, page)) {
                float y = pageHeight - RECEIPT_MARGIN - 10f;

                for (ReceiptLine line : lines) {
                    PDFont font = "F2".equals(line.fontKey) ? FONT_BOLD : FONT_REGULAR;
                    float x = RECEIPT_MARGIN;
                    float textWidth = font.getStringWidth(toPdfText(line.text)) / 1000f * line.fontSize;

                    if (line.alignment == Alignment.CENTER) {
                        x = Math.max(RECEIPT_MARGIN, (pageWidth - textWidth) / 2f);
                    } else if (line.alignment == Alignment.RIGHT) {
                        x = Math.max(RECEIPT_MARGIN, pageWidth - RECEIPT_MARGIN - textWidth);
                    }

                    content.beginText();
                    content.setFont(font, line.fontSize);
                    content.newLineAtOffset(x, y);
                    content.showText(toPdfText(line.text));
                    content.endText();
                    y -= LINE_HEIGHT;
                }
            }

            document.save(output);
            return output.toByteArray();
        }
    }

    private List<ReceiptLine> wrapLabelValue(String label, String value) {
        List<ReceiptLine> lines = new ArrayList<>();
        String prefix = label + ": ";
        List<String> wrappedValue = wrapText(value, MAX_TEXT_CHARS - prefix.length());

        if (wrappedValue.isEmpty()) {
            lines.add(new ReceiptLine(prefix, 9, "F1", Alignment.LEFT));
            return lines;
        }

        lines.add(new ReceiptLine(prefix + wrappedValue.get(0), 9, "F1", Alignment.LEFT));
        for (int i = 1; i < wrappedValue.size(); i++) {
            lines.add(new ReceiptLine(padRight("", prefix.length()) + wrappedValue.get(i), 9, "F1", Alignment.LEFT));
        }
        return lines;
    }

    private List<ReceiptLine> wrapPlainText(String text) {
        List<ReceiptLine> lines = new ArrayList<>();
        for (String part : wrapText(text, MAX_TEXT_CHARS)) {
            lines.add(new ReceiptLine(part, 9, "F1", Alignment.LEFT));
        }
        return lines;
    }

    private List<String> wrapText(String text, int maxChars) {
        List<String> wrapped = new ArrayList<>();
        String cleanText = safeValue(text, "-");
        if (cleanText.length() <= maxChars) {
            wrapped.add(cleanText);
            return wrapped;
        }

        String[] words = cleanText.split("\\s+");
        StringBuilder current = new StringBuilder();

        for (String word : words) {
            if (current.length() == 0) {
                if (word.length() <= maxChars) {
                    current.append(word);
                } else {
                    splitLongWord(wrapped, word, maxChars);
                }
                continue;
            }

            if (current.length() + word.length() + 1 <= maxChars) {
                current.append(' ').append(word);
            } else {
                wrapped.add(current.toString());
                current.setLength(0);
                if (word.length() <= maxChars) {
                    current.append(word);
                } else {
                    splitLongWord(wrapped, word, maxChars);
                }
            }
        }

        if (current.length() > 0) {
            wrapped.add(current.toString());
        }

        return wrapped;
    }

    private void splitLongWord(List<String> wrapped, String word, int maxChars) {
        int index = 0;
        while (index < word.length()) {
            int end = Math.min(index + maxChars, word.length());
            wrapped.add(word.substring(index, end));
            index = end;
        }
    }

    private String formatAmountLine(String label, String amount) {
        String cleanLabel = safeValue(label, "TOTAL");
        String cleanAmount = safeValue(amount, "RM 0.00");
        int spaces = Math.max(1, MAX_TEXT_CHARS - cleanLabel.length() - cleanAmount.length());
        return cleanLabel + padRight("", spaces) + cleanAmount;
    }

    private String safeValue(String value, String fallback) {
        if (value == null || value.trim().isEmpty()) {
            return fallback;
        }
        return value.trim();
    }

    private String padRight(String value, int length) {
        StringBuilder builder = new StringBuilder(value);
        while (builder.length() < length) {
            builder.append(' ');
        }
        return builder.toString();
    }

    private String repeat(char c, int count) {
        StringBuilder builder = new StringBuilder();
        for (int i = 0; i < count; i++) {
            builder.append(c);
        }
        return builder.toString();
    }

    private String toPdfText(String text) {
        StringBuilder ascii = new StringBuilder();
        String source = safeValue(text, "");
        for (int i = 0; i < source.length(); i++) {
            char ch = source.charAt(i);
            if (ch >= 32 && ch <= 126) {
                ascii.append(ch);
            } else {
                ascii.append('?');
            }
        }
        return ascii.toString();
    }

    private enum Alignment {
        LEFT, CENTER, RIGHT
    }

    private static class ReceiptLine {
        private final String text;
        private final float fontSize;
        private final String fontKey;
        private final Alignment alignment;

        private ReceiptLine(String text, float fontSize, String fontKey, Alignment alignment) {
            this.text = text;
            this.fontSize = fontSize;
            this.fontKey = fontKey;
            this.alignment = alignment;
        }
    }
}
