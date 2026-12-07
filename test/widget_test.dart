import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:transactionraka_2411533017/main.dart';

void main() {
  testWidgets('dashboard shows balance and recent transactions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Halo, Raka'), findsOneWidget);
    expect(find.text('Rp 8.290.000'), findsOneWidget);
    expect(find.text('Gaji Bulanan'), findsOneWidget);
    expect(find.text('Belanja Harian'), findsOneWidget);
  });

  testWidgets('balance can be hidden and transactions can be filtered', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.byTooltip('Sembunyikan saldo'));
    await tester.pump();
    expect(find.text('Rp ••••••••'), findsOneWidget);

    final expenseFilter = find.byKey(const Key('filter-pengeluaran'));
    await tester.ensureVisible(expenseFilter);
    await tester.tap(expenseFilter);
    await tester.pump();

    expect(find.text('Gaji Bulanan'), findsNothing);
    expect(find.text('Belanja Harian'), findsOneWidget);
  });

  testWidgets('transaction page supports navigation, search, and filtering', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.byKey(const Key('nav-transactions')));
    await tester.pumpAndSettle();
    expect(find.text('Daftar transaksi'), findsOneWidget);
    expect(find.text('Gaji Bulanan'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('transactionSearchField')),
      'langganan',
    );
    await tester.pump();
    expect(find.text('Langganan Digital'), findsOneWidget);
    expect(find.text('Gaji Bulanan'), findsNothing);

    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pump();
    final incomeFilter = find.byKey(const Key('transaction-filter-pemasukan'));
    await tester.ensureVisible(incomeFilter);
    await tester.tap(incomeFilter);
    await tester.pump();

    expect(find.text('Gaji Bulanan'), findsOneWidget);
    expect(find.text('Belanja Harian'), findsNothing);
  });
}
