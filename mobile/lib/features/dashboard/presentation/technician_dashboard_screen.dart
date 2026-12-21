import 'package:sterling_ro/app/localization/app_localization.dart';
import '../../../core/widgets/sterling_mark.dart';
import 'dart:typed_data';
import 'package:dio/dio.dart';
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
    final authState = ref.watch(authProvider);
    final user = authState.user;

    final gu = Localizations.localeOf(context).languageCode == 'gu';
    final work = ref.watch(assignedVisitsProvider);
    return Scaffold(
      appBar: AppBar(
        leading: const Center(child: SterlingMark(size: 32)),
        titleSpacing: 0,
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
          return RefreshIndicator(
            onRefresh: () => ref.refresh(assignedVisitsProvider.future),
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: visits.isEmpty ? 2 : visits.length + 1,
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
                return ListTile(
                  key: ValueKey(j.id),
                  leading: j.roUnitId == null || j.thumbnailId == null
                      ? null
                      : _Thumbnail(
                          path:
                              '/products/${j.roUnitId}/photos/${j.thumbnailId}/thumb',
                        ),
                  title: Text(j.customerName ?? j.description),
                  subtitle: Text(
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
                  isThreeLine: true,
                  onTap: () => context.push('/jobs/${j.id}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (j.customerPhone != null)
                        IconButton(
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
                        IconButton(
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
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _Thumbnail extends ConsumerStatefulWidget {
  final String path;
  const _Thumbnail({required this.path});
  @override
  ConsumerState<_Thumbnail> createState() => _ThumbnailState();
}

class _ThumbnailState extends ConsumerState<_Thumbnail> {
  late Future<Response<Uint8List>> image = load();
  Future<Response<Uint8List>> load() => ref
      .read(apiClientProvider)
      .dio
      .get<Uint8List>(
        widget.path,
        options: Options(responseType: ResponseType.bytes),
      );
  @override
  void didUpdateWidget(_Thumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.path != oldWidget.path) image = load();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 44,
    child: FutureBuilder<Response<Uint8List>>(
      future: image,
      builder: (context, snapshot) => snapshot.hasData
          ? Image.memory(
              snapshot.data!.data!,
              fit: BoxFit.cover,
              cacheWidth: 132,
            )
          : const Icon(Icons.image_outlined),
    ),
  );
}
