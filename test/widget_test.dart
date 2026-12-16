import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
// Pengujian widget untuk alur dan tampilan aplikasi Transaction Raka.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:transactionraka_2411533017/data/transaction_data.dart';
import 'package:transactionraka_2411533017/main.dart';
import 'package:transactionraka_2411533017/services/auth_service.dart';
import 'package:transactionraka_2411533017/services/exchange_rate_service.dart';
import 'package:transactionraka_2411533017/services/finance_transaction_store.dart';
import 'package:transactionraka_2411533017/services/wallet_store.dart';

const _testAuthService = _TestAuthService();

class _TestAuthService implements AuthService {
  const _TestAuthService();

  static bool signedIn = false;
  static String? updatedDisplayName;
  static String? changedPassword;
  static final _authEvents = StreamController<String?>.broadcast();

  @override
  String? get currentUserId => signedIn ? 'test-user' : null;

  @override
  String? get currentUserDisplayName => updatedDisplayName ?? 'Raka Pratama';

  @override
  String? get currentUserEmail => 'raka@email.com';

  @override
  Stream<String?> get userIdChanges => Stream<String?>.multi((controller) {
    controller.add(currentUserId);
    final subscription = _authEvents.stream.listen(controller.add);
    controller.onCancel = subscription.cancel;
  });

  @override
  Future<void> signIn({required String email, required String password}) async {
    signedIn = true;
    _authEvents.add(currentUserId);
  }

  @override
  Future<void> createAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    signedIn = true;
    _authEvents.add(currentUserId);
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {}

  @override
  Future<void> updateDisplayName(String name) async {
    updatedDisplayName = name;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    changedPassword = newPassword;
  }

  @override
  Future<void> signOut() async {
    signedIn = false;
    _authEvents.add(null);
  }
}

const _testExchangeRateService = _TestExchangeRateService();

class _TestExchangeRateService implements ExchangeRateService {
  const _TestExchangeRateService();

