
import 'dart:convert';
import 'package:http/http.dart' as http;

class BackendApiService {
  static const String _baseUrl = 'http://10.0.2.2:3000';

  static Future<Map<String, dynamic>> _sendRequest(
      Future<http.Response> request,
      ) async {
    final response = await request.timeout(
      const Duration(seconds: 10),
    );

    final Map<String, dynamic> data;
    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } on FormatException {
      throw Exception('Invalid response from server');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(data['message'] ?? 'Request failed');
    }

    return data;
  }

  // REGISTER USER
  static Future<Map<String, dynamic>> registerUser(
      String username,
      String password,
      ) async {
    final data = await _sendRequest(
      http.post(
        Uri.parse('$_baseUrl/api/users/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username.trim(),
          'password': password,
        }),
      ),
    );

    return data['user'] as Map<String, dynamic>;
  }

  // LOGIN USER
  static Future<Map<String, dynamic>> loginUser(
      String username,
      String password,
      ) async {
    final data = await _sendRequest(
      http.post(
        Uri.parse('$_baseUrl/api/users/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username.trim(),
          'password': password,
        }),
      ),
    );

    return data['user'] as Map<String, dynamic>;
  }

  // GET CATEGORIES
  static Future<List<Map<String, dynamic>>> getCategories() async {
    final data = await _sendRequest(
      http.get(Uri.parse('$_baseUrl/api/categories')),
    );

    return List<Map<String, dynamic>>.from(data['categories'] as List);
  }

  // GET TRANSACTIONS
  static Future<List<Map<String, dynamic>>> getTransactions(
      int userId,
      ) async {
    final uri = Uri.parse('$_baseUrl/api/transactions').replace(
      queryParameters: {'user_id': userId.toString()},
    );

    final data = await _sendRequest(http.get(uri));

    return List<Map<String, dynamic>>.from(
      data['transactions'] as List,
    );
  }

  // CREATE TRANSACTION
  static Future<Map<String, dynamic>> createTransaction({
    required int userId,
    required int categoryId,
    required String title,
    required double amount,
    required String transactionType,
    required String transactionDate,
    String? notes,
  }) async {
    final data = await _sendRequest(
      http.post(
        Uri.parse('$_baseUrl/api/transactions'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'category_id': categoryId,
          'title': title,
          'amount': amount,
          'transaction_type': transactionType,
          'transaction_date': transactionDate,
          'notes': notes,
        }),
      ),
    );

    return data['transaction'] as Map<String, dynamic>;
  }

  // UPDATE TRANSACTION
  static Future<Map<String, dynamic>> updateTransaction({
    required int transactionId,
    required int userId,
    required int categoryId,
    required String title,
    required double amount,
    required String transactionType,
    required String transactionDate,
    String? notes,
  }) async {
    final data = await _sendRequest(
      http.put(
        Uri.parse('$_baseUrl/api/transactions/$transactionId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'category_id': categoryId,
          'title': title,
          'amount': amount,
          'transaction_type': transactionType,
          'transaction_date': transactionDate,
          'notes': notes,
        }),
      ),
    );

    return data['transaction'] as Map<String, dynamic>;
  }

  // DELETE TRANSACTION
  static Future<void> deleteTransaction({
    required int transactionId,
    required int userId,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/api/transactions/$transactionId',
    ).replace(
      queryParameters: {'user_id': userId.toString()},
    );

    await _sendRequest(http.delete(uri));
  }
}
