import '../../auth/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localization.dart';
import '../../../core/constants/app_colors.dart';

class AppShell extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const AppShell({super.key, required this.navigationShell});

  void _onItemTapped(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalization.of(context);
    final isTechnician = ref.watch(authProvider.select((s) => s.isTechnician));

    return PopScope(
      canPop: navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && navigationShell.currentIndex != 0) _onItemTapped(0);
      },
      child: Scaffold(
        body: navigationShell,
        bottomNavigationBar: isTechnician
            ? BottomNavigationBar(
                currentIndex: navigationShell.currentIndex.clamp(0, 2),
                onTap: _onItemTapped,
                type: BottomNavigationBarType.fixed,
                selectedItemColor: AppColors.primary,
                unselectedItemColor: AppColors.textTertiary,
                items: [
                  BottomNavigationBarItem(
                    icon: const Icon(Icons.home_outlined),
                    activeIcon: const Icon(Icons.home),
                    label: loc.translate("assigned_work"),
                  ),
                  BottomNavigationBarItem(
                    icon: const Icon(Icons.build_outlined),
                    activeIcon: const Icon(Icons.build),
                    label: loc.translate("nav_jobs"),
                  ),
                  BottomNavigationBarItem(
                    icon: const Icon(Icons.people_outline),
                    activeIcon: const Icon(Icons.people),
                    label: loc.translate("nav_customers"),
                  ),
                ],
              )
            : Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: BottomNavigationBar(
                  currentIndex: const [
                    0,
                    2,
                    1,
                    3,
                    4,
                  ].indexOf(navigationShell.currentIndex),
                  onTap: (i) => _onItemTapped(const [0, 2, 1, 3, 4][i]),
                  type: BottomNavigationBarType.fixed,
                  backgroundColor: AppColors.surface,
                  selectedItemColor: AppColors.primary,
                  unselectedItemColor: AppColors.textTertiary,
                  selectedFontSize: 12,
                  unselectedFontSize: 12,
                  elevation: 0,
                  items: [
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.dashboard_outlined),
                      activeIcon: const Icon(Icons.dashboard),
                      label: loc.translate('nav_dashboard'),
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.people_outline),
                      activeIcon: const Icon(Icons.people),
                      label: loc.translate('nav_customers'),
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.build_outlined),
                      activeIcon: const Icon(Icons.build),
                      label: loc.translate('nav_jobs'),
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.receipt_long_outlined),
                      activeIcon: const Icon(Icons.receipt_long),
                      label: loc.translate('nav_billing'),
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.more_horiz),
                      activeIcon: const Icon(Icons.more_horiz),
                      label: loc.translate('nav_more'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
