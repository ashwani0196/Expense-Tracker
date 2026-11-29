package com.expensetracker;

import java.io.IOException;
import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/set-budget")
public class BudgetServlet extends HttpServlet {
    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        HttpSession session = request.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            response.sendRedirect("login.html");
            return;
        }

        int userId = (Integer) session.getAttribute("userId");
        int categoryId = Integer.parseInt(request.getParameter("categoryId"));
        BigDecimal limit = new BigDecimal(request.getParameter("monthlyLimit"));

        String sql = "INSERT INTO budgets (user_id, category_id, monthly_limit) VALUES (?, ?, ?) "
                + "ON DUPLICATE KEY UPDATE monthly_limit = VALUES(monthly_limit)";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            ps.setInt(2, categoryId);
            ps.setBigDecimal(3, limit);
            ps.executeUpdate();
            response.sendRedirect("dashboard");
        } catch (Exception e) {
            throw new ServletException("Failed to save budget.", e);
        }
    }
}
