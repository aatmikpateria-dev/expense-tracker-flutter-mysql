import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'login_screen.dart';
import '../models/transaction_model.dart';
import '../services/api_service.dart';
import '../services/hive_service.dart';
import '../services/prefs_service.dart';
import 'add_transaction_screen.dart';
import '../services/backend_api_service.dart';

class HomeScreen extends StatefulWidget {
  final String userName;
  final bool isDarkMode;
  final Future<void> Function() onToggleTheme;

  const HomeScreen({
    super.key,
    required this.userName,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<TransactionModel> _transactions = [];
  String _searchQuery = '';
  bool _isLoadingApi = false;

  final List<Color> _chartColors = const [
    Colors.indigo,
    Colors.deepPurple,
    Colors.teal,
    Colors.orange,
    Colors.pink,
    Colors.blue,
    Colors.green,
    Colors.red,
  ];

  Color get _cardColor => Theme.of(context).cardColor;

  Color get _mutedColor => Theme.of(context).colorScheme.onSurfaceVariant;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  bool _isLoadingTransactions = false;

  Future<void> _loadTransactions() async {
    if (!mounted || _isLoadingTransactions) return;

    setState(() {
      _isLoadingTransactions = true;
    });

    try {
      final userId = await PrefsService.getBackendUserId();

      if (userId == null) {
        throw Exception('No backend user ID found. Please register again.');
      }

      final rows = await BackendApiService.getTransactions(userId);

      final loadedTransactions = rows.map((row) {
        final type = row['transaction_type'].toString().toUpperCase();

        return TransactionModel(
          id: row['transaction_id'].toString(),
          title: row['title']?.toString() ?? '',
          amount: double.parse(row['amount'].toString()),
          category: row['category_name']?.toString() ?? 'Other',
          type: type == 'INCOME' ? 'Income' : 'Expense',
          date: DateTime.parse(
            row['transaction_date'].toString().substring(0, 10),
          ),
        );
      }).toList();

      if (!mounted) return;

      setState(() {
        _transactions = loadedTransactions;
      });
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load MySQL transactions: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingTransactions = false;
        });
      }
    }
  }

  List<TransactionModel> get _filteredTransactions {
    if (_searchQuery.trim().isEmpty) return _transactions;

    final query = _searchQuery.trim().toLowerCase();

    return _transactions.where((transaction) {
      return transaction.title.toLowerCase().contains(query) ||
          transaction.category.toLowerCase().contains(query) ||
          transaction.type.toLowerCase().contains(query);
    }).toList();
  }

  double get _totalIncome => _transactions
      .where((transaction) => transaction.type == 'Income')
      .fold(0.0, (sum, transaction) => sum + transaction.amount);

  double get _totalExpense => _transactions
      .where((transaction) => transaction.type == 'Expense')
      .fold(0.0, (sum, transaction) => sum + transaction.amount);

  double get _balance => _totalIncome - _totalExpense;

  Map<String, double> get _categoryTotals {
    final Map<String, double> totals = {};

    for (final transaction in _transactions) {
      if (transaction.type != 'Expense') continue;

      totals[transaction.category] =
          (totals[transaction.category] ?? 0) + transaction.amount;
    }

    return totals;
  }

  List<TransactionModel> get _monthlyTransactions {
    final now = DateTime.now();

    return _transactions.where((transaction) {
      return transaction.date.year == now.year &&
          transaction.date.month == now.month;
    }).toList();
  }

  double get _monthlyIncome => _monthlyTransactions
      .where((transaction) => transaction.type == 'Income')
      .fold(0.0, (sum, transaction) => sum + transaction.amount);

  double get _monthlyExpense => _monthlyTransactions
      .where((transaction) => transaction.type == 'Expense')
      .fold(0.0, (sum, transaction) => sum + transaction.amount);


  Future<void> _deleteTransaction(String id) async {
    try {
      final userId = await PrefsService.getBackendUserId();

      if (userId == null) {
        throw Exception('User ID missing. Please register again.');
      }

      final transactionId = int.tryParse(id);

      if (transactionId == null) {
        throw Exception('Invalid transaction ID.');
      }

      await BackendApiService.deleteTransaction(
        transactionId: transactionId,
        userId: userId,
      );

      await _loadTransactions();

      if (!mounted) return;
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete transaction: $error')),
      );

      await _loadTransactions();
    }
  }


  Future<void> _importTransactions() async {
    if (_isLoadingApi) return;

    setState(() => _isLoadingApi = true);

    try {
      final apiTransactions = await ApiService.getTransactions();

      for (final transaction in apiTransactions) {
        await HiveService.addTransaction(transaction);
      }

      _loadTransactions();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${apiTransactions.length} demo transactions imported.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not import transactions: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoadingApi = false);
      }
    }
  }

  Future<void> _addTransaction() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const AddTransactionScreen(),
      ),
    );

    if (result == true) _loadTransactions();
  }


  Future<void> _logout() async {
    await PrefsService.logout();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
          (route) => false,
    );
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'Your saved transactions will remain on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) await _logout();
  }

  String _formatAmount(double amount) => '₹${amount.toStringAsFixed(2)}';

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Food':
        return Icons.restaurant;
      case 'Transport':
        return Icons.directions_car;
      case 'Shopping':
        return Icons.shopping_bag;
      case 'Bills':
        return Icons.receipt_long;
      case 'Entertainment':
        return Icons.movie;
      case 'Salary':
        return Icons.work;
      case 'Health':
        return Icons.health_and_safety;
      case 'Education':
        return Icons.school;
      default:
        return Icons.category;
    }
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.bold,
      ),
    );
  }

  BoxDecoration _cardDecoration({double radius = 18}) {
    return BoxDecoration(
      color: _cardColor,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(widget.isDarkMode ? 0.12 : 0.045),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required double amount,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: color.withOpacity(0.14),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(color: _mutedColor, fontSize: 13),
            ),
            const SizedBox(height: 4),
            FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text(
                _formatAmount(amount),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.indigo, Colors.deepPurple],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.indigo.withOpacity(0.22),
            blurRadius: 15,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Total Balance',
            style: TextStyle(color: Colors.white70, fontSize: 15),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _formatAmount(_balance),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Icon(
                Icons.arrow_downward_rounded,
                color: Colors.greenAccent,
                size: 18,
              ),
              const SizedBox(width: 5),
              const Text('Income', style: TextStyle(color: Colors.white70)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _formatAmount(_totalIncome),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_upward_rounded,
                color: Colors.redAccent,
                size: 18,
              ),
              const SizedBox(width: 5),
              const Text('Expense', style: TextStyle(color: Colors.white70)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _formatAmount(_totalExpense),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySummary() {
    final categories = _categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (categories.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: _cardDecoration(),
        child: Text(
          'No expense categories yet.',
          style: TextStyle(color: _mutedColor),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        children: categories.map((entry) {
          final percentage =
          _totalExpense == 0 ? 0.0 : entry.value / _totalExpense;

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.indigo.withOpacity(0.12),
                  child: Icon(
                    _categoryIcon(entry.key),
                    size: 20,
                    color: Colors.indigo,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.key,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: percentage.clamp(0.0, 1.0),
                        minHeight: 5,
                        borderRadius: BorderRadius.circular(10),
                        color: Colors.indigo,
                        backgroundColor:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatAmount(entry.value),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${(percentage * 100).toStringAsFixed(1)}%',
                      style: TextStyle(fontSize: 11, color: _mutedColor),
                    ),
                  ],
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildPieChart() {
    final categories = _categoryTotals.entries.toList();

    if (categories.isEmpty) {
      return Container(
        height: 220,
        width: double.infinity,
        decoration: _cardDecoration(),
        child: Center(
          child: Text(
            'Add expenses to see the chart.',
            style: TextStyle(color: _mutedColor),
          ),
        ),
      );
    }

    final sections = <PieChartSectionData>[];

    for (int i = 0; i < categories.length; i++) {
      final entry = categories[i];

      sections.add(
        PieChartSectionData(
          value: entry.value,
          color: _chartColors[i % _chartColors.length],
          title: entry.value.toStringAsFixed(0),
          radius: 70,
          titleStyle: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    return Container(
      height: 280,
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: PieChart(
        PieChartData(
          sections: sections,
          centerSpaceRadius: 42,
          sectionsSpace: 3,
        ),
      ),
    );
  }

  Widget _analyticsItem(
      String title,
      double amount,
      Color color,
      IconData icon,
      ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 12, color: _mutedColor),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _formatAmount(amount),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyAnalytics() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This Month',
            style: TextStyle(color: _mutedColor, fontSize: 13),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _analyticsItem(
                  'Income',
                  _monthlyIncome,
                  Colors.green,
                  Icons.trending_up,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _analyticsItem(
                  'Expenses',
                  _monthlyExpense,
                  Colors.red,
                  Icons.trending_down,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(TransactionModel transaction) {
    final isIncome = transaction.type == 'Income';
    final amountColor = isIncome ? Colors.green : Colors.red;

    return Dismissible(
      key: ValueKey(transaction.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.only(right: 20),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => _deleteTransaction(transaction.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: _cardDecoration(radius: 16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 23,
              backgroundColor: amountColor.withOpacity(0.12),
              child: Icon(
                _categoryIcon(transaction.category),
                color: amountColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${transaction.category} • ${_formatDate(transaction.date)}',
                    style: TextStyle(color: _mutedColor, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '${isIncome ? '+' : '-'}${_formatAmount(transaction.amount)}',
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: amountColor,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Edit transaction',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddTransactionScreen(
                      transaction: transaction,
                    ),
                  ),
                );

                if (result == true) {
                  await _loadTransactions();
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTransactions() {
    final transactions = [..._filteredTransactions]
      ..sort((a, b) => b.date.compareTo(a.date));

    if (transactions.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
        decoration: _cardDecoration(),
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 50,
              color: _mutedColor,
            ),
            const SizedBox(height: 12),
            const Text(
              'No Transactions Yet',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              _searchQuery.isEmpty
                  ? 'Add your first transaction using the + button.'
                  : 'No transactions match your search.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _mutedColor),
            ),
          ],
        ),
      );
    }

    return Column(
      children: transactions.map(_buildTransactionTile).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Expense Tracker',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              'Welcome, ${widget.userName}',
              style: TextStyle(fontSize: 12, color: _mutedColor),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: widget.isDarkMode ? 'Switch to light mode' : 'Switch to dark mode',
            onPressed: () => widget.onToggleTheme(),
            icon: Icon(
              widget.isDarkMode
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Account options',
            onSelected: (value) {
              if (value == 'logout') _confirmLogout();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout),
                    SizedBox(width: 10),
                    Text('Log out'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadTransactions(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBalanceCard(),
              const SizedBox(height: 16),
              Row(
                children: [
                  _buildSummaryCard(
                    title: 'Income',
                    amount: _totalIncome,
                    icon: Icons.arrow_downward,
                    color: Colors.green,
                  ),
                  const SizedBox(width: 12),
                  _buildSummaryCard(
                    title: 'Expenses',
                    amount: _totalExpense,
                    icon: Icons.arrow_upward,
                    color: Colors.red,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _sectionTitle('Category Summary'),
              const SizedBox(height: 12),
              _buildCategorySummary(),
              const SizedBox(height: 24),
              _sectionTitle('Expense Distribution'),
              const SizedBox(height: 12),
              _buildPieChart(),
              const SizedBox(height: 24),
              _sectionTitle('Monthly Analytics'),
              const SizedBox(height: 12),
              _buildMonthlyAnalytics(),
              const SizedBox(height: 24),
              _sectionTitle('Recent Transactions'),
              const SizedBox(height: 12),
              TextField(
                onChanged: (value) {
                  setState(() => _searchQuery = value);
                },
                decoration: InputDecoration(
                  hintText: 'Search transactions...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                    onPressed: () {
                      setState(() => _searchQuery = '');
                    },
                    icon: const Icon(Icons.clear),
                  )
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              _buildRecentTransactions(),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addTransaction,
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        child: const Icon(Icons.add),
      ),
    );
  }
}
