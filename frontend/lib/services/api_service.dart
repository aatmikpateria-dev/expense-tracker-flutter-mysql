import '../models/transaction_model.dart';

class ApiService {
  static Future<List<TransactionModel>> getTransactions() async {
    await Future.delayed(const Duration(seconds: 1));

    return [
      TransactionModel(
        id: 'api_1',
        title: 'Grocery Shopping',
        amount: 850.0,
        category: 'Food',
        type: 'Expense',
        date: DateTime.now().subtract(const Duration(days: 1)),
      ),
      TransactionModel(
        id: 'api_2',
        title: 'Monthly Salary',
        amount: 35000.0,
        category: 'Salary',
        type: 'Income',
        date: DateTime.now().subtract(const Duration(days: 2)),
      ),
      TransactionModel(
        id: 'api_3',
        title: 'Uber Ride',
        amount: 240.0,
        category: 'Transport',
        type: 'Expense',
        date: DateTime.now().subtract(const Duration(days: 3)),
      ),
      TransactionModel(
        id: 'api_4',
        title: 'Movie Tickets',
        amount: 600.0,
        category: 'Entertainment',
        type: 'Expense',
        date: DateTime.now().subtract(const Duration(days: 4)),
      ),
      TransactionModel(
        id: 'api_5',
        title: 'Freelance Payment',
        amount: 5000.0,
        category: 'Other',
        type: 'Income',
        date: DateTime.now().subtract(const Duration(days: 5)),
      ),
    ];
  }
}