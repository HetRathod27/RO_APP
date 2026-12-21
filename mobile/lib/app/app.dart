import '../core/constants/app_colors.dart';
import '../features/auth/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'localization/app_localization.dart';
import 'localization/locale_provider.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class SterlingROApp extends ConsumerWidget {
  const SterlingROApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    ref.listen(authProvider, (before, after) {
      if (before?.isAuthenticated == true &&
          !after.isAuthenticated &&
          after.errorMessage != null) {
        router.go('/login');
      }
    });
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: 'Sterling Water Solutions',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final width = media.size.width.clamp(0.0, AppLayout.desktopWidth);
        return ColoredBox(
          color: AppColors.surfaceDim,
          child: Center(
            child: SizedBox(
              width: width,
              child: MediaQuery(
                data: media.copyWith(size: Size(width, media.size.height)),
                child: child!,
              ),
            ),
          ),
        );
      },
      locale: locale,
      supportedLocales: const [Locale('en', 'US'), Locale('gu', 'IN')],
      localizationsDelegates: const [
        AppLocalization.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
