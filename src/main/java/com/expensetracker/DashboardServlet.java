package com.expensetracker;

import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.time.LocalDate;
import java.time.YearMonth;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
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
        String calMonthParam = request.getParameter("calMonth");

        YearMonth nowYm = YearMonth.now();
        String thisMonth = nowYm.toString();
        String lastMonth = nowYm.minusMonths(1).toString();

        YearMonth calYm = nowYm;
        if (calMonthParam != null && !calMonthParam.isEmpty()) {
            try { calYm = YearMonth.parse(calMonthParam); } catch (Exception ignored) {}
        } else if (!"all".equals(filterMonth)) {
            try { calYm = YearMonth.parse(filterMonth); } catch (Exception ignored) {}
        }
        String calendarMonth = calYm.toString();
        String prevCalMonth = calYm.minusMonths(1).toString();
        String nextCalMonth = calYm.plusMonths(1).toString();
        String calendarMonthLabel = calYm.format(DateTimeFormatter.ofPattern("MMMM yyyy", Locale.ENGLISH));

        Map<String, BigDecimal[]> last6Months = new LinkedHashMap<>();
        DateTimeFormatter shortFmt = DateTimeFormatter.ofPattern("MMM yyyy", Locale.ENGLISH);
        Map<String, String> monthLabels = new LinkedHashMap<>();
        for (int i = 5; i >= 0; i--) {
            YearMonth ym = nowYm.minusMonths(i);
            String key = ym.toString();
            last6Months.put(key, new BigDecimal[]{BigDecimal.ZERO, BigDecimal.ZERO});
            monthLabels.put(key, ym.format(shortFmt));
        }

        BigDecimal totalIncome = BigDecimal.ZERO;
        BigDecimal totalExpense = BigDecimal.ZERO;
        BigDecimal breakdownExpense = BigDecimal.ZERO;
        BigDecimal thisMonthExpense = BigDecimal.ZERO;
        BigDecimal lastMonthExpense = BigDecimal.ZERO;
        BigDecimal selectedDateTotal = BigDecimal.ZERO;
        BigDecimal maxDailySpend = BigDecimal.ZERO;
        List<String[]> categories = new ArrayList<>();
        Map<String, BigDecimal> categoryTotals = new LinkedHashMap<>();
        Map<Integer, BigDecimal> dailyTotals = new HashMap<>();
        Map<Integer, BigDecimal> dailyIncomeTotals = new HashMap<>();
        Map<Integer, Integer> dailyCounts = new HashMap<>();
        List transactions = new ArrayList();
        List budgets = new ArrayList();
        Set<String> availableMonths = new TreeSet<>(Collections.reverseOrder());

        try (Connection conn = DBConnection.getConnection()) {
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT id, category_name FROM categories ORDER BY id");
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    categories.add(new String[]{String.valueOf(rs.getInt("id")), rs.getString("category_name")});
                }
            }

            String catSql = "all".equals(filterMonth)
                    ? "SELECT c.category_name, COALESCE(SUM(e.amount), 0) AS total "
                      + "FROM expenses e JOIN categories c ON e.category_id = c.id "
                      + "WHERE e.user_id = ? GROUP BY c.category_name ORDER BY total DESC"
                    : "SELECT c.category_name, COALESCE(SUM(e.amount), 0) AS total "
                      + "FROM expenses e JOIN categories c ON e.category_id = c.id "
                      + "WHERE e.user_id = ? AND DATE_FORMAT(e.expense_date, '%Y-%m') = ? "
                      + "GROUP BY c.category_name ORDER BY total DESC";
            try (PreparedStatement ps = conn.prepareStatement(catSql)) {
                ps.setInt(1, userId);
                if (!"all".equals(filterMonth)) ps.setString(2, filterMonth);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        BigDecimal val = rs.getBigDecimal("total");
                        categoryTotals.put(rs.getString("category_name"), val);
                        breakdownExpense = breakdownExpense.add(val);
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

                        BigDecimal[] mPair = last6Months.get(ym);
                        if ("income".equals(rowType)) {
                            totalIncome = totalIncome.add(amt);
                            if (mPair != null) mPair[0] = mPair[0].add(amt);
                            if (ym.equals(calendarMonth)) {
                                int day = Integer.parseInt(dateStr.substring(8, 10));
                                dailyIncomeTotals.put(day, dailyIncomeTotals.getOrDefault(day, BigDecimal.ZERO).add(amt));
                                dailyCounts.put(day, dailyCounts.getOrDefault(day, 0) + 1);
                            }
                        } else {
                            totalExpense = totalExpense.add(amt);
                            if (mPair != null) mPair[1] = mPair[1].add(amt);
                            if (ym.equals(thisMonth)) thisMonthExpense = thisMonthExpense.add(amt);
                            else if (ym.equals(lastMonth)) lastMonthExpense = lastMonthExpense.add(amt);
                            if (ym.equals(calendarMonth)) {
                                int day = Integer.parseInt(dateStr.substring(8, 10));
                                BigDecimal newDayTotal = dailyTotals.getOrDefault(day, BigDecimal.ZERO).add(amt);
                                dailyTotals.put(day, newDayTotal);
                                dailyCounts.put(day, dailyCounts.getOrDefault(day, 0) + 1);
                                if (newDayTotal.compareTo(maxDailySpend) > 0) maxDailySpend = newDayTotal;
                            }
                            if (!filterDate.isEmpty() && filterDate.equals(dateStr)) {
                                selectedDateTotal = selectedDateTotal.add(amt);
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
        if (!categoryTotals.isEmpty() && breakdownExpense.compareTo(BigDecimal.ZERO) > 0) {
            Map.Entry<String, BigDecimal> first = categoryTotals.entrySet().iterator().next();
            topCategory = first.getKey();
            topCategoryPct = first.getValue().multiply(new BigDecimal("100"))
                    .divide(breakdownExpense, 0, RoundingMode.HALF_UP).intValue();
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
        request.setAttribute("breakdownExpense", breakdownExpense);
        request.setAttribute("balance", totalIncome.subtract(totalExpense));
        request.setAttribute("categories", categories);
        request.setAttribute("categoryTotals", categoryTotals);
        request.setAttribute("dailyTotals", dailyTotals);
        request.setAttribute("dailyIncomeTotals", dailyIncomeTotals);
        request.setAttribute("dailyCounts", dailyCounts);
        request.setAttribute("maxDailySpend", maxDailySpend);
        request.setAttribute("selectedDateTotal", selectedDateTotal);
        request.setAttribute("last6Months", last6Months);
        request.setAttribute("monthLabels", monthLabels);
        request.setAttribute("calendarMonth", calendarMonth);
        request.setAttribute("prevCalMonth", prevCalMonth);
        request.setAttribute("nextCalMonth", nextCalMonth);
        request.setAttribute("calendarMonthLabel", calendarMonthLabel);
        request.setAttribute("todayDate", LocalDate.now().toString());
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