  @override
  Future<ExchangeRateSnapshot> fetchLatestRates() async => ExchangeRateSnapshot(
    date: DateTime(2026, 12, 10),
    rates: {'USD': 0.000061, 'JPY': 0.009},
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _TestAuthService.signedIn = false;
    _TestAuthService._authEvents.add(null);
    _TestAuthService.updatedDisplayName = null;
    _TestAuthService.changedPassword = null;
  });

  test('new accounts start with no fictitious transactions', () async {
    final store = FinanceTransactionStore();
    await store.loadForUser('user-one');
    expect(store.transactions, isEmpty);
    expect(store.incomeTotal, 0);
    expect(store.expenseTotal, 0);
    expect(store.balance, 0);
  });

  test(
    'store removes legacy demo transactions while keeping user records',
    () async {
      final legacyDemo = FinanceTransaction(
        id: 'sample-salary',
        title: 'Gaji Bulanan',
        category: 'Gaji',
        date: '09.15',
        dateGroup: 'Hari ini',
        occurredAt: DateTime(2026, 12, 11, 9, 15),
        amount: 'Rp 8.500.000',
        icon: Icons.account_balance_wallet_outlined,
        isIncome: true,
      );
      final realTransaction = FinanceTransaction(
        id: 'real-transaction',
        title: 'Pemasukan nyata',
        category: 'Gaji',
        date: '10.00',
        dateGroup: 'Hari ini',
        occurredAt: DateTime(2026, 12, 11, 10),
        amount: 'Rp 500.000',
        icon: Icons.account_balance_wallet_outlined,
        isIncome: true,
      );
      SharedPreferences.setMockInitialValues({
        'finance_transactions_v1_user-one': jsonEncode([
          legacyDemo.toJson(),
          realTransaction.toJson(),
        ]),
      });

      final store = FinanceTransactionStore();
      await store.loadForUser('user-one');
      expect(store.transactions.map((transaction) => transaction.id), [
        'real-transaction',
      ]);

      final reloadedStore = FinanceTransactionStore();
      await reloadedStore.loadForUser('user-one');
      expect(reloadedStore.transactions, hasLength(1));
    },
  );

  test(
    'transaction store persists changes and isolates user accounts',
    () async {
      final firstUserStore = FinanceTransactionStore();
      await firstUserStore.loadForUser('user-one');
      final transaction = FinanceTransaction(
        id: 'test-transaction',
        title: 'Pemasukan tes',
        category: 'Lainnya',
        date: '12.00',
        dateGroup: 'Hari ini',
        occurredAt: DateTime(2026, 12, 11, 12),
        amount: 'Rp 500.000',
        icon: Icons.work_outline_rounded,
        isIncome: true,
      );
      await firstUserStore.add(transaction);

      final reloadedStore = FinanceTransactionStore();
      await reloadedStore.loadForUser('user-one');
      expect(
        reloadedStore.transactions.map((item) => item.id),
        contains('test-transaction'),
      );
      expect(reloadedStore.balance, firstUserStore.balance);

      final secondUserStore = FinanceTransactionStore();
      await secondUserStore.loadForUser('user-two');
      expect(
        secondUserStore.transactions.map((item) => item.id),
        isNot(contains('test-transaction')),
      );
    },
  );

  test('transaction store rejects invalid monetary values', () async {
    final store = FinanceTransactionStore();
    await store.loadForUser('user-one');
    final invalid = FinanceTransaction(
      id: 'invalid-transaction',
      title: 'Nilai tidak valid',
      category: 'Belanja',
      date: '12.00',
      dateGroup: 'Hari ini',
      occurredAt: DateTime(2026, 12, 11, 12),
      amount: 'Rp 1.5',
      icon: Icons.shopping_bag_outlined,
      isIncome: false,
    );

    await expectLater(
      store.add(invalid),
      throwsA(isA<FinanceTransactionStoreException>()),
    );
    expect(store.transactions, isEmpty);
  });

  test(
    'transaction store serializes simultaneous writes and sorts by date',
    () async {
      final store = FinanceTransactionStore();
      await store.loadForUser('user-one');
      final earlier = DateTime.now();
      final later = earlier.add(const Duration(minutes: 1));
      final transactions = [
        FinanceTransaction(
          id: 'later',
          title: 'Transaksi baru',
          category: 'Gaji',
          date: '12.01',
          dateGroup: 'Hari ini',
          occurredAt: later,
          amount: 'Rp 20.000',
          icon: Icons.work_outline_rounded,
          isIncome: true,
        ),
        FinanceTransaction(
          id: 'earlier',
          title: 'Transaksi lama',
          category: 'Belanja',
          date: '12.00',
          dateGroup: 'Hari ini',
          occurredAt: earlier,
          amount: 'Rp 10.000',
          icon: Icons.shopping_bag_outlined,
          isIncome: false,
        ),
      ];

      await Future.wait(transactions.map(store.add));
      expect(store.transactions.map((transaction) => transaction.id), [
        'later',
        'earlier',
      ]);
      expect(store.balance, 10000);

      final reloadedStore = FinanceTransactionStore();
      await reloadedStore.loadForUser('user-one');
      expect(reloadedStore.transactions, hasLength(2));
      expect(reloadedStore.balance, 10000);
    },
  );

  test('transaction date grouping updates after the day passes', () {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final transaction = FinanceTransaction(
      id: 'yesterday',
      title: 'Transaksi kemarin',
      category: 'Belanja',
      date: '23.00',
      dateGroup: 'Hari ini',
      occurredAt: yesterday,
      amount: 'Rp 10.000',
      icon: Icons.shopping_bag_outlined,
      isIncome: false,
    );

    expect(transaction.displayDateGroup, isNot('Hari ini'));
  });

  test(
    'transaction store updates and deletes persisted transactions',
    () async {
      final store = FinanceTransactionStore();
      await store.loadForUser('user-one');
      final transaction = FinanceTransaction(
        id: 'temporary-transaction',
        title: 'Transaksi baru',
        category: 'Lainnya',
        date: '12.00',
        dateGroup: 'Hari ini',
        occurredAt: DateTime(2026, 12, 11, 12),
        amount: 'Rp 500.000',
        icon: Icons.work_outline_rounded,
        isIncome: true,
      );
      await store.add(transaction);
      final updated = FinanceTransaction(
        id: transaction.id,
        title: 'Transaksi diperbarui',
        category: transaction.category,
        date: transaction.date,
        dateGroup: transaction.dateGroup,
        occurredAt: transaction.occurredAt,
        amount: 'Rp 900.000',
        icon: transaction.icon,
        isIncome: transaction.isIncome,
      );

      await store.update(updated);
      expect(store.transactions.first.title, 'Transaksi diperbarui');
      await store.delete(transaction.id);
      expect(
        store.transactions.any((item) => item.id == transaction.id),
        isFalse,
      );

      final reloadedStore = FinanceTransactionStore();
      await reloadedStore.loadForUser('user-one');
      expect(
        reloadedStore.transactions.any((item) => item.id == transaction.id),
        isFalse,
      );
      expect(reloadedStore.transactions, isEmpty);
    },
  );

  test(
    'wallet store persists wallets and the active selection per account',
    () async {
      final store = WalletStore();
      await store.loadForUser('user-one');
      await store.add(name: 'Dana Darurat', type: 'E-Wallet');
      final newWallet = store.wallets.last;
      await store.setActive(newWallet.id);

      final reloadedStore = WalletStore();
      await reloadedStore.loadForUser('user-one');
      expect(reloadedStore.wallets.last.name, 'Dana Darurat');
      expect(reloadedStore.wallets.last.isActive, isTrue);
      expect(
        reloadedStore.wallets.where((wallet) => wallet.isActive),
        hasLength(1),
      );

      final otherUserStore = WalletStore();
      await otherUserStore.loadForUser('user-two');
      expect(
        otherUserStore.wallets.any((wallet) => wallet.name == 'Dana Darurat'),
        isFalse,
      );
    },
  );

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

  Future<void> addTransactionFromDashboard(
    WidgetTester tester, {
    required String title,
    required String amount,
    required bool isIncome,
  }) async {
    await tester.ensureVisible(find.text('Tambah'));
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();
    if (isIncome) {
      await tester.tap(find.byKey(const Key('addIncomeType')));
      await tester.pump();
    }
    await tester.enterText(
      find.byKey(const Key('transactionTitleField')),
      title,
    );
    await tester.enterText(
      find.byKey(const Key('transactionAmountField')),
      amount,
    );
    final submitButton = find.byKey(const Key('submitTransactionButton'));
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();
  }

  testWidgets('new dashboard starts with zero balance and no transactions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp(authService: _testAuthService));
    await openDashboard(tester);

    expect(find.text('Halo, Raka'), findsOneWidget);
    expect(find.text('Rp 0'), findsNWidgets(3));
    expect(find.text('Belum ada transaksi pada kategori ini.'), findsOneWidget);
  });

  testWidgets('signed-in users return to their saved dashboard on app start', (
    WidgetTester tester,
  ) async {
    _TestAuthService.signedIn = true;
    await tester.pumpWidget(const MyApp(authService: _testAuthService));
    await tester.pumpAndSettle();

    expect(find.text('Halo, Raka'), findsOneWidget);
    expect(find.byKey(const Key('emailField')), findsNothing);
  });

  testWidgets('balance can be hidden and transactions can be filtered', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp(authService: _testAuthService));
    await openDashboard(tester);
    await addTransactionFromDashboard(
      tester,
      title: 'Belanja percobaan',
      amount: '75000',
      isIncome: false,
    );

    await tester.ensureVisible(find.byTooltip('Sembunyikan saldo'));
    await tester.tap(find.byTooltip('Sembunyikan saldo'));
    await tester.pump();
    expect(find.text('Rp ••••••••'), findsOneWidget);

    final expenseFilter = find.byKey(const Key('filter-pengeluaran'));
    await tester.ensureVisible(expenseFilter);
    await tester.tap(expenseFilter);
    await tester.pump();

    expect(find.text('Belanja percobaan'), findsOneWidget);
  });

  testWidgets('transaction page supports navigation, search, and filtering', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp(authService: _testAuthService));
    await openDashboard(tester);
    await addTransactionFromDashboard(
      tester,
      title: 'Langganan aplikasi',
      amount: '120000',
      isIncome: false,
    );
    await addTransactionFromDashboard(
      tester,
      title: 'Gaji bulanan',
      amount: '2000000',
      isIncome: true,
    );

    await tester.tap(find.byKey(const Key('nav-transactions')));
    await tester.pumpAndSettle();
    expect(find.text('Daftar transaksi'), findsOneWidget);
    expect(find.text('Gaji bulanan'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('transactionSearchField')),
      'langganan',
    );
    await tester.pump();
    expect(find.text('Langganan aplikasi'), findsOneWidget);
    expect(find.text('Gaji bulanan'), findsNothing);

    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pump();
    final incomeFilter = find.byKey(const Key('transaction-filter-pemasukan'));
    await tester.ensureVisible(incomeFilter);
    await tester.tap(incomeFilter);
    await tester.pump();

    expect(find.text('Gaji bulanan'), findsOneWidget);
    expect(find.text('Langganan aplikasi'), findsNothing);
  });

  testWidgets('transaction detail page can be opened', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp(authService: _testAuthService));
    await openDashboard(tester);
    await addTransactionFromDashboard(
      tester,
      title: 'Gaji bulanan',
      amount: '1000000',
      isIncome: true,
    );

    final transactionTitle = find.text('Gaji bulanan');
    await tester.ensureVisible(transactionTitle);
    await tester.tap(transactionTitle);
    await tester.pumpAndSettle();

    expect(find.text('Detail transaksi'), findsOneWidget);
    expect(find.text('Lokal'), findsOneWidget);
    expect(find.byKey(const Key('downloadReceiptButton')), findsOneWidget);
  });

  testWidgets('editing and deleting transactions updates the dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp(authService: _testAuthService));
    await openDashboard(tester);
    await addTransactionFromDashboard(
      tester,
      title: 'Pemasukan awal',
      amount: '100000',
      isIncome: true,
    );

    await tester.tap(find.text('Pemasukan awal'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('editTransactionButton')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('transactionTitleField')),
      'Pemasukan diperbarui',
    );
    await tester.enterText(
      find.byKey(const Key('transactionAmountField')),
      '150000',
    );
    final saveChangesButton = find.byKey(const Key('submitTransactionButton'));
    await tester.ensureVisible(saveChangesButton);
    await tester.tap(saveChangesButton);
    await tester.pumpAndSettle();

    expect(find.text('Pemasukan diperbarui'), findsOneWidget);
    expect(find.text('Rp 150.000'), findsNWidgets(2));

    await tester.tap(find.text('Pemasukan diperbarui'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deleteTransactionButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmDeleteTransactionButton')));
    await tester.pumpAndSettle();

    expect(find.text('Pemasukan diperbarui'), findsNothing);
    expect(find.text('Rp 0'), findsNWidgets(3));
  });

  testWidgets('transaction can be added from dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp(authService: _testAuthService));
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

  testWidgets('IDR transactions reject fractional rupiah amounts', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp(authService: _testAuthService));
    await openDashboard(tester);
    await tester.ensureVisible(find.text('Tambah'));
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('transactionTitleField')),
      'Jumlah pecahan',
    );
    await tester.enterText(
      find.byKey(const Key('transactionAmountField')),
      '12.5',
    );
    final submitButton = find.byKey(const Key('submitTransactionButton'));
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Jumlah IDR harus bilangan bulat'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Jumlah pecahan'), findsNothing);
    expect(find.text('Belum ada transaksi pada kategori ini.'), findsOneWidget);
  });

  testWidgets('JPY transactions reject fractional yen amounts', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MyApp(
        authService: _testAuthService,
        exchangeRateService: _testExchangeRateService,
      ),
    );
    await openDashboard(tester);
    await tester.ensureVisible(find.text('Tambah'));
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('transactionTitleField')),
      'Yen pecahan',
    );
    await tester.tap(find.byKey(const Key('transactionCurrencyField')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('JPY · Yen Jepang'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('transactionAmountField')),
      '1.5',
    );
    await tester.pumpAndSettle();
    final submitButton = find.byKey(const Key('submitTransactionButton'));
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Jumlah JPY harus bilangan bulat'), findsOneWidget);
  });

  testWidgets('foreign-currency transactions use the latest exchange rate', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MyApp(
        authService: _testAuthService,
        exchangeRateService: _testExchangeRateService,
      ),
    );
    await openDashboard(tester);
    await tester.ensureVisible(find.text('Tambah'));
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('transactionTitleField')),
      'Test transaksi asing',
    );
    await tester.tap(find.byKey(const Key('transactionCurrencyField')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('USD · Dolar AS'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('transactionAmountField')),
      '100',
    );
    await tester.pumpAndSettle();

    expect(find.text('Perkiraan nilai: Rp 1.639.344'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const Key('submitTransactionButton')),
    );
    await tester.tap(find.byKey(const Key('submitTransactionButton')));
    await tester.pumpAndSettle();

    expect(find.text('Test transaksi asing'), findsOneWidget);
    expect(find.textContaining('100 USD'), findsOneWidget);
    expect(find.textContaining('Rp 1.639.344'), findsNWidgets(3));
  });

  testWidgets('analytics shows totals derived from saved transactions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp(authService: _testAuthService));
    await openDashboard(tester);

    await addTransactionFromDashboard(
      tester,
      title: 'Gaji',
      amount: '8500000',
      isIncome: true,
    );
    await addTransactionFromDashboard(
      tester,
      title: 'Belanja',
      amount: '245000',
      isIncome: false,
    );
    await addTransactionFromDashboard(
      tester,
      title: 'Langganan',
      amount: '168500',
      isIncome: false,
    );
    await addTransactionFromDashboard(
      tester,
      title: 'Freelance',
      amount: '1250000',
      isIncome: true,
    );
    await tester.tap(find.byKey(const Key('nav-analytics')));
    await tester.pumpAndSettle();

    expect(find.text('Analisis keuangan'), findsOneWidget);
    expect(find.text('Rp 9.336.500'), findsOneWidget);
    expect(find.text('Rp 9.750.000'), findsNWidgets(2));
    expect(find.text('Rp 413.500'), findsNWidgets(3));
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
    await tester.pumpWidget(const MyApp(authService: _testAuthService));
    await openDashboard(tester);

    await tester.tap(find.byKey(const Key('nav-profile')));
    await tester.pumpAndSettle();

    expect(find.text('Profil'), findsNWidgets(2));
    expect(find.text('Raka Pratama'), findsOneWidget);

    await tester.tap(find.byKey(const Key('editProfileButton')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('profileNameField')),
      'Nadia Putri',
    );
    await tester.tap(find.byKey(const Key('saveProfileButton')));
    await tester.pumpAndSettle();
    expect(find.text('Profil berhasil diperbarui.'), findsOneWidget);
    expect(find.text('Nadia Putri'), findsOneWidget);
    expect(_TestAuthService.updatedDisplayName, 'Nadia Putri');

    await tester.tap(find.byKey(const Key('nav-home')));
    await tester.pumpAndSettle();
    expect(find.text('Halo, Nadia'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav-profile')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('logoutButton')));
    await tester.tap(find.byKey(const Key('logoutButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmLogoutButton')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('emailField')), findsOneWidget);
  });

  testWidgets('dark mode applies throughout the app and can be turned off', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp(authService: _testAuthService));
    await openDashboard(tester);

    await tester.tap(find.byKey(const Key('nav-profile')));
    await tester.pumpAndSettle();

    final darkModeSwitch = find.byKey(const Key('darkModeSwitch'));
    await tester.ensureVisible(darkModeSwitch);
    await tester.tap(darkModeSwitch);
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(darkModeSwitch)).brightness,
      Brightness.dark,
    );
    expect(tester.widget<SwitchListTile>(darkModeSwitch).value, isTrue);

    await tester.tap(darkModeSwitch);
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(darkModeSwitch)).brightness,
      Brightness.light,
    );
  });

  testWidgets(
    'notification center explains that push notifications are unavailable',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp(authService: _testAuthService));
      await openDashboard(tester);

      await tester.tap(find.byTooltip('Notifikasi'));
      await tester.pumpAndSettle();

      expect(find.text('Notifikasi'), findsOneWidget);
      expect(find.text('Notifikasi belum tersedia'), findsOneWidget);
      expect(find.byKey(const Key('markAllNotificationsRead')), findsNothing);
    },
  );

  testWidgets(
    'profile security page changes password and marks 2FA unavailable',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp(authService: _testAuthService));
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
      expect(_TestAuthService.changedPassword, 'passwordbaru');

      expect(find.byKey(const Key('twoFactorUnavailable')), findsOneWidget);
      expect(
        find.text('Belum tersedia untuk konfigurasi Firebase saat ini.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('wallet page can add and switch active wallet', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp(authService: _testAuthService));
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
    expect(find.text('Dompet berhasil disimpan.'), findsOneWidget);
  });

  testWidgets('support and about pages can be opened from profile', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp(authService: _testAuthService));
    await openDashboard(tester);

    await tester.tap(find.byKey(const Key('nav-profile')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Pusat bantuan'));
    await tester.tap(find.text('Pusat bantuan'));
    await tester.pumpAndSettle();
    expect(find.text('Pertanyaan umum'), findsOneWidget);

    await tester.tap(find.byKey(const Key('faq0')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Buka halaman Transaksi, tekan tombol tambah, lalu isi data transaksi dan simpan.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Tentang aplikasi'));
    await tester.tap(find.text('Tentang aplikasi'));
    await tester.pumpAndSettle();
    expect(find.text('Transaction Raka'), findsOneWidget);
    expect(find.text('Versi 1.0.0'), findsOneWidget);
  });

  testWidgets('login supports registration and password reset', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp(authService: _testAuthService));

    await tester.ensureVisible(find.text('Lupa kata sandi?'));
    await tester.tap(find.text('Lupa kata sandi?'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('resetEmailField')),
      'raka@email.com',
    );
    await tester.tap(find.byKey(const Key('sendResetButton')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tautan reset dikirim'), findsOneWidget);

    await tester.ensureVisible(find.text('Daftar'));
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('registerNameField')),
      'Raka Baru',
    );
    await tester.enterText(
      find.byKey(const Key('registerEmailField')),
      'raka.baru@email.com',
    );
    await tester.enterText(
      find.byKey(const Key('registerPasswordField')),
      '123456',
    );
    await tester.tap(find.byKey(const Key('submitRegisterButton')));
    await tester.pumpAndSettle();
    expect(find.text('Daftar akun'), findsNothing);
  });

  testWidgets(
    'dashboard quick actions support transfer, payment, and exchange',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MyApp(
          authService: _testAuthService,
          exchangeRateService: _testExchangeRateService,
        ),
      );
      await openDashboard(tester);

      await tester.ensureVisible(find.text('Transfer'));
      await tester.tap(find.text('Transfer'));
      await tester.pumpAndSettle();
      expect(find.textContaining('belum terhubung'), findsOneWidget);
      await tester.tap(find.text('Mengerti'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Bayar'));
      await tester.tap(find.text('Bayar'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('paymentNameField')),
        'Tagihan Internet',
      );
      await tester.enterText(
        find.byKey(const Key('paymentAmountField')),
        '350000',
      );
      await tester.tap(find.byKey(const Key('submitPaymentButton')));
      await tester.pumpAndSettle();
      expect(
        find.text('Pembayaran dicatat ke riwayat transaksi.'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Kurs'));
      await tester.tap(find.text('Kurs'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('exchangeAmountField')),
        '16400',
      );
      await tester.pumpAndSettle();
      expect(find.text('1.00 USD'), findsOneWidget);
      expect(find.text('Frankfurter · 10/12/2026'), findsOneWidget);
    },
  );

  testWidgets('receipt can be viewed and analytics period can change', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp(authService: _testAuthService));
    await openDashboard(tester);
    await addTransactionFromDashboard(
      tester,
      title: 'Transaksi untuk bukti',
      amount: '10000',
      isIncome: true,
    );

    final transactionTitle = find.text('Transaksi untuk bukti');
    await tester.ensureVisible(transactionTitle);
    await tester.tap(transactionTitle);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('downloadReceiptButton')));
    await tester.tap(find.byKey(const Key('downloadReceiptButton')));
    await tester.pumpAndSettle();
    expect(find.text('Bukti transaksi'), findsOneWidget);
    await tester.tap(find.byKey(const Key('closeReceiptButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav-analytics')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('analyticsPeriodButton')));
    await tester.pumpAndSettle();
    final previousMonth = DateTime(
      DateTime.now().year,
      DateTime.now().month - 1,
    );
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
    await tester.tap(
      find.byKey(
        Key('period${months[previousMonth.month - 1]}${previousMonth.year}'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('${months[previousMonth.month - 1]} ${previousMonth.year}'),
      findsOneWidget,
    );
  });
}
