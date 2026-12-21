import 'dart:typed_data';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/network/api_client.dart';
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
  int page = 1;
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<Map> load() async =>
      await ref
              .read(apiClientProvider)
              .get('/backups', queryParameters: {'page': page})
          as Map;
  void historyPage(int next) {
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() {
      page = next;
      request = load();
    });
  }

  bool busy = false;
  bool get gu => Localizations.localeOf(context).languageCode == 'gu';
  Future<void> exportBackup(String id, {bool drive = false}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final data = await ref
          .read(apiClientProvider)
          .dio
          .get<Uint8List>(
            drive ? '/backups/$id/drive-download' : '/backups/$id/download',
            options: Options(
              responseType: ResponseType.bytes,
              receiveTimeout: const Duration(minutes: 10),
            ),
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
        setState(() {
          busy = false;
          request = load();
        });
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

  Future<void> updateDrive(String action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final response = await ref
          .read(apiClientProvider)
          .post('/backups/$action', data: <String, dynamic>{});
      if (!mounted) return;
      if (action == 'drive/connect') {
        final url = Uri.parse(response['url']);
        if (url.scheme != 'https') throw const FormatException();
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(gu ? 'Google Drive જોડો' : 'Connect Google Drive'),
            content: Text(
              gu
                  ? 'બૅકઅપ માટેનું ખાતું પસંદ કરો. પરવાનગી આપ્યા પછી અહીં પાછા આવીને રિફ્રેશ કરો.'
                  : 'Choose your backup account. After granting access, return here and refresh.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
              ),
              FilledButton(
                onPressed: () async {
                  final opened = await launchUrl(
                    url,
                    mode: LaunchMode.externalApplication,
                  );
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  if (!opened && mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          gu ? 'બ્રાઉઝર ખૂલ્યું નથી' : 'Could not open browser',
                        ),
                      ),
                    );
                  }
                },
                child: Text(gu ? 'આગળ વધો' : 'Continue'),
              ),
            ],
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              gu ? 'ફરી પ્રયાસ કરો' : 'Drive request failed. Try again.',
            ),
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

  String status(String? value) {
    final names = <String, (String, String)>{
      'VERIFIED': ('Verified', 'ચકાસેલ'),
      'RUNNING': ('In progress', 'ચાલુ'),
      'EXPIRED': ('Expired', 'સમાપ્ત'),
      'FAILED': ('Failed', 'નિષ્ફળ'),
      'QUEUED': ('Queued', 'બાકી'),
      'UPLOADING': ('Uploading', 'અપલોડ ચાલુ'),
      'RETRY': ('Retry scheduled', 'ફરી પ્રયાસ થશે'),
      'QUOTA': ('Drive storage full', 'Drive માં જગ્યા નથી'),
      'RECONNECT': ('Reconnect Drive', 'Drive ફરી જોડો'),
      'MISMATCH': ('File mismatch', 'ફાઇલ મેળ ખાતી નથી'),
      'TRANSFER': ('Transfer failed', 'ટ્રાન્સફર નિષ્ફળ'),
      'MISSING': ('File missing', 'ફાઇલ મળી નથી'),
      'DISK_FULL': ('Server storage full', 'સર્વરમાં જગ્યા નથી'),
      'INTEGRITY': ('Verification failed', 'ચકાસણી નિષ્ફળ'),
      'INTERRUPTED': ('Interrupted', 'અધૂરું'),
      'EXPORT': ('Check server and photo storage', 'સર્વર અને ફોટા તપાસો'),
    };
    final pair = names[value];
    return pair == null
        ? '–'
        : gu
        ? pair.$2
        : pair.$1;
  }

  String? pendingId;
  Future<void> start(bool setup) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final response = await ref
          .read(apiClientProvider)
          .dio
          .post(
            setup ? '/backups/setup' : '/backups',
            data: <String, dynamic>{
              if (!setup) 'requestId': pendingId ??= newRequestId(),
            },
            options: Options(receiveTimeout: const Duration(minutes: 6)),
          );
      page = 1;
      pendingId = null;
      final result = response.data;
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
    appBar: AppBar(
      title: Text(gu ? 'બેકઅપ' : 'Backups'),
      actions: [
        IconButton(
          tooltip: gu ? 'રિફ્રેશ' : 'Refresh',
          onPressed: busy
              ? null
              : () => setState(() {
                  request = load();
                }),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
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
        final data = snapshot.data!;
        final connected = data['driveConnected'] == true;
        final drive = data['driveAvailable'] == true;
        return ListView(
          controller: scroll,
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              gu
                  ? 'દૈનિક બૅકઅપ સર્વર ચાલુ હોય ત્યારે જ થાય છે.'
                  : 'Daily backups require the server to be running.',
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
            if (data['lastVerified'] != null)
              ListTile(
                title: Text(
                  gu ? 'છેલ્લું ચકાસેલ બૅકઅપ' : 'Last verified local backup',
                ),
                subtitle: Text(
                  DateFormatter.formatDateTime(data['lastVerified']),
                ),
              ),
            Text(
              gu
                  ? 'સર્વર પર વપરાયેલ જગ્યા: ${data['storageBytes']} B'
                  : 'Local storage used: ${data['storageBytes']} B',
            ),
            if (!setup) ...[
              ListTile(
                title: const Text('Google Drive'),
                subtitle: Text(
                  !drive
                      ? (gu ? 'સર્વર સેટઅપ બાકી છે' : 'Server setup required')
                      : connected
                      ? (gu
                            ? 'જોડાયેલ · દરેક નકલની સ્થિતિ નીચે જુઓ'
                            : 'Connected · Check each upload below')
                      : (gu ? 'જોડાયેલ નથી' : 'Not connected'),
                ),
              ),
              if (data['driveWarning'] != null)
                Text(
                  gu
                      ? 'જૂની નકલો સાફ થઈ નથી'
                      : 'Older copies could not be removed',
                ),
              Wrap(
                children: [
                  if (drive)
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => updateDrive('drive/connect'),
                      child: Text(
                        connected
                            ? (gu ? 'ફરી જોડો' : 'Reconnect')
                            : (gu ? 'Drive જોડો' : 'Connect Drive'),
                      ),
                    ),
                  if (connected)
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => updateDrive('drive/disconnect'),
                      child: Text(gu ? 'Drive અલગ કરો' : 'Disconnect Drive'),
                    ),
                ],
              ),
            ],
            if (busy) const LinearProgressIndicator(),
            if (runs.isEmpty) Text(gu ? 'બૅકઅપ નથી' : 'No backups yet'),
            for (final run in runs)
              ListTile(
                title: Text(DateFormatter.formatDateTime(run['createdAt'])),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [
                        "${gu ? 'સ્થાનિક' : 'Local'} · ${status(run['status'])}",
                        if (run['size'] != null) "${run['size']} B",
                        if (run['error'] != null) status(run['error']),
                      ].join(' · '),
                    ),
                    if (run['driveStatus'] != null)
                      Text(
                        [
                          'Drive',
                          status(run['driveStatus']),
                          if (run['driveError'] != null)
                            status(run['driveError']),
                          if (run['driveStatus'] == 'RETRY' &&
                              run['driveRetryAt'] != null)
                            DateFormatter.formatDateTime(run['driveRetryAt']),
                        ].join(' · '),
                      ),
                    Wrap(
                      children: [
                        if (run['status'] == 'VERIFIED' && run['size'] != null)
                          IconButton(
                            tooltip: gu ? 'નિકાસ' : 'Export encrypted backup',
                            icon: const Icon(Icons.download_outlined),
                            onPressed: busy
                                ? null
                                : () => exportBackup(run['id']),
                          ),
                        if (connected && drive && run['remote'] == true)
                          IconButton(
                            tooltip: gu
                                ? 'Drive પરથી ઉતારો'
                                : 'Download from Drive',
                            icon: const Icon(Icons.cloud_download_outlined),
                            onPressed: busy
                                ? null
                                : () => exportBackup(run['id'], drive: true),
                          ),
                        if (connected &&
                            drive &&
                            run['status'] == 'VERIFIED' &&
                            [
                              null,
                              'FAILED',
                              'RETRY',
                              'EXPIRED',
                            ].contains(run['driveStatus']))
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => updateDrive("${run['id']}/retry"),
                            child: Text(
                              gu ? 'Drive પર મોકલો' : 'Upload to Drive',
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            if (page > 1 || data['hasMore'] == true)
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: busy || page == 1
                        ? null
                        : () => historyPage(page - 1),
                    child: Text(gu ? 'નવી નકલો' : 'Newer'),
                  ),
                  TextButton(
                    onPressed: busy || data['hasMore'] != true
                        ? null
                        : () => historyPage(page + 1),
                    child: Text(gu ? 'જૂની નકલો' : 'Older'),
                  ),
                ],
              ),
          ],
        );
      },
    ),
  );
}
