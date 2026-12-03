
import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/transaction_model.dart';

class HiveService {
  static const String _legacyBoxName = 'transactions';
  static const String _migrationKey = 'legacyTransactionsMigrated';

  static Box<dynamic>? _legacyBox;
  static Box<dynamic>? _activeBox;
  static String? _activeUser;

  static Future<void> init() async {
    await Hive.initFlutter();

    _legacyBox = await Hive.openBox<dynamic>(_legacyBoxName);
  }

  static Future<void> setActiveUser(String username) async {
    final normalizedUsername = username.trim().toLowerCase();

    if (normalizedUsername.isEmpty) {
      throw ArgumentError('Username cannot be empty.');
    }

    final encodedUsername = base64Url
        .encode(utf8.encode(normalizedUsername))
        .replaceAll('=', '');

    final boxName = 'transactions_user_$encodedUsername';

    _activeBox = await Hive.openBox<dynamic>(boxName);
    _activeUser = normalizedUsername;

    await _migrateLegacyTransactions();
  }

  static Future<void> _migrateLegacyTransactions() async {
    final preferences = await SharedPreferences.getInstance();
    final alreadyMigrated =
        preferences.getBool(_migrationKey) ?? false;

    if (alreadyMigrated) return;

    final legacyBox = _legacyBox;
    final activeBox = _activeBox;

    if (legacyBox == null || activeBox == null) {
      throw StateError('Hive has not been initialized.');
    }

    for (final key in legacyBox.keys.toList()) {
      if (activeBox.containsKey(key)) continue;

      final value = legacyBox.get(key);

      if (value is Map) {
        await activeBox.put(key, Map<String, dynamic>.from(value));
      }
    }

    await preferences.setBool(_migrationKey, true);
  }

  static Box<dynamic> get _box {
    final box = _activeBox;

    if (box == null || _activeUser == null) {
      throw StateError(
        'No active user. Call HiveService.setActiveUser(username) first.',
      );
    }

    return box;
  }

  static Future<void> addTransaction(
      TransactionModel transaction,
      ) async {
    await _box.put(transaction.id, transaction.toMap());
  }

  static List<TransactionModel> getTransactions() {
    return _box.values
        .whereType<Map>()
        .map(
          (value) => TransactionModel.fromMap(
        Map<String, dynamic>.from(value),
      ),
    )
        .toList();
  }

  static Future<void> deleteTransaction(String id) async {
    await _box.delete(id);
  }

  static Future<void> clear() async {
    await _box.clear();
  }
}
