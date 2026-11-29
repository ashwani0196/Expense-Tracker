package com.expensetracker;

import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.TreeMap;
import java.util.TreeSet;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/dashboard")
public class DashboardServlet extends HttpServlet {
    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        HttpSession session = request.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            response.sendRedirect("login.html");
            return;
        }

        int userId = (Integer) session.getAttribute("userId");
        String filterType = request.getParameter("type");
        if (filterType == null || filterType.isEmpty()) filterType = "all";
        String filterMonth = request.getParameter("month");
        if (filterMonth == null || filterMonth.isEmpty()) filterMonth = "all";
        String filterCategory = request.getParameter("category");
        if (filterCategory == null || filterCategory.isEmpty()) filterCategory = "all";
        String filterDate = request.getParameter("date");
        if (filterDate == null) filterDate = "";

        BigDecimal totalIncome = BigDecimal.ZERO;
        BigDecimal totalExpense = BigDecimal.ZERO;
        BigDecimal thisMonthExpense = BigDecimal.ZERO;
        BigDecimal lastMonthExpense = BigDecimal.ZERO;
        List<String[]> categories = new ArrayList<>();
        Map<String, BigDecimal> categoryTotals = new LinkedHashMap<>();
        Map<Integer, BigDecimal> dailyTotals = new HashMap<>();
        Map<String, BigDecimal[]> monthlySummary = new TreeMap<>();
        List transactions = new ArrayList();
        List budgets = new ArrayList();
        Set<String> availableMonths = new TreeSet<>(Collections.reverseOrder());

        String thisMonth = YearMonth.now().toString();
        String lastMonth = YearMonth.now().minusMonths(1).toString();
        String calendarMonth = (!"all".equals(filterMonth)) ? filterMonth : thisMonth;

        try (Connection conn = DBConnection.getConnection()) {
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT COALESCE(SUM(amount), 0) FROM incomes WHERE user_id = ?")) {
                ps.setInt(1, userId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) totalIncome = rs.getBigDecimal(1);
                }
            }

            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT COALESCE(SUM(amount), 0) FROM expenses WHERE user_id = ?")) {
                ps.setInt(1, userId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) totalExpense = rs.getBigDecimal(1);
                }
            }

            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT id, category_name FROM categories ORDER BY id");
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    categories.add(new String[]{String.valueOf(rs.getInt("id")), rs.getString("category_name")});
                }
            }

            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT c.category_name, COALESCE(SUM(e.amount), 0) AS total "
                    + "FROM expenses e JOIN categories c ON e.category_id = c.id "
                    + "WHERE e.user_id = ? GROUP BY c.category_name ORDER BY total DESC")) {
                ps.setInt(1, userId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        categoryTotals.put(rs.getString("category_name"), rs.getBigDecimal("total"));
                    }
                }
            }

            String budgetSql = "SELECT c.id, c.category_name, b.monthly_limit, "
                    + "COALESCE(SUM(CASE WHEN DATE_FORMAT(e.expense_date, '%Y-%m') = ? THEN e.amount ELSE 0 END), 0) AS spent "
                    + "FROM budgets b "
                    + "JOIN categories c ON b.category_id = c.id "
                    + "LEFT JOIN expenses e ON e.category_id = c.id AND e.user_id = b.user_id "
                    + "WHERE b.user_id = ? "
                    + "GROUP BY c.id, c.category_name, b.monthly_limit "
                    + "ORDER BY c.id";
            try (PreparedStatement ps = conn.prepareStatement(budgetSql)) {
                ps.setString(1, thisMonth);
                ps.setInt(2, userId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        BigDecimal limit = rs.getBigDecimal("monthly_limit");
                        BigDecimal spent = rs.getBigDecimal("spent");
                        int pct = 0;
                        if (limit.compareTo(BigDecimal.ZERO) > 0) {
                            pct = spent.multiply(new BigDecimal("100"))
                                    .divide(limit, 0, RoundingMode.HALF_UP).intValue();
                        }
                        Map<String, String> b = new HashMap<>();
                        b.put("category", rs.getString("category_name"));
                        b.put("limit", limit.toPlainString());
                        b.put("spent", spent.toPlainString());
                        b.put("pct", String.valueOf(pct));
                        b.put("status", pct >= 100 ? "over" : (pct >= 80 ? "warn" : "ok"));
                        budgets.add(b);
                    }
                }
            }

            String txSql = "SELECT 'expense' AS type, e.id, c.category_name AS label, "
                    + "COALESCE(e.description, '') AS description, e.amount, e.expense_date AS tx_date, e.created_at "
                    + "FROM expenses e JOIN categories c ON e.category_id = c.id WHERE e.user_id = ? "
                    + "UNION ALL "
                    + "SELECT 'income' AS type, i.id, i.source AS label, "
                    + "COALESCE(i.description, '') AS description, i.amount, i.income_date AS tx_date, i.created_at "
                    + "FROM incomes i WHERE i.user_id = ? "
                    + "ORDER BY tx_date DESC, created_at DESC";
            try (PreparedStatement ps = conn.prepareStatement(txSql)) {
                ps.setInt(1, userId);
                ps.setInt(2, userId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        String rowType = rs.getString("type");
                        String label = rs.getString("label");
                        BigDecimal amt = rs.getBigDecimal("amount");
                        String dateStr = rs.getDate("tx_date").toString();
                        String ym = dateStr.substring(0, 7);
                        availableMonths.add(ym);

                        BigDecimal[] mPair = monthlySummary.computeIfAbsent(
                                ym, k -> new BigDecimal[]{BigDecimal.ZERO, BigDecimal.ZERO});
                        if ("income".equals(rowType)) {
                            mPair[0] = mPair[0].add(amt);
                        } else {
                            mPair[1] = mPair[1].add(amt);
                            if (ym.equals(thisMonth)) thisMonthExpense = thisMonthExpense.add(amt);
                            else if (ym.equals(lastMonth)) lastMonthExpense = lastMonthExpense.add(amt);
                            if (ym.equals(calendarMonth)) {
                                int day = Integer.parseInt(dateStr.substring(8, 10));
                                dailyTotals.put(day, dailyTotals.getOrDefault(day, BigDecimal.ZERO).add(amt));
                            }
                        }

                        if (!"all".equals(filterType) && !filterType.equals(rowType)) continue;
                        if (!"all".equals(filterMonth) && !filterMonth.equals(ym)) continue;
                        if (!"all".equals(filterCategory) && !filterCategory.equals(label)) continue;
                        if (!filterDate.isEmpty() && !filterDate.equals(dateStr)) continue;

                        Map<String, String> row = new HashMap<>();
                        row.put("type", rowType);
                        row.put("id", String.valueOf(rs.getInt("id")));
                        row.put("label", label);
                        row.put("description", rs.getString("description"));
                        row.put("amount", amt.toPlainString());
                        row.put("date", dateStr);
                        transactions.add(row);
                    }
                }
            }
        } catch (Exception e) {
            throw new ServletException("Failed to load dashboard.", e);
        }

        String topCategory = "None yet";
        int topCategoryPct = 0;
        if (!categoryTotals.isEmpty() && totalExpense.compareTo(BigDecimal.ZERO) > 0) {
            Map.Entry<String, BigDecimal> first = categoryTotals.entrySet().iterator().next();
            topCategory = first.getKey();
            topCategoryPct = first.getValue().multiply(new BigDecimal("100"))
                    .divide(totalExpense, 0, RoundingMode.HALF_UP).intValue();
        }

        int dayOfMonth = Math.max(1, LocalDate.now().getDayOfMonth());
        BigDecimal dailyAvg = thisMonthExpense.divide(new BigDecimal(dayOfMonth), 2, RoundingMode.HALF_UP);

        String monthTrend = "No prior month data";
        if (lastMonthExpense.compareTo(BigDecimal.ZERO) > 0) {
            BigDecimal diffPct = thisMonthExpense.subtract(lastMonthExpense)
                    .multiply(new BigDecimal("100"))
                    .divide(lastMonthExpense, 0, RoundingMode.HALF_UP);
            int val = diffPct.intValue();
            monthTrend = (val >= 0 ? "+" : "") + val + "% vs last month";
        } else if (thisMonthExpense.compareTo(BigDecimal.ZERO) > 0) {
            monthTrend = "First active month";
        }

        request.setAttribute("totalIncome", totalIncome);
        request.setAttribute("totalExpense", totalExpense);
        request.setAttribute("balance", totalIncome.subtract(totalExpense));
        request.setAttribute("categories", categories);
        request.setAttribute("categoryTotals", categoryTotals);
        request.setAttribute("dailyTotals", dailyTotals);
        request.setAttribute("monthlySummary", monthlySummary);
        request.setAttribute("calendarMonth", calendarMonth);
        request.setAttribute("transactions", transactions);
        request.setAttribute("budgets", budgets);
        request.setAttribute("availableMonths", new ArrayList<>(availableMonths));
        request.setAttribute("filterType", filterType);
        request.setAttribute("filterMonth", filterMonth);
        request.setAttribute("filterCategory", filterCategory);
        request.setAttribute("filterDate", filterDate);
        request.setAttribute("topCategory", topCategory);
        request.setAttribute("topCategoryPct", topCategoryPct);
        request.setAttribute("thisMonthExpense", thisMonthExpense);
        request.setAttribute("dailyAvg", dailyAvg);
        request.setAttribute("monthTrend", monthTrend);

        request.getRequestDispatcher("dashboard.jsp").forward(request, response);
    }
}
