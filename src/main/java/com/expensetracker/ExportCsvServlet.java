package com.expensetracker;

import java.io.IOException;
import java.io.PrintWriter;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/export-csv")
public class ExportCsvServlet extends HttpServlet {
    private String csvEsc(String s) {
        if (s == null) return "\"\"";
        return "\"" + s.replace("\"", "\"\"") + "\"";
    }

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
        String filterMonth = request.getParameter("month");
        String filterCat = request.getParameter("category");

        response.setContentType("text/csv; charset=UTF-8");
        response.setHeader("Content-Disposition", "attachment; filename=\"expense-tracker-report.csv\"");

        String sql = "SELECT 'Expense' AS type, c.category_name AS label, "
                + "COALESCE(e.description, '') AS description, e.amount, e.expense_date AS tx_date "
                + "FROM expenses e JOIN categories c ON e.category_id = c.id WHERE e.user_id = ? "
                + "UNION ALL "
                + "SELECT 'Income' AS type, i.source AS label, "
                + "COALESCE(i.description, '') AS description, i.amount, i.income_date AS tx_date "
                + "FROM incomes i WHERE i.user_id = ? "
                + "ORDER BY tx_date DESC";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             PrintWriter out = response.getWriter()) {
            ps.setInt(1, userId);
            ps.setInt(2, userId);
            out.println("Date,Type,Category/Source,Description,Amount");

            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    String type = rs.getString("type");
                    String label = rs.getString("label");
                    String date = rs.getDate("tx_date").toString();

                    if (filterType != null && !"all".equals(filterType) && !filterType.equalsIgnoreCase(type)) continue;
                    if (filterMonth != null && !filterMonth.isEmpty() && !date.startsWith(filterMonth)) continue;
                    if (filterCat != null && !filterCat.isEmpty() && !"all".equals(filterCat) && !filterCat.equals(label)) continue;

                    out.println(csvEsc(date) + "," + csvEsc(type) + "," + csvEsc(label) + ","
                            + csvEsc(rs.getString("description")) + "," + rs.getBigDecimal("amount").toPlainString());
                }
            }
        } catch (Exception e) {
            throw new ServletException("Failed to export CSV.", e);
        }
    }
}
