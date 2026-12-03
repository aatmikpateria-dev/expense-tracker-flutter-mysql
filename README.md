# Expense Tracker

A mobile expense management application developed using **Flutter and Dart**, with a **Node.js and Express backend** connected to a **MySQL relational database**.

The application allows users to manage income and expenses, organize transactions by category, and monitor their financial activity through dashboard summaries and visual analytics.

## Project Overview

Expense Tracker is designed to provide users with a simple interface for recording and monitoring their financial activities.

The application follows a client-server architecture in which the Flutter frontend communicates with a Node.js backend through REST API endpoints. The backend processes requests and interacts with MySQL to store and retrieve application data.

## Technologies Used

| Technology | Purpose |
|---|---|
| Flutter | Mobile application frontend |
| Dart | Frontend programming language |
| Node.js | Backend runtime environment |
| Express.js | Backend API framework |
| MySQL | Relational database |
| mysql2 | Node.js–MySQL connectivity |
| bcrypt | Password hashing and verification |
| SharedPreferences | Local application preferences |
| Hive | Local storage functionality used in the application |

## System Architecture

The application uses a three-layer architecture:

1. **Frontend – Flutter and Dart:** Provides the user interface, forms, navigation, transaction management and financial visualizations.
2. **Backend – Node.js and Express:** Handles API requests, authentication, application logic and database operations.
3. **Database – MySQL:** Stores user accounts, categories, transactions and budget records.

### Application Flow

Flutter Frontend → REST API → Node.js/Express Backend → MySQL Database

The backend returns responses to the frontend, allowing the application to display updated information and operation results.

## Features

### User Management
- User registration and login.
- Password hashing using bcrypt.
- Account-specific application access.

### Transaction Management
- Add income and expense transactions.
- Retrieve and display transaction records.
- Update existing transactions.
- Delete selected transactions.
- Organize transactions by category.

### Dashboard and Analytics
- Current balance summary.
- Total income and expense summaries.
- Category-based summaries.
- Expense distribution visualization using a pie chart.
- Monthly analytics.
- Recent transaction history.
- Transaction search functionality.

### User Interface
- Separate registration and login screens.
- Dashboard with financial summaries.
- Transaction-entry form.
- Organized cards, icons and visual components.
- Theme customization.

## Database Design

The application uses a relational MySQL database named `expense_tracker_db`.

The primary tables are:

| Table | Description |
|---|---|
| users | Stores user account information and password hashes |
| categories | Stores income and expense categories |
| transactions | Stores individual income and expense records |
| budgets | Stores budget records associated with users and categories |

### Database Relationships

- Each user can have multiple transactions.
- Each transaction is associated with a user through `user_id`.
- Each transaction is associated with a category through `category_id`.
- Budget records are associated with users and categories.

Primary keys uniquely identify records, while foreign keys establish relationships between tables.

The database structure is available in the `database` directory.

## CRUD Operations

The backend supports the four fundamental database operations:

| Operation | Description |
|---|---|
| CREATE | Inserts new transaction records |
| READ | Retrieves existing transaction records |
| UPDATE | Modifies existing transaction details |
| DELETE | Removes selected transaction records |

These operations are handled through backend API endpoints and SQL queries.

## Project Structure

```text
expense-tracker-flutter-mysql/
│
├── frontend/
│   ├── lib/
│   ├── android/
│   ├── assets/
│   ├── pubspec.yaml
│   └── pubspec.lock
│
├── backend/
│   ├── server.js
│   ├── db.js
│   ├── package.json
│   └── package-lock.json
│
├── database/
│   └── mysql.sql
│
├── screenshots/
│
├── .gitignore
