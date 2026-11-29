
package com.expensetracker;

import java.io.IOException;
import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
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
        if (filterType == null || filterType.isEmpty()) {
            filterType = "all";
        }

        BigDecimal totalIncome = BigDecimal.ZERO;
        BigDecimal totalExpense = BigDecimal.ZERO;
        List<String[]> categories = new ArrayList<>();
        Map<String, BigDecimal> categoryTotals = new LinkedHashMap<>();
        List> transactions = new ArrayList<>();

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
                        if (!"all".equals(filterType) && !filterType.equals(rowType)) {
                            continue;
                        }
                        Map<String, String> row = new HashMap<>();
                        row.put("type", rowType);
                        row.put("id", String.valueOf(rs.getInt("id")));
                        row.put("label", rs.getString("label"));
                        row.put("description", rs.getString("description"));
                        row.put("amount", rs.getBigDecimal("amount").toPlainString());
                        row.put("date", rs.getDate("tx_date").toString());
                        transactions.add(row);
                    }
                }
            }
        } catch (Exception e) {
            throw new ServletException("Failed to load dashboard.", e);
        }

        request.setAttribute("totalIncome", totalIncome);
        request.setAttribute("totalExpense", totalExpense);
        request.setAttribute("balance", totalIncome.subtract(totalExpense));
        request.setAttribute("categories", categories);
        request.setAttribute("categoryTotals", categoryTotals);
        request.setAttribute("transactions", transactions);
        request.setAttribute("filterType", filterType);

        request.getRequestDispatcher("dashboard.jsp").forward(request, response);
    }
}
