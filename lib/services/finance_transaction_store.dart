import 'dart:async';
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
  static const _legacySampleIds = {
    'sample-salary',
    'sample-groceries',
    'sample-subscription',
    'sample-freelance',
  };
  static const _maximumSafeAmount = 9007199254740991;

  final Future<SharedPreferences> Function() _preferencesProvider;
  List<FinanceTransaction> _transactions = const [];
  SharedPreferences? _preferences;
  String? _storageKey;
  Future<void> _operationTail = Future<void>.value();

  List<FinanceTransaction> get transactions {
    final ordered = [..._transactions]
      ..sort((first, second) => second.occurredAt.compareTo(first.occurredAt));
    return List<FinanceTransaction>.unmodifiable(ordered);
  }

  int get incomeTotal => _transactions
      .where((transaction) => transaction.isIncome)
      .fold(0, (total, transaction) => total + transaction.amountInIdr);

  int get expenseTotal => _transactions
      .where((transaction) => !transaction.isIncome)
      .fold(0, (total, transaction) => total + transaction.amountInIdr);

  int get balance => incomeTotal - expenseTotal;

  Future<void> loadForUser(String userId) => _runSerialized(() async {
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
      loaded = [];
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
      try {
        loaded = [
          for (final item in decoded)
            if (item is Map<String, dynamic>)
              FinanceTransaction.fromJson(item)
            else
              throw const FinanceTransactionStoreException(
                'Ada transaksi tersimpan dengan format tidak valid.',
              ),
        ];
      } on FormatException catch (error) {
        throw FinanceTransactionStoreException(
          'Data transaksi tersimpan tidak valid: ${error.message}',
        );
      }
    }

    final migrated = loaded
        .where((transaction) => !_legacySampleIds.contains(transaction.id))
        .toList();
    if (migrated.length != loaded.length) {
      await _persist(preferences, storageKey, migrated);
    }
    if (migrated.map((transaction) => transaction.id).toSet().length !=
        migrated.length) {
      throw const FinanceTransactionStoreException(
        'Data transaksi tersimpan memiliki ID duplikat.',
      );
    }
    if (migrated.any(
      (transaction) => transaction.amountInIdr > _maximumSafeAmount,
    )) {
      throw const FinanceTransactionStoreException(
        'Data transaksi tersimpan melebihi batas nilai yang dapat dihitung dengan aman.',
      );
    }

    _preferences = preferences;
    _storageKey = storageKey;
    _transactions = migrated;
    notifyListeners();
  });

  Future<void> add(FinanceTransaction transaction) => _runSerialized(() async {
    _ensureLoaded();
    _validateTransaction(transaction);
    if (_transactions.any((item) => item.id == transaction.id)) {
      throw const FinanceTransactionStoreException(
        'ID transaksi sudah digunakan.',
      );
    }
    final updated = [transaction, ..._transactions];
    await _persist(_preferences!, _storageKey!, updated);
    _transactions = updated;
    notifyListeners();
  });

  Future<void> delete(String id) => _runSerialized(() async {
    _ensureLoaded();
    final updated = _transactions.where((item) => item.id != id).toList();
    if (updated.length == _transactions.length) return;
    await _persist(_preferences!, _storageKey!, updated);
    _transactions = updated;
    notifyListeners();
  });

  Future<void> update(FinanceTransaction transaction) =>
      _runSerialized(() async {
        _ensureLoaded();
        _validateTransaction(transaction);
        final index = _transactions.indexWhere(
          (item) => item.id == transaction.id,
        );
        if (index < 0) {
          throw const FinanceTransactionStoreException(
            'Transaksi yang akan diperbarui tidak ditemukan.',
          );
        }
        final updated = [..._transactions]..[index] = transaction;
        await _persist(_preferences!, _storageKey!, updated);
        _transactions = updated;
        notifyListeners();
      });

  Future<void> _runSerialized(Future<void> Function() operation) {
    final previous = _operationTail;
    final completion = Completer<void>();
    _operationTail = completion.future;
    return () async {
      await previous;
      try {
        await operation();
      } finally {
        completion.complete();
      }
    }();
  }

  void _ensureLoaded() {
    if (_preferences == null || _storageKey == null) {
      throw const FinanceTransactionStoreException(
        'Data transaksi belum dimuat untuk akun ini.',
      );
    }
  }

  void _validateTransaction(FinanceTransaction transaction) {
    if (transaction.id.trim().isEmpty ||
        transaction.title.trim().isEmpty ||
        transaction.category.trim().isEmpty) {
      throw const FinanceTransactionStoreException(
        'ID, nama, dan kategori transaksi wajib diisi.',
      );
    }

    final int amount;
    try {
      amount = transaction.amountInIdr;
    } on FormatException catch (error) {
      throw FinanceTransactionStoreException(error.message);
    }
    if (amount > _maximumSafeAmount) {
      throw const FinanceTransactionStoreException(
        'Nilai transaksi melebihi batas yang dapat dihitung dengan aman.',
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
