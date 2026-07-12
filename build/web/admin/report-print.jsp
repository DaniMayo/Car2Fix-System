<%@page import="java.time.LocalDate"%>
<%@page import="java.time.LocalDateTime"%>
<%@page import="java.time.YearMonth"%>
<%@page import="java.time.Month"%>
<%@page import="java.time.format.DateTimeFormatter"%>
<%@page import="java.util.Collections"%>
<%@page import="java.util.List"%>
<%@page import="java.util.Map"%>
<%@page import="java.math.BigDecimal"%>
<%@page import="java.math.RoundingMode"%>
<%@page import="model.User"%>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%!
    private String esc(Object value) {
        if (value == null) return "";
        return String.valueOf(value)
                .replace("&", "&amp;")
                .replace("<", "&lt;")
                .replace(">", "&gt;")
                .replace("\"", "&quot;")
                .replace("'", "&#39;");
    }

    private String text(Object value, String fallback) {
        if (value == null) return fallback;
        String str = String.valueOf(value).trim();
        return str.isEmpty() ? fallback : str;
    }

    private String money(Object value) {
        if (value == null) return "0.00";
        if (value instanceof BigDecimal) {
            return ((BigDecimal) value).setScale(2, RoundingMode.HALF_UP).toPlainString();
        }
        if (value instanceof Number) {
            return BigDecimal.valueOf(((Number) value).doubleValue()).setScale(2, RoundingMode.HALF_UP).toPlainString();
        }
        return esc(value);
    }

    private int intValue(Object value) {
        if (value == null) return 0;
        if (value instanceof Number) return ((Number) value).intValue();
        try {
            return Integer.parseInt(String.valueOf(value));
        } catch (NumberFormatException ex) {
            return 0;
        }
    }

    private int parseIntOrDefault(String rawValue, int defaultValue, int min, int max) {
        if (rawValue == null || rawValue.trim().isEmpty()) return defaultValue;
        try {
            int parsed = Integer.parseInt(rawValue.trim());
            if (parsed < min || parsed > max) return defaultValue;
            return parsed;
        } catch (NumberFormatException ex) {
            return defaultValue;
        }
    }
