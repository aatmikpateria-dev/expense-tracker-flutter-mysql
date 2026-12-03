
require('dotenv').config();

const express = require('express');
const cors = require('cors');
const bcrypt = require('bcrypt');
const pool = require('./db');

const app = express();

app.use(cors());
app.use(express.json());

app.get('/', (req, res) => {
  res.json({ message: 'Expense Tracker API is running' });
});

app.get('/api/health', async (req, res) => {
  try {
    const [rows] = await pool.execute(
      'SELECT DATABASE() AS database_name, NOW() AS server_time'
    );

    res.json({
      status: 'connected',
      database: rows[0].database_name,
      serverTime: rows[0].server_time,
    });
  } catch (error) {
    console.error(error.message);
    res.status(500).json({ message: 'Could not connect to database' });
  }
});

// REGISTER OR FIND USER

const PASSWORD_ROUNDS = 10;

// REGISTER USER
app.post('/api/users/register', async (req, res) => {
  try {
    const username =
      typeof req.body.username === 'string'
        ? req.body.username.trim()
        : '';

    const password = req.body.password;

    if (!username || username.length > 80) {
      return res.status(400).json({
        message: 'Username must contain 1 to 80 characters',
      });
    }

    if (
      typeof password !== 'string' ||
      password.length < 8 ||
      password.length > 72
    ) {
      return res.status(400).json({
        message: 'Password must contain 8 to 72 characters',
      });
    }

    const [existing] = await pool.execute(
      'SELECT user_id FROM users WHERE username = ?',
      [username]
    );

    if (existing.length > 0) {
      return res.status(409).json({
        message: 'Username already exists. Please log in.',
      });
    }

    const passwordHash = await bcrypt.hash(
      password,
      PASSWORD_ROUNDS
    );

    const [result] = await pool.execute(
      'INSERT INTO users (username, password_hash) VALUES (?, ?)',
      [username, passwordHash]
    );

    const [users] = await pool.execute(
      'SELECT user_id, username, created_at FROM users WHERE user_id = ?',
      [result.insertId]
    );

    return res.status(201).json({
      message: 'User registered successfully',
      user: users[0],
    });
  } catch (error) {
    console.error('Registration failed:', error.message);

    if (error.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({
        message: 'Username already exists. Please log in.',
      });
    }

    return res.status(500).json({
      message: 'Could not register user',
    });
  }
});

// LOGIN USER
app.post('/api/users/login', async (req, res) => {
  try {
    const username =
      typeof req.body.username === 'string'
        ? req.body.username.trim()
        : '';

    const password = req.body.password;

    if (
      !username ||
      typeof password !== 'string' ||
      password.length === 0 ||
      password.length > 72
    ) {
      return res.status(400).json({
        message: 'Enter a valid username and password',
      });
    }

    const [users] = await pool.execute(
      'SELECT user_id, username, password_hash, created_at FROM users WHERE username = ?',
      [username]
    );

    if (
      users.length === 0 ||
      !users[0].password_hash
    ) {
      return res.status(401).json({
        message: 'Invalid username or password',
      });
    }

    const passwordMatches = await bcrypt.compare(
      password,
      users[0].password_hash
    );

    if (!passwordMatches) {
      return res.status(401).json({
        message: 'Invalid username or password',
      });
    }

    const { user_id, username: loggedInUsername, created_at } =
      users[0];

    return res.json({
      message: 'Login successful',
      user: {
        user_id,
        username: loggedInUsername,
        created_at,
      },
    });
  } catch (error) {
    console.error('Login failed:', error.message);

    return res.status(500).json({
      message: 'Could not log in',
    });
  }
});

// VIEW USERS
app.get('/api/users', async (req, res) => {
  try {
    const [users] = await pool.execute(
      'SELECT user_id, username, created_at FROM users ORDER BY user_id'
    );

    res.json({ users });
  } catch (error) {
    console.error(error.message);
    res.status(500).json({ message: 'Could not retrieve users' });
  }
});

