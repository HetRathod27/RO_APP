import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../app/localization/app_localization.dart';
import '../../../core/utils/date_formatter.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});
  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  late Future<Map> request = load();
  Future<Map> load() async =>
      await ref.read(apiClientProvider).get('/backups') as Map;
  bool busy = false;
  bool get gu => Localizations.localeOf(context).languageCode == 'gu';
  Future<void> start(bool setup) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final result = await ref
          .read(apiClientProvider)
          .post(
            setup ? '/backups/setup' : '/backups',
            data: <String, dynamic>{},
          );
      if (!mounted) return;
      if (setup) {
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => PopScope(
            canPop: false,
            child: AlertDialog(
              title: Text(
                gu
                    ? 'આ કી સુરક્ષિત જગ્યાએ લખી રાખો'
                    : 'Store this recovery key offline',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      gu
                          ? 'કી ફરી બતાવાશે નહીં.'
                          : 'This key is shown only once.',
                    ),
                    SelectableText(result['recoveryKey'].toString()),
                  ],
                ),
              ),
              actions: [
                FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(gu ? 'સાચવી લીધી' : 'I saved it'),
                ),
              ],
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(gu ? 'બેકઅપ નિષ્ફળ' : 'Backup request failed'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          request = load();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(gu ? 'બેકઅપ' : 'Backups')),
    body: FutureBuilder<Map>(
      future: request,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(() => request = load()),
              child: Text(context.tr('ui_retry')),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final setup = snapshot.data!['configured'] != true;
        final available = snapshot.data!['available'] == true;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              gu
                  ? 'સર્વર પર સ્થાનિક બેકઅપ. ઑફસાઇટ નકલની ચકાસણી બાકી છે.'
                  : 'Local server backups. Offsite recovery is unverified.',
            ),
            if (!available)
              Text(gu ? 'સર્વર પર કી સેટ કરો' : 'Server key required')
            else
              FilledButton(
                onPressed: busy ? null : () => start(setup),
                child: Text(
                  setup
                      ? (gu ? 'દૈનિક બેકઅપ ચાલુ કરો' : 'Enable daily backups')
                      : (gu ? 'હવે બેકઅપ લો' : 'Back up now'),
                ),
              ),
            if (busy) const LinearProgressIndicator(),
            for (final run in snapshot.data!['runs'] as List)
              ListTile(
                leading: Icon(
                  run['status'] == 'VERIFIED'
                      ? Icons.verified_outlined
                      : Icons.info_outline,
                ),
                title: Text(DateFormatter.formatDateTime(run['createdAt'])),
                subtitle: Text("${run['status']} · ${run['size'] ?? '-'} B"),
              ),
          ],
        );
      },
    ),
  );
}
