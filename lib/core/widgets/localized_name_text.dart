import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers/content_providers.dart';
import '../database/app_database.dart';

class LocalizedPlaceNameText extends ConsumerWidget {
  final TravelDestination place;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextOverflow? overflow;
  final int? maxLines;

  const LocalizedPlaceNameText({
    super.key,
    required this.place,
    this.style,
    this.textAlign,
    this.overflow,
    this.maxLines,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context);
    final nameAsync = ref.watch(
      localizedPlaceNameProvider((
        place: place,
        languageCode: locale.languageCode,
      )),
    );
    final name = nameAsync.maybeWhen(
      data: (value) => value,
      orElse: () => place.name,
    );
    return Text(
      name,
      style: style,
      textAlign: textAlign,
      overflow: overflow,
      maxLines: maxLines,
    );
  }
}

class LocalizedPoiNameText extends ConsumerWidget {
  final Poi poi;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextOverflow? overflow;
  final int? maxLines;

  const LocalizedPoiNameText({
    super.key,
    required this.poi,
    this.style,
    this.textAlign,
    this.overflow,
    this.maxLines,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context);
    final nameAsync = ref.watch(
      localizedPoiNameProvider((poi: poi, languageCode: locale.languageCode)),
    );
    final name = nameAsync.maybeWhen(
      data: (value) => value,
      orElse: () => poi.name,
    );
    return Text(
      name,
      style: style,
      textAlign: textAlign,
      overflow: overflow,
      maxLines: maxLines,
    );
  }
}

class LocalizedPoiNameByIdText extends ConsumerWidget {
  final String poiId;
  final String fallbackName;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextOverflow? overflow;
  final int? maxLines;

  const LocalizedPoiNameByIdText({
    super.key,
    required this.poiId,
    required this.fallbackName,
    this.style,
    this.textAlign,
    this.overflow,
    this.maxLines,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context);
    final nameAsync = ref.watch(
      localizedPoiNameByIdProvider((
        poiId: poiId,
        fallbackName: fallbackName,
        languageCode: locale.languageCode,
      )),
    );
    final name = nameAsync.maybeWhen(
      data: (value) => value,
      orElse: () => fallbackName,
    );
    return Text(
      name,
      style: style,
      textAlign: textAlign,
      overflow: overflow,
      maxLines: maxLines,
    );
  }
}
