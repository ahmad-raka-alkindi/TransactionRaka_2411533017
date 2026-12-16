// Mengambil kurs mata uang berbasis IDR dan menyediakan cache untuk kondisi offline.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// Data kurs hasil pengambilan API atau cache, termasuk tanggal dan status sumber.
class ExchangeRateSnapshot {
  const ExchangeRateSnapshot({
    required this.date,
    required this.rates,
    this.isFromCache = false,
    this.warning,
  });

  factory ExchangeRateSnapshot.fromJson(
    Map<String, dynamic> json, {
    bool isFromCache = false,
  }) {
    final dateValue = json['date'];
    final date = dateValue is String ? DateTime.tryParse(dateValue) : null;
    final rawRates = json['rates'];
    if (json['base'] != 'IDR' || date == null || rawRates is! Map) {
      throw const FormatException('Format data kurs tidak valid.');
    }

    final rates = <String, double>{};
    for (final entry in rawRates.entries) {
      final currency = entry.key;
      final value = entry.value;
      if (currency is! String ||
          value is! num ||
          !value.isFinite ||
          value <= 0) {
        throw const FormatException('Nilai kurs dari API tidak valid.');
      }
      rates[currency] = value.toDouble();
    }
    if (rates.isEmpty) {
      throw const FormatException('API tidak mengembalikan nilai kurs.');
    }

    return ExchangeRateSnapshot(
      date: date,
      rates: rates,
      isFromCache: isFromCache,
    );
  }

  final DateTime date;
  final Map<String, double> rates;
  final bool isFromCache;
  final String? warning;

  ExchangeRateSnapshot copyWith({bool? isFromCache, String? warning}) =>
      ExchangeRateSnapshot(
        date: date,
        rates: rates,
        isFromCache: isFromCache ?? this.isFromCache,
        warning: warning ?? this.warning,
      );
}

abstract interface class ExchangeRateService {
  Future<ExchangeRateSnapshot> fetchLatestRates();
}

// Implementasi layanan kurs Frankfurter dengan cache lokal opsional.
class FrankfurterExchangeRateService implements ExchangeRateService {
  FrankfurterExchangeRateService({
    http.Client? client,
    Future<SharedPreferences> Function()? preferencesProvider,
    this.cacheLocally = true,
  }) : _client = client ?? http.Client(),
       _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  static const _cacheKey = 'frankfurter_rates_idr_v1';
  static final _endpoint = Uri.https('api.frankfurter.dev', '/v1/latest', {
    'base': 'IDR',
  });

  final http.Client _client;
  final Future<SharedPreferences> Function() _preferencesProvider;
  final bool cacheLocally;

  static Future<void> clearLocalCache() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_cacheKey);
  }

  @override
  Future<ExchangeRateSnapshot> fetchLatestRates() async {
    try {
      // Batasi waktu tunggu agar permintaan kurs tidak menggantung terlalu lama.
      final response = await _client
          .get(_endpoint, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw ExchangeRateException(
          'Server kurs merespons dengan kode ${response.statusCode}.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Format respons kurs tidak valid.');
      }
      final snapshot = ExchangeRateSnapshot.fromJson(decoded);
      if (!cacheLocally) {
        await (await _preferencesProvider()).remove(_cacheKey);
        return snapshot;
      }
      final saved = await (await _preferencesProvider()).setString(
        _cacheKey,
        response.body,
      );
      return saved
          ? snapshot
          : snapshot.copyWith(
              warning:
                  'Kurs tersedia, tetapi tidak dapat disimpan untuk offline.',
            );
    } on http.ClientException catch (error) {
      return _loadCachedRates(error);
    } on IOException catch (error) {
      return _loadCachedRates(error);
    } on TimeoutException catch (error) {
      return _loadCachedRates(error);
    } on FormatException catch (error) {
      return _loadCachedRates(error);
    } on ExchangeRateException catch (error) {
      return _loadCachedRates(error);
    }
  }

  Future<ExchangeRateSnapshot> _loadCachedRates(Object cause) async {
    // Jika API gagal, gunakan cache; bila cache tidak ada, teruskan error yang jelas.
    if (!cacheLocally) {
      throw ExchangeRateException(
        'Kurs terbaru gagal dimuat ($cause) dan cache lokal dinonaktifkan.',
      );
    }
    final preferences = await _preferencesProvider();
    final cachedJson = preferences.getString(_cacheKey);
    if (cachedJson == null) {
      throw ExchangeRateException(
        'Kurs terbaru gagal dimuat ($cause) dan belum ada data offline.',
      );
    }

    try {
      final decoded = jsonDecode(cachedJson);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Format cache kurs tidak valid.');
      }
      return ExchangeRateSnapshot.fromJson(decoded, isFromCache: true);
    } on FormatException {
      throw ExchangeRateException(
        'Kurs terbaru gagal dimuat ($cause) dan cache kurs tidak valid.',
      );
    }
  }

  void dispose() => _client.close();
}

class ExchangeRateException implements Exception {
  const ExchangeRateException(this.message);

  final String message;

  @override
  String toString() => message;
}

// Menyediakan ExchangeRateService ke widget turunannya.
class ExchangeRateServiceScope extends InheritedWidget {
  const ExchangeRateServiceScope({
    required this.exchangeRateService,
    required super.child,
    super.key,
  });

  final ExchangeRateService exchangeRateService;

  static ExchangeRateService of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<ExchangeRateServiceScope>();
    assert(
      scope != null,
      'ExchangeRateServiceScope is missing from the widget tree.',
    );
    return scope!.exchangeRateService;
  }

  @override
  bool updateShouldNotify(ExchangeRateServiceScope oldWidget) =>
      exchangeRateService != oldWidget.exchangeRateService;
}
