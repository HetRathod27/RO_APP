import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:share_plus/share_plus.dart';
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
  Future<void> exportBackup(String id) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final data = await ref
          .read(apiClientProvider)
          .dio
          .get<Uint8List>(
            '/backups/$id/download',
            options: Options(responseType: ResponseType.bytes),
          );
      if (!mounted) return;
      final fileName = 'Sterling-$id.swb';
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              data.data!,
              mimeType: 'application/octet-stream',
              name: fileName,
            ),
          ],
          fileNameOverrides: [fileName],
          downloadFallbackEnabled: true,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(gu ? 'ડાઉનલોડ નિષ્ફળ' : 'Backup download failed'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> retention(Map current) async {
    final counts = Map<String, dynamic>.from(current);
    final fields = {
      'daily': (gu ? 'દૈનિક' : 'Daily', 31),
      'weekly': (gu ? 'સાપ્તાહિક' : 'Weekly', 52),
      'monthly': (gu ? 'માસિક' : 'Monthly', 24),
    };
    final key = GlobalKey<FormState>();
    final submit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(gu ? 'રાખવાના બૅકઅપ' : 'Backups to keep'),
        content: SingleChildScrollView(
          child: Form(
            key: key,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final entry in fields.entries)
                  TextFormField(
                    initialValue: counts[entry.key].toString(),
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: entry.value.$1),
                    validator: (s) {
                      final n = int.tryParse(s ?? '') ?? 0;
                      return n >= 1 && n <= entry.value.$2
                          ? null
                          : '1–${entry.value.$2}';
                    },
                    onSaved: (s) => counts[entry.key] = int.parse(s!),
                  ),
                Text(
                  gu
                      ? 'આગલા બૅકઅપ પછી જૂની નકલો દૂર થઈ શકે છે.'
                      : 'Older copies may be removed after the next verified backup.',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) {
                key.currentState!.save();
                Navigator.pop(ctx, true);
              }
            },
            child: Text(gu ? 'સાચવો' : 'Save'),
          ),
        ],
      ),
    );
    if (submit != true || !mounted || busy) return;
    setState(() => busy = true);
    try {
      await ref
          .read(apiClientProvider)
          .post('/backups/retention', data: counts);
      if (mounted) {
        setState(() {
          request = load();
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              gu ? 'ફેરફાર સાચવ્યો નથી' : 'Could not save retention settings',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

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
              onPressed: () => setState(() {
                request = load();
              }),
              child: Text(context.tr('ui_retry')),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final setup = snapshot.data!['configured'] != true;
        final available = snapshot.data!['available'] == true;
        final limits = snapshot.data!['retention'] as Map?;
        final runs = snapshot.data!['runs'] as List;
        final verified = runs.where((r) => r['status'] == 'VERIFIED');
        final size = verified.fold<int>(
          0,
          (total, r) => total + (r['size'] as int? ?? 0),
        );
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
            if (limits != null)
              ListTile(
                title: Text(gu ? 'રાખવાના બૅકઅપ' : 'Backups to keep'),
                subtitle: Text(
                  gu
                      ? "દૈનિક ${limits['daily']} • સાપ્તાહિક ${limits['weekly']} • માસિક ${limits['monthly']}"
                      : "Daily ${limits['daily']} • Weekly ${limits['weekly']} • Monthly ${limits['monthly']}",
                ),
                trailing: const Icon(Icons.edit_outlined),
                onTap: busy ? null : () => retention(limits),
              ),
            if (verified.isNotEmpty)
              ListTile(
                title: Text(
                  gu ? 'છેલ્લું ચકાસેલ બૅકઅપ' : 'Last verified in this list',
                ),
                subtitle: Text(
                  DateFormatter.formatDateTime(verified.first['finishedAt']),
                ),
              ),
            Text(
              gu
                  ? 'આ યાદીમાં ચકાસેલ બૅકઅપનું કદ: $size B'
                  : 'Verified backups in this list: $size B',
            ),
            if (busy) const LinearProgressIndicator(),
            for (final run in snapshot.data!['runs'] as List)
              ListTile(
                trailing: run['status'] == 'VERIFIED' && run['size'] != null
                    ? IconButton(
                        tooltip: gu ? 'નિકાસ' : 'Export encrypted backup',
                        icon: const Icon(Icons.download_outlined),
                        onPressed: busy ? null : () => exportBackup(run['id']),
                      )
                    : null,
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
