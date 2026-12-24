import 'package:flutter/foundation.dart' show immutable;

/// What the user wants to spend at most in one parent category and its subs,
/// in one month.
@immutable
class Budget {
  const Budget({
    required this.categoryId,
    required this.month,
    required this.amount,
  });

  factory Budget.fromRow(Map<String, Object?> row) => Budget(
    categoryId: row['category_id']! as String,
    // A date without a time is read as midnight on this device.
    month: DateTime.parse(row['month']! as String),
    amount: row['amount']! as int,
  );

  final String categoryId;

  /// The first day of the month, at midnight.
  final DateTime month;

  /// Whole rupiah, above 0.
  final int amount;

  @override
  bool operator ==(Object other) =>
      other is Budget &&
      other.categoryId == categoryId &&
      other.month == month &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(categoryId, month, amount);

  @override
  String toString() => 'Budget($categoryId, $month, $amount)';
}
