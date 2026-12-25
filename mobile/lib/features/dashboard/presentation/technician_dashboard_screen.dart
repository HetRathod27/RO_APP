import 'package:sterling_ro/app/localization/app_localization.dart';
import '../../../core/widgets/sterling_mark.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/widgets/responsive_panels.dart';
import '../../ro_units/presentation/machine_thumbnail.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../jobs/providers/jobs_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../auth/providers/auth_provider.dart';

class TechnicianDashboardScreen extends ConsumerWidget {
  const TechnicianDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider.select((s) => s.user));

    final gu = Localizations.localeOf(context).languageCode == 'gu';
    final wide = MediaQuery.sizeOf(context).width >= AppLayout.railBreakpoint;
    final work = ref.watch(assignedVisitsProvider);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: wide
            ? null
            : const Center(
                child: CircleAvatar(
                  backgroundColor: AppColors.surface,
                  child: SterlingMark(size: 28),
                ),
              ),
        titleSpacing: wide ? AppLayout.inset : 0,
        title: Text(user?.name ?? 'Sterling Water Solutions'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: work.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(assignedVisitsProvider),
            child: Text(gu ? 'ફરી પ્રયાસ કરો' : 'Retry'),
          ),
        ),
        data: (jobs) {
          final visits = jobs.where((j) => !j.isTerminal).toList()
            ..sort((a, b) {
              if (a.hasSchedule != b.hasSchedule) {
                return a.hasSchedule ? -1 : 1;
              }
              return a.scheduledAt.compareTo(b.scheduledAt);
            });
          Widget tile(int i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  '${context.tr('assigned_work')} (${visits.length})',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              );
            }
            if (visits.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 32,
                ),
                child: Center(
                  child: Text(
                    gu
                        ? 'કોઈ સોંપેલ મુલાકાત નથી'
                        : 'No assigned visits today or upcoming.',
                  ),
                ),
              );
            }
            final j = visits[i - 1];
            final product = [
              j.unitBrand,
              j.unitModel,
            ].whereType<String>().join(' ');
            return AppCard(
              key: ValueKey(j.id),

              onTap: () => context.push('/jobs/${j.id}'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (j.roUnitId != null && j.thumbnailId != null) ...[
                        MachineThumbnail(
                          path:
                              '/products/${j.roUnitId}/photos/${j.thumbnailId}/thumb',
                        ),
                        const SizedBox(width: AppLayout.gap),
                      ],
                      Expanded(
                        child: Text(
                          j.customerName ?? j.description,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      StatusBadge.fromJobStatus(j.status),
                    ],
                  ),
                  const SizedBox(height: AppLayout.small),
                  Text(
                    [
                      if (j.hasSchedule)
                        context.displayDateTime(j.scheduledAt)
                      else
                        (gu ? 'સમય નક્કી નથી' : 'Unscheduled'),
                      if (j.customerAddress != null) j.customerAddress!,
                      if (product.isNotEmpty) product,
                      if (j.description.isNotEmpty) j.description,
                      if (j.previousVisit != null)
                        gu
                            ? 'છેલ્લી મુલાકાત: ${j.previousVisit}'
                            : 'Last visit: ${j.previousVisit}',
                    ].join('\n'),
                  ),
                  const SizedBox(height: AppLayout.small),
                  const Divider(),
                  Wrap(
                    spacing: AppLayout.small,
                    children: [
                      if (j.customerPhone != null)
                        TextButton.icon(
                          label: Text(context.tr('ui_call')),
                          icon: const Icon(Icons.call_outlined),
                          onPressed: () => launchUrl(
                            Uri(
                              scheme: 'tel',
                              path: j.customerPhone!.replaceAll(
                                RegExp(r'[^\d+]'),
                                '',
                              ),
                            ),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                      if (j.destination != null)
                        TextButton.icon(
                          label: Text(gu ? 'દિશાઓ' : 'Directions'),
                          icon: const Icon(Icons.directions_outlined),
                          onPressed: () => launchUrl(
                            Uri.https('www.google.com', '/maps/dir/', {
                              'api': '1',
                              'destination': j.destination!,
                            }),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            );
          }

          final columns = wide ? 2 : 1;
          return RefreshIndicator(
            onRefresh: () => ref.refresh(assignedVisitsProvider.future),
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: visits.isEmpty
                  ? 2
                  : 1 + (visits.length / columns).ceil(),
              itemBuilder: (context, i) {
                if (i == 0 || visits.isEmpty) return tile(i);
                final first = (i - 1) * columns + 1;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppLayout.inset,
                    0,
                    AppLayout.inset,
                    AppLayout.gap,
                  ),
                  child: ResponsivePanels(
                    first: tile(first),
                    second: wide
                        ? (first < visits.length
                              ? tile(first + 1)
                              : const SizedBox.shrink())
                        : null,
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
