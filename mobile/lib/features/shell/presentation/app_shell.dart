import '../../../core/widgets/sterling_mark.dart';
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

    final items = [
      (
        0,
        Icons.home_outlined,
        Icons.home_rounded,
        isTechnician ? 'assigned_work' : 'nav_dashboard',
      ),
      if (!isTechnician)
        (2, Icons.people_outline, Icons.people, 'nav_customers'),
      (1, Icons.build_outlined, Icons.build, 'nav_jobs'),
      if (isTechnician)
        (2, Icons.people_outline, Icons.people, 'nav_customers'),
      if (!isTechnician) ...[
        (3, Icons.receipt_long_outlined, Icons.receipt_long, 'nav_billing'),
        (4, Icons.more_horiz, Icons.more_horiz, 'nav_more'),
      ],
    ];
    final index = items.indexWhere(
      (item) => item.$1 == navigationShell.currentIndex,
    );
    final wide = MediaQuery.sizeOf(context).width >= AppLayout.railBreakpoint;
    return PopScope(
      canPop: navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && navigationShell.currentIndex != 0) _onItemTapped(0);
      },
      child: Scaffold(
        body: Row(
          children: [
            if (wide)
              Material(
                color: AppColors.surface,
                child: SizedBox(
                  width: AppLayout.railWidth,
                  child: ListView(
                    padding: AppLayout.page,
                    children: [
                      const Center(child: SterlingMark(size: 44)),
                      const SizedBox(height: AppLayout.gap),
                      Text(
                        loc.translate('app_title'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppLayout.section),
                      for (final item in items)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppLayout.small,
                          ),
                          child: ListTile(
                            selected: item.$1 == navigationShell.currentIndex,
                            selectedTileColor: AppColors.mist,
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppLayout.corners,
                            ),
                            leading: Icon(
                              item.$1 == navigationShell.currentIndex
                                  ? item.$3
                                  : item.$2,
                            ),
                            title: Text(loc.translate(item.$4)),
                            onTap: () => _onItemTapped(item.$1),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            Expanded(child: navigationShell),
          ],
        ),
        bottomNavigationBar: wide
            ? null
            : BottomNavigationBar(
                currentIndex: index < 0 ? 0 : index,
                onTap: (i) => _onItemTapped(items[i].$1),
                selectedFontSize: 12,
                unselectedFontSize: 12,
                items: [
                  for (final item in items)
                    BottomNavigationBarItem(
                      icon: Icon(item.$2),
                      activeIcon: Icon(item.$3),
                      label: loc.translate(item.$4),
                    ),
                ],
              ),
      ),
    );
  }
}
