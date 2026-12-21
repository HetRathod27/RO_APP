import '../../core/utils/date_formatter.dart';
import 'package:flutter/material.dart';
import 'en_strings.dart';
import 'gu_strings.dart';

class AppLocalization {
  final Locale locale;

  AppLocalization(this.locale);

  static AppLocalization of(BuildContext context) {
    return Localizations.of<AppLocalization>(context, AppLocalization) ??
        AppLocalization(const Locale('en'));
  }

  static const LocalizationsDelegate<AppLocalization> delegate =
      _AppLocalizationDelegate();

  String translate(String key) {
    final languageCode = locale.languageCode;
    if (languageCode == 'gu') {
      return guStrings[key] ?? enStrings[key] ?? key;
    }
    return enStrings[key] ?? key;
  }
}

class _AppLocalizationDelegate extends LocalizationsDelegate<AppLocalization> {
  const _AppLocalizationDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'gu'].contains(locale.languageCode);

  @override
  Future<AppLocalization> load(Locale locale) async {
    return AppLocalization(locale);
  }

  @override
  bool shouldReload(_AppLocalizationDelegate old) => false;
}

extension AppLocalizationExtension on BuildContext {
  bool get inGujarati => AppLocalization.of(this).locale.languageCode == 'gu';
  String displayDate(dynamic value) =>
      DateFormatter.formatDate(value, gu: inGujarati);
  String displayDateTime(dynamic value) =>
      DateFormatter.formatDateTime(value, gu: inGujarati);
  String calendarDate(DateTime value) =>
      DateFormatter.calendarDate(value, gu: inGujarati);
  String productName(String text) => text
      .split(' · ')
      .map(
        (part) =>
            const {
              'GEYSER',
              'SOLAR',
              'ELECTRIC',
              'GAS',
              'White',
              'Black',
              'Blue',
              'Grey',
            }.contains(part)
            ? tr(part)
            : part,
      )
      .join(' · ');
  String tr(String key) {
    return AppLocalization.of(this).translate(key);
  }
}
