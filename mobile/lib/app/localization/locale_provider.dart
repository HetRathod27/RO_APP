import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/storage/secure_storage_service.dart';

class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    _loadLocale();
    return const Locale('en');
  }

  Future<void> _loadLocale() async {
    final lang = await StorageService.getLanguage();
    if (lang != null && (lang == 'gu' || lang == 'en')) {
      state = Locale(lang);
    }
  }

  Future<void> setLocale(String languageCode) async {
    state = Locale(languageCode);
    await StorageService.setLanguage(languageCode);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(() => LocaleNotifier());
