import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localization.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_badge.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/technicians_provider.dart';

class TechnicianProfileScreen extends ConsumerWidget {
  const TechnicianProfileScreen({super.key, required this.membershipId});

  final String membershipId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(authProvider.select((s) => s.isOwner))) {
      return const SizedBox.shrink();
    }
    final provider = technicianProfileProvider(membershipId);
    final profile = ref.watch(provider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('technician_profile'))),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            Center(child: _Retry(onRetry: () => ref.invalidate(provider))),
        data: (tech) => ListView(
          padding: const EdgeInsets.all(AppLayout.inset),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tech.name,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      StatusBadge.simple(
                        label: context.tr(tech.status),
                        color: tech.isActive
                            ? AppColors.success
                            : AppColors.error,
                      ),
                    ],
                  ),
                  if (tech.phone.isNotEmpty) Text('+91 ${tech.phone}'),
                  Text(tech.email),
                ],
              ),
            ),
            for (final completed in [false, true])
              _WorkSection(
                key: ValueKey((tech.membershipId, completed)),
                id: tech.membershipId,
                completed: completed,
              ),
          ],
        ),
      ),
    );
  }
}

class _WorkSection extends ConsumerStatefulWidget {
  const _WorkSection({super.key, required this.id, required this.completed});
  final String id;
  final bool completed;

  @override
  ConsumerState<_WorkSection> createState() => _WorkSectionState();
}

class _WorkSectionState extends ConsumerState<_WorkSection> {
  int page = 1;

  @override
  Widget build(BuildContext context) {
    final completed = widget.completed;
    final provider = technicianWorkProvider((
      id: widget.id,
      completed: completed,
      page: page,
    ));
    final work = ref.watch(provider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppLayout.gap),
          child: Text(
            context.tr(completed ? 'completed_services' : 'assigned_jobs'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        work.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => _Retry(onRetry: () => ref.invalidate(provider)),
          data: (result) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (result.jobs.isEmpty)
                Text(
                  context.tr(
                    completed ? 'no_completed_services' : 'no_assignments',
                  ),
                ),
              for (final job in result.jobs)
                ListTile(
                  key: ValueKey(job.id),
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    completed
                        ? Icons.check_circle_outline
                        : Icons.event_outlined,
                    color: completed ? AppColors.success : AppColors.primary,
                  ),
                  title: Text(job.customerName ?? job.description),
                  subtitle: Text(
                    [
                      if (job.customerName != null &&
                          job.description.isNotEmpty)
                        job.description,
                      if (completed && job.completionNotes?.isNotEmpty == true)
                        job.completionNotes!,
                      if (job.hasSchedule)
                        '${context.tr('scheduled_at')} · ${context.displayDateTime(job.scheduledAt)}',
                    ].join('\n'),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await context.push('/jobs/${job.id}');
                    if (mounted) ref.invalidate(technicianWorkProvider);
                  },
                ),
              if (result.pages > 1 || page > 1)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).previousPageTooltip,
                      onPressed: page > 1 ? () => setState(() => page--) : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text('$page / ${result.pages}'),
                    IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).nextPageTooltip,
                      onPressed: page < result.pages
                          ? () => setState(() => page++)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(context.tr('load_failed')),
      TextButton(onPressed: onRetry, child: Text(context.tr('retry'))),
    ],
  );
}
