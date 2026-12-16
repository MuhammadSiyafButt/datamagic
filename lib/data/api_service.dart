import 'dart:convert';

import 'package:http/http.dart' as http;

/// Fetches supplementary reference data from a public REST API.
///
/// Uses the Frankfurter API (https://api.frankfurter.app), which is free and
/// requires no API key. This satisfies the Assignment 4 "device or API
/// feature" requirement (fetch data from a public REST API with the http
/// package) in a way that fits a data application: live reference rates are
/// shown alongside the user's own uploaded datasets.
class ApiService {
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _baseUrl = 'https://api.frankfurter.app';

  /// Latest exchange rates keyed by currency code (e.g. {'USD': 1.0, 'EUR': 0.92}).
  ///
  /// Throws if the request fails or the response cannot be parsed.
  Future<Map<String, double>> latestRates({String base = 'USD'}) async {
    final uri = Uri.parse('$_baseUrl/latest?base=$base');
    final response = await _client.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw http.ClientException(
        'API request failed with status ${response.statusCode}',
        uri,
      );
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final rates = data['rates'] as Map<String, dynamic>;
    return rates.map((key, value) => MapEntry(key, (value as num).toDouble()));
  }

  @override
  void dispose() {
    _client.close();
  }
}
