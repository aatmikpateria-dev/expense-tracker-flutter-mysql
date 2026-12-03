
import 'package:flutter/material.dart';

import '../models/transaction_model.dart';
import '../services/backend_api_service.dart';
import '../services/prefs_service.dart';

class AddTransactionScreen extends StatefulWidget {
  final TransactionModel? transaction;

  const AddTransactionScreen({
    super.key,
    this.transaction,
  });

  bool get isEditing => transaction != null;

  @override
  State<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  String _selectedCategory = 'Food';
  String _selectedType = 'Expense';

  List<Map<String, dynamic>> _categories = [];
  bool _isLoadingCategories = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    final transaction = widget.transaction;
    if (transaction != null) {
      _titleController.text = transaction.title;
      _amountController.text = transaction.amount.toString();
      _selectedCategory = transaction.category;
      _selectedType = transaction.type;
    }

    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await BackendApiService.getCategories();

      if (!mounted) return;

      setState(() {
        _categories = categories;
        _isLoadingCategories = false;

        if (!_categories.any(
              (category) =>
          category['name'] == _selectedCategory &&
              category['category_type'] ==
                  (_selectedType == 'Income' ? 'INCOME' : 'EXPENSE'),
        )) {
          final matching = _categories.where(
                (category) =>
            category['category_type'] ==
                (_selectedType == 'Income' ? 'INCOME' : 'EXPENSE'),
          );

          if (matching.isNotEmpty) {
            _selectedCategory = matching.first['name'].toString();
          }
        }
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _isLoadingCategories = false);
      _showMessage('Could not load categories: $error');
    }
  }

  List<Map<String, dynamic>> get _availableCategories {
    final type = _selectedType == 'Income' ? 'INCOME' : 'EXPENSE';

    return _categories
        .where((category) => category['category_type'] == type)
        .toList();
  }

  Future<void> _saveTransaction() async {
    if (_isSaving) return;

    final title = _titleController.text.trim();
    final amount = double.tryParse(_amountController.text.trim());

    if (title.isEmpty || title.length > 120) {
      _showMessage('Enter a title between 1 and 120 characters.');
      return;
    }

    if (amount == null || !amount.isFinite || amount <= 0) {
      _showMessage('Enter a valid amount greater than zero.');
      return;
    }

    final matches = _availableCategories.where(
          (category) => category['name'] == _selectedCategory,
    );

    if (_isLoadingCategories || matches.isEmpty) {
      _showMessage('Please select a valid category.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final userId = await PrefsService.getBackendUserId();
      if (userId == null) {
        throw Exception('User ID missing. Please register again.');
      }

      final categoryId =
      int.parse(matches.first['category_id'].toString());

      final original = widget.transaction;
      final date = original == null
          ? DateTime.now()
          : original.date;

      final dateString =
          '${date.year.toString().padLeft(4, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}';

      if (original == null) {
        await BackendApiService.createTransaction(
          userId: userId,
          categoryId: categoryId,
          title: title,
          amount: amount,
          transactionType:
          _selectedType == 'Income' ? 'INCOME' : 'EXPENSE',
          transactionDate: dateString,
        );
      } else {
        final transactionId = int.tryParse(original.id);
        if (transactionId == null) {
          throw Exception('Invalid transaction ID.');
        }

        await BackendApiService.updateTransaction(
          transactionId: transactionId,
          userId: userId,
          categoryId: categoryId,
          title: title,
          amount: amount,
          transactionType:
          _selectedType == 'Income' ? 'INCOME' : 'EXPENSE',
          transactionDate: dateString,
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      _showMessage(
        'Could not ${widget.isEditing ? 'update' : 'save'} transaction: $error',
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isExpense = _selectedType == 'Expense';
    final categories = _availableCategories;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Transaction' : 'Add Transaction'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Transaction Type',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'Expense',
                  label: Text('Expense'),
                  icon: Icon(Icons.arrow_upward),
                ),
                ButtonSegment(
                  value: 'Income',
                  label: Text('Income'),
                  icon: Icon(Icons.arrow_downward),
                ),
              ],
              selected: {_selectedType},
              onSelectionChanged: (value) {
                setState(() {
                  _selectedType = value.first;

                  if (!categories.any(
                        (category) => category['name'] == _selectedCategory,
                  )) {
                    final matching = _availableCategories;
                    if (matching.isNotEmpty) {
                      _selectedCategory =
                          matching.first['name'].toString();
                    }
                  }
                });
              },
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 120,
              decoration: InputDecoration(
                labelText: 'Title',
                hintText: 'e.g. Grocery shopping',
                prefixIcon: const Icon(Icons.description_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _amountController,
              keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Amount',
                hintText: 'Enter amount',
                prefixIcon: const Icon(Icons.currency_rupee),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (_isLoadingCategories)
              const Center(child: CircularProgressIndicator())
            else if (categories.isEmpty)
              const Text(
                'No matching categories available.',
                style: TextStyle(color: Colors.red),
              )
            else
              DropdownButtonFormField<String>(
                key: ValueKey(_selectedType),
                initialValue: categories.any(
                      (category) => category['name'] == _selectedCategory,
                )
                    ? _selectedCategory
                    : null,
                decoration: InputDecoration(
                  labelText: 'Category',
                  prefixIcon: const Icon(Icons.category_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                items: categories.map((category) {
                  final name = category['name'].toString();
                  return DropdownMenuItem(
                    value: name,
                    child: Text(name),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedCategory = value);
                  }
                },
              ),
            const SizedBox(height: 32),
            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                onPressed:
                _isSaving || _isLoadingCategories || categories.isEmpty
                    ? null
                    : _saveTransaction,
                icon: _isSaving
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : Icon(
                  isExpense
                      ? Icons.arrow_upward
                      : Icons.arrow_downward,
                ),
                label: Text(
                  _isSaving
                      ? 'Saving...'
                      : widget.isEditing
                      ? 'Update Transaction'
                      : 'Save Transaction',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isExpense ? Colors.red : Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
