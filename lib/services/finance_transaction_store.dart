// Mengelola transaksi per akun, perhitungan saldo, dan sinkronisasi lokal/cloud.
import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:transactionraka_2411533017/data/transaction_data.dart';

class FinanceTransactionStore extends ChangeNotifier {
  FinanceTransactionStore({
    Future<SharedPreferences> Function()? preferencesProvider,
    this.firestore,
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
  final FirebaseFirestore? firestore;
  List<FinanceTransaction> _transactions = const [];
  SharedPreferences? _preferences;
  String? _storageKey;
  String? _loadedUserId;
  bool _usingLocalFallback = false;
  bool _disposed = false;
  Future<void> _operationTail = Future<void>.value();
  final _writeErrors = StreamController<String>.broadcast();

  Stream<String> get writeErrors => _writeErrors.stream;

  List<FinanceTransaction> get transactions {
    // Salinan diurutkan terbaru lebih dahulu agar urutan internal tidak berubah.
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

  @override
  void dispose() {
    _disposed = true;
    unawaited(_writeErrors.close());
    super.dispose();
  }

  Future<void> loadForUser(String userId) => _runSerialized(() async {
    if (userId.trim().isEmpty) {
      throw const FinanceTransactionStoreException(
        'Tidak dapat memuat transaksi tanpa identitas akun.',
      );
    }

    if (firestore != null) {
      await _loadFromCloud(userId);
      return;
    }
    await _loadFromPreferences(userId);
  });

  Future<void> _loadFromPreferences(String userId) async {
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

    // Buang transaksi contoh lama dan validasi ID serta nominal sebelum dipakai.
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
    _loadedUserId = userId;
    _usingLocalFallback = false;
    _transactions = migrated;
    notifyListeners();
  }

  Future<void> _loadFromCloud(String userId) async {
    final preferences = await _preferencesProvider();
    final storageKey = '$_keyPrefix$userId';
    final hasLegacyData = preferences.containsKey(storageKey);
    final collection = _transactionCollection(userId);

    try {
      // Migrasikan data lokal lama sebelum beralih sepenuhnya ke Firestore.
      if (hasLegacyData) {
        final legacyStore = FinanceTransactionStore(
          preferencesProvider: _preferencesProvider,
        );
        await legacyStore._loadFromPreferences(userId);
        final legacyTransactions = legacyStore._transactions;

        final serverSnapshot = await collection.get(
          const GetOptions(source: Source.server),
        );
        await _migrateLegacyTransactions(
          collection,
          serverSnapshot,
          legacyTransactions,
        );
        final removed = await preferences.remove(storageKey);
        if (!removed && preferences.containsKey(storageKey)) {
          throw const FinanceTransactionStoreException(
            'Data lama sudah tersalin ke cloud, tetapi salinan perangkat belum bisa dihapus.',
          );
        }
      }

      final snapshot = await collection.get();
      final loaded = <FinanceTransaction>[];
      for (final document in snapshot.docs) {
        final transaction = FinanceTransaction.fromJson(document.data());
        if (transaction.id != document.id) {
          throw const FinanceTransactionStoreException(
            'ID transaksi di cloud tidak cocok dengan dokumennya.',
          );
        }
        loaded.add(transaction);
      }
      _validateLoadedTransactions(loaded);
      _preferences = null;
      _storageKey = null;
      _loadedUserId = userId;
      _usingLocalFallback = false;
      _transactions = loaded;
      notifyListeners();
    } on FirebaseException catch (error) {
      if (!_isOfflineError(error)) rethrow;
      await _useLocalFallback(userId);
    }
  }

  Future<void> _migrateLegacyTransactions(
    CollectionReference<Map<String, dynamic>> collection,
    QuerySnapshot<Map<String, dynamic>> serverSnapshot,
    List<FinanceTransaction> legacyTransactions,
  ) async {
    // Data yang berbeda di cloud tidak ditimpa; transaksi lama harus terverifikasi.
    final existing = {
      for (final document in serverSnapshot.docs)
        document.id: FinanceTransaction.fromJson(document.data()),
    };
    final missing = <FinanceTransaction>[];
    for (final transaction in legacyTransactions) {
      final cloudTransaction = existing[transaction.id];
      if (cloudTransaction == null) {
        missing.add(transaction);
      } else if (!_sameTransaction(transaction, cloudTransaction)) {
        throw FinanceTransactionStoreException(
          'Transaksi "${transaction.title}" sudah berbeda di cloud. '
          'Salinan lokal tetap utuh agar data tidak tertimpa.',
        );
      }
    }

    for (var start = 0; start < missing.length; start += 450) {
      final end = (start + 450).clamp(0, missing.length);
      final batch = firestore!.batch();
      for (final transaction in missing.sublist(start, end)) {
        batch.set(collection.doc(transaction.id), transaction.toJson());
      }
      await batch.commit();
    }

    final verified = await collection.get(
      const GetOptions(source: Source.server),
    );
    final verifiedTransactions = {
      for (final document in verified.docs)
        document.id: FinanceTransaction.fromJson(document.data()),
    };
    if (legacyTransactions.any((transaction) {
      final verified = verifiedTransactions[transaction.id];
      return verified == null || !_sameTransaction(transaction, verified);
    })) {
      throw const FinanceTransactionStoreException(
        'Migrasi transaksi belum terverifikasi; data lokal dipertahankan.',
      );
    }
  }

  bool _sameTransaction(FinanceTransaction first, FinanceTransaction second) {
    final firstJson = first.toJson();
    final secondJson = second.toJson();
    return firstJson.length == secondJson.length &&
        firstJson.entries.every(
          (entry) => secondJson[entry.key] == entry.value,
        );
  }

  void _validateLoadedTransactions(List<FinanceTransaction> loaded) {
    if (loaded.map((transaction) => transaction.id).toSet().length !=
        loaded.length) {
      throw const FinanceTransactionStoreException(
        'Data transaksi cloud memiliki ID duplikat.',
      );
    }
    if (loaded.any(
      (transaction) => transaction.amountInIdr > _maximumSafeAmount,
    )) {
      throw const FinanceTransactionStoreException(
        'Data transaksi cloud melebihi batas nilai yang dapat dihitung dengan aman.',
      );
    }
  }

  Future<void> _useLocalFallback(String userId) async {
    // Sediakan akses data perangkat jika Firestore sementara tidak terjangkau.
    final localStore = FinanceTransactionStore(
      preferencesProvider: _preferencesProvider,
    );
    await localStore._loadFromPreferences(userId);
    _preferences = localStore._preferences;
    _storageKey = localStore._storageKey;
    _loadedUserId = userId;
    _usingLocalFallback = true;
    _transactions = localStore._transactions;
    notifyListeners();
  }

  bool _isOfflineError(FirebaseException error) =>
      error.code == 'unavailable' || error.code == 'deadline-exceeded';

  CollectionReference<Map<String, dynamic>> _transactionCollection(
    String userId,
  ) => firestore!.collection('users').doc(userId).collection('transactions');

  Future<void> add(FinanceTransaction transaction) => _runSerialized(() async {
    _ensureLoaded();
    _validateTransaction(transaction);
    if (_transactions.any((item) => item.id == transaction.id)) {
      throw const FinanceTransactionStoreException(
        'ID transaksi sudah digunakan.',
      );
    }
    // Perbarui UI segera; kegagalan simpan cloud akan memicu rollback.
    final updated = [transaction, ..._transactions];
    if (firestore != null && !_usingLocalFallback) {
      _transactions = updated;
      notifyListeners();
      _trackCloudWrite(
        _transactionCollection(_loadedUserId!)
            .doc(transaction.id)
            .set(transaction.toJson()),
        rollback: () {
          _transactions = _transactions
              .where((item) => item.id != transaction.id)
              .toList();
        },
      );
      return;
    }
    await _persist(_preferences!, _storageKey!, updated);
    _transactions = updated;
    notifyListeners();
  });

  Future<void> delete(String id) => _runSerialized(() async {
    _ensureLoaded();
    final updated = _transactions.where((item) => item.id != id).toList();
    if (updated.length == _transactions.length) return;
    if (firestore != null && !_usingLocalFallback) {
      final deleted = _transactions.firstWhere((item) => item.id == id);
      _transactions = updated;
      notifyListeners();
      _trackCloudWrite(
        _transactionCollection(_loadedUserId!).doc(id).delete(),
        rollback: () {
          if (!_transactions.any((item) => item.id == id)) {
            _transactions = [..._transactions, deleted];
          }
        },
      );
      return;
    }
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
        if (firestore != null && !_usingLocalFallback) {
          final previous = _transactions[index];
          _transactions = updated;
          notifyListeners();
          _trackCloudWrite(
            _transactionCollection(_loadedUserId!)
                .doc(transaction.id)
                .set(transaction.toJson()),
            rollback: () {
              final currentIndex = _transactions.indexWhere(
                (item) => item.id == transaction.id,
              );
              if (currentIndex >= 0 &&
                  identical(_transactions[currentIndex], transaction)) {
                _transactions = [..._transactions]..[currentIndex] = previous;
              }
            },
          );
          return;
        }
        await _persist(_preferences!, _storageKey!, updated);
        _transactions = updated;
        notifyListeners();
      });

  void _trackCloudWrite(
    Future<void> pendingWrite, {
    required VoidCallback rollback,
  }) {
    // Beri tahu UI bila penulisan cloud gagal dan kembalikan state sebelumnya.
    unawaited(
      pendingWrite.then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          if (_disposed) return;
          rollback();
          notifyListeners();
          _writeErrors.add('Gagal menyinkronkan transaksi: $error');
        },
      ),
    );
  }

  Future<void> _runSerialized(Future<void> Function() operation) {
    // Serialisasi operasi menjaga urutan baca/simpan dan mencegah benturan.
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
    if (_loadedUserId == null ||
        (firestore == null || _usingLocalFallback) &&
            (_preferences == null || _storageKey == null)) {
      throw const FinanceTransactionStoreException(
        'Data transaksi belum dimuat untuk akun ini.',
      );
    }
  }

  void _validateTransaction(FinanceTransaction transaction) {
    if (transaction.id.trim().isEmpty ||
        transaction.id.contains('/') ||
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