// VALIDATE USER AND CATEGORY
async function validateTransaction(userId, categoryId, type) {
  if (
    !Number.isSafeInteger(userId) ||
    userId < 1 ||
    !Number.isSafeInteger(categoryId) ||
    categoryId < 1 ||
    !['INCOME', 'EXPENSE'].includes(type)
  ) {
    return false;
  }

  const [users] = await pool.execute(
    'SELECT user_id FROM users WHERE user_id = ?',
    [userId]
  );

  const [categories] = await pool.execute(
    'SELECT category_id FROM categories WHERE category_id = ? AND category_type = ?',
    [categoryId, type]
  );

  return users.length > 0 && categories.length > 0;
}
// GET CATEGORIES
app.get('/api/categories', async (req, res) => {
  try {
    const [categories] = await pool.execute(
      `SELECT category_id, name, category_type
       FROM categories
       ORDER BY name`
    );

    res.json({ categories });
  } catch (error) {
    console.error('Get categories failed:', error.message);
    res.status(500).json({ message: 'Could not retrieve categories' });
  }
});
// CREATE TRANSACTION — INSERT
app.post('/api/transactions', async (req, res) => {
  try {
    const {
      user_id,
      category_id,
      title,
      amount,
      transaction_type,
      transaction_date,
      notes = null,
    } = req.body;

    const userId = Number(user_id);
    const categoryId = Number(category_id);
    const numericAmount = Number(amount);

    if (
      !Number.isSafeInteger(userId) ||
      !Number.isSafeInteger(categoryId) ||
      typeof title !== 'string' ||
      !title.trim() ||
      title.trim().length > 120 ||
      !Number.isFinite(numericAmount) ||
      numericAmount <= 0 ||
      !['INCOME', 'EXPENSE'].includes(transaction_type) ||
      typeof transaction_date !== 'string' ||
      !/^\d{4}-\d{2}-\d{2}$/.test(transaction_date) ||
      (notes !== null && typeof notes !== 'string')
    ) {
      return res.status(400).json({
        message: 'Invalid transaction data',
      });
    }

    const date = new Date(`${transaction_date}T00:00:00Z`);

    if (
      Number.isNaN(date.getTime()) ||
      date.toISOString().slice(0, 10) !== transaction_date
    ) {
      return res.status(400).json({ message: 'Invalid transaction date' });
    }

    const valid = await validateTransaction(
      userId,
      categoryId,
      transaction_type
    );

    if (!valid) {
      return res.status(400).json({
        message: 'User or matching category does not exist',
      });
    }

    const [result] = await pool.execute(
      `INSERT INTO transactions
       (user_id, category_id, title, amount, transaction_type, transaction_date, notes)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [
        userId,
        categoryId,
        title.trim(),
        numericAmount,
        transaction_type,
        transaction_date,
        notes,
      ]
    );

    const [rows] = await pool.execute(
      `SELECT t.*, c.name AS category_name
       FROM transactions t
       JOIN categories c ON t.category_id = c.category_id
       WHERE t.transaction_id = ? AND t.user_id = ?`,
      [result.insertId, userId]
    );

    res.status(201).json({
      message: 'Transaction created successfully',
      transaction: rows[0],
    });
  } catch (error) {
    console.error('Create transaction failed:', error.message);
    res.status(500).json({ message: 'Could not create transaction' });
  }
});

// READ TRANSACTIONS — SELECT
app.get('/api/transactions', async (req, res) => {
  try {
    const userId = Number(req.query.user_id);

    if (!Number.isSafeInteger(userId) || userId < 1) {
      return res.status(400).json({
        message: 'Provide a valid user_id query parameter',
      });
    }

    const [rows] = await pool.execute(
      `SELECT t.transaction_id, t.user_id, t.category_id,
              t.title, t.amount, t.transaction_type,
              t.transaction_date, t.notes, t.created_at,
              c.name AS category_name
       FROM transactions t
       JOIN categories c ON t.category_id = c.category_id
       WHERE t.user_id = ?
       ORDER BY t.transaction_date DESC, t.transaction_id DESC`,
      [userId]
    );

    res.json({ transactions: rows });
  } catch (error) {
    console.error('Read transactions failed:', error.message);
    res.status(500).json({ message: 'Could not retrieve transactions' });
  }
});

// UPDATE TRANSACTION
app.put('/api/transactions/:id', async (req, res) => {
  try {
    const transactionId = Number(req.params.id);
    const {
      user_id,
      category_id,
      title,
      amount,
      transaction_type,
      transaction_date,
      notes = null,
    } = req.body;

    const userId = Number(user_id);
    const categoryId = Number(category_id);
    const numericAmount = Number(amount);

    if (
      !Number.isSafeInteger(transactionId) ||
      transactionId < 1 ||
      !Number.isSafeInteger(userId) ||
      !Number.isSafeInteger(categoryId) ||
      typeof title !== 'string' ||
      !title.trim() ||
      title.trim().length > 120 ||
      !Number.isFinite(numericAmount) ||
      numericAmount <= 0 ||
      !['INCOME', 'EXPENSE'].includes(transaction_type) ||
      typeof transaction_date !== 'string' ||
      !/^\d{4}-\d{2}-\d{2}$/.test(transaction_date) ||
      (notes !== null && typeof notes !== 'string')
    ) {
      return res.status(400).json({
        message: 'Invalid transaction data',
      });
    }

    const date = new Date(`${transaction_date}T00:00:00Z`);

    if (
      Number.isNaN(date.getTime()) ||
      date.toISOString().slice(0, 10) !== transaction_date
    ) {
      return res.status(400).json({ message: 'Invalid transaction date' });
    }

    const valid = await validateTransaction(
      userId,
      categoryId,
      transaction_type
    );

    if (!valid) {
      return res.status(400).json({
        message: 'User or matching category does not exist',
      });
    }

    const [result] = await pool.execute(
      `UPDATE transactions
       SET category_id = ?, title = ?, amount = ?,
           transaction_type = ?, transaction_date = ?, notes = ?
       WHERE transaction_id = ? AND user_id = ?`,
      [
        categoryId,
        title.trim(),
        numericAmount,
        transaction_type,
        transaction_date,
        notes,
        transactionId,
        userId,
      ]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        message: 'Transaction not found for this user',
      });
    }

    const [rows] = await pool.execute(
      `SELECT t.*, c.name AS category_name
       FROM transactions t
       JOIN categories c ON t.category_id = c.category_id
       WHERE t.transaction_id = ? AND t.user_id = ?`,
      [transactionId, userId]
    );

    res.json({
      message: 'Transaction updated successfully',
      transaction: rows[0],
    });
  } catch (error) {
    console.error('Update transaction failed:', error.message);
    res.status(500).json({ message: 'Could not update transaction' });
  }
});

// DELETE TRANSACTION
app.delete('/api/transactions/:id', async (req, res) => {
  try {
    const transactionId = Number(req.params.id);
    const userId = Number(req.query.user_id);

    if (
      !Number.isSafeInteger(transactionId) ||
      transactionId < 1 ||
      !Number.isSafeInteger(userId) ||
      userId < 1
    ) {
      return res.status(400).json({
        message: 'Provide valid transaction and user IDs',
      });
    }

    const [result] = await pool.execute(
      'DELETE FROM transactions WHERE transaction_id = ? AND user_id = ?',
      [transactionId, userId]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        message: 'Transaction not found for this user',
      });
    }

    res.json({ message: 'Transaction deleted successfully' });
  } catch (error) {
    console.error('Delete transaction failed:', error.message);
    res.status(500).json({ message: 'Could not delete transaction' });
  }
});

const port = Number(process.env.PORT || 3000);

app.listen(port, '0.0.0.0', () => {
  console.log(`Expense Tracker API listening on port ${port}`);
});
