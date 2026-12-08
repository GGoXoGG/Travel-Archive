import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/design/legacy_token_policy.dart';

void main() {
  test('retired AppColors alias cannot regain a production consumer', () {
    final libRoot = Directory('lib');
    final consumers = <String>{
      for (final entity in libRoot.listSync(recursive: true))
        if (entity is File && entity.path.endsWith('.dart'))
          if (entity.readAsStringSync().contains('AppColors'))
            entity.path.replaceAll('\\', '/'),
    };

    expect(
      consumers,
      LegacyTokenPolicy.retiredAliasConsumerAllowlist,
      reason:
          'Yeni production renk tüketicileri AppColorTokens semantic '
          'rollerini kullanmalıdır.',
    );
  });
}
