import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'breakdowns.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../auth/providers/auth_provider.dart';
import '../../core/utils/currency_formatter.dart';

Future<Position> locate() async {
  try {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw StateError('GPS_DISABLED');
    }
  } catch (e) {
    if (e is StateError) rethrow;
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.deniedForever) {
    throw StateError('LOCATION_DENIED_FOREVER');
  }
  if (permission == LocationPermission.denied) {
    throw StateError('LOCATION_DENIED');
  }
  try {
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
  } on TimeoutException {
    throw StateError('LOCATION_TIMEOUT');
  } on LocationServiceDisabledException {
    throw StateError('GPS_DISABLED');
  } on PermissionDeniedException {
    throw StateError('LOCATION_DENIED');
  }
}

Future<bool> captureAddressGps(
  BuildContext context,
  WidgetRef ref, {
  required String customerId,
  required String addressId,
}) async {
  final gu = Localizations.localeOf(context).languageCode == 'gu';
  while (true) {
    try {
      final pos = await locate();
      if (!context.mounted) return false;
      final poor = pos.accuracy > 50;
      final choice = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            poor
                ? (gu
                      ? 'GPS ચોકસાઈ ઓછી છે (±${pos.accuracy.round()} m)'
                      : 'Low GPS accuracy (±${pos.accuracy.round()} m)')
                : (gu ? 'સ્થાન સાચવવું?' : 'Save this location?'),
          ),
          content: Text(
            '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}\n± ${pos.accuracy.round()} m${poor ? (gu ? '\nખુલ્લી જગ્યાએ ફરી પ્રયાસ કરો અથવા તેમ છતાં સાચવો.' : '\nMove outdoors and retry, or save anyway.') : ''}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'cancel'),
              child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
            ),
            if (poor)
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'retry'),
                child: Text(gu ? 'ફરી પ્રયાસ' : 'Retry'),
              ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, 'save'),
              child: Text(
                poor
                    ? (gu ? 'તેમ છતાં સાચવો' : 'Save anyway')
                    : (gu ? 'સાચવો' : 'Save'),
              ),
            ),
          ],
        ),
      );
      if (choice == 'retry' && context.mounted) continue;
      if (choice != 'save' || !context.mounted) return false;
      await ref
          .read(apiClientProvider)
          .patch(
            '/customers/$customerId/addresses/$addressId/location',
            data: {
              'latitude': pos.latitude,
              'longitude': pos.longitude,
              'accuracyMeters': pos.accuracy,
            },
          );
      return true;
    } on StateError catch (err) {
      if (!context.mounted) return false;
      final code = err.message;
      final msg = switch (code) {
        'GPS_DISABLED' =>
          gu ? 'ઉપકરણમાં GPS ચાલુ કરો' : 'Turn on device GPS and try again.',
        'LOCATION_DENIED_FOREVER' =>
          gu
              ? 'સેટિંગ્સમાંથી સ્થાન પરવાનગી આપો'
              : 'Location permission permanently denied. Enable it in Settings.',
        'LOCATION_DENIED' =>
          gu ? 'સ્થાન પરવાનગી જરૂરી છે' : 'Location permission required.',
        'LOCATION_TIMEOUT' =>
          gu
              ? 'સ્થાન મળવામાં સમય વધુ લાગ્યો. ફરી પ્રયાસ કરો.'
              : 'Location request timed out. Try again.',
        _ => gu ? 'સ્થાન મળી શક્યું નથી' : 'Could not get location.',
      };
      final canOpenSettings =
          !kIsWeb &&
          (code == 'GPS_DISABLED' || code == 'LOCATION_DENIED_FOREVER');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          action: canOpenSettings
              ? SnackBarAction(
                  label: gu ? 'સેટિંગ્સ' : 'Settings',
                  onPressed: () {
                    if (code == 'GPS_DISABLED') {
                      Geolocator.openLocationSettings();
                    } else {
                      Geolocator.openAppSettings();
                    }
                  },
                )
              : null,
        ),
      );
      return false;
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              gu
                  ? 'સ્થાન સાચવી શકાયું નથી'
                  : 'Could not save location. Try again.',
            ),
          ),
        );
      }
      return false;
    }
  }
}

