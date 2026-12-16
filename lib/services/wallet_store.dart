// Model dompet dan pengelola penyimpanan dompet lokal/cloud per akun pengguna.
import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Data dompet yang disimpan; dompet hanya label, bukan saldo bank sungguhan.
class Wallet {
  const Wallet({
    required this.id,
    required this.name,
    required this.type,
    required this.isActive,
  });

  final String id;
  final String name;
  final String type;
  final bool isActive;

  Wallet copyWith({bool? isActive}) => Wallet(
    id: id,
    name: name,
    type: type,
    isActive: isActive ?? this.isActive,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'type': type,
    'isActive': isActive,
  };

  factory Wallet.fromJson(Map<String, dynamic> json) {
    if (json['id'] is! String ||
        json['name'] is! String ||
        json['type'] is! String ||
        json['isActive'] is! bool) {
      throw const FormatException('Data dompet tersimpan tidak valid.');
    }
    return Wallet(
      id: json['id'] as String,
      name: json['name'] as String,
      type: json['type'] as String,
      isActive: json['isActive'] as bool,
    );
  }
}

class WalletStore extends ChangeNotifier {
  WalletStore({
    Future<SharedPreferences> Function()? preferencesProvider,
    this.firestore,
  }) : _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  static const _keyPrefix = 'wallets_v1_';

  final Future<SharedPreferences> Function() _preferencesProvider;
  final FirebaseFirestore? firestore;
  List<Wallet> _wallets = const [];
  SharedPreferences? _preferences;
  String? _storageKey;
  String? _loadedUserId;
  bool _usingLocalFallback = false;
  bool _disposed = false;
  Future<void> _operationTail = Future<void>.value();
  final _writeErrors = StreamController<String>.broadcast();

  List<Wallet> get wallets => List<Wallet>.unmodifiable(_wallets);
  Stream<String> get writeErrors => _writeErrors.stream;

  @override
  void dispose() {
    _disposed = true;
    unawaited(_writeErrors.close());
    super.dispose();
  }

