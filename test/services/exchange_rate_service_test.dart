// Menguji pengambilan kurs, penyimpanan cache, fallback offline, dan error API.
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:transactionraka_2411533017/services/exchange_rate_service.dart';

const _responseBody =
    '{"amount":1.0,"base":"IDR","date":"2026-12-10",'
    '"rates":{"USD":0.0000544,"JPY":0.0087692}}';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('fetches and caches Frankfurter IDR rates', () async {
    final client = MockClient((request) async {
      expect(request.url.host, 'api.frankfurter.dev');
      expect(request.url.queryParameters['base'], 'IDR');
      return http.Response(_responseBody, 200);
    });
    final service = FrankfurterExchangeRateService(client: client);
    addTearDown(service.dispose);

    final snapshot = await service.fetchLatestRates();
    final preferences = await SharedPreferences.getInstance();

    expect(snapshot.rates['USD'], 0.0000544);
    expect(snapshot.rates['JPY'], 0.0087692);
    expect(snapshot.isFromCache, isFalse);
    expect(preferences.getString('frankfurter_rates_idr_v1'), _responseBody);
  });

  test('uses cached rates when Frankfurter cannot be reached', () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('frankfurter_rates_idr_v1', _responseBody);
    final client = MockClient(
      (_) async => throw http.ClientException('offline'),
    );
    final service = FrankfurterExchangeRateService(client: client);
    addTearDown(service.dispose);

    final snapshot = await service.fetchLatestRates();

    expect(snapshot.isFromCache, isTrue);
    expect(snapshot.rates['USD'], 0.0000544);
  });

  test('reports an error when the API fails and there is no cache', () async {
    final client = MockClient(
      (_) async => throw http.ClientException('offline'),
    );
    final service = FrankfurterExchangeRateService(client: client);
    addTearDown(service.dispose);

    await expectLater(
      service.fetchLatestRates(),
      throwsA(
        isA<ExchangeRateException>().having(
          (error) => error.message,
          'message',
          contains('belum ada data offline'),
        ),
      ),
    );
  });

  test(
    'does not persist fetched rates when local caching is disabled',
    () async {
      final client = MockClient((_) async => http.Response(_responseBody, 200));
      final service = FrankfurterExchangeRateService(
        client: client,
        cacheLocally: false,
      );
      addTearDown(service.dispose);

      final snapshot = await service.fetchLatestRates();
      final preferences = await SharedPreferences.getInstance();

      expect(snapshot.isFromCache, isFalse);
      expect(preferences.getString('frankfurter_rates_idr_v1'), isNull);
    },
  );
}
