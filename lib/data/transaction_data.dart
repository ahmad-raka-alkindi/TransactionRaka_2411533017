import 'package:flutter/material.dart';

class FinanceTransaction {
  const FinanceTransaction({
    required this.title,
    required this.category,
    required this.date,
    required this.dateGroup,
    required this.amount,
    required this.icon,
    required this.isIncome,
    this.originalAmount,
  });

  final String title;
  final String category;
  final String date;
  final String dateGroup;
  final String amount;
  final IconData icon;
  final bool isIncome;
  final String? originalAmount;
}

const initialSampleTransactions = [
  FinanceTransaction(
    title: 'Gaji Bulanan',
    category: 'Gaji',
    date: '09.15',
    dateGroup: 'Hari ini',
    amount: 'Rp 8.500.000',
    icon: Icons.account_balance_wallet_outlined,
    isIncome: true,
  ),
  FinanceTransaction(
    title: 'Belanja Harian',
    category: 'Belanja',
    date: '08.42',
    dateGroup: 'Hari ini',
    amount: 'Rp 245.000',
    icon: Icons.shopping_bag_outlined,
    isIncome: false,
  ),
  FinanceTransaction(
    title: 'Langganan Digital',
    category: 'Hiburan',
    date: '5 Desember 2026',
    dateGroup: '5 Desember 2026',
    amount: 'Rp 168.500',
    icon: Icons.headphones_outlined,
    isIncome: false,
    originalAmount: '12,99 USD',
  ),
  FinanceTransaction(
    title: 'Freelance Project',
    category: 'Lainnya',
    date: '4 Desember 2026',
    dateGroup: '4 Desember 2026',
    amount: 'Rp 1.250.000',
    icon: Icons.work_outline_rounded,
    isIncome: true,
  ),
];

final sampleTransactions = [...initialSampleTransactions];

void resetSampleTransactions() {
  sampleTransactions
    ..clear()
    ..addAll(initialSampleTransactions);
}