Future<void> external(BuildContext context, String url) async {
  final uri = Uri.parse(url);
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    if (await launchUrl(uri)) return;
  } catch (_) {}
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(url)));
  }
}

class FieldReport extends ConsumerStatefulWidget {
  final bool nearby;
  final Map? site;
  const FieldReport({super.key, this.nearby = false, this.site});
  @override
  ConsumerState<FieldReport> createState() => _FieldReportState();
}

class _FieldReportState extends ConsumerState<FieldReport> {
  final radius = TextEditingController(text: '2');
  final today = DateTime.now().toUtc().add(const Duration(minutes: 330));
  late DateTime from = DateTime(today.year, today.month, 1),
      to = DateTime(today.year, today.month, today.day);
  int page = 1;
  String filter = 'all';
  double? lat, lng;
  bool get gu => Localizations.localeOf(context).languageCode == 'gu';
  late Future<Map>? result = widget.nearby && widget.site == null
      ? null
      : load();
  @override
  void dispose() {
    radius.dispose();
    super.dispose();
  }

  String date(DateTime d) => d.toIso8601String().split('T').first;
  Future<Map> load() async {
    final api = ref.read(apiClientProvider);
    if (!widget.nearby) {
      return await api.get(
            '/reports/finance',
            queryParameters: {'from': date(from), 'to': date(to)},
          )
          as Map;
    }
    lat ??= (widget.site?['latitude'] as num?)?.toDouble();
    lng ??= (widget.site?['longitude'] as num?)?.toDouble();
    if (lat == null || lng == null) {
      final pos = await locate();
      lat = pos.latitude;
      lng = pos.longitude;
    }
    return await api.get(
          '/reports/nearby',
          queryParameters: {
            'latitude': lat,
            'longitude': lng,
            'page': page,
            'radius': radius.text.trim(),
            'filter': filter,
          },
        )
        as Map;
  }

