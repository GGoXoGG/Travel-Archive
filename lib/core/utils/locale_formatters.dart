import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class LocaleFormatters {
  static String localeName(BuildContext context) {
    return Localizations.localeOf(context).toLanguageTag();
  }

  static String compact(BuildContext context, num value) {
    return NumberFormat.compact(locale: localeName(context)).format(value);
  }

  static String integer(BuildContext context, num value) {
    return NumberFormat.decimalPattern(localeName(context)).format(value);
  }

  static String decimal(
    BuildContext context,
    num value, {
    int decimalDigits = 1,
  }) {
    return NumberFormat.decimalPatternDigits(
      locale: localeName(context),
      decimalDigits: decimalDigits,
    ).format(value);
  }

  /// [fraction] is expressed between zero and one, as required by intl's
  /// percent formatter. Machine-readable percentages must remain separate.
  static String percentage(BuildContext context, num fraction) {
    return NumberFormat.percentPattern(localeName(context)).format(fraction);
  }

  static String shortDate(BuildContext context, DateTime value) {
    return DateFormat.yMMMd(localeName(context)).format(value);
  }

  static String longDate(BuildContext context, DateTime value) {
    return DateFormat.yMMMMd(localeName(context)).format(value);
  }

  static String time(BuildContext context, DateTime value) {
    final localizations = MaterialLocalizations.of(context);
    return localizations.formatTimeOfDay(TimeOfDay.fromDateTime(value));
  }

  static String dateRange(BuildContext context, DateTime start, DateTime end) {
    if (start.year == end.year &&
        start.month == end.month &&
        start.day == end.day) {
      return longDate(context, start);
    }
    final locale = localeName(context);
    return '${DateFormat.yMMMd(locale).format(start)} – '
        '${DateFormat.yMMMd(locale).format(end)}';
  }

  /// Formats coordinates with the active locale's decimal mark while keeping
  /// latitude and longitude unambiguous. Locales that use a comma decimal
  /// separator use a semicolon between the two values.
  static String coordinates(
    BuildContext context,
    double latitude,
    double longitude, {
    int decimalDigits = 4,
  }) {
    final locale = localeName(context);
    final decimalSeparator = NumberFormat.decimalPattern(
      locale,
    ).symbols.DECIMAL_SEP;
    final separator = decimalSeparator == ',' ? '; ' : ', ';
    return '${decimal(context, latitude, decimalDigits: decimalDigits)}'
        '$separator${decimal(context, longitude, decimalDigits: decimalDigits)}';
  }

  static String fileSize(BuildContext context, int bytes) {
    const units = <String>['B', 'KB', 'MB', 'GB', 'TB'];
    var size = bytes.abs().toDouble();
    var unit = 0;
    while (size >= 1024 && unit < units.length - 1) {
      size /= 1024;
      unit++;
    }
    final formatted = unit == 0
        ? integer(context, size.round())
        : decimal(context, size, decimalDigits: size >= 10 ? 0 : 1);
    return '$formatted ${units[unit]}';
  }

  /// Event timestamps are presented in the app/device local timezone. This
  /// layer never changes persisted timestamps; callers that hold UTC values
  /// must convert them before presentation. Tests pass explicit local values.
  static String duration(BuildContext context, Duration value) {
    final totalSeconds = value.inSeconds.abs();
    final hours = totalSeconds ~/ Duration.secondsPerHour;
    final minutes =
        (totalSeconds % Duration.secondsPerHour) ~/ Duration.secondsPerMinute;
    final seconds = totalSeconds % Duration.secondsPerMinute;
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  static String distance(BuildContext context, double meters) {
    if (meters < 1000) {
      return '${integer(context, meters.round())} m';
    }
    return '${decimal(context, meters / 1000)} km';
  }
}
