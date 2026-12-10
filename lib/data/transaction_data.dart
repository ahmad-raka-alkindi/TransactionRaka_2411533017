import 'package:flutter/material.dart';

const _transactionIcons = <String, IconData>{
  'wallet': Icons.account_balance_wallet_outlined,
  'shopping': Icons.shopping_bag_outlined,
  'subscription': Icons.headphones_outlined,
  'work': Icons.work_outline_rounded,
  'payment': Icons.receipt_long_outlined,
};

String _transactionIconKey(IconData icon) {
  for (final entry in _transactionIcons.entries) {
    if (entry.value.codePoint == icon.codePoint &&
        entry.value.fontFamily == icon.fontFamily &&
        entry.value.fontPackage == icon.fontPackage) {
      return entry.key;
    }
  }
  throw StateError('Unsupported transaction icon.');
}

class FinanceTransaction {
  const FinanceTransaction({
    required this.id,
    required this.title,
    required this.category,
    required this.date,
    required this.dateGroup,
    required this.occurredAt,
    required this.amount,
    required this.icon,
    required this.isIncome,
    this.originalAmount,
  });

  final String id;
  final String title;
  final String category;
  final String date;
  final String dateGroup;
  final DateTime occurredAt;
  final String amount;
  final IconData icon;
  final bool isIncome;
  final String? originalAmount;

  int get amountInIdr {
    final digits = amount.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 0;
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'category': category,
    'date': date,
    'dateGroup': dateGroup,
    'occurredAt': occurredAt.toIso8601String(),
    'amount': amount,
    'iconKey': _transactionIconKey(icon),
    'isIncome': isIncome,
    'originalAmount': originalAmount,
  };

  factory FinanceTransaction.fromJson(Map<String, dynamic> json) {
    final occurredAtValue = json['occurredAt'];
    final occurredAt = occurredAtValue is String
        ? DateTime.tryParse(occurredAtValue)
        : null;
    if (json['id'] is! String ||
        json['title'] is! String ||
        json['category'] is! String ||
        json['date'] is! String ||
        json['dateGroup'] is! String ||
        occurredAt == null ||
        json['amount'] is! String ||
        json['iconKey'] is! String ||
        json['isIncome'] is! bool ||
        (json['originalAmount'] != null && json['originalAmount'] is! String)) {
      throw const FormatException('Data transaksi tersimpan tidak valid.');
    }
    final icon = _transactionIcons[json['iconKey']];
    if (icon == null) {
      throw const FormatException('Ikon transaksi tersimpan tidak dikenal.');
    }

    return FinanceTransaction(
      id: json['id'] as String,
      title: json['title'] as String,
      category: json['category'] as String,
      date: json['date'] as String,
      dateGroup: json['dateGroup'] as String,
      occurredAt: occurredAt,
      amount: json['amount'] as String,
      icon: icon,
      isIncome: json['isIncome'] as bool,
      originalAmount: json['originalAmount'] as String?,
    );
  }
}

final initialSampleTransactions = [
  FinanceTransaction(
    id: 'sample-salary',
    title: 'Gaji Bulanan',
    category: 'Gaji',
    date: '09.15',
    dateGroup: 'Hari ini',
    occurredAt: DateTime(2026, 12, 11, 9, 15),
    amount: 'Rp 8.500.000',
    icon: Icons.account_balance_wallet_outlined,
    isIncome: true,
  ),
  FinanceTransaction(
    id: 'sample-groceries',
    title: 'Belanja Harian',
    category: 'Belanja',
    date: '08.42',
    dateGroup: 'Hari ini',
    occurredAt: DateTime(2026, 12, 11, 8, 42),
    amount: 'Rp 245.000',
    icon: Icons.shopping_bag_outlined,
    isIncome: false,
  ),
  FinanceTransaction(
    id: 'sample-subscription',
    title: 'Langganan Digital',
    category: 'Hiburan',
    date: '5 Desember 2026',
    dateGroup: '5 Desember 2026',
    occurredAt: DateTime(2026, 12, 5),
    amount: 'Rp 168.500',
    icon: Icons.headphones_outlined,
    isIncome: false,
    originalAmount: '12,99 USD',
  ),
  FinanceTransaction(
    id: 'sample-freelance',
    title: 'Freelance Project',
    category: 'Lainnya',
    date: '4 Desember 2026',
    dateGroup: '4 Desember 2026',
    occurredAt: DateTime(2026, 12, 4),
    amount: 'Rp 1.250.000',
    icon: Icons.work_outline_rounded,
    isIncome: true,
  ),
];
