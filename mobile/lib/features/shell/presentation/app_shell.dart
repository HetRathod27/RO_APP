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

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: ref.watch(authProvider).isTechnician
          ? BottomNavigationBar(
              currentIndex: navigationShell.currentIndex == 1 ? 1 : 0,
              onTap: _onItemTapped,
              items: [
                BottomNavigationBarItem(
                  icon: const Icon(Icons.home_outlined),
                  label: loc.translate("nav_dashboard"),
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.build_outlined),
                  label: loc.translate("nav_jobs"),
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
                currentIndex: navigationShell.currentIndex,
                onTap: _onItemTapped,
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
                    icon: const Icon(Icons.build_outlined),
                    activeIcon: const Icon(Icons.build),
                    label: loc.translate('nav_jobs'),
                  ),
                  BottomNavigationBarItem(
                    icon: const Icon(Icons.people_outline),
                    activeIcon: const Icon(Icons.people),
                    label: loc.translate('nav_customers'),
                  ),
                  BottomNavigationBarItem(
                    icon: const Icon(Icons.inventory_2_outlined),
                    activeIcon: const Icon(Icons.inventory_2),
                    label: loc.translate('nav_inventory'),
                  ),
                  BottomNavigationBarItem(
                    icon: const Icon(Icons.more_horiz),
                    activeIcon: const Icon(Icons.more_horiz),
                    label: loc.translate('nav_more'),
                  ),
                ],
              ),
            ),
    );
  }
}
