import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/app/theme.dart';
import 'package:travel_archive/core/widgets/app_state_widgets.dart';
import 'package:travel_archive/core/widgets/editorial_widgets.dart';

void main() {
  const cases = <_ViewportCase>[
    _ViewportCase('small phone, Turkish', Size(320, 568), 1.0, 'tr'),
    _ViewportCase('common phone, Turkish', Size(360, 800), 1.5, 'tr'),
    _ViewportCase('large phone, English', Size(412, 915), 2.0, 'en'),
    _ViewportCase('landscape phone, English', Size(800, 360), 1.5, 'en'),
    _ViewportCase('tablet-like width, Turkish', Size(768, 1024), 1.3, 'tr'),
  ];

  for (final viewport in cases) {
    testWidgets('shared state and actions remain usable on ${viewport.name}', (
      tester,
    ) async {
      tester.view.physicalSize = viewport.size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final isTurkish = viewport.locale == 'tr';
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(viewport.locale),
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(viewport.textScale)),
            child: child!,
          ),
          home: Scaffold(
            body: AppStateView(
              kind: AppStateKind.permissionDenied,
              title: isTurkish
                  ? 'Konum izni kapalı'
                  : 'Location permission is turned off',
              message: isTurkish
                  ? 'Yakındaki anıları gösterebilmek için ayarlardan konum iznini açın.'
                  : 'Enable location permission in Settings to show nearby memories.',
              primaryActionLabel: isTurkish
                  ? 'Ayarları aç ve konum iznini yönet'
                  : 'Open Settings and manage location permission',
              onPrimaryAction: () {},
              secondaryActionLabel: isTurkish ? 'Şimdi değil' : 'Not now',
              onSecondaryAction: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(EditorialPrimaryButton), findsOneWidget);
      expect(find.byType(EditorialSecondaryButton), findsOneWidget);
      expect(
        tester.getSize(find.byType(EditorialPrimaryButton)).height,
        greaterThanOrEqualTo(48),
      );
    });
  }
}

class _ViewportCase {
  const _ViewportCase(this.name, this.size, this.textScale, this.locale);

  final String name;
  final Size size;
  final double textScale;
  final String locale;
}
