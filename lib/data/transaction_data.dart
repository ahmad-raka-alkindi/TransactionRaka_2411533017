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

  String get displayDateGroup {
    final now = DateTime.now();
    if (occurredAt.year == now.year &&
        occurredAt.month == now.month &&
        occurredAt.day == now.day) {
      return 'Hari ini';
    }
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${occurredAt.day} ${months[occurredAt.month - 1]} ${occurredAt.year}';
  }

  int get amountInIdr {
    final normalized = amount.trim().replaceFirst(
      RegExp(r'^Rp\s*', caseSensitive: false),
      '',
    );
    if (!RegExp(r'^\d+(?:\.\d{3})*$').hasMatch(normalized)) {
      throw const FormatException('Nilai transaksi tersimpan tidak valid.');
    }
    final parsed = int.tryParse(normalized.replaceAll('.', ''));
    if (parsed == null || parsed <= 0) {
      throw const FormatException('Nilai transaksi tersimpan tidak valid.');
    }
    return parsed;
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

    final transaction = FinanceTransaction(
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
    if (transaction.id.trim().isEmpty ||
        transaction.title.trim().isEmpty ||
        transaction.category.trim().isEmpty) {
      throw const FormatException('Data transaksi tersimpan tidak lengkap.');
    }
    transaction.amountInIdr;
    return transaction;
  }
}
