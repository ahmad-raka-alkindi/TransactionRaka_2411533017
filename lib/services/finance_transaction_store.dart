import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:transactionraka_2411533017/data/transaction_data.dart';

class FinanceTransactionStore extends ChangeNotifier {
  FinanceTransactionStore({
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  static const _keyPrefix = 'finance_transactions_v1_';

  final Future<SharedPreferences> Function() _preferencesProvider;
  List<FinanceTransaction> _transactions = [...initialSampleTransactions];
  SharedPreferences? _preferences;
  String? _storageKey;

  List<FinanceTransaction> get transactions =>
      List<FinanceTransaction>.unmodifiable(_transactions);

  int get incomeTotal => _transactions
      .where((transaction) => transaction.isIncome)
      .fold(0, (total, transaction) => total + transaction.amountInIdr);

  int get expenseTotal => _transactions
      .where((transaction) => !transaction.isIncome)
      .fold(0, (total, transaction) => total + transaction.amountInIdr);

  int get balance => incomeTotal - expenseTotal;

  Future<void> loadForUser(String userId) async {
    if (userId.trim().isEmpty) {
      throw const FinanceTransactionStoreException(
        'Tidak dapat memuat transaksi tanpa identitas akun.',
      );
    }

    final preferences = await _preferencesProvider();
    final storageKey = '$_keyPrefix$userId';
    final encoded = preferences.getString(storageKey);
    final List<FinanceTransaction> loaded;

    if (encoded == null) {
      loaded = [...initialSampleTransactions];
      await _persist(preferences, storageKey, loaded);
    } else {
      final Object? decoded;
      try {
        decoded = jsonDecode(encoded);
      } on FormatException catch (error) {
        throw FinanceTransactionStoreException(
          'Data transaksi tersimpan tidak bisa dibaca: ${error.message}',
        );
      }
      if (decoded is! List) {
        throw const FinanceTransactionStoreException(
          'Format data transaksi tersimpan tidak valid.',
        );
      }
      loaded = [
        for (final item in decoded)
          if (item is Map<String, dynamic>)
            FinanceTransaction.fromJson(item)
          else
            throw const FinanceTransactionStoreException(
              'Ada transaksi tersimpan dengan format tidak valid.',
            ),
      ];
    }

    _preferences = preferences;
    _storageKey = storageKey;
    _transactions = loaded;
    notifyListeners();
  }

  Future<void> add(FinanceTransaction transaction) async {
    _ensureLoaded();
    if (_transactions.any((item) => item.id == transaction.id)) {
      throw const FinanceTransactionStoreException(
        'ID transaksi sudah digunakan.',
      );
    }
    final updated = [transaction, ..._transactions];
    await _persist(_preferences!, _storageKey!, updated);
    _transactions = updated;
    notifyListeners();
  }

  Future<void> delete(String id) async {
    _ensureLoaded();
    final updated = _transactions.where((item) => item.id != id).toList();
    if (updated.length == _transactions.length) return;
    await _persist(_preferences!, _storageKey!, updated);
    _transactions = updated;
    notifyListeners();
  }

  Future<void> update(FinanceTransaction transaction) async {
    _ensureLoaded();
    final index = _transactions.indexWhere((item) => item.id == transaction.id);
    if (index < 0) {
      throw const FinanceTransactionStoreException(
        'Transaksi yang akan diperbarui tidak ditemukan.',
      );
    }
    final updated = [..._transactions]..[index] = transaction;
    await _persist(_preferences!, _storageKey!, updated);
    _transactions = updated;
    notifyListeners();
  }

  void _ensureLoaded() {
    if (_preferences == null || _storageKey == null) {
      throw const FinanceTransactionStoreException(
        'Data transaksi belum dimuat untuk akun ini.',
      );
    }
  }

  Future<void> _persist(
    SharedPreferences preferences,
    String storageKey,
    List<FinanceTransaction> transactions,
  ) async {
    final saved = await preferences.setString(
      storageKey,
      jsonEncode(
        transactions.map((transaction) => transaction.toJson()).toList(),
      ),
    );
    if (!saved) {
      throw const FinanceTransactionStoreException(
        'Perubahan transaksi gagal disimpan di perangkat.',
      );
    }
  }
}

class FinanceTransactionStoreException implements Exception {
  const FinanceTransactionStoreException(this.message);

  final String message;

  @override
  String toString() => message;
}

class FinanceTransactionStoreScope
    extends InheritedNotifier<FinanceTransactionStore> {
  const FinanceTransactionStoreScope({
    required FinanceTransactionStore store,
    required super.child,
    super.key,
  }) : super(notifier: store);

  static FinanceTransactionStore of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<FinanceTransactionStoreScope>();
    assert(
      scope != null,
      'FinanceTransactionStoreScope is missing from the widget tree.',
    );
    return scope!.notifier!;
  }
}
