import 'package:sterling_ro/app/localization/app_localization.dart';
import 'dart:async';
import '../../core/constants/app_colors.dart';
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
          persist: false,
          duration: const Duration(seconds: 8),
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
  String? radiusError;
  int searchId = 0;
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
    final id = ++searchId;
    final distance = double.parse(radius.text.trim());
    lat ??= (widget.site?['latitude'] as num?)?.toDouble();
    lng ??= (widget.site?['longitude'] as num?)?.toDouble();
    if (lat == null || lng == null) {
      final pos = await locate();
      if (!mounted || id != searchId) return {};
      lat = pos.latitude;
      lng = pos.longitude;
    }
    return await api.get(
          '/reports/nearby',
          queryParameters: {
            'latitude': lat,
            'longitude': lng,
            'page': page,
            'radius': distance,
            'filter': filter,
          },
        )
        as Map;
  }

  String elapsed(int days) {
    if (days == 0) return gu ? 'આજે' : 'Today';
    if (days == 1) return gu ? 'ગઈકાલે' : 'Yesterday';
    return gu ? '$days દિવસ પહેલાં' : '$days days ago';
  }

  void reload([int next = 1]) {
    if (widget.nearby) {
      final km = double.tryParse(radius.text.trim());
      if (km == null || !km.isFinite || km < 0.01 || km > 500) {
        setState(() {
          radiusError = gu ? '0.01 થી 500 કિમી લખો' : 'Enter 0.01 to 500 km';
          result = null;
        });
        return;
      }
    }
    setState(() {
      radiusError = null;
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
      body: Theme(
        data: Theme.of(context).copyWith(
          visualDensity: VisualDensity.standard,
          materialTapTargetSize: MaterialTapTargetSize.padded,
        ),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.nearby) ...[
              if (widget.site != null)
                Text(
                  [
                    widget.site!['label'],
                    widget.site!['lines'],
                    widget.site!['area'],
                    widget.site!['city'],
                  ].whereType<String>().join(', '),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              TextField(
                controller: radius,
                onSubmitted: (_) => reload(),
                onChanged: (_) => setState(() {
                  searchId++;
                  result = null;
                  radiusError = null;
                }),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  errorText: radiusError,
                  labelText: gu
                      ? 'સીધું અંતર (કિમી)'
                      : 'Straight-line radius (km)',
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final km in [1, 2, 5, 10])
                    TextButton(
                      onPressed: () {
                        radius.text = km.toString();
                        if (lat != null) {
                          reload();
                        } else {
                          setState(() {
                            radiusError = null;
                          });
                        }
                      },
                      child: Text('$km km'),
                    ),
                ],
              ),
              DropdownButtonFormField<String>(
                isExpanded: true,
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
                onChanged: (v) {
                  filter = v!;
                  if (lat != null) reload();
                },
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
                        from = DateTime(
                          e.value.year,
                          e.value.month,
                          e.value.day,
                        );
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
                        LayoutBuilder(
                          builder: (context, box) {
                            final metrics = {
                              ...names,
                              for (final k in (data['methods'] as Map).keys)
                                k.toString(): context.tr(k.toString()),
                            };
                            final columns = box.maxWidth >= 680 ? 3 : 2;
                            return Wrap(
                              spacing: AppLayout.small,
                              runSpacing: AppLayout.small,
                              children: [
                                for (final e in metrics.entries)
                                  SizedBox(
                                    width:
                                        (box.maxWidth -
                                            AppLayout.small * (columns - 1)) /
                                        columns,
                                    child: Card(
                                      color: e.key == 'billed'
                                          ? AppColors.ocean
                                          : e.key == 'collections'
                                          ? AppColors.mist
                                          : AppColors.surface,
                                      child: Padding(
                                        padding: const EdgeInsets.all(
                                          AppLayout.gap,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              e.value,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelLarge
                                                  ?.copyWith(
                                                    color: e.key == 'billed'
                                                        ? AppColors.surface
                                                        : AppColors
                                                              .textSecondary,
                                                  ),
                                            ),
                                            const SizedBox(
                                              height: AppLayout.small,
                                            ),
                                            Text(
                                              CurrencyFormatter.formatPaise(
                                                data[e.key] ??
                                                    data['methods'][e.key],
                                              ),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleLarge
                                                  ?.copyWith(
                                                    color: e.key == 'billed'
                                                        ? AppColors.surface
                                                        : e.key == 'outstanding'
                                                        ? AppColors.warning
                                                        : AppColors.ocean,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                        ExpansionTile(
                          title: Text(
                            gu ? 'આંકડાની ગણતરી' : 'How totals are calculated',
                          ),
                          childrenPadding: AppLayout.page,
                          children: [
                            Text(
                              gu
                                  ? 'બિલની તારીખ મુજબ વેચાણ અને તેની બાકી રકમ. ઇન્સ્ટોલેશનનું બિલ ઉત્પાદન વેચાણમાં અને સર્વિસ તથા સમારકામનું બિલ સેવા આવકમાં ગણાય છે. ચુકવણીની તારીખ મુજબ પરત રકમ બાદની વસૂલાત. બિલ વગરની આવક વસૂલાતમાં સામેલ છે.'
                                  : 'Sales and outstanding use invoice dates. Installations count as product sales. Service and repair bills count as service revenue. Collections use payment dates, include unallocated income and subtract refunds.',
                            ),
                          ],
                        ),
                        ReportGroups(
                          rows: data['groups'] as List? ?? const [],
                          onMonth: (month) {
                            final last = DateTime(
                              month.year,
                              month.month + 1,
                              0,
                            );
                            if (month.isAfter(from)) from = month;
                            if (last.isBefore(to)) to = last;
                            reload();
                          },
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
                            : "Customers without a saved location: ${data['missing']}",
                      ),
                      if (items.isEmpty)
                        Text(gu ? 'કોઈ પરિણામ નથી' : 'No matches'),
                      for (final a in items)
                        Padding(
                          padding: const EdgeInsets.only(top: AppLayout.gap),
                          child: Card(
                            child: ListTile(
                              contentPadding: AppLayout.page,
                              title: Text(
                                "${a['name']} · ${a['km'].toStringAsFixed(2)} km",
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (a['address'].toString().isNotEmpty)
                                    Text(a['address']),
                                  if (a['productId'] != null)
                                    Text(
                                      [
                                            a['brand'],
                                            a['category'],
                                            a['model'],
                                            a['color'],
                                            if (a['capacityLitres'] != null)
                                              "${a['capacityLitres']} L",
                                            a['geyserType'],
                                            a['serialNumber'],
                                          ]
                                          .whereType<String>()
                                          .map(context.productName)
                                          .where(
                                            (part) => part.trim().isNotEmpty,
                                          )
                                          .join(' · '),
                                    ),
                                  Text(
                                    a['lastService'] == null
                                        ? (gu
                                              ? 'સર્વિસ કરેલ નથી'
                                              : 'No service history')
                                        : "${gu ? 'છેલ્લી સર્વિસ' : 'Last service'} · ${context.displayDate(a['lastService'])} · ${elapsed(a['daysSinceService'])}",
                                  ),
                                  if (a['pending'] == true)
                                    Text(
                                      [
                                        "${gu ? 'બાકી મુલાકાતો' : 'Pending visits'} · ${a['pendingCount']}",
                                        if (a['nextVisit'] != null)
                                          context.displayDateTime(
                                            a['nextVisit'],
                                          )
                                        else
                                          gu ? 'સમય નક્કી નથી' : 'Unscheduled',
                                      ].join(' · '),
                                    ),
                                  if (a['amc'] == true)
                                    Text(gu ? 'ચાલુ AMC' : 'Active AMC'),
                                  Wrap(
                                    children: [
                                      IconButton(
                                        tooltip: gu ? 'ફોન' : 'Call',
                                        icon: const Icon(Icons.call_outlined),
                                        onPressed: () => external(
                                          context,
                                          "tel:${a['phone']}",
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: gu ? 'WhatsApp' : 'WhatsApp',
                                        icon: const Icon(Icons.chat_outlined),
                                        onPressed: () => external(
                                          context,
                                          "https://wa.me/91${a['phone']}",
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: gu ? 'દિશાઓ' : 'Directions',
                                        icon: const Icon(Icons.directions),
                                        onPressed: () => external(
                                          context,
                                          "https://www.google.com/maps/dir/?api=1&destination=${a['latitude']},${a['longitude']}",
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: gu
                                            ? 'સેવા નક્કી કરો'
                                            : 'Schedule service',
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
                          ),
                        ),
                      if (page > 1 || data['hasMore'] == true)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chevron_left),
                              onPressed: page > 1
                                  ? () => reload(page - 1)
                                  : null,
                            ),
                            Text('$page'),
                            IconButton(
                              icon: const Icon(Icons.chevron_right),
                              onPressed: data['hasMore'] == true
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
      ),
    );
  }
}
