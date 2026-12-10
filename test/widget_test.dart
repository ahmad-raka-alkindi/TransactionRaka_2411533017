import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:transactionraka_2411533017/main.dart';
import 'package:transactionraka_2411533017/transaction_data.dart';

void main() {
  setUp(resetSampleTransactions);

  Future<void> openDashboard(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const Key('emailField')),
      'raka@email.com',
    );
    await tester.enterText(find.byKey(const Key('passwordField')), '123456');
    final loginButton = find.text('Masuk');
    await tester.ensureVisible(loginButton);
    await tester.tap(loginButton);
    await tester.pumpAndSettle();
  }

  testWidgets('dashboard shows balance and recent transactions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await openDashboard(tester);

    expect(find.text('Halo, Raka'), findsOneWidget);
    expect(find.text('Rp 8.290.000'), findsOneWidget);
    expect(find.text('Gaji Bulanan'), findsOneWidget);
    expect(find.text('Belanja Harian'), findsOneWidget);
  });

  testWidgets('balance can be hidden and transactions can be filtered', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await openDashboard(tester);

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
    await openDashboard(tester);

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

  testWidgets('transaction detail page can be opened', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await openDashboard(tester);

    final transactionTitle = find.text('Gaji Bulanan');
    await tester.ensureVisible(transactionTitle);
    await tester.tap(transactionTitle);
    await tester.pumpAndSettle();

    expect(find.text('Detail transaksi'), findsOneWidget);
    expect(find.text('Dompet Utama'), findsOneWidget);
    expect(find.byKey(const Key('downloadReceiptButton')), findsOneWidget);
  });

  testWidgets('transaction can be added from dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await openDashboard(tester);

    await tester.ensureVisible(find.text('Tambah'));
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('transactionTitleField')),
      'Test transaksi',
    );
    await tester.enterText(
      find.byKey(const Key('transactionAmountField')),
      '150000',
    );
    final submitButton = find.byKey(const Key('submitTransactionButton'));
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Transaksi berhasil ditambahkan.'), findsOneWidget);
    expect(find.text('Test transaksi'), findsOneWidget);
  });

  testWidgets('analytics shows totals derived from saved transactions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await openDashboard(tester);

    await tester.tap(find.byKey(const Key('nav-analytics')));
    await tester.pumpAndSettle();

    expect(find.text('Analisis keuangan'), findsOneWidget);
    expect(find.text('Rp 9.336.500'), findsOneWidget);
    expect(find.text('Rp 9.750.000'), findsNWidgets(2));
    expect(find.text('Rp 413.500'), findsNWidgets(2));
    expect(find.text('Belanja'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav-transactions')));
    await tester.pumpAndSettle();
    expect(find.text('Daftar transaksi'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav-analytics')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-home')));
    await tester.pumpAndSettle();
    expect(find.text('Halo, Raka'), findsOneWidget);
  });

  testWidgets('profile page supports settings and logout', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await openDashboard(tester);

    await tester.tap(find.byKey(const Key('nav-profile')));
    await tester.pumpAndSettle();

    expect(find.text('Profil'), findsNWidgets(2));
    expect(find.text('Raka Pratama'), findsOneWidget);

    await tester.tap(find.byKey(const Key('editProfileButton')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('profileNameField')),
      'Raka Updated',
    );
    await tester.tap(find.byKey(const Key('saveProfileButton')));
    await tester.pumpAndSettle();
    expect(find.text('Profil berhasil diperbarui.'), findsOneWidget);
    expect(find.text('Raka Updated'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('logoutButton')));
    await tester.tap(find.byKey(const Key('logoutButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmLogoutButton')));
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang\nkembali'), findsOneWidget);
  });

  testWidgets('notification center supports marking notifications as read', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await openDashboard(tester);

    await tester.tap(find.byTooltip('Notifikasi'));
    await tester.pumpAndSettle();

    expect(find.text('Notifikasi'), findsOneWidget);
    expect(find.text('2 notifikasi belum dibaca'), findsOneWidget);

    await tester.tap(find.byKey(const Key('markAllNotificationsRead')));
    await tester.pump();

    expect(find.text('Semua notifikasi sudah dibaca'), findsOneWidget);
  });

  testWidgets('profile security page can change password and 2FA', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await openDashboard(tester);

    await tester.tap(find.byKey(const Key('nav-profile')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Keamanan'));
    await tester.tap(find.text('Keamanan'));
    await tester.pumpAndSettle();

    expect(find.text('Sesi aktif'), findsOneWidget);

    await tester.tap(find.text('Ubah kata sandi'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('currentPasswordField')),
      '123456',
    );
    await tester.enterText(
      find.byKey(const Key('newPasswordField')),
      'passwordbaru',
    );
    await tester.enterText(
      find.byKey(const Key('confirmPasswordField')),
      'passwordbaru',
    );
    await tester.tap(find.byKey(const Key('savePasswordButton')));
    await tester.pumpAndSettle();

    expect(find.text('Kata sandi berhasil diperbarui.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('twoFactorSwitch')));
    await tester.tap(find.byKey(const Key('twoFactorSwitch')));
    await tester.pump();

    final switchTile = tester.widget<SwitchListTile>(
      find.byKey(const Key('twoFactorSwitch')),
    );
    expect(switchTile.value, isTrue);
  });

  testWidgets('wallet page can add and switch active wallet', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await openDashboard(tester);

    await tester.tap(find.byKey(const Key('nav-profile')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dompet'));
    await tester.tap(find.text('Dompet'));
    await tester.pumpAndSettle();

    expect(find.text('Dompet Utama'), findsOneWidget);
    expect(find.text('Tabungan'), findsOneWidget);

    await tester.tap(find.byKey(const Key('walletItem1')));
    await tester.pump();

    await tester.tap(find.byKey(const Key('addWalletButton')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('walletNameField')),
      'Dana Darurat',
    );
    await tester.tap(find.byKey(const Key('saveWalletButton')));
    await tester.pumpAndSettle();

    expect(find.text('Dana Darurat'), findsOneWidget);
    expect(find.text('Dompet berhasil ditambahkan.'), findsOneWidget);
  });
}
