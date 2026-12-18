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
  String tr(String key) {
    return AppLocalization.of(this).translate(key);
  }
}