  void reload([int next = 1]) {
    setState(() {
      page = next;
      result = load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.nearby
        ? (gu ? 'નજીકના ગ્રાહકો' : 'Nearby customers')
        : (gu ? 'અહેવાલ' : 'Reports');
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.nearby) ...[
            TextField(
              controller: radius,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: gu
                    ? 'સીધું અંતર (કિમી)'
                    : 'Straight-line radius (km)',
              ),
            ),
            DropdownButtonFormField<String>(
              initialValue: filter,
              items: [
                for (final key in [
                  'all',
                  'pending',
                  'amc',
                  'never',
                  '3',
                  '6',
                  '12',
                ])
                  DropdownMenuItem(
                    value: key,
                    child: Text(
                      (gu
                              ? {
                                  'all': 'બધા',
                                  'pending': 'બાકી મુલાકાત',
                                  'amc': 'ચાલુ AMC',
                                  'never': 'સર્વિસ કરેલ નથી',
                                }
                              : {
                                  'all': 'All',
                                  'pending': 'Pending visits',
                                  'amc': 'Active AMC',
                                  'never': 'No service yet',
                                })[key] ??
                          (gu
                              ? 'સર્વિસને $key મહિનાથી વધુ'
                              : 'Last service > $key months'),
                    ),
                  ),
              ],
              onChanged: (v) => filter = v!,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () {
                if (widget.site == null) {
                  lat = null;
                  lng = null;
                }
                reload();
              },
              icon: const Icon(Icons.near_me_outlined),
              label: Text(
                widget.site == null
                    ? (gu ? 'અહીંથી શોધો' : 'Search from my location')
                    : (gu ? 'આ સરનામેથી શોધો' : 'Search from this address'),
              ),
            ),
          ] else ...[
            OutlinedButton.icon(
              icon: const Icon(Icons.date_range),
              label: Text('${date(from)} – ${date(to)}'),
              onPressed: () async {
                final picked = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(today.year + 1),
                  initialDateRange: DateTimeRange(start: from, end: to),
                );
                if (picked != null && mounted) {
                  from = picked.start;
                  to = picked.end;
                  reload();
                }
              },
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final e in {
                  gu ? 'આજે' : 'Today': today,
                  gu ? 'આ અઠવાડિયું' : 'Week': today.subtract(
                    Duration(days: today.weekday - 1),
                  ),
                  gu ? 'આ મહિનો' : 'Month': DateTime(today.year, today.month),
                  gu ? 'આ વર્ષ' : 'Year': DateTime(today.year),
                }.entries)
                  TextButton(
                    onPressed: () {
                      to = DateTime(today.year, today.month, today.day);
                      from = DateTime(e.value.year, e.value.month, e.value.day);
                      reload();
                    },
                    child: Text(e.key),
                  ),
              ],
            ),
          ],
          if (result != null)
            FutureBuilder<Map>(
              future: result,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator();
                }
                if (snapshot.hasError) {
                  return TextButton(
                    onPressed: () => reload(page),
                    child: Text(
                      gu
                          ? 'વિગતો અને પરવાનગી તપાસીને ફરી પ્રયાસ કરો'
                          : 'Check input and permissions, then retry',
                    ),
                  );
                }
                final data = snapshot.data!;
                if (!widget.nearby) {
                  final names = gu
                      ? {
                          'billed': 'બિલ',
                          'collections': 'વસૂલાત',
                          'unbilled': 'બિલ વગરની આવક',
                          'outstanding': 'બાકી રકમ',
                          'discounts': 'ડિસ્કાઉન્ટ',
                          'refunds': 'પરત ચૂકવેલ',
                        }
                      : {
                          'billed': 'Billed sales',
                          'collections': 'Collections',
                          'unbilled': 'Unbilled income',
                          'outstanding': 'Outstanding',
                          'discounts': 'Discounts',
                          'refunds': 'Refunds',
                        };
                  return Column(
                    children: [
                      for (final e in {
                        ...names,
                        for (final k in (data['methods'] as Map).keys)
                          k.toString(): k.toString(),
                      }.entries)
                        ListTile(
                          title: Text(e.value),
                          subtitle: Text(
                            CurrencyFormatter.formatPaise(
                              data[e.key] ?? data['methods'][e.key],
                            ),
                          ),
                        ),
                      Text(
                        gu
                            ? 'બિલની તારીખ મુજબ વેચાણ અને તેની બાકી રકમ. ચુકવણીની તારીખ મુજબ પરત રકમ બાદની વસૂલાત. બિલ વગરની આવક વસૂલાતમાં સામેલ છે.'
                            : 'Sales and outstanding use the invoice date. Collections use the payment date, net of refunds, and include unbilled income.',
                      ),
                      ReportGroups(
                        rows: data['groups'] as List? ?? const [],
                        gu: gu,
                      ),
                    ],
                  );
                }
                final items = data['items'] as List;
                return Column(
                  children: [
                    Text(
                      gu
                          ? "સ્થાન વગરના ગ્રાહકો: ${data['missing']}"
                          : "${data['missing']} customers without a saved location",
                    ),
                    if (items.isEmpty)
                      Text(gu ? 'કોઈ પરિણામ નથી' : 'No matches'),
                    for (final a in items)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          "${a['name']} · ${a['km'].toStringAsFixed(2)} km",
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              [
                                a['address'],
                                a['category'],
                                a['model'],
                                if (a['pending'] == true)
                                  gu ? 'બાકી' : 'Pending',
                                if (a['amc'] == true) 'AMC',
                                if (a['lastService'] != null)
                                  a['lastService'].toString().split('T').first,
                              ].whereType<String>().join(' · '),
                            ),
                            Wrap(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.call_outlined),
                                  onPressed: () =>
                                      external(context, "tel:${a['phone']}"),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.chat_outlined),
                                  onPressed: () => external(
                                    context,
                                    "https://wa.me/91${a['phone']}",
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.directions),
                                  onPressed: () => external(
                                    context,
                                    "https://www.google.com/maps/dir/?api=1&destination=${a['latitude']},${a['longitude']}",
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.event_available),
                                  onPressed: () => context.push(
                                    "/jobs/create?customerId=${a['customerId']}${a['productId'] == null ? '' : '&roUnitId=${a['productId']}'}",
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left),
                          onPressed: page > 1 ? () => reload(page - 1) : null,
                        ),
                        Text('$page'),
                        IconButton(
                          icon: const Icon(Icons.chevron_right),
                          onPressed: items.length == 25
                              ? () => reload(page + 1)
                              : null,
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}