  Future<void> loadForUser(String userId) => _runSerialized(() async {
    if (userId.trim().isEmpty) {
      throw const WalletStoreException(
        'Tidak dapat memuat dompet tanpa identitas akun.',
      );
    }

    // Gunakan Firestore jika tersedia; selain itu data disimpan di perangkat.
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
    final List<Wallet> loaded;
    if (encoded == null) {
      loaded = const [
        Wallet(
          id: 'primary',
          name: 'Dompet Utama',
          type: 'Tunai',
          isActive: true,
        ),
        Wallet(id: 'savings', name: 'Tabungan', type: 'Bank', isActive: false),
      ];
      await _persist(preferences, storageKey, loaded);
    } else {
      final Object? decoded;
      try {
        decoded = jsonDecode(encoded);
      } on FormatException catch (error) {
        throw WalletStoreException(
          'Data dompet tersimpan tidak bisa dibaca: ${error.message}',
        );
      }
      if (decoded is! List) {
        throw const WalletStoreException(
          'Format data dompet tersimpan tidak valid.',
        );
      }
      try {
        loaded = [
          for (final item in decoded)
            if (item is Map<String, dynamic>)
              Wallet.fromJson(item)
            else
              throw const FormatException('Data dompet tersimpan tidak valid.'),
        ];
      } on FormatException catch (error) {
        throw WalletStoreException(error.message);
      }
      if (loaded.map((wallet) => wallet.id).toSet().length != loaded.length ||
          loaded.where((wallet) => wallet.isActive).length > 1) {
        throw const WalletStoreException(
          'Data dompet tersimpan memiliki identitas atau pilihan aktif yang bertentangan.',
        );
      }
    }

    _preferences = preferences;
    _storageKey = storageKey;
    _loadedUserId = userId;
    _usingLocalFallback = false;
    _wallets = loaded;
    notifyListeners();
  }

  Future<void> _loadFromCloud(String userId) async {
    final preferences = await _preferencesProvider();
    final storageKey = '$_keyPrefix$userId';
    final hasLegacyData = preferences.containsKey(storageKey);
    final collection = _walletCollection(userId);

    try {
      // Salin data SharedPreferences lama sebelum menghapusnya dari perangkat.
      if (hasLegacyData) {
        final legacyStore = WalletStore(
          preferencesProvider: _preferencesProvider,
        );
        await legacyStore._loadFromPreferences(userId);
        final serverSnapshot = await collection.get(
          const GetOptions(source: Source.server),
        );
        await _migrateLegacyWallets(
          collection,
          serverSnapshot,
          legacyStore._wallets,
        );
        final removed = await preferences.remove(storageKey);
        if (!removed && preferences.containsKey(storageKey)) {
          throw const WalletStoreException(
            'Dompet sudah tersalin ke cloud, tetapi salinan perangkat belum bisa dihapus.',
          );
        }
      }

      var snapshot = await collection.get();
      if (snapshot.docs.isEmpty &&
          snapshot.metadata.isFromCache &&
          !hasLegacyData) {
        await _useLocalFallback(userId);
        return;
      }
      if (snapshot.docs.isEmpty && !hasLegacyData) {
        final defaults = _defaultWallets;
        final batch = firestore!.batch();
        for (final wallet in defaults) {
          batch.set(collection.doc(wallet.id), wallet.toJson());
        }
        await batch.commit();
        snapshot = await collection.get();
      }

      final loaded = [
        for (final document in snapshot.docs) _walletFromDocument(document),
      ];
      _validateWallets(loaded);
      _preferences = null;
      _storageKey = null;
      _loadedUserId = userId;
      _usingLocalFallback = false;
      _wallets = loaded;
      notifyListeners();
    } on FirebaseException catch (error) {
      if (!_isOfflineError(error)) rethrow;
      await _useLocalFallback(userId);
    }
  }

  Future<void> _migrateLegacyWallets(
    CollectionReference<Map<String, dynamic>> collection,
    QuerySnapshot<Map<String, dynamic>> serverSnapshot,
    List<Wallet> legacyWallets,
  ) async {
    // Hindari menimpa data cloud yang berbeda dan verifikasi hasil migrasi.
    final existing = {
      for (final document in serverSnapshot.docs)
        document.id: _walletFromDocument(document),
    };
    final missing = <Wallet>[];
    for (final wallet in legacyWallets) {
      final cloudWallet = existing[wallet.id];
      if (cloudWallet == null) {
        missing.add(wallet);
      } else if (!_sameWallet(wallet, cloudWallet)) {
        throw WalletStoreException(
          'Dompet "${wallet.name}" sudah berbeda di cloud. '
          'Salinan lokal tetap utuh agar data tidak tertimpa.',
        );
      }
    }

    for (var start = 0; start < missing.length; start += 450) {
      final end = (start + 450).clamp(0, missing.length);
      final batch = firestore!.batch();
      for (final wallet in missing.sublist(start, end)) {
        batch.set(collection.doc(wallet.id), wallet.toJson());
      }
      await batch.commit();
    }

    final verified = await collection.get(
      const GetOptions(source: Source.server),
    );
    final verifiedWallets = {
      for (final document in verified.docs)
        document.id: _walletFromDocument(document),
    };
    if (legacyWallets.any((wallet) {
      final verified = verifiedWallets[wallet.id];
      return verified == null || !_sameWallet(wallet, verified);
    })) {
      throw const WalletStoreException(
        'Migrasi dompet belum terverifikasi; data lokal dipertahankan.',
      );
    }
  }

  static const _defaultWallets = [
    Wallet(id: 'primary', name: 'Dompet Utama', type: 'Tunai', isActive: true),
    Wallet(id: 'savings', name: 'Tabungan', type: 'Bank', isActive: false),
  ];

  Wallet _walletFromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final wallet = Wallet.fromJson(document.data());
    if (wallet.id != document.id) {
      throw const WalletStoreException(
        'ID dompet di cloud tidak cocok dengan dokumennya.',
      );
    }
    return wallet;
  }

  void _validateWallets(List<Wallet> wallets) {
    if (wallets.map((wallet) => wallet.id).toSet().length != wallets.length ||
        wallets.where((wallet) => wallet.isActive).length > 1) {
      throw const WalletStoreException(
        'Data dompet cloud memiliki identitas atau pilihan aktif yang bertentangan.',
      );
    }
  }

  bool _sameWallet(Wallet first, Wallet second) =>
      first.id == second.id &&
      first.name == second.name &&
      first.type == second.type &&
      first.isActive == second.isActive;

  Future<void> _useLocalFallback(String userId) async {
    // Saat Firestore offline, aplikasi tetap dapat membaca/menulis data lokal.
    final localStore = WalletStore(preferencesProvider: _preferencesProvider);
    await localStore._loadFromPreferences(userId);
    _preferences = localStore._preferences;
    _storageKey = localStore._storageKey;
    _loadedUserId = userId;
    _usingLocalFallback = true;
    _wallets = localStore._wallets;
    notifyListeners();
  }

  bool _isOfflineError(FirebaseException error) =>
      error.code == 'unavailable' || error.code == 'deadline-exceeded';

