import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/services/provider_log_sanitizer.dart';

void main() {
  test('bounded error detail never dumps arbitrary exception payloads', () {
    expect(
      ProviderLogSanitizer.boundedErrorDetail(
        Exception('path=/private/photo.jpg pageJson={secret}'),
      ),
      '_Exception',
    );
    expect(
      ProviderLogSanitizer.boundedErrorDetail(
        StateError('Composition option became stale.'),
      ),
      'Composition option became stale.',
    );
  });

  String fixtureValue() {
    return <String>['sensitive', 'fixture', 'value', '42'].join('_');
  }

  test('redacts supported credential parameter names and bearer values', () {
    final suppliedValue = fixtureValue();
    final input = <String>[
      'key=$suppliedValue',
      'api_key=$suppliedValue',
      'apikey=$suppliedValue',
      'token=$suppliedValue',
      'access_token=$suppliedValue',
      'username=$suppliedValue',
      'Authorization: Bearer $suppliedValue',
    ].join(' ');

    final output = ProviderLogSanitizer.redact(input);

    expect(output.contains(suppliedValue), isFalse);
    expect(output, contains(ProviderLogSanitizer.redactedValue));
  });

  test('diagnostics API accepts only stable non-personal dimensions', () {
    expect(
      () => PrivacyDiagnostics.event(
        'provider_request',
        provider: 'wikimedia',
        status: 200,
        count: 4,
      ),
      returnsNormally,
    );
  });

  test('redacts query parameters without changing endpoint classification', () {
    final suppliedValue = fixtureValue();
    final uri = Uri.https('www.wikidata.org', '/w/api.php', <String, String>{
      'token': suppliedValue,
      'action': 'wbgetentities',
    });

    final output = ProviderLogSanitizer.redactUri(uri).toString();

    expect(output.contains(suppliedValue), isFalse);
    expect(ProviderLogSanitizer.endpointCategory(uri), 'wikidata/api');
  });

  test('error categories never include the supplied credential', () {
    final suppliedValue = fixtureValue();
    final category = ProviderLogSanitizer.errorCategory(
      Exception('request failed: token=$suppliedValue'),
    );

    expect(category.contains(suppliedValue), isFalse);
  });
}
