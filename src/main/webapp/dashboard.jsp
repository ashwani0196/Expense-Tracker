<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ page import="java.math.BigDecimal, java.util.*" %>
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
    BigDecimal balance = (BigDecimal) request.getAttribute("balance");
    List<String[]> categories = (List<String[]>) request.getAttribute("categories");
    Map<String, BigDecimal> categoryTotals = (Map<String, BigDecimal>) request.getAttribute("categoryTotals");
    List transactions = (List) request.getAttribute("transactions");
    String filterType = (String) request.getAttribute("filterType");
    if (totalIncome == null) totalIncome = BigDecimal.ZERO;
    if (totalExpense == null) totalExpense = BigDecimal.ZERO;
    if (balance == null) balance = BigDecimal.ZERO;
    if (categories == null) categories = new ArrayList<>();
    if (categoryTotals == null) categoryTotals = new LinkedHashMap<>();
    if (transactions == null) transactions = new ArrayList<>();
    if (filterType == null) filterType = "all";
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Dashboard — Expense Tracker</title>
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <style>
        * { box-sizing: border-box; margin: 0; padding: 0; font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; }
        body { background: #f3f5f9; color: #1e293b; min-height: 100vh; }
        .navbar { background: #ffffff; padding: 16px 32px; display: flex; justify-content: space-between; align-items: center; box-shadow: 0 1px 4px rgba(0,0,0,0.06); }
        .navbar h1 { font-size: 20px; font-weight: 700; color: #0f172a; }
        .nav-right { display: flex; align-items: center; gap: 16px; }
        .nav-user { font-size: 14px; color: #475569; }
        .btn-logout { background: #ef4444; color: #fff; border: none; padding: 8px 16px; border-radius: 8px; cursor: pointer; font-weight: 600; text-decoration: none; font-size: 14px; }
        .container { max-width: 1140px; margin: 28px auto; padding: 0 20px; display: grid; gap: 24px; }
        .kpi-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(240px, 1fr)); gap: 18px; }
        .card { background: #ffffff; border-radius: 14px; padding: 22px; box-shadow: 0 2px 10px rgba(15,23,42,0.05); }
        .kpi-label { font-size: 13px; font-weight: 600; color: #64748b; text-transform: uppercase; letter-spacing: 0.5px; }
        .kpi-value { font-size: 28px; font-weight: 700; margin-top: 8px; }
        .income-color { color: #16a34a; }
        .expense-color { color: #dc2626; }
        .balance-color { color: #2563eb; }
        .two-col { display: grid; grid-template-columns: repeat(auto-fit, minmax(340px, 1fr)); gap: 20px; }
        .card h2 { font-size: 17px; margin-bottom: 16px; color: #0f172a; }
        .form-group { margin-bottom: 12px; }
        .form-group label { display: block; font-size: 13px; font-weight: 600; color: #475569; margin-bottom: 5px; }
        .form-group input, .form-group select { width: 100%; padding: 10px 12px; border: 1px solid #cbd5e1; border-radius: 8px; font-size: 14px; background: #fff; }
        .btn-primary { width: 100%; padding: 11px; border: none; border-radius: 8px; font-size: 14px; font-weight: 600; cursor: pointer; color: #fff; margin-top: 4px; }
        .btn-green { background: #16a34a; }
        .btn-blue { background: #2563eb; }
        .chart-wrap { position: relative; height: 270px; display: flex; align-items: center; justify-content: center; }
        .history-header { display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 12px; margin-bottom: 16px; }
        .filters { display: flex; gap: 8px; }
        .filter-btn { padding: 6px 14px; border-radius: 20px; text-decoration: none; font-size: 13px; font-weight: 600; border: 1px solid #cbd5e1; color: #475569; background: #fff; }
        .filter-btn.active { background: #2563eb; color: #fff; border-color: #2563eb; }
        table { width: 100%; border-collapse: collapse; }
        th, td { text-align: left; padding: 12px 10px; border-bottom: 1px solid #e2e8f0; font-size: 14px; }
        th { color: #64748b; font-size: 12px; text-transform: uppercase; }
        .badge { padding: 4px 10px; border-radius: 12px; font-size: 12px; font-weight: 600; }
        .badge-income { background: #dcfce7; color: #15803d; }
        .badge-expense { background: #fee2e2; color: #b91c1c; }
        .btn-del { background: transparent; border: 1px solid #fca5a5; color: #dc2626; padding: 4px 10px; border-radius: 6px; cursor: pointer; font-size: 12px; }
        .empty { text-align: center; color: #94a3b8; padding: 24px; font-size: 14px; }
    </style>
</head>
<body>
<nav class="navbar">
    <h1>Expense Tracker</h1>
    <div class="nav-right">
        <span class="nav-user">Hello, <strong><%= esc(userName) %></strong></span>
        <a href="logout" class="btn-logout">Logout</a>
    </div>
</nav>

<div class="container">
    <div class="kpi-grid">
        <div class="card">
            <div class="kpi-label">Total Income</div>
            <div class="kpi-value income-color">&#8377;<%= totalIncome.toPlainString() %></div>
        </div>
        <div class="card">
            <div class="kpi-label">Total Expenses</div>
            <div class="kpi-value expense-color">&#8377;<%= totalExpense.toPlainString() %></div>
        </div>
        <div class="card">
            <div class="kpi-label">Remaining Balance</div>
            <div class="kpi-value balance-color">&#8377;<%= balance.toPlainString() %></div>
        </div>
    </div>

    <div class="two-col">
        <div class="card">
            <h2>Add Income</h2>
            <form action="add-income" method="post">
                <div class="form-group">
                    <label>Source</label>
                    <input type="text" name="source" placeholder="e.g. Salary, Freelance, Allowance" required>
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
                <button type="submit" class="btn-primary btn-green">+ Add Income</button>
            </form>
        </div>

        <div class="card">
            <h2>Add Expense</h2>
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
                <button type="submit" class="btn-primary btn-blue">+ Add Expense</button>
            </form>
        </div>
    </div>

    <div class="two-col">
        <div class="card">
            <h2>Expenses by Category</h2>
            <div class="chart-wrap">
                <% if (categoryTotals.isEmpty()) { %>
                <div class="empty">Add an expense to see the category chart.</div>
                <% } else { %>
                <canvas id="categoryChart"></canvas>
                <% } %>
            </div>
        </div>
        <div class="card">
            <h2>Income vs Expenses</h2>
            <div class="chart-wrap">
                <canvas id="summaryChart"></canvas>
            </div>
        </div>
    </div>

    <div class="card">
        <div class="history-header">
            <h2 style="margin-bottom:0;">Transaction History</h2>
            <div class="filters">
                <a href="dashboard?type=all" class="filter-btn <%= "all".equals(filterType) ? "active" : "" %>">All</a>
                <a href="dashboard?type=income" class="filter-btn <%= "income".equals(filterType) ? "active" : "" %>">Income</a>
                <a href="dashboard?type=expense" class="filter-btn <%= "expense".equals(filterType) ? "active" : "" %>">Expenses</a>
            </div>
        </div>
        <% if (transactions.isEmpty()) { %>
        <div class="empty">No transactions yet. Add your first income or expense above!</div>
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
                <tbody>
                <% for (Object txObj : transactions){
                    Map<String,String>tx=(Map<String,String>)txObj;
                    boolean isInc = "income".equals(tx.get("type"));
                %>
                <tr>
                    <td><%= esc(tx.get("date")) %></td>
                    <td><span class="badge <%= isInc ? "badge-income" : "badge-expense" %>"><%= isInc ? "Income" : "Expense" %></span></td>
                    <td><%= esc(tx.get("label")) %></td>
                    <td><%= esc(tx.get("description")) %></td>
                    <td class="<%= isInc ? "income-color" : "expense-color" %>" style="font-weight:600;">
                        <%= isInc ? "+" : "-" %>&#8377;<%= esc(tx.get("amount")) %>
                    </td>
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
    </div>
</div>

<script>
    document.querySelectorAll('.today-date').forEach(function (el) {
        if (!el.value) el.value = new Date().toISOString().split('T')[0];
    });

    <% if (!categoryTotals.isEmpty()) { %>
    new Chart(document.getElementById('categoryChart'), {
        type: 'doughnut',
        data: {
            labels: [<% int i = 0; for (String k : categoryTotals.keySet()) { %><%= i++ > 0 ? "," : "" %>"<%= esc(k) %>"<% } %>],
            datasets: [{
                data: [<% int j = 0; for (BigDecimal v : categoryTotals.values()) { %><%= j++ > 0 ? "," : "" %><%= v.toPlainString() %><% } %>],
                backgroundColor: ['#2563eb', '#16a34a', '#f59e0b', '#ef4444', '#8b5cf6', '#06b6d4']
            }]
        },
        options: { responsive: true, maintainAspectRatio: false }
    });
    <% } %>

    new Chart(document.getElementById('summaryChart'), {
        type: 'bar',
        data: {
            labels: ['Income', 'Expenses'],
            datasets: [{
                label: 'Amount (INR)',
                data: [<%= totalIncome.toPlainString() %>, <%= totalExpense.toPlainString() %>],
                backgroundColor: ['#16a34a', '#dc2626'],
                borderRadius: 8
            }]
        },
        options: { responsive: true, maintainAspectRatio: false, plugins: { legend: { display: false } } }
    });
if (sessionStorage.getItem('scrollY')) {
        window.scrollTo(0, parseInt(sessionStorage.getItem('scrollY'), 10));
        sessionStorage.removeItem('scrollY');
    }
    document.querySelectorAll('form, .filter-btn').forEach(function (el) {
        el.addEventListener(el.tagName === 'FORM' ? 'submit' : 'click', function () {
            sessionStorage.setItem('scrollY', window.scrollY);
        });
    });
</script>
</body>
</html>
