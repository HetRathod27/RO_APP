import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../jobs/providers/jobs_provider.dart';
import '../../../core/utils/date_formatter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../auth/providers/auth_provider.dart';

class TechnicianDashboardScreen extends ConsumerWidget {
  const TechnicianDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    final gu = Localizations.localeOf(context).languageCode == 'gu';
    final work = ref.watch(assignedVisitsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(user?.name ?? ''),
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
            ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
          return RefreshIndicator(
            onRefresh: () => ref.refresh(assignedVisitsProvider.future),
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: visits.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      gu
                          ? 'તમારી મુલાકાતો (${visits.length})'
                          : 'Assigned visits (${visits.length})',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  );
                }
                final j = visits[i - 1];
                return ListTile(
                  title: Text(j.customerName ?? j.description),
                  subtitle: Text(
                    '${DateFormatter.formatDateTime(j.scheduledAt)}\n${j.customerAddress ?? j.description}',
                  ),
                  isThreeLine: true,
                  onTap: () => context.push('/jobs/${j.id}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (j.customerPhone != null)
                        IconButton(
                          icon: const Icon(Icons.call_outlined),
                          onPressed: () => launchUrl(
                            Uri(scheme: 'tel', path: j.customerPhone),
                          ),
                        ),
                      if (j.customerAddress != null)
                        IconButton(
                          icon: const Icon(Icons.directions_outlined),
                          onPressed: () => launchUrl(
                            Uri.https('www.google.com', '/maps/search/', {
                              'api': '1',
                              'query': j.customerAddress!,
                            }),
                          ),
                        ),
                    ],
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
