package com.expensetracker;

import java.io.IOException;
import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/add-income")
public class AddIncomeServlet extends HttpServlet {
    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        HttpSession session = request.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            response.sendRedirect("login.html");
            return;
        }

        int userId = (Integer) session.getAttribute("userId");
        String source = request.getParameter("source");
        String amountStr = request.getParameter("amount");
        String description = request.getParameter("description");
        String dateStr = request.getParameter("incomeDate");

        String sql = "INSERT INTO incomes (user_id, source, amount, description, income_date) VALUES (?, ?, ?, ?, ?)";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            ps.setString(2, source != null && !source.trim().isEmpty() ? source.trim() : "Salary");
            ps.setBigDecimal(3, new BigDecimal(amountStr));
            ps.setString(4, description != null ? description.trim() : "");
            ps.setDate(5, Date.valueOf(dateStr));
            ps.executeUpdate();
            response.sendRedirect("dashboard");
        } catch (Exception e) {
            throw new ServletException("Failed to add income.", e);
        }
    }
}
