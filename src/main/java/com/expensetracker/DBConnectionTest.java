package com.expensetracker;

import java.sql.Connection;

public class DBConnectionTest {
    public static void main(String[] args) {
        try (Connection con = DBConnection.getConnection()) {
            System.out.println("Database Connected Successfully!");
            System.out.println("Database: " + con.getCatalog());
        } catch (Exception e) {
            e.printStackTrace();
        }
    }
}