import 'package:flutter_test/flutter_test.dart';
import 'package:expense_app/main.dart';

void main() {
  test('ExpenseTrackerApp can be constructed', () {
    const app = ExpenseTrackerApp(
      isLoggedIn: false,
      userName: null,
      initialDarkMode: false,
    );

    expect(app, isNotNull);
  });
}
