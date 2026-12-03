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

## Installation and Setup

### Prerequisites

Install the following:

- Flutter SDK
- Dart SDK (included with Flutter)
- Android Studio
- Node.js and npm
- MySQL Server
- MySQL Workbench

### 1. Clone the Repository

```bash
git clone https://github.com/YOUR_USERNAME/expense-tracker-flutter-mysql.git

cd expense-tracker-flutter-mysql
```

Replace `YOUR_USERNAME` with your GitHub username.

### 2. Set Up the MySQL Database

1. Open MySQL Workbench.
2. Connect to your MySQL server.
3. Create the database named `expense_tracker_db`.
4. Import the SQL file available in the `database` directory.
5. Verify that the tables have been created.

### 3. Configure and Run the Backend

Navigate to the backend directory:

```bash
cd backend
```

Install the required dependencies:

```bash
npm install
```

Configure the MySQL connection settings in the backend configuration file. Keep actual database credentials private and do not commit them to GitHub.

Start the backend:

```bash
node server.js
```

The backend runs on port `3000` in the development configuration used by this project.

### 4. Set Up the Flutter Frontend

Open a separate terminal and navigate to the frontend directory:

```bash
cd frontend
```

Install Flutter dependencies:

```bash
flutter pub get
```

Make sure the backend API base URL is configured correctly for your execution environment.

For the Android emulator, the host machine's local backend is accessed using:

```text
http://10.0.2.2:3000
```

Run the application:

```bash
flutter run
```

## API and Database Integration

The Flutter frontend communicates with the Node.js backend through HTTP requests.

The backend processes incoming requests, executes database operations through mysql2, and returns responses to the frontend in JSON format.

Parameterized SQL queries are used for database operations, and bcrypt is used for password hashing and verification.

## Future Improvements

- Enhanced user authentication and authorization.
- Improved transaction filtering and reporting.
- Budget tracking and notifications.
- Additional financial analytics.
- More comprehensive input validation and error handling.
- Improved synchronization between local and remote data.

## Academic Project

Developed as a team-based academic DBMS project, demonstrating mobile application development, backend API implementation, relational database design and CRUD operations.

---

**Technologies:** Flutter · Dart · Node.js · Express.js · MySQL · REST APIs · SQL · bcrypt