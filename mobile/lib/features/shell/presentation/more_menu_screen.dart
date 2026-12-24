import '../../amc/providers/amc_provider.dart';
import '../../../app/localization/locale_provider.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../reminders/providers/reminders_provider.dart';
import '../../reports/field_reports.dart';
import 'backup_screen.dart';
import 'catalogue_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localization.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../core/widgets/app_card.dart';

class MoreMenuScreen extends ConsumerWidget {
  const MoreMenuScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOwner = ref.watch(authProvider.select((s) => s.isOwner));
    final gu = Localizations.localeOf(context).languageCode == 'gu';
    void open(Widget screen) => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    Widget item(IconData icon, String title, VoidCallback tap) => ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: tap,
    );
    Widget group(String title, List<Widget> rows) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(color: AppColors.primary),
            ),
          ),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: ListTile.divideTiles(
                context: context,
                tiles: rows,
              ).toList(),
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('nav_more'))),
      body: ListView(
        key: const PageStorageKey('more-menu-scroll'),
        padding: const EdgeInsets.all(16),
        children: [
          if (isOwner) ...[
            group(context.tr('group_field'), [
              item(
                Icons.near_me_outlined,
                gu ? 'નજીકના ગ્રાહકો' : 'Nearby customers',
                () => open(const FieldReport(nearby: true)),
              ),
              item(
                Icons.calendar_month_outlined,
                context.tr('calendar_title'),
                () => context.push('/jobs/calendar'),
              ),
              item(
                Icons.notifications_none_rounded,
                context.tr('reminders_title'),
                () {
                  ref
                      .read(reminderFilterStatusProvider.notifier)
                      .setStatus(null);
                  context.push('/reminders');
                },
              ),
              item(Icons.verified_user_outlined, context.tr('amc_title'), () {
                ref.read(amcFilterProvider.notifier).setFilter(null);
                context.push('/amc');
              }),
            ]),
            group(context.tr('group_business'), [
              item(
                Icons.settings_outlined,
                context.tr('business_settings'),
                () => context.push('/settings'),
              ),
              item(
                Icons.bar_chart_rounded,
                gu ? 'અહેવાલ' : 'Reports',
                () => open(const FieldReport(nearby: false)),
              ),
              item(
                Icons.engineering_outlined,
                context.tr('staff_label'),
                () => context.push('/technicians'),
              ),
              item(
                Icons.water_drop_outlined,
                gu ? 'આરઓ મોડલ' : 'RO models',
                () => open(const CatalogueScreen(models: true)),
              ),
              item(
                Icons.checklist,
                gu ? 'સર્વિસ કાર્યો' : 'Service activities',
                () => open(const CatalogueScreen(models: false)),
              ),
              item(
                Icons.backup_outlined,
                gu ? 'બેકઅપ અને પુનઃપ્રાપ્તિ' : 'Backup and recovery',
                () => open(const BackupScreen()),
              ),
            ]),
          ],
          group(context.tr('group_account'), [
            if (!isOwner)
              item(
                Icons.settings_outlined,
                context.tr('settings_title'),
                () => context.push('/settings'),
              ),
            item(
              Icons.translate,
              gu ? 'ભાષા · English' : 'Language · ગુજરાતી',
              () =>
                  ref.read(localeProvider.notifier).setLocale(gu ? 'en' : 'gu'),
            ),
            item(Icons.logout, context.tr('logout'), () async {
              final ok = await ConfirmationDialog.show(
                context: context,
                title: context.tr('logout'),
                message: context.tr('logout_confirm'),
                confirmText: context.tr('logout'),
                isDestructive: true,
              );
              if (ok && context.mounted) {
                await ref.read(authNotifierProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              }
            }),
          ]),
        ],
      ),
    );
  }
}
