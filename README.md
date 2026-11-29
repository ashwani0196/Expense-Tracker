# Expense Tracker — Login & Registration Module

## Project Overview
A Java-based web application for user registration, login, logout, session management and secure database connectivity.

## Technologies Used
- Java
- HTML and CSS
- JSP and Servlets
- JDBC
- MySQL
- Apache Maven
- Apache Tomcat 9

## Features
- User registration
- User login and logout
- Password hashing using PBKDF2
- Session management
- MySQL database connectivity
- Prepared statements

## Requirements
- JDK 11 or newer
- Maven
- MySQL Server
- Apache Tomcat 9

## Database Design
The database `expense_tracker` contains three tables:

- `users` — Stores user information.
- `categories` — Stores expense categories.
- `expenses` — Stores expense records linked to users and categories.

## Installation and Setup

### 1. Database Setup
Execute `database.sql` in MySQL Workbench or MySQL Command Line.

### 2. Configure Database Password
In Windows PowerShell, run:

```powershell
$env:DB_PASSWORD = Read-Host "Enter MySQL password"
```

Never upload your database password to GitHub.

### 3. Build the Project

```bash
mvn clean package
```

The WAR file will be generated at:

`target/expense-tracker-1.0.war`

### 4. Deploy the Application
Copy the WAR file into the Apache Tomcat 9 `webapps` folder.

Start Tomcat from the same PowerShell environment where the database password was configured.

### 5. Run the Application

Open the following URL in your browser:

http://localhost:8080/expense-tracker-1.0/

## Testing Status
- JDBC connectivity — Successful
- Database verification — Successful
- Login — Successful
- Logout — Successful
- Tomcat deployment — Successful

## Project Status
The authentication module is working successfully. Dashboard and expense management module integration is pending.

## Security
Passwords are hashed using PBKDF2. Database credentials are kept outside the source code. Additional security measures are required before production deployment.

## Academic Project
B.Tech Computer Science and Engineering  
Galgotias University  
HCL GUVI — Project Review 2