<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ page import="java.math.BigDecimal, java.math.RoundingMode, java.time.YearMonth, java.util.*" %>
<%!
    private String esc(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
                .replace("\"", "&quot;").replace("'", "&#39;");
    }
%>
<%
    if (session == null || session.getAttribute("userId") == null) {
        response.sendRedirect("login.html");
        return;
    }
    String userName = (String) session.getAttribute("userName");
    BigDecimal totalIncome = (BigDecimal) request.getAttribute("totalIncome");
    BigDecimal totalExpense = (BigDecimal) request.getAttribute("totalExpense");
    BigDecimal breakdownExpense = (BigDecimal) request.getAttribute("breakdownExpense");
    BigDecimal balance = (BigDecimal) request.getAttribute("balance");
    BigDecimal thisMonthExpense = (BigDecimal) request.getAttribute("thisMonthExpense");
    BigDecimal dailyAvg = (BigDecimal) request.getAttribute("dailyAvg");
    BigDecimal maxDailySpend = (BigDecimal) request.getAttribute("maxDailySpend");
    BigDecimal selectedDateTotal = (BigDecimal) request.getAttribute("selectedDateTotal");
    List<String[]> categories = (List<String[]>) request.getAttribute("categories");
    Map<String, BigDecimal> categoryTotals = (Map<String, BigDecimal>) request.getAttribute("categoryTotals");
    Map<Integer, BigDecimal> dailyTotals = (Map<Integer, BigDecimal>) request.getAttribute("dailyTotals");
    Map<Integer, BigDecimal> dailyIncomeTotals = (Map<Integer, BigDecimal>) request.getAttribute("dailyIncomeTotals");
    Map<Integer, Integer> dailyCounts = (Map<Integer, Integer>) request.getAttribute("dailyCounts");
    Map<String, BigDecimal[]> last6Months = (Map<String, BigDecimal[]>) request.getAttribute("last6Months");
    Map<String, String> monthLabels = (Map<String, String>) request.getAttribute("monthLabels");
    List transactions = (List) request.getAttribute("transactions");
    List budgets = (List) request.getAttribute("budgets");
    List<String> availableMonths = (List<String>) request.getAttribute("availableMonths");
    String filterType = (String) request.getAttribute("filterType");
    String filterMonth = (String) request.getAttribute("filterMonth");
    String filterCategory = (String) request.getAttribute("filterCategory");
    String filterDate = (String) request.getAttribute("filterDate");
    String calendarMonth = (String) request.getAttribute("calendarMonth");
    String prevCalMonth = (String) request.getAttribute("prevCalMonth");
    String nextCalMonth = (String) request.getAttribute("nextCalMonth");
    String calendarMonthLabel = (String) request.getAttribute("calendarMonthLabel");
    String todayDate = (String) request.getAttribute("todayDate");
    String topCategory = (String) request.getAttribute("topCategory");
    Integer topCategoryPctObj = (Integer) request.getAttribute("topCategoryPct");
    String monthTrend = (String) request.getAttribute("monthTrend");

    if (totalIncome == null) totalIncome = BigDecimal.ZERO;
    if (totalExpense == null) totalExpense = BigDecimal.ZERO;
    if (breakdownExpense == null) breakdownExpense = BigDecimal.ZERO;
    if (balance == null) balance = BigDecimal.ZERO;
    if (thisMonthExpense == null) thisMonthExpense = BigDecimal.ZERO;
    if (dailyAvg == null) dailyAvg = BigDecimal.ZERO;
    if (maxDailySpend == null) maxDailySpend = BigDecimal.ZERO;
    if (selectedDateTotal == null) selectedDateTotal = BigDecimal.ZERO;
    if (categories == null) categories = new ArrayList<>();
    if (categoryTotals == null) categoryTotals = new LinkedHashMap<>();
    if (dailyTotals == null) dailyTotals = new HashMap<>();
    if (dailyIncomeTotals == null) dailyIncomeTotals = new HashMap<>();
    if (dailyCounts == null) dailyCounts = new HashMap<>();
    if (last6Months == null) last6Months = new LinkedHashMap<>();
    if (monthLabels == null) monthLabels = new LinkedHashMap<>();
    if (transactions == null) transactions = new ArrayList();
    if (budgets == null) budgets = new ArrayList();
    if (availableMonths == null) availableMonths = new ArrayList<>();
    if (filterType == null) filterType = "all";
    if (filterMonth == null) filterMonth = "all";
    if (filterCategory == null) filterCategory = "all";
    if (filterDate == null) filterDate = "";
    if (calendarMonth == null || calendarMonth.isEmpty()) calendarMonth = YearMonth.now().toString();
    if (prevCalMonth == null) prevCalMonth = YearMonth.parse(calendarMonth).minusMonths(1).toString();
    if (nextCalMonth == null) nextCalMonth = YearMonth.parse(calendarMonth).plusMonths(1).toString();
    if (calendarMonthLabel == null) calendarMonthLabel = calendarMonth;
    if (todayDate == null) todayDate = "";
    if (topCategory == null) topCategory = "None yet";
    int topCategoryPct = topCategoryPctObj != null ? topCategoryPctObj : 0;
    if (monthTrend == null) monthTrend = "No prior month data";

    String initial = (userName != null && !userName.trim().isEmpty())
            ? userName.trim().substring(0, 1).toUpperCase() : "U";
    String savingsPct = "0";
    if (totalIncome.compareTo(BigDecimal.ZERO) > 0) {
        savingsPct = balance.multiply(new BigDecimal("100"))
                .divide(totalIncome, 0, RoundingMode.HALF_UP).toPlainString();
    }
    String[] palette = {"#6366f1", "#10b981", "#f59e0b", "#ef4444", "#8b5cf6", "#06b6d4"};
    String breakdownLabel = "all".equals(filterMonth) ? "All-Time" : filterMonth;

    YearMonth calYm = YearMonth.parse(calendarMonth);
    int daysInMonth = calYm.lengthOfMonth();
    int firstDayOffset = calYm.atDay(1).getDayOfWeek().getValue() % 7;
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <link rel="icon" type="image/svg+xml" href="data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 32 32'%3E%3Crect width='32' height='32' rx='8' fill='%234f46e5'/%3E%3Ctext x='16' y='22' font-family='Arial' font-size='18' font-weight='bold' fill='white' text-anchor='middle'%3E%E2%82%B9%3C/text%3E%3C/svg%3E">
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Dashboard — Expense Tracker</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <style>
        * { box-sizing: border-box; margin: 0; padding: 0; font-family: "Inter", -apple-system, BlinkMacSystemFont, sans-serif; }
        html { scroll-behavior: smooth; }
        body { background: #f6f7fb; color: #0f172a; min-height: 100vh; display: flex; }
        .num { font-variant-numeric: tabular-nums; }

        .sidebar {
            width: 240px; background: #0f172a; color: #e2e8f0;
            padding: 24px 16px; display: flex; flex-direction: column; justify-content: space-between;
            position: sticky; top: 0; height: 100vh; flex-shrink: 0; border-right: 1px solid #1e293b;
        }
        .brand { display: flex; align-items: center; gap: 10px; font-weight: 700; font-size: 15px; color: #ffffff; padding: 4px 10px 24px; }
        .brand-icon {
            width: 30px; height: 30px; border-radius: 8px;
            background: linear-gradient(135deg, #6366f1, #4f46e5);
            display: grid; place-items: center; box-shadow: 0 4px 12px rgba(99, 102, 241, 0.35);
        }
        .nav-links { display: grid; gap: 4px; }
        .nav-item {
            display: flex; align-items: center; gap: 10px; padding: 10px 12px;
            border-radius: 10px; color: #94a3b8; text-decoration: none; font-size: 13px; font-weight: 500;
            transition: all 0.15s ease;
        }
        .nav-item:hover, .nav-item.active { background: rgba(255,255,255,0.08); color: #ffffff; }
        .side-footer { border-top: 1px solid #1e293b; padding-top: 16px; display: grid; gap: 12px; }
        .user-row { display: flex; align-items: center; gap: 10px; padding: 0 6px; }
        .avatar {
            width: 32px; height: 32px; border-radius: 50%; background: #6366f1; color: #fff;
            display: grid; place-items: center; font-size: 12px; font-weight: 700; flex-shrink: 0;
        }
        .user-name { font-size: 13px; font-weight: 600; color: #f8fafc; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
        .user-role { font-size: 11px; color: #64748b; }
        .btn-logout {
            display: block; text-align: center; padding: 8px 12px; border-radius: 9px;
            background: rgba(239, 68, 68, 0.12); color: #fca5a5; text-decoration: none;
            font-size: 12px; font-weight: 600; transition: all 0.15s ease;
        }
        .btn-logout:hover { background: #ef4444; color: #ffffff; }

        .main { flex: 1; min-width: 0; padding: 28px 32px 56px; max-width: 1200px; margin: 0 auto; display: grid; gap: 22px; }
        .mobile-bar { display: none; justify-content: space-between; align-items: center; padding-bottom: 12px; border-bottom: 1px solid #e2e8f0; }
        .page-head { display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 14px; }
        .page-head h1 { font-size: 24px; font-weight: 700; letter-spacing: -0.03em; color: #09090b; }
        .page-head p { font-size: 13px; color: #64748b; margin-top: 3px; }
        .actions { display: flex; gap: 10px; flex-wrap: wrap; }
        .btn-action {
            display: inline-flex; align-items: center; gap: 7px; padding: 10px 16px;
            border-radius: 10px; font-size: 13px; font-weight: 600; border: none; cursor: pointer;
            text-decoration: none; transition: transform 0.15s ease, box-shadow 0.15s ease;
        }
        .btn-action:hover { transform: translateY(-1px); }
        .btn-income { background: #ecfdf5; color: #047857; border: 1px solid #a7f3d0; }
        .btn-expense { background: #0f172a; color: #ffffff; }
        .btn-outline { background: #ffffff; color: #334155; border: 1px solid #e2e8f0; padding: 7px 12px; font-size: 12px; }
        .btn-outline:hover { background: #f8fafc; border-color: #cbd5e1; }

        .kpi-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(235px, 1fr)); gap: 16px; }
        .card {
            background: #ffffff; border: 1px solid #e2e8f0; border-radius: 16px;
            padding: 22px; box-shadow: 0 1px 3px rgba(15, 23, 42, 0.04);
            transition: border-color 0.2s ease, box-shadow 0.2s ease;
        }
        .card:hover { border-color: #cbd5e1; box-shadow: 0 10px 26px rgba(15, 23, 42, 0.05); }
        .kpi-top { display: flex; justify-content: space-between; align-items: center; margin-bottom: 12px; }
        .kpi-label { font-size: 13px; font-weight: 500; color: #64748b; }
        .kpi-icon { width: 34px; height: 34px; border-radius: 10px; display: grid; place-items: center; }
        .icon-green { background: #ecfdf5; color: #059669; }
        .icon-red { background: #fef2f2; color: #dc2626; }
        .icon-indigo { background: #eef2ff; color: #4f46e5; }
        .kpi-value { font-size: 28px; font-weight: 700; letter-spacing: -0.03em; color: #09090b; }
        .kpi-sub { font-size: 12px; color: #64748b; margin-top: 6px; display: flex; align-items: center; gap: 6px; }
        .rate-pill { background: #eef2ff; color: #4f46e5; padding: 2px 8px; border-radius: 999px; font-weight: 600; font-size: 11px; }

        .insights-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 14px; }
        .insight-box { background: #f8fafc; border: 1px solid #e2e8f0; border-radius: 12px; padding: 14px 16px; }
        .insight-k { font-size: 11px; font-weight: 600; color: #64748b; text-transform: uppercase; letter-spacing: 0.04em; }
        .insight-v { font-size: 17px; font-weight: 700; color: #0f172a; margin-top: 5px; }
        .insight-s { font-size: 12px; color: #64748b; margin-top: 3px; }

        .budget-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(250px, 1fr)); gap: 14px; }
        .budget-item { border: 1px solid #e2e8f0; border-radius: 12px; padding: 14px 16px; background: #f8fafc; }
        .budget-top { display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px; font-size: 13px; font-weight: 600; }
        .alert-pill { font-size: 11px; font-weight: 600; padding: 2px 8px; border-radius: 999px; }
        .pill-ok { background: #ecfdf5; color: #047857; }
        .pill-warn { background: #fef3c7; color: #b45309; }
        .pill-over { background: #fee2e2; color: #b91c1c; }

        .analytics-grid { display: grid; grid-template-columns: 1.05fr 1fr; gap: 18px; }
        .card-head-row { display: flex; justify-content: space-between; align-items: flex-start; gap: 10px; }
        .card-title { font-size: 15px; font-weight: 600; color: #0f172a; margin-bottom: 4px; letter-spacing: -0.01em; }
        .card-note { font-size: 12px; color: #64748b; margin-bottom: 14px; }
        .donut-split { display: grid; grid-template-columns: 165px 1fr; gap: 20px; align-items: center; margin-top: 10px; }
        .chart-wrap { position: relative; height: 235px; display: flex; align-items: center; justify-content: center; }
        .cat-bars { display: grid; gap: 12px; min-width: 0; }
        .cat-row-top { display: flex; justify-content: space-between; align-items: center; gap: 8px; font-size: 12px; margin-bottom: 5px; }
        .cat-name { display: flex; align-items: center; gap: 7px; font-weight: 500; color: #334155; white-space: nowrap; }
        .cat-dot { width: 8px; height: 8px; border-radius: 50%; flex-shrink: 0; }
        .cat-amt { font-weight: 600; color: #0f172a; white-space: nowrap; }
        .bar-track { height: 7px; background: #e2e8f0; border-radius: 999px; overflow: hidden; }
        .bar-fill { height: 100%; border-radius: 999px; }

        .cal-head { display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 10px; margin-bottom: 14px; }
        .cal-nav { display: flex; align-items: center; gap: 8px; }
        .cal-btn { padding: 5px 10px; border: 1px solid #e2e8f0; border-radius: 8px; background: #fff; color: #334155; text-decoration: none; font-size: 12px; font-weight: 600; }
        .cal-btn:hover { background: #f8fafc; border-color: #cbd5e1; }
        .cal-summary { background: #eef2ff; color: #3730a3; padding: 8px 12px; border-radius: 10px; font-size: 12px; font-weight: 600; margin-bottom: 12px; display: flex; justify-content: space-between; align-items: center; }
        .cal-grid { display: grid; grid-template-columns: repeat(7, 1fr); gap: 6px; }
        .cal-dow { text-align: center; font-size: 11px; font-weight: 600; color: #64748b; padding-bottom: 4px; }
        .cal-day {
            display: flex; flex-direction: column; justify-content: space-between; min-height: 58px;
            padding: 6px 7px; border-radius: 10px; border: 1px solid #e2e8f0; background: #f8fafc;
            text-decoration: none; color: #0f172a; transition: all 0.15s ease;
        }
        .cal-day:hover { border-color: #6366f1; }
        .cal-day.has-inc { background: #ecfdf5; border-color: #a7f3d0; }
        .cal-day.tier-1 { background: #fff1f2; border-color: #fecdd3; }
        .cal-day.tier-2 { background: #ffe4e6; border-color: #fda4af; }
        .cal-day.tier-3 { background: #fecdd3; border-color: #fb7185; }
        .cal-day.is-today { box-shadow: inset 0 0 0 1.5px #4f46e5; }
        .cal-day.active { background: #4f46e5 !important; border-color: #4f46e5 !important; color: #ffffff; }
        .cal-top { display: flex; justify-content: space-between; align-items: center; }
        .cal-num { font-size: 11px; font-weight: 600; }
        .today-tag { font-size: 9px; font-weight: 700; color: #4f46e5; background: #e0e7ff; padding: 1px 4px; border-radius: 4px; }
        .cal-day.active .today-tag { background: rgba(255,255,255,0.22); color: #fff; }
        .cal-figs { display: grid; gap: 1px; }
        .cal-inc { font-size: 10px; font-weight: 600; color: #047857; }
        .cal-amt { font-size: 10px; font-weight: 600; color: #be123c; }
        .cal-day.active .cal-inc, .cal-day.active .cal-amt { color: #e0e7ff; }

        .history-head { display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 12px; margin-bottom: 14px; }
        .filter-bar { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; margin-bottom: 14px; }
        .search-input, .select-filter { padding: 7px 11px; border: 1px solid #e2e8f0; border-radius: 8px; font-size: 12px; background: #f8fafc; color: #0f172a; }
        .search-input { width: 190px; }
        .filters { display: flex; background: #f1f5f9; padding: 3px; border-radius: 9px; gap: 2px; }
        .filter-btn { padding: 5px 12px; border-radius: 7px; text-decoration: none; font-size: 12px; font-weight: 600; color: #64748b; }
        .filter-btn.active { background: #ffffff; color: #0f172a; box-shadow: 0 1px 2px rgba(0,0,0,0.06); }
        .date-chip { background: #eef2ff; color: #4f46e5; padding: 5px 10px; border-radius: 8px; font-size: 12px; font-weight: 600; text-decoration: none; }

        table { width: 100%; border-collapse: collapse; }
        th, td { text-align: left; padding: 13px 12px; border-bottom: 1px solid #f1f5f9; font-size: 13px; }
        th { color: #64748b; font-size: 11px; font-weight: 600; text-transform: uppercase; letter-spacing: 0.05em; }
        tbody tr:hover { background: #f8fafc; }
        .badge { padding: 3px 9px; border-radius: 999px; font-size: 11px; font-weight: 600; }
        .badge-income { background: #ecfdf5; color: #047857; }
        .badge-expense { background: #fef2f2; color: #b91c1c; }
        .amt-inc { color: #059669; font-weight: 600; }
        .amt-exp { color: #dc2626; font-weight: 600; }
        .btn-del { background: #ffffff; border: 1px solid #e2e8f0; color: #64748b; padding: 5px 10px; border-radius: 7px; cursor: pointer; font-size: 12px; font-weight: 500; }
        .btn-del:hover { background: #fef2f2; color: #dc2626; border-color: #fecaca; }
        .empty { text-align: center; color: #94a3b8; padding: 28px 16px; font-size: 13px; }

        .modal-backdrop {
            position: fixed; inset: 0; background: rgba(9, 9, 11, 0.55); backdrop-filter: blur(4px);
            display: none; align-items: center; justify-content: center; padding: 20px; z-index: 100;
        }
        .modal-backdrop.open { display: flex; }
        .modal { width: 100%; max-width: 430px; background: #ffffff; border-radius: 18px; padding: 28px; box-shadow: 0 24px 60px rgba(0,0,0,0.25); }
        .modal-head { display: flex; justify-content: space-between; align-items: center; margin-bottom: 14px; }
        .modal-head h3 { font-size: 18px; font-weight: 700; color: #09090b; }
        .btn-close { background: #f1f5f9; border: none; width: 28px; height: 28px; border-radius: 8px; cursor: pointer; font-weight: 700; color: #475569; }
        .saved-toast { display: none; background: #ecfdf5; color: #047857; border: 1px solid #a7f3d0; padding: 8px 12px; border-radius: 9px; font-size: 12px; font-weight: 600; margin-bottom: 14px; }
        .form-group { margin-bottom: 14px; }
        .form-group label { display: block; font-size: 12px; font-weight: 600; color: #334155; margin-bottom: 6px; }
        .form-group input, .form-group select { width: 100%; padding: 10px 12px; border: 1px solid #cbd5e1; border-radius: 10px; font-size: 14px; background: #f8fafc; }
        .modal-btns { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; margin-top: 8px; }
        .btn-submit { width: 100%; padding: 11px; border: none; border-radius: 10px; font-size: 13px; font-weight: 600; color: #fff; cursor: pointer; }
        .btn-another { width: 100%; padding: 11px; border: 1px solid #cbd5e1; border-radius: 10px; font-size: 13px; font-weight: 600; background: #f8fafc; color: #0f172a; cursor: pointer; }
        .submit-green { background: #059669; }
        .submit-dark { background: #0f172a; }

        @media print {
            .sidebar, .actions, .filter-bar, .btn-del, th:last-child, td:last-child, .mobile-bar, #calendar { display: none !important; }
            body { background: #ffffff; }
            .main { padding: 0; max-width: 100%; }
            .card { box-shadow: none; border: 1px solid #cbd5e1; break-inside: avoid; }
        }
        @media (max-width: 980px) {
            .analytics-grid, .donut-split { grid-template-columns: 1fr; }
        }
        @media (max-width: 820px) {
            body { display: block; }
            .sidebar { display: none; }
            .mobile-bar { display: flex; }
            .main { padding: 18px 16px 40px; }
            .search-input { width: 100%; }
        }
    </style>
</head>
<body>
<aside class="sidebar">
    <div>
        <div class="brand">
            <div class="brand-icon">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2v20M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/></svg>
            </div>
            <span>Expense Tracker</span>
        </div>
        <nav class="nav-links">
            <a href="#overview" class="nav-item active">Overview</a>
            <a href="#insights" class="nav-item">Smart Insights</a>
            <a href="#budgets" class="nav-item">Monthly Budgets</a>
            <a href="#analytics" class="nav-item">Analytics</a>
            <a href="#calendar" class="nav-item">Cashflow Calendar</a>
            <a href="#transactions" class="nav-item">Transactions</a>
        </nav>
    </div>
    <div class="side-footer">
        <div class="user-row">
            <div class="avatar"><%= esc(initial) %></div>
            <div>
                <div class="user-name"><%= esc(userName) %></div>
                <div class="user-role">Personal Ledger</div>
            </div>
        </div>
        <a href="logout" class="btn-logout">Sign Out</a>
    </div>
</aside>

<main class="main">
    <div class="mobile-bar">
        <strong>Expense Tracker</strong>
        <a href="logout" style="color:#dc2626;font-size:13px;font-weight:600;text-decoration:none;">Sign Out</a>
    </div>

    <div id="overview" class="page-head">
        <div>
            <h1>Financial Overview</h1>
            <p>Welcome back, <%= esc(userName) %>. Real-time summary of your ledger.</p>
        </div>
        <div class="actions">
            <button type="button" class="btn-action btn-income" onclick="openModal('incomeModal')">+ Add Income</button>
            <button type="button" class="btn-action btn-expense" onclick="openModal('expenseModal')">+ Add Expense</button>
        </div>
    </div>

    <section class="kpi-grid">
        <div class="card">
            <div class="kpi-top">
                <span class="kpi-label">Total Income (All-Time)</span>
                <div class="kpi-icon icon-green">
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 19V5M5 12l7-7 7 7"/></svg>
                </div>
            </div>
            <div class="kpi-value num">&#8377;<%= totalIncome.toPlainString() %></div>
            <div class="kpi-sub">All recorded earnings</div>
        </div>

        <div class="card">
            <div class="kpi-top">
                <span class="kpi-label">Total Expenses (All-Time)</span>
                <div class="kpi-icon icon-red">
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 5v14M19 12l-7 7-7-7"/></svg>
                </div>
            </div>
            <div class="kpi-value num">&#8377;<%= totalExpense.toPlainString() %></div>
            <div class="kpi-sub">All recorded expenses</div>
        </div>

        <div class="card">
            <div class="kpi-top">
                <span class="kpi-label">Net Balance (All-Time)</span>
                <div class="kpi-icon icon-indigo">
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="5" width="20" height="14" rx="2"/><path d="M2 10h20"/></svg>
                </div>
            </div>
            <div class="kpi-value num">&#8377;<%= balance.toPlainString() %></div>
            <div class="kpi-sub"><span class="rate-pill"><%= esc(savingsPct) %>% saved</span><span>cumulative ledger net</span></div>
        </div>
    </section>

    <section id="insights" class="card">
        <div class="card-title" style="margin-bottom:14px;">Smart Spending Insights</div>
        <div class="insights-grid">
            <div class="insight-box">
                <div class="insight-k">Top Category (<%= esc(breakdownLabel) %>)</div>
                <div class="insight-v"><%= esc(topCategory) %></div>
                <div class="insight-s"><%= topCategoryPct %>% of period expenses</div>
            </div>
            <div class="insight-box">
                <div class="insight-k">This Month's Spend</div>
                <div class="insight-v num">&#8377;<%= thisMonthExpense.toPlainString() %></div>
                <div class="insight-s"><%= esc(monthTrend) %></div>
            </div>
            <div class="insight-box">
                <div class="insight-k">Daily Average (This Month)</div>
                <div class="insight-v num">&#8377;<%= dailyAvg.toPlainString() %></div>
                <div class="insight-s">Average spend per day so far</div>
            </div>
        </div>
    </section>

    <section id="budgets" class="card">
        <div class="history-head">
            <div class="card-title" style="margin-bottom:0;">Monthly Category Budgets</div>
            <button type="button" class="btn-action btn-outline" onclick="openModal('budgetModal')">+ Set Budget</button>
        </div>
        <% if (budgets.isEmpty()) { %>
        <div class="empty">No monthly budgets set yet. Click <strong>+ Set Budget</strong> to track spending limits and alerts!</div>
        <% } else { %>
        <div class="budget-grid">
            <% for (Object bObj : budgets) {
                Map<String, String> b = (Map<String, String>) bObj;
                String st = b.get("status");
                int pctNum = Integer.parseInt(b.get("pct"));
                int barW = Math.min(100, pctNum);
                String barCol = "over".equals(st) ? "#ef4444" : ("warn".equals(st) ? "#f59e0b" : "#10b981");
                String pillCls = "over".equals(st) ? "pill-over" : ("warn".equals(st) ? "pill-warn" : "pill-ok");
                String pillTxt = "over".equals(st) ? "Over Budget" : ("warn".equals(st) ? "80%+ Alert" : "On Track");
            %>
            <div class="budget-item">
                <div class="budget-top">
                    <span><%= esc(b.get("category")) %></span>
                    <span class="alert-pill <%= pillCls %>"><%= pillTxt %> (<%= esc(b.get("pct")) %>%)</span>
                </div>
                <div style="font-size:12px;color:#475569;margin-bottom:8px;" class="num">
                    &#8377;<%= esc(b.get("spent")) %> spent of &#8377;<%= esc(b.get("limit")) %>
                </div>
                <div class="bar-track"><div class="bar-fill" style="width:<%= barW %>%; background:<%= barCol %>;"></div></div>
            </div>
            <% } %>
        </div>
        <% } %>
    </section>

    <section id="analytics" class="analytics-grid">
        <div class="card">
            <div class="card-head-row">
                <div>
                    <div class="card-title">Spending Breakdown (<%= esc(breakdownLabel) %>)</div>
                    <div class="card-note">Category share of expenses for selected period</div>
                </div>
                <form action="dashboard" method="get">
                    <input type="hidden" name="type" value="<%= esc(filterType) %>">
                    <input type="hidden" name="category" value="<%= esc(filterCategory) %>">
                    <select name="month" class="select-filter" onchange="this.form.submit()">
                        <option value="all" <%= "all".equals(filterMonth) ? "selected" : "" %>>All-Time</option>
                        <% for (String m : availableMonths) { %>
                        <option value="<%= esc(m) %>" <%= m.equals(filterMonth) ? "selected" : "" %>><%= esc(m) %></option>
                        <% } %>
                    </select>
                </form>
            </div>
            <% if (categoryTotals.isEmpty()) { %>
            <div class="empty">No expenses recorded for this period.</div>
            <% } else { %>
            <div class="donut-split">
                <div class="chart-wrap" style="height:175px;"><canvas id="categoryChart"></canvas></div>
                <div class="cat-bars">
                    <% int idx = 0;
                       for (Map.Entry<String, BigDecimal> entry : categoryTotals.entrySet()) {
                           String color = palette[idx % palette.length];
                           idx++;
                           int pct = 0;
                           if (breakdownExpense.compareTo(BigDecimal.ZERO) > 0) {
                               pct = entry.getValue().multiply(new BigDecimal("100"))
                                       .divide(breakdownExpense, 0, RoundingMode.HALF_UP).intValue();
                           }
                    %>
                    <div>
                        <div class="cat-row-top">
                            <span class="cat-name"><span class="cat-dot" style="background:<%= color %>;"></span><%= esc(entry.getKey()) %></span>
                            <span class="cat-amt num">&#8377;<%= entry.getValue().toPlainString() %> (<%= pct %>%)</span>
                        </div>
                        <div class="bar-track"><div class="bar-fill" style="width:<%= pct %>%; background:<%= color %>;"></div></div>
                    </div>
                    <% } %>
                </div>
            </div>
            <% } %>
        </div>

        <div class="card">
            <div class="card-title">Monthly Financial Performance</div>
            <div class="card-note">Last 6 months &bull; Net Savings = Income &minus; Expenses (monthly cashflow, not bank balance)</div>
            <div class="chart-wrap"><canvas id="monthlyChart"></canvas></div>
        </div>
    </section>

    <section id="calendar" class="card">
        <div class="cal-head">
            <div>
                <div class="card-title">Daily Cashflow Calendar &mdash; <%= esc(calendarMonthLabel) %></div>
                <div class="card-note" style="margin-bottom:0;">Green = income added &bull; Red = expenses spent &bull; Click any date to filter below</div>
            </div>
            <div class="cal-nav">
                <a href="dashboard?type=<%= esc(filterType) %>&month=<%= esc(filterMonth) %>&category=<%= esc(filterCategory) %>&calMonth=<%= esc(prevCalMonth) %>#calendar" class="cal-btn">&larr; Prev</a>
                <a href="dashboard?type=<%= esc(filterType) %>&month=<%= esc(filterMonth) %>&category=<%= esc(filterCategory) %>&calMonth=<%= esc(nextCalMonth) %>#calendar" class="cal-btn">Next &rarr;</a>
            </div>
        </div>

        <% if (!filterDate.isEmpty()) { %>
        <div class="cal-summary">
            <span>Selected Date: <%= esc(filterDate) %> &bull; Total Expense: &#8377;<%= selectedDateTotal.toPlainString() %></span>
            <a href="dashboard?type=<%= esc(filterType) %>&month=<%= esc(filterMonth) %>&category=<%= esc(filterCategory) %>&calMonth=<%= esc(calendarMonth) %>#calendar" style="color:#4f46e5;text-decoration:none;">Clear &#10005;</a>
        </div>
        <% } %>

        <div class="cal-grid">
            <div class="cal-dow">Sun</div><div class="cal-dow">Mon</div><div class="cal-dow">Tue</div>
            <div class="cal-dow">Wed</div><div class="cal-dow">Thu</div><div class="cal-dow">Fri</div><div class="cal-dow">Sat</div>
            <% for (int e = 0; e < firstDayOffset; e++) { %><div></div><% } %>
            <% for (int d = 1; d <= daysInMonth; d++) {
                String dStr = String.format("%s-%02d", calendarMonth, d);
                BigDecimal dAmt = dailyTotals.getOrDefault(d, BigDecimal.ZERO);
                BigDecimal dInc = dailyIncomeTotals.getOrDefault(d, BigDecimal.ZERO);
                int dCount = dailyCounts.getOrDefault(d, 0);
                boolean hasSpend = dAmt.compareTo(BigDecimal.ZERO) > 0;
                boolean hasInc = dInc.compareTo(BigDecimal.ZERO) > 0;
                boolean isSel = dStr.equals(filterDate);
                boolean isToday = dStr.equals(todayDate);
                String tierCls = hasInc && !hasSpend ? "has-inc" : "";
                if (hasSpend && maxDailySpend.compareTo(BigDecimal.ZERO) > 0) {
                    int ratio = dAmt.multiply(new BigDecimal("100")).divide(maxDailySpend, 0, RoundingMode.HALF_UP).intValue();
                    tierCls = ratio >= 70 ? "tier-3" : (ratio >= 35 ? "tier-2" : "tier-1");
                }
                String tip = dStr + ": Income +₹" + dInc.toPlainString() + " | Expense ₹" + dAmt.toPlainString() + " (" + dCount + (dCount == 1 ? " transaction)" : " transactions)");
            %>
            <a href="dashboard?type=<%= esc(filterType) %>&month=<%= esc(filterMonth) %>&category=<%= esc(filterCategory) %>&calMonth=<%= esc(calendarMonth) %>&date=<%= isSel ? "" : dStr %>#transactions"
               title="<%= esc(tip) %>"
               class="cal-day <%= tierCls %> <%= isToday ? "is-today" : "" %> <%= isSel ? "active" : "" %>">
                <div class="cal-top">
                    <span class="cal-num"><%= d %></span>
                    <% if (isToday) { %><span class="today-tag">Today</span><% } %>
                </div>
                <div class="cal-figs">
                    <% if (hasInc) { %><span class="cal-inc num">+&#8377;<%= dInc.setScale(0, RoundingMode.HALF_UP).toPlainString() %></span><% } %>
                    <% if (hasSpend) { %><span class="cal-amt num">-&#8377;<%= dAmt.setScale(0, RoundingMode.HALF_UP).toPlainString() %></span><% } %>
                </div>
            </a>
            <% } %>
        </div>
    </section>

    <section id="transactions" class="card">
        <div class="history-head">
            <div class="card-title" style="margin-bottom:0;">Transaction History</div>
            <div class="actions">
                <a href="export-csv?type=<%= esc(filterType) %>&month=<%= esc(filterMonth) %>&category=<%= esc(filterCategory) %>" class="btn-action btn-outline">Export CSV</a>
                <button type="button" class="btn-action btn-outline" onclick="window.print()">Print / PDF</button>
            </div>
        </div>

        <div class="filter-bar">
            <input type="text" id="txSearch" class="search-input" placeholder="Search transactions..." oninput="filterRows()">
            <form id="filterForm" action="dashboard" method="get" style="display:flex;gap:8px;flex-wrap:wrap;align-items:center;">
                <input type="hidden" name="type" value="<%= esc(filterType) %>">
                <select name="month" class="select-filter" onchange="this.form.submit()">
                    <option value="all" <%= "all".equals(filterMonth) ? "selected" : "" %>>All Months</option>
                    <% for (String m : availableMonths) { %>
                    <option value="<%= esc(m) %>" <%= m.equals(filterMonth) ? "selected" : "" %>><%= esc(m) %></option>
                    <% } %>
                </select>
                <select name="category" class="select-filter" onchange="this.form.submit()">
                    <option value="all" <%= "all".equals(filterCategory) ? "selected" : "" %>>All Categories</option>
                    <% for (String[] cat : categories) { %>
                    <option value="<%= esc(cat[1]) %>" <%= cat[1].equals(filterCategory) ? "selected" : "" %>><%= esc(cat[1]) %></option>
                    <% } %>
                </select>
            </form>
            <div class="filters">
                <a href="dashboard?type=all&month=<%= esc(filterMonth) %>&category=<%= esc(filterCategory) %>" class="filter-btn <%= "all".equals(filterType) ? "active" : "" %>">All</a>
                <a href="dashboard?type=income&month=<%= esc(filterMonth) %>&category=<%= esc(filterCategory) %>" class="filter-btn <%= "income".equals(filterType) ? "active" : "" %>">Income</a>
                <a href="dashboard?type=expense&month=<%= esc(filterMonth) %>&category=<%= esc(filterCategory) %>" class="filter-btn <%= "expense".equals(filterType) ? "active" : "" %>">Expenses</a>
            </div>
            <% if (!filterDate.isEmpty()) { %>
            <a href="dashboard?type=<%= esc(filterType) %>&month=<%= esc(filterMonth) %>&category=<%= esc(filterCategory) %>&calMonth=<%= esc(calendarMonth) %>#transactions" class="date-chip">Date: <%= esc(filterDate) %> (&#8377;<%= selectedDateTotal.toPlainString() %>) &#10005;</a>
            <% } %>
        </div>

        <% if (transactions.isEmpty()) { %>
        <div class="empty">No matching transactions found.</div>
        <% } else { %>
        <div style="overflow-x:auto;">
            <table>
                <thead>
                <tr>
                    <th>Date</th>
                    <th>Type</th>
                    <th>Category / Source</th>
                    <th>Description</th>
                    <th>Amount</th>
                    <th>Action</th>
                </tr>
                </thead>
                <tbody id="txBody">
                <% for (Object txObj : transactions) {
                    Map<String, String> tx = (Map<String, String>) txObj;
                    boolean isInc = "income".equals(tx.get("type"));
                %>
                <tr>
                    <td class="num"><%= esc(tx.get("date")) %></td>
                    <td><span class="badge <%= isInc ? "badge-income" : "badge-expense" %>"><%= isInc ? "Income" : "Expense" %></span></td>
                    <td style="font-weight:500;"><%= esc(tx.get("label")) %></td>
                    <td style="color:#64748b;"><%= esc(tx.get("description")) %></td>
                    <td class="num <%= isInc ? "amt-inc" : "amt-exp" %>"><%= isInc ? "+" : "-" %>&#8377;<%= esc(tx.get("amount")) %></td>
                    <td>
                        <form action="delete-transaction" method="post" style="display:inline;">
                            <input type="hidden" name="type" value="<%= esc(tx.get("type")) %>">
                            <input type="hidden" name="id" value="<%= esc(tx.get("id")) %>">
                            <button type="submit" class="btn-del">Delete</button>
                        </form>
                    </td>
                </tr>
                <% } %>
                </tbody>
            </table>
        </div>
        <% } %>
    </section>
</main>

<div id="incomeModal" class="modal-backdrop" onclick="if(event.target===this) closeModal('incomeModal')">
    <div class="modal">
        <div class="modal-head">
            <h3>Add Income</h3>
            <button type="button" class="btn-close" onclick="closeModal('incomeModal')">&#10005;</button>
        </div>
        <div id="incomeToast" class="saved-toast">Saved! Add your next income entry.</div>
        <form action="add-income" method="post">
            <div class="form-group">
                <label>Source</label>
                <input type="text" name="source" placeholder="e.g. Salary, Freelance, Pocket Money" required>
            </div>
            <div class="form-group">
                <label>Amount (&#8377;)</label>
                <input type="number" step="0.01" min="0.01" name="amount" placeholder="0.00" required>
            </div>
            <div class="form-group">
                <label>Description</label>
                <input type="text" name="description" placeholder="Optional note">
            </div>
            <div class="form-group">
                <label>Date</label>
                <input type="date" name="incomeDate" class="today-date" required>
            </div>
            <div class="modal-btns">
                <button type="submit" class="btn-submit submit-green">Save Income</button>
                <button type="submit" class="btn-another" onclick="sessionStorage.setItem('reopenModal','incomeModal')">Save &amp; Add Another</button>
            </div>
        </form>
    </div>
</div>

<div id="expenseModal" class="modal-backdrop" onclick="if(event.target===this) closeModal('expenseModal')">
    <div class="modal">
        <div class="modal-head">
            <h3>Add Expense</h3>
            <button type="button" class="btn-close" onclick="closeModal('expenseModal')">&#10005;</button>
        </div>
        <div id="expenseToast" class="saved-toast">Saved! Add your next expense entry.</div>
        <form action="add-expense" method="post">
            <div class="form-group">
                <label>Category</label>
                <select name="categoryId" required>
                    <% for (String[] cat : categories) { %>
                    <option value="<%= esc(cat[0]) %>"><%= esc(cat[1]) %></option>
                    <% } %>
                </select>
            </div>
            <div class="form-group">
                <label>Amount (&#8377;)</label>
                <input type="number" step="0.01" min="0.01" name="amount" placeholder="0.00" required>
            </div>
            <div class="form-group">
                <label>Description</label>
                <input type="text" name="description" placeholder="Optional note">
            </div>
            <div class="form-group">
                <label>Date</label>
                <input type="date" name="expenseDate" class="today-date" required>
            </div>
            <div class="modal-btns">
                <button type="submit" class="btn-submit submit-dark">Save Expense</button>
                <button type="submit" class="btn-another" onclick="sessionStorage.setItem('reopenModal','expenseModal')">Save &amp; Add Another</button>
            </div>
        </form>
    </div>
</div>

<div id="budgetModal" class="modal-backdrop" onclick="if(event.target===this) closeModal('budgetModal')">
    <div class="modal">
        <div class="modal-head">
            <h3>Set Monthly Budget</h3>
            <button type="button" class="btn-close" onclick="closeModal('budgetModal')">&#10005;</button>
        </div>
        <div id="budgetToast" class="saved-toast">Saved! Set your next category budget.</div>
        <form action="set-budget" method="post">
            <div class="form-group">
                <label>Category</label>
                <select name="categoryId" required>
                    <% for (String[] cat : categories) { %>
                    <option value="<%= esc(cat[0]) %>"><%= esc(cat[1]) %></option>
                    <% } %>
                </select>
            </div>
            <div class="form-group">
                <label>Monthly Limit (&#8377;)</label>
                <input type="number" step="0.01" min="1" name="monthlyLimit" placeholder="e.g. 5000" required>
            </div>
            <div class="modal-btns">
                <button type="submit" class="btn-submit submit-dark">Save Budget</button>
                <button type="submit" class="btn-another" onclick="sessionStorage.setItem('reopenModal','budgetModal')">Save &amp; Add Another</button>
            </div>
        </form>
    </div>
</div>

<script>
    document.querySelectorAll('.today-date').forEach(function (el) {
        if (!el.value) el.value = new Date().toISOString().split('T')[0];
    });
    function openModal(id) { document.getElementById(id).classList.add('open'); }
    function closeModal(id) { document.getElementById(id).classList.remove('open'); }
    document.addEventListener('keydown', function (e) {
        if (e.key === 'Escape') { closeModal('incomeModal'); closeModal('expenseModal'); closeModal('budgetModal'); }
    });
    function filterRows() {
        const q = document.getElementById('txSearch').value.toLowerCase();
        document.querySelectorAll('#txBody tr').forEach(function (row) {
            row.style.display = row.textContent.toLowerCase().includes(q) ? '' : 'none';
        });
    }
    const reopen = sessionStorage.getItem('reopenModal');
    if (reopen) {
        sessionStorage.removeItem('reopenModal');
        openModal(reopen);
        const toastMap = { incomeModal: 'incomeToast', expenseModal: 'expenseToast', budgetModal: 'budgetToast' };
        const toast = document.getElementById(toastMap[reopen]);
        if (toast) toast.style.display = 'block';
    }
    if (sessionStorage.getItem('scrollY')) {
        window.scrollTo(0, parseInt(sessionStorage.getItem('scrollY'), 10));
        sessionStorage.removeItem('scrollY');
    }
    document.querySelectorAll('form, .filter-btn').forEach(function (el) {
        el.addEventListener(el.tagName === 'FORM' ? 'submit' : 'click', function () {
            sessionStorage.setItem('scrollY', window.scrollY);
        });
    });

    <% if (!categoryTotals.isEmpty()) { %>
    new Chart(document.getElementById('categoryChart'), {
        type: 'doughnut',
        data: {
            labels: [<% int i = 0; for (String k : categoryTotals.keySet()) { %><%= i++ > 0 ? "," : "" %>"<%= esc(k) %>"<% } %>],
            datasets: [{
                data: [<% int j = 0; for (BigDecimal v : categoryTotals.values()) { %><%= j++ > 0 ? "," : "" %><%= v.toPlainString() %><% } %>],
                backgroundColor: ['#6366f1', '#10b981', '#f59e0b', '#ef4444', '#8b5cf6', '#06b6d4'],
                borderWidth: 0, hoverOffset: 6
            }]
        },
        options: { responsive: true, maintainAspectRatio: false, cutout: '72%', plugins: { legend: { display: false } } }
    });
    <% } %>

    new Chart(document.getElementById('monthlyChart'), {
        type: 'bar',
        data: {
            labels: [<% int m1 = 0; for (String k : last6Months.keySet()) { %><%= m1++ > 0 ? "," : "" %>"<%= esc(monthLabels.get(k)) %>"<% } %>],
            datasets: [
                {
                    label: 'Income',
                    data: [<% int m2 = 0; for (BigDecimal[] p : last6Months.values()) { %><%= m2++ > 0 ? "," : "" %><%= p[0].toPlainString() %><% } %>],
                    backgroundColor: '#10b981', borderRadius: 5
                },
                {
                    label: 'Expenses',
                    data: [<% int m3 = 0; for (BigDecimal[] p : last6Months.values()) { %><%= m3++ > 0 ? "," : "" %><%= p[1].toPlainString() %><% } %>],
                    backgroundColor: '#ef4444', borderRadius: 5
                },
                {
                    label: 'Net Savings',
                    data: [<% int m4 = 0; for (BigDecimal[] p : last6Months.values()) { %><%= m4++ > 0 ? "," : "" %><%= p[0].subtract(p[1]).toPlainString() %><% } %>],
                    backgroundColor: '#3b82f6', borderRadius: 5
                }
            ]
        },
        options: {
            responsive: true, maintainAspectRatio: false,
            interaction: { mode: 'index', intersect: false },
            plugins: {
                legend: { position: 'bottom', labels: { usePointStyle: true, padding: 14, font: { family: 'Inter', size: 12 } } },
                tooltip: {
                    callbacks: {
                        label: function (ctx) {
                            return ' ' + ctx.dataset.label + ': ₹' + Number(ctx.parsed.y).toLocaleString('en-IN', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
                        }
                    }
                }
            },
            scales: {
                y: {
                    title: { display: true, text: 'Amount (₹)', font: { family: 'Inter', size: 11, weight: '600' }, color: '#64748b' },
                    grid: { color: function (ctx) { return ctx.tick.value === 0 ? '#94a3b8' : '#f1f5f9'; } },
                    border: { display: false }
                },
                x: {
                    title: { display: true, text: 'Month (Last 6 Months)', font: { family: 'Inter', size: 11, weight: '600' }, color: '#64748b' },
                    grid: { display: false },
                    border: { display: false }
                }
            }
        }
    });
</script>
</body>
</html>