%>
<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    User user = (User) session.getAttribute("user");
    if (user == null || user.getRoleId() != 1) {
        response.sendRedirect(request.getContextPath() + "/staff/login.jsp");
        return;
    }

    Map<String, Object> financialSummary = (Map<String, Object>) request.getAttribute("financialSummary");
    Map<String, Object> salesReportSummary = (Map<String, Object>) request.getAttribute("salesReportSummary");
    Map<String, Object> paymentReportSummary = (Map<String, Object>) request.getAttribute("paymentReportSummary");
    List<Map<String, Object>> salesByServiceReport = (List<Map<String, Object>>) request.getAttribute("salesByServiceReport");
    List<Map<String, Object>> mechanicProductivityReport = (List<Map<String, Object>>) request.getAttribute("mechanicProductivityReport");
    List<Map<String, Object>> partUsageReport = (List<Map<String, Object>>) request.getAttribute("partUsageReport");
    List<Map<String, Object>> paymentsPreview = (List<Map<String, Object>>) request.getAttribute("paymentsPreview");

    if (financialSummary == null) financialSummary = Collections.emptyMap();
    if (salesReportSummary == null) salesReportSummary = Collections.emptyMap();
    if (paymentReportSummary == null) paymentReportSummary = Collections.emptyMap();
    if (salesByServiceReport == null) salesByServiceReport = Collections.emptyList();
    if (mechanicProductivityReport == null) mechanicProductivityReport = Collections.emptyList();
    if (partUsageReport == null) partUsageReport = Collections.emptyList();
    if (paymentsPreview == null) paymentsPreview = Collections.emptyList();

    int selectedMonth = request.getAttribute("selectedMonth") instanceof Number ? ((Number) request.getAttribute("selectedMonth")).intValue() : 0;
    int selectedYear = request.getAttribute("selectedYear") instanceof Number ? ((Number) request.getAttribute("selectedYear")).intValue() : 0;
    selectedMonth = parseIntOrDefault(request.getParameter("month"), selectedMonth > 0 ? selectedMonth : LocalDate.now().getMonthValue(), 1, 12);
    selectedYear = parseIntOrDefault(request.getParameter("year"), selectedYear > 0 ? selectedYear : LocalDate.now().getYear(), 2000, 2100);
    YearMonth currentMonth = YearMonth.of(selectedYear, selectedMonth);
    DateTimeFormatter reportRange = DateTimeFormatter.ofPattern("d MMM yyyy");
    DateTimeFormatter generatedOnFormat = DateTimeFormatter.ofPattern("d MMM yyyy, hh:mm a");
    String periodLabel = currentMonth.atDay(1).format(reportRange) + " - " + currentMonth.atEndOfMonth().format(reportRange);
    String generatedOn = LocalDateTime.now().format(generatedOnFormat);
    String reportCode = "RPT-" + currentMonth.getYear() + String.format("%02d", currentMonth.getMonthValue());
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Business Performance Report - Car2Fix</title>
    <style>
        :root {
            --ink: #162447;
            --ink-strong: #0f172a;
            --ink-soft: #64748b;
            --accent: #2563eb;
            --accent-soft: #eef4ff;
            --line: #d9e2ec;
            --line-strong: #b8c6d8;
            --paper: #ffffff;
            --surface: #f8fbff;
            --ok: #059669;
            --warn: #d97706;
        }

        * { box-sizing: border-box; }

        body {
            margin: 0;
            background: #edf2f7;
            color: var(--ink);
            font-family: "Segoe UI", Arial, sans-serif;
            padding: 28px 16px 44px;
        }

        .print-actions {
            width: min(980px, 100%);
            margin: 0 auto 18px;
            display: flex;
            justify-content: space-between;
            gap: 12px;
        }

        .action-link,
        .action-button {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            gap: 8px;
            border-radius: 12px;
            border: 1px solid #cbd5e1;
            background: #ffffff;
            color: var(--ink);
            text-decoration: none;
            padding: 10px 16px;
            font-size: 14px;
            font-weight: 600;
            cursor: pointer;
        }

        .action-button.primary {
            background: linear-gradient(135deg, var(--accent), #1d4ed8);
            border-color: var(--accent);
            color: #ffffff;
        }

        .sheet {
            width: min(900px, 100%);
            margin: 0 auto;
            background: var(--paper);
            box-shadow: 0 8px 28px rgba(15, 23, 42, 0.08);
            border: 1px solid var(--line);
        }

        .report-body {
            padding: 38px 42px 34px;
        }

        .report-head {
            display: grid;
            grid-template-columns: 1.35fr 1fr;
            gap: 28px;
            align-items: start;
            padding-bottom: 22px;
            border-bottom: 2px solid var(--ink-strong);
        }

        .brand-mark {
            display: inline-flex;
            align-items: center;
            gap: 14px;
            margin-bottom: 12px;
        }

        .brand-badge {
            width: 46px;
            height: 46px;
            border-radius: 12px;
            background: linear-gradient(135deg, var(--accent), #1d4ed8);
            color: #ffffff;
            display: inline-flex;
            align-items: center;
            justify-content: center;
            font-size: 16px;
            font-weight: 800;
        }

        .brand-name {
            font-size: 28px;
            font-weight: 800;
            letter-spacing: 0.06em;
            color: var(--ink-strong);
        }

        .brand-subtitle {
            margin: 6px 0 0;
            font-size: 12.5px;
            color: var(--ink-soft);
            line-height: 1.55;
        }

        .report-title-box {
            border: 1px solid var(--line);
            background: #fcfdff;
        }

        .meta-card {
            display: grid;
            grid-template-columns: 112px 1fr;
            gap: 10px;
            padding: 12px 14px;
            border-bottom: 1px solid var(--line);
        }

        .meta-card:last-child { border-bottom: none; }

        .meta-label {
            font-size: 10.5px;
            font-weight: 800;
            letter-spacing: 0.08em;
            text-transform: uppercase;
            color: var(--ink-soft);
        }

        .meta-value {
            font-size: 13px;
            font-weight: 700;
            color: var(--ink-strong);
        }

        .report-banner {
            margin-top: 20px;
            padding: 16px 0 18px;
            border-bottom: 1px solid var(--line);
        }

        .report-kicker {
            font-size: 11px;
            font-weight: 800;
            letter-spacing: 0.14em;
            text-transform: uppercase;
            color: var(--accent);
            margin-bottom: 10px;
        }

        .report-banner h1 {
            margin: 0;
            font-size: 32px;
            line-height: 1.1;
            color: var(--ink-strong);
        }

        .report-banner p {
            margin: 12px 0 0;
            color: var(--ink-soft);
            line-height: 1.65;
            max-width: 700px;
        }

        .executive-summary {
            margin-top: 22px;
            display: grid;
            grid-template-columns: 1.2fr 0.95fr;
            gap: 18px;
            align-items: start;
        }

        .executive-copy,
        .summary-box {
            border: 1px solid var(--line);
            background: #ffffff;
            min-width: 0;
        }

        .executive-copy {
            padding: 18px 20px;
            background: linear-gradient(180deg, #ffffff 0%, #fbfdff 100%);
        }

        .executive-copy h2 {
            margin: 0 0 8px;
            font-size: 16px;
            letter-spacing: 0.08em;
            text-transform: uppercase;
            color: var(--ink-strong);
        }

        .executive-copy p {
            margin: 0;
            color: var(--ink-soft);
            line-height: 1.7;
            font-size: 13px;
        }

        .summary-box {
            display: grid;
            grid-template-columns: repeat(2, minmax(0, 1fr));
        }

        .summary-item {
            padding: 16px 18px;
            background: #ffffff;
            min-width: 0;
            border-right: 1px solid var(--line);
            border-bottom: 1px solid var(--line);
        }

        .summary-item:nth-child(2n) {
            border-right: none;
        }

        .summary-item:nth-last-child(-n+2) {
            border-bottom: none;
        }

        .summary-item span {
            display: block;
            font-size: 10px;
            color: var(--ink-soft);
            text-transform: uppercase;
            letter-spacing: 0.1em;
            margin-bottom: 5px;
            font-weight: 700;
        }

        .summary-item strong {
            font-size: 20px;
            color: var(--ink-strong);
            line-height: 1.25;
            word-break: break-word;
        }

        .section {
            margin-top: 24px;
            page-break-inside: avoid;
        }

        .section-header {
            display: flex;
            align-items: baseline;
            justify-content: space-between;
            gap: 16px;
            margin-bottom: 8px;
        }

        .section-title {
            margin: 0;
            font-size: 15px;
            font-weight: 800;
            letter-spacing: 0.08em;
            text-transform: uppercase;
            color: var(--ink-strong);
        }

        .section-subtitle {
            color: var(--ink-soft);
            font-size: 12px;
            margin: 0;
        }

        .section-rule {
            height: 1px;
            background: var(--line-strong);
            margin-bottom: 12px;
        }

        .table-box {
            border: 1px solid var(--line);
            background: #ffffff;
        }

        table {
            width: 100%;
            border-collapse: collapse;
        }

        th,
        td {
            padding: 10px 12px;
            border-bottom: 1px solid var(--line);
            text-align: left;
            vertical-align: top;
            font-size: 12.5px;
        }

        th {
            color: var(--ink);
            font-size: 10px;
            text-transform: uppercase;
            letter-spacing: 0.08em;
            font-weight: 800;
            background: #f7f9fc;
            border-bottom: 1px solid var(--line-strong);
        }

        tbody tr:last-child td { border-bottom: none; }

        .align-right {
            text-align: right;
        }

        .two-col {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 24px;
            align-items: start;
        }

        .status-ok,
        .status-warn {
            display: inline-flex;
            align-items: center;
            padding: 4px 10px;
            border-radius: 999px;
            font-size: 11px;
            font-weight: 700;
            letter-spacing: 0.04em;
            text-transform: uppercase;
        }

        .status-ok {
            background: #d1fae5;
            color: var(--ok);
        }

        .status-warn {
            background: #fef3c7;
            color: var(--warn);
        }

        .footer-note {
            margin-top: 28px;
            padding-top: 14px;
            border-top: 1px solid var(--line);
            display: flex;
            justify-content: space-between;
            gap: 16px;
            color: var(--ink-soft);
            font-size: 12px;
        }

        .empty {
            padding: 16px 18px;
            border: 1px dashed var(--line);
            color: var(--ink-soft);
            background: #fcfdff;
            font-size: 12.5px;
        }

        .note-list {
            margin: 0;
            padding-left: 18px;
            color: var(--ink-soft);
            font-size: 12.5px;
            line-height: 1.7;
        }

        .note-list strong {
            color: var(--ink-strong);
        }

        @page {
            size: A4;
            margin: 12mm;
        }

        @media print {
            body {
                background: #ffffff;
                padding: 0;
            }

            .print-actions {
                display: none;
            }

            .sheet {
                width: auto;
                margin: 0;
                box-shadow: none;
                border: none;
            }

            .report-body {
                padding: 0;
            }

            .section {
                page-break-inside: avoid;
            }
        }

        @media (max-width: 900px) {
            .report-head,
            .two-col,
            .executive-summary,
            .summary-box {
                grid-template-columns: 1fr;
            }

            .summary-item {
                border-right: none;
                border-bottom: 1px solid var(--line);
            }

            .summary-item:last-child { border-bottom: none; }
        }
    </style>
</head>
<body>
    <div class="print-actions">
        <a class="action-link" href="<%= request.getContextPath() %>/admin/reports?month=<%= selectedMonth %>&year=<%= selectedYear %>">Back to Reports</a>
        <button type="button" class="action-button primary" onclick="window.print()">Print Report</button>
    </div>

    <main class="sheet">
        <div class="report-body">
            <header class="report-head">
                <div>
                    <div class="brand-mark">
                        <div class="brand-badge">C2F</div>
                        <div>
                            <div class="brand-name">CAR2FIX</div>
                            <div class="brand-subtitle">Workshop Management System</div>
                        </div>
                    </div>
                    <div class="brand-subtitle">Business Performance Report prepared from live payment, job, service, and inventory records.</div>
                </div>
                <div class="report-title-box">
                    <div class="meta-card">
                        <div class="meta-label">Report Title</div>
                        <div class="meta-value">Sales Report for <%= esc(currentMonth.getMonth().name().substring(0, 1) + currentMonth.getMonth().name().substring(1).toLowerCase()) %> <%= selectedYear %></div>
                    </div>
                    <div class="meta-card">
                        <div class="meta-label">Report Code</div>
                        <div class="meta-value"><%= esc(reportCode) %></div>
                    </div>
                    <div class="meta-card">
                        <div class="meta-label">Generated On</div>
                        <div class="meta-value"><%= esc(generatedOn) %></div>
                    </div>
                    <div class="meta-card">
                        <div class="meta-label">Reporting Period</div>
                        <div class="meta-value"><%= esc(periodLabel) %></div>
                    </div>
                    <div class="meta-card">
                        <div class="meta-label">Prepared By</div>
                        <div class="meta-value"><%= esc(text(user.getFullName(), user.getUsername())) %></div>
                    </div>
                </div>
            </header>

            <section class="report-banner">
                <div class="report-kicker">Management Summary</div>
                <h1>Business Performance Report</h1>
                <p>This document presents a formal summary of Car2Fix sales performance, workshop output, service demand, and payment collection for the selected reporting period based on records stored in the system database.</p>
                <div class="executive-summary">
                    <div class="executive-copy">
                        <h2>Executive Summary</h2>
                        <p>The selected reporting period recorded RM <%= money(salesReportSummary.get("totalSales")) %> in paid sales across <%= intValue(salesReportSummary.get("completedJobs")) %> completed jobs. Gross profit for this period stands at RM <%= money(financialSummary.get("netProfit")) %>, with collections reflected through <%= intValue(paymentReportSummary.get("paidInvoices")) %> paid invoices captured by the system.</p>
                    </div>
                    <div class="summary-box">
                        <div class="summary-item">
                            <span>Total Sales</span>
                            <strong>RM <%= money(salesReportSummary.get("totalSales")) %></strong>
                        </div>
                        <div class="summary-item">
                            <span>Gross Profit</span>
                            <strong>RM <%= money(financialSummary.get("netProfit")) %></strong>
                        </div>
                        <div class="summary-item">
                            <span>Paid Invoices</span>
                            <strong><%= intValue(paymentReportSummary.get("paidInvoices")) %></strong>
                        </div>
                        <div class="summary-item">
                            <span>Completed Jobs</span>
                            <strong><%= intValue(salesReportSummary.get("completedJobs")) %></strong>
                        </div>
                    </div>
                </div>
            </section>

            <section class="section">
                <div class="section-header">
                    <h2 class="section-title">Business Overview</h2>
                    <div class="section-subtitle">Selected-period financial and operating totals</div>
                </div>
                <div class="section-rule"></div>
                <div class="table-box">
                    <table>
                        <tbody>
                            <tr>
                                <th>Metric</th>
                                <th class="align-right">Value</th>
                                <th>Metric</th>
                                <th class="align-right">Value</th>
                            </tr>
                            <tr>
                                <td>Total Sales</td>
                                <td class="align-right">RM <%= money(salesReportSummary.get("totalSales")) %></td>
                                <td>Average Sale</td>
                                <td class="align-right">RM <%= money(salesReportSummary.get("averageSale")) %></td>
                            </tr>
                            <tr>
                                <td>Gross Revenue</td>
                                <td class="align-right">RM <%= money(financialSummary.get("grossRevenue")) %></td>
                                <td>Labor Revenue</td>
                                <td class="align-right">RM <%= money(financialSummary.get("laborRevenue")) %></td>
                            </tr>
                            <tr>
                                <td>Parts Cost</td>
                                <td class="align-right">RM <%= money(financialSummary.get("partsCost")) %></td>
                                <td>Net Profit</td>
                                <td class="align-right">RM <%= money(financialSummary.get("netProfit")) %></td>
                            </tr>
                            <tr>
                                <td>Paid Invoices</td>
                                <td class="align-right"><%= intValue(salesReportSummary.get("paidInvoices")) %></td>
                                <td>Completed Jobs</td>
                                <td class="align-right"><%= intValue(salesReportSummary.get("completedJobs")) %></td>
                            </tr>
                            <tr>
                                <td>Parts Units Used</td>
                                <td class="align-right"><%= intValue(salesReportSummary.get("partsUnitsUsed")) %></td>
                                <td>Top Mechanic</td>
                                <td class="align-right"><%= esc(text(salesReportSummary.get("topMechanic"), "No data")) %></td>
                            </tr>
                        </tbody>
                    </table>
                </div>
            </section>

            <section class="section">
                <div class="section-header">
                    <h2 class="section-title">Mechanic Productivity</h2>
                        <div class="section-subtitle">Completed jobs, open jobs started in the selected period, sales handled, and average completion time</div>
                </div>
                <div class="section-rule"></div>
                <% if (mechanicProductivityReport.isEmpty()) { %>
                <div class="empty">No mechanic productivity records are available for the selected period.</div>
                <% } else { %>
                <div class="table-box">
                    <table>
                        <thead>
                            <tr>
                                <th>Mechanic</th>
                                <th class="align-right">Completed Jobs</th>
                                <th class="align-right">Open Jobs</th>
                                <th class="align-right">Sales Handled</th>
                                <th class="align-right">Avg Completion Time</th>
                            </tr>
                        </thead>
                        <tbody>
                            <% for (Map<String, Object> row : mechanicProductivityReport) {
                                   int avgMinutes = intValue(row.get("avg_completion_minutes"));
                                   String avgTime = avgMinutes > 0 ? (avgMinutes / 60) + "h " + (avgMinutes % 60) + "m" : "-";
                            %>
                            <tr>
                                <td><strong><%= esc(text(row.get("mechanic_name"), "-")) %></strong></td>
                                <td class="align-right"><%= esc(row.get("completed_jobs")) %></td>
                                <td class="align-right"><%= esc(row.get("open_jobs")) %></td>
                                <td class="align-right">RM <%= money(row.get("sales_generated")) %></td>
                                <td class="align-right"><%= esc(avgTime) %></td>
                            </tr>
                            <% } %>
                        </tbody>
                    </table>
                </div>
                <% } %>
            </section>

            <section class="section two-col">
                <div>
                    <div class="section-header">
                        <h2 class="section-title">Service Sales</h2>
                        <div class="section-subtitle">Most requested paid service lines in the selected period</div>
                    </div>
                    <div class="section-rule"></div>
                    <% if (salesByServiceReport.isEmpty()) { %>
                    <div class="empty">No paid service sales are available yet.</div>
                    <% } else { %>
                    <div class="table-box">
                        <table>
                            <thead>
                                <tr>
                                    <th>Service</th>
                                    <th class="align-right">Invoices</th>
                                    <th class="align-right">Revenue</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% for (Map<String, Object> row : salesByServiceReport) { %>
                                <tr>
                                    <td><strong><%= esc(text(row.get("service_name"), "-")) %></strong></td>
                                    <td class="align-right"><%= esc(row.get("invoice_count")) %></td>
                                    <td class="align-right">RM <%= money(row.get("total_sales")) %></td>
                                </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                    <% } %>
                </div>
                <div>
                    <div class="section-header">
                        <h2 class="section-title">Part Usage</h2>
                        <div class="section-subtitle">Most-used parts from paid jobs in the selected reporting period</div>
                    </div>
                    <div class="section-rule"></div>
                    <% if (partUsageReport.isEmpty()) { %>
                    <div class="empty">No part-usage data is available for the selected period.</div>
                    <% } else { %>
                    <div class="table-box">
                        <table>
                            <thead>
                                <tr>
                                    <th>Part</th>
                                    <th>Category</th>
                                    <th class="align-right">Qty Used</th>
                                    <th class="align-right">Usage Value</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% for (Map<String, Object> row : partUsageReport) { %>
                                <tr>
                                    <td><strong><%= esc(text(row.get("part_name"), "-")) %></strong></td>
                                    <td><%= esc(text(row.get("category"), "-")) %></td>
                                    <td class="align-right"><%= esc(row.get("total_qty_used")) %></td>
                                    <td class="align-right">RM <%= money(row.get("usage_value")) %></td>
                                </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                    <% } %>
                </div>
            </section>

            <section class="section two-col">
                <div>
                    <div class="section-header">
                        <h2 class="section-title">Payment Summary</h2>
                        <div class="section-subtitle">Collected and outstanding values for the selected reporting period</div>
                    </div>
                    <div class="section-rule"></div>
                    <div class="table-box">
                        <table>
                            <tbody>
                                <tr>
                                    <th>Metric</th>
                                    <th class="align-right">Value</th>
                                </tr>
                                <tr>
                                    <td>Paid Invoices</td>
                                    <td class="align-right"><%= intValue(paymentReportSummary.get("paidInvoices")) %></td>
                                </tr>
                                <tr>
                                    <td>Unpaid Invoices</td>
                                    <td class="align-right"><%= intValue(paymentReportSummary.get("unpaidInvoices")) %></td>
                                </tr>
                                <tr>
                                    <td>Total Amount Collected</td>
                                    <td class="align-right">RM <%= money(paymentReportSummary.get("totalCollected")) %></td>
                                </tr>
                                <tr>
                                    <td>Outstanding Balance</td>
                                    <td class="align-right">RM <%= money(paymentReportSummary.get("outstandingBalance")) %></td>
                                </tr>
                            </tbody>
                        </table>
                    </div>
                </div>
                <div>
                    <div class="section-header">
                        <h2 class="section-title">Recent Transactions</h2>
                        <div class="section-subtitle">Latest invoice activity from the transaction log</div>
                    </div>
                    <div class="section-rule"></div>
                    <% if (paymentsPreview.isEmpty()) { %>
                    <div class="empty">No payment transactions are available yet.</div>
                    <% } else { %>
                    <div class="table-box">
                        <table>
                            <thead>
                                <tr>
                                    <th>Invoice</th>
                                    <th>Customer</th>
                                    <th class="align-right">Amount</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% for (int i = 0; i < Math.min(paymentsPreview.size(), 6); i++) {
                                       Map<String, Object> row = paymentsPreview.get(i);
                                       boolean isPaid = "Paid".equalsIgnoreCase(text(row.get("payment_status"), ""));
                                %>
                                <tr>
                                    <td>
                                        <strong><%= esc(text(row.get("inv_id"), "-")) %></strong><br>
                                        <span style="color:#64748b; font-size:11.5px;"><%= esc(text(row.get("payment_method"), "Not recorded")) %></span>
                                    </td>
                                    <td>
                                        <%= esc(text(row.get("customer_name"), "-")) %><br>
                                        <span style="color:#64748b; font-size:11.5px;"><%= esc(text(row.get("service_type"), "-")) %></span>
                                    </td>
                                    <td class="align-right">
                                        RM <%= money(row.get("total_amount")) %><br>
                                        <span class="<%= isPaid ? "status-ok" : "status-warn" %>"><%= esc(text(row.get("payment_status"), "-")) %></span>
                                    </td>
                                </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                    <% } %>
                </div>
            </section>

            <section class="section">
                <div class="section-header">
                    <h2 class="section-title">Management Notes</h2>
                    <div class="section-subtitle">Auto-generated highlights from the selected reporting period</div>
                </div>
                <div class="section-rule"></div>
                <div class="table-box" style="padding:16px 18px;">
                    <ul class="note-list">
                        <li><strong>Top mechanic:</strong> <%= esc(text(salesReportSummary.get("topMechanic"), "No data")) %> led the workshop for the selected reporting period.</li>
                        <li><strong>Top service:</strong> <%= esc(text(salesReportSummary.get("topService"), "No data")) %> produced RM <%= money(salesReportSummary.get("topServiceRevenue")) %> in recorded paid sales.</li>
                        <li><strong>Collections status:</strong> RM <%= money(paymentReportSummary.get("totalCollected")) %> has been collected, with RM <%= money(paymentReportSummary.get("outstandingBalance")) %> still outstanding for the selected period.</li>
                    </ul>
                </div>
            </section>

            <div class="footer-note">
                <span>Reporting period: <%= esc(periodLabel) %></span>
                <span>Car2Fix Formal Business Report</span>
            </div>
        </div>
    </main>
</body>
</html>
