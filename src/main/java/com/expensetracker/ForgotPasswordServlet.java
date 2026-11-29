package com.expensetracker;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;

@WebServlet("/forgot-password")
public class ForgotPasswordServlet extends HttpServlet {
    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        String email = request.getParameter("email");
        String newPassword = request.getParameter("newPassword");

        if (email == null || newPassword == null || newPassword.length() < 8) {
            response.sendRedirect("forgot-password.html?error=notfound");
            return;
        }

        String sql = "UPDATE users SET password_hash = ? WHERE email = ?";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, PasswordUtil.hash(newPassword));
            ps.setString(2, email.trim().toLowerCase());
            int updated = ps.executeUpdate();
            if (updated > 0) {
                response.sendRedirect("login.html?reset=success");
            } else {
                response.sendRedirect("forgot-password.html?error=notfound");
            }
        } catch (Exception e) {
            throw new ServletException("Failed to reset password.", e);
        }
    }
}
