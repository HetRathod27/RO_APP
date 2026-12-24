import '../../../app/localization/app_localization.dart';
import 'package:sterling_ro/features/dashboard/providers/dashboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../providers/technicians_provider.dart';

class TechnicianListScreen extends ConsumerWidget {
  const TechnicianListScreen({super.key});

  Future<void> _makeCall(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri(scheme: 'tel', path: cleanPhone);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    }
  }

  Future<void> _toggleStatus(
    BuildContext context,
    WidgetRef ref,
    String id,
    bool currentlyActive,
  ) async {
    final newStatus = currentlyActive ? 'INACTIVE' : 'ACTIVE';
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: currentlyActive
          ? context.tr('deactivate_tech')
          : context.tr('activate_tech'),
      message: currentlyActive
          ? context.tr('deactivate_help')
          : context.tr('activate_help'),
      confirmText: currentlyActive
          ? context.tr('deactivate_action')
          : context.tr('activate_action'),
      isDestructive: currentlyActive,
    );

    if (confirmed) {
      await ref.read(techniciansRepositoryProvider).updateStatus(id, newStatus);
      ref.invalidate(techniciansListProvider);
      ref.invalidate(dashboardSummaryProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final techniciansAsync = ref.watch(techniciansListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(context.tr('ui_staff_technicians')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: () => ref.invalidate(techniciansListProvider),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_rounded),
        label: Text(context.tr('ui_onboard_technician')),
        onPressed: () => context.push('/technicians/create'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(techniciansListProvider),
        child: techniciansAsync.when(
          loading: () => LoadingIndicator(message: context.tr('loading_staff')),
          error: (err, _) => EmptyStateView(
            icon: Icons.error_outline,
            title: context.tr('load_failed'),
            actionText: context.tr('retry'),
            onAction: () => ref.invalidate(techniciansListProvider),
          ),
          data: (techs) {
            if (techs.isEmpty) {
              return EmptyStateView(
                icon: Icons.engineering_outlined,
                title: context.tr('no_techs'),
                subtitle: context.tr('staff_intro'),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppLayout.inset,
                AppLayout.inset,
                AppLayout.inset,
                AppLayout.target + 3 * AppLayout.inset,
              ),
              itemCount: techs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final tech = techs[index];
                return AppCard(
                  key: ValueKey(tech.membershipId),
                  onTap: () =>
                      context.push('/technicians/${tech.membershipId}'),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: tech.isActive
                              ? AppColors.primary.withOpacity(0.1)
                              : AppColors.surfaceDim,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.engineering_rounded,
                          color: tech.isActive
                              ? AppColors.primary
                              : AppColors.textMuted,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: AppLayout.gap,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  tech.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tech.isActive
                                        ? AppColors.successBg
                                        : AppColors.errorBg,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    context.tr(
                                      tech.isActive ? 'ACTIVE' : 'INACTIVE',
                                    ),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: tech.isActive
                                          ? AppColors.success
                                          : AppColors.error,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            if (tech.phone.isNotEmpty)
                              Text(
                                '+91 ${tech.phone}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            Text(
                              tech.email,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (tech.phone.isNotEmpty)
                        IconButton(
                          icon: const Icon(
                            Icons.phone_outlined,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          onPressed: () => _makeCall(tech.phone),
                        ),
                      PopupMenuButton<String>(
                        icon: const Icon(
                          Icons.more_vert,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                        onSelected: (val) {
                          if (val == 'toggle_status') {
                            _toggleStatus(
                              context,
                              ref,
                              tech.membershipId,
                              tech.isActive,
                            );
                          }
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'toggle_status',
                            child: Text(
                              tech.isActive
                                  ? context.tr('deactivate_action')
                                  : context.tr('activate_action'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
