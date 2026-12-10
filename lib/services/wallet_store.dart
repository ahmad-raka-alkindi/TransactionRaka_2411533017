import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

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

class WalletStore {
  WalletStore({Future<SharedPreferences> Function()? preferencesProvider})
    : _preferencesProvider =
          preferencesProvider ?? SharedPreferences.getInstance;

  static const _keyPrefix = 'wallets_v1_';

  final Future<SharedPreferences> Function() _preferencesProvider;
  List<Wallet> _wallets = const [];
  SharedPreferences? _preferences;
  String? _storageKey;
  Future<void> _operationTail = Future<void>.value();

  List<Wallet> get wallets => List<Wallet>.unmodifiable(_wallets);

  Future<void> loadForUser(String userId) => _runSerialized(() async {
    if (userId.trim().isEmpty) {
      throw const WalletStoreException(
        'Tidak dapat memuat dompet tanpa identitas akun.',
      );
    }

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
    _wallets = loaded;
  });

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
    final id = '${DateTime.now().microsecondsSinceEpoch}-${_wallets.length}';
    final updated = [
      ..._wallets,
      Wallet(id: id, name: normalizedName, type: type, isActive: false),
    ];
    await _persist(_preferences!, _storageKey!, updated);
    _wallets = updated;
  });

  Future<void> setActive(String id) => _runSerialized(() async {
    _ensureLoaded();
    if (!_wallets.any((wallet) => wallet.id == id)) {
      throw const WalletStoreException('Dompet yang dipilih tidak ditemukan.');
    }
    final updated = [
      for (final wallet in _wallets) wallet.copyWith(isActive: wallet.id == id),
    ];
    await _persist(_preferences!, _storageKey!, updated);
    _wallets = updated;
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