  CollectionReference<Map<String, dynamic>> _walletCollection(String userId) =>
      firestore!.collection('users').doc(userId).collection('wallets');

  Future<void> add({required String name, required String type}) =>
      _runSerialized(() async {
        _ensureLoaded();
        final normalizedName = name.trim();
        if (normalizedName.isEmpty) {
          throw const WalletStoreException('Nama dompet wajib diisi.');
        }
        if (_wallets.any(
          (wallet) => wallet.name.toLowerCase() == normalizedName.toLowerCase(),
        )) {
          throw const WalletStoreException('Nama dompet sudah digunakan.');
        }
        // ID berbasis waktu mengurangi kemungkinan bentrok antar-dompet.
        final id =
            '${DateTime.now().microsecondsSinceEpoch}-${_wallets.length}';
        final updated = [
          ..._wallets,
          Wallet(id: id, name: normalizedName, type: type, isActive: false),
        ];
        if (firestore != null && !_usingLocalFallback) {
          _wallets = updated;
          notifyListeners();
          _trackCloudWrite(
            _walletCollection(_loadedUserId!)
                .doc(id)
                .set(updated.last.toJson()),
            rollback: () {
              _wallets = _wallets.where((wallet) => wallet.id != id).toList();
            },
          );
          return;
        }
        await _persist(_preferences!, _storageKey!, updated);
        _wallets = updated;
        notifyListeners();
      });

  Future<void> setActive(String id) => _runSerialized(() async {
    _ensureLoaded();
    if (!_wallets.any((wallet) => wallet.id == id)) {
      throw const WalletStoreException('Dompet yang dipilih tidak ditemukan.');
    }
    // Pastikan tepat satu dompet aktif dengan menonaktifkan dompet lainnya.
    final updated = [
      for (final wallet in _wallets) wallet.copyWith(isActive: wallet.id == id),
    ];
    if (firestore != null && !_usingLocalFallback) {
      final previousActiveWallets = _wallets.where((wallet) => wallet.isActive);
      final previousActiveId = previousActiveWallets.isEmpty
          ? null
          : previousActiveWallets.first.id;
      _wallets = updated;
      notifyListeners();
      final batch = firestore!.batch();
      for (final wallet in updated) {
        batch.set(
          _walletCollection(_loadedUserId!).doc(wallet.id),
          wallet.toJson(),
        );
      }
      _trackCloudWrite(
        batch.commit(),
        rollback: () {
          final currentActiveWallets = _wallets.where(
            (wallet) => wallet.isActive,
          );
          final currentActiveId = currentActiveWallets.isEmpty
              ? null
              : currentActiveWallets.first.id;
          if (currentActiveId == id) {
            _wallets = [
              for (final wallet in _wallets)
                wallet.copyWith(isActive: wallet.id == previousActiveId),
            ];
            notifyListeners();
          }
        },
      );
      return;
    }
    await _persist(_preferences!, _storageKey!, updated);
    _wallets = updated;
    notifyListeners();
  });

  void _trackCloudWrite(
    Future<void> pendingWrite, {
    required void Function() rollback,
  }) {
    // Perubahan UI dilakukan optimistis; jika sinkronisasi gagal, pulihkan state.
    unawaited(
      pendingWrite.then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          if (_disposed) return;
          rollback();
          notifyListeners();
          _writeErrors.add('Gagal menyinkronkan dompet: $error');
        },
      ),
    );
  }

  Future<void> _runSerialized(Future<void> Function() operation) {
    // Antrikan perubahan agar operasi simpan tidak saling mendahului.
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
      throw const WalletStoreException('Data dompet belum dimuat.');
    }
  }

  Future<void> _persist(
    SharedPreferences preferences,
    String storageKey,
    List<Wallet> wallets,
  ) async {
    final saved = await preferences.setString(
      storageKey,
      jsonEncode(wallets.map((wallet) => wallet.toJson()).toList()),
    );
    if (!saved) {
      throw const WalletStoreException(
        'Perubahan dompet gagal disimpan di perangkat.',
      );
    }
  }
}

class WalletStoreException implements Exception {
  const WalletStoreException(this.message);

  final String message;

  @override
  String toString() => message;
}

class WalletStoreScope extends InheritedWidget {
  const WalletStoreScope({
    required this.store,
    required super.child,
    super.key,
  });

  final WalletStore store;

  static WalletStore of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<WalletStoreScope>();
    assert(scope != null, 'WalletStoreScope is missing from the widget tree.');
    return scope!.store;
  }

  @override
  bool updateShouldNotify(WalletStoreScope oldWidget) =>
      !identical(store, oldWidget.store);
}
