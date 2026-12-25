import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/localization/app_localization.dart';
import '../../../../core/utils/phone_validator.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../models/job_model.dart';

class WorkSheet extends ConsumerStatefulWidget {
  final JobModel job;
  const WorkSheet({super.key, required this.job});
  @override
  ConsumerState<WorkSheet> createState() => _WorkSheetState();
}

class _WorkSheetState extends ConsumerState<WorkSheet> {
  final reading = GlobalKey<FormFieldState<String>>();
  final changes = <String, String>{};
  final selected = <String>{};
  String notes = '';
  String diagnosis = '', repair = '';
  late Future<List> catalogue = load();
  Future<List> load() async {
    final category = widget.job.category;
    if (category == null) return [];
    return await ref.read(apiClientProvider).get('/jobs/activities/$category')
        as List;
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    final gu = Localizations.localeOf(context).languageCode == 'gu';
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('work_done'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (job.kind == 'REPAIR') ...[
            Text(job.description),
            TextField(
              decoration: InputDecoration(
                labelText: gu ? 'ખામીનું કારણ' : 'Identified problem',
              ),
              onChanged: (value) => diagnosis = value,
            ),
            TextField(
              decoration: InputDecoration(
                labelText: gu ? 'કરેલું સમારકામ' : 'Repair work',
              ),
              onChanged: (value) => repair = value,
            ),
          ],
          FutureBuilder<List>(
            future: catalogue,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return TextButton(
                  onPressed: () => setState(() {
                    catalogue = load();
                  }),
                  child: Text(context.tr('ui_retry')),
                );
              }
              if (!snapshot.hasData) return const LinearProgressIndicator();
              return Column(
                children: [
                  for (final a in snapshot.data!)
                    CheckboxListTile(
                      title: Text(
                        (gu ? a['nameGu'] ?? a['name'] : a['name']).toString(),
                      ),
                      value: selected.contains(a['id']),
                      onChanged: (v) => setState(() {
                        if (v == true) {
                          selected.add(a['id'].toString());
                        } else {
                          selected.remove(a['id']);
                        }
                      }),
                    ),
                ],
              );
            },
          ),
          if (job.category == 'RO') ...[
            const SizedBox(height: 16),
            Text(
              gu ? 'આરઓ ઘટકો' : 'RO components',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final type in [
              'PUMP',
              'MEMBRANE',
              'ALK_B12',
              'SMPS',
              'EXTERNAL_FILTER',
              'TDS',
            ])
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: TextFormField(
                  key: type == 'TDS' ? reading : ValueKey(type),
                  initialValue: job.components[type],
                  validator: type != 'TDS'
                      ? null
                      : (value) {
                          final text = PhoneValidator.asciiDigits(
                            value?.trim() ?? '',
                          );
                          if (text.isEmpty ||
                              value == job.components[type] ||
                              RegExp(r'^\d{1,5}$').hasMatch(text)) {
                            return null;
                          }
                          return gu ? '૧ થી ૫ અંક લખો' : 'Enter 1 to 5 digits';
                        },
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  keyboardType: type == 'TDS'
                      ? TextInputType.number
                      : TextInputType.text,
                  decoration: InputDecoration(labelText: context.tr(type)),
                  maxLength: type == 'TDS' ? null : 90,
                  onChanged: (v) => changes[type] = type == 'TDS'
                      ? PhoneValidator.asciiDigits(v.trim())
                      : v.trim(),
                ),
              ),
            for (final type in ['COVER', 'OPENER'])
              CheckboxListTile(
                title: Text(context.tr(type)),
                value: (changes[type] ?? job.components[type]) == 'true',
                onChanged: (v) => setState(() => changes[type] = v.toString()),
              ),
          ],
          TextField(
            decoration: InputDecoration(labelText: context.tr('work_notes')),
            maxLines: 3,
            onChanged: (v) => notes = v,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              if (reading.currentState?.validate() == false) {
                Scrollable.ensureVisible(
                  reading.currentContext!,
                  alignment: .3,
                );
                return;
              }
              Navigator.pop(context, <String, dynamic>{
                'completionNotes': [
                  if (diagnosis.trim().isNotEmpty)
                    "${gu ? 'ખામી' : 'Problem'}: ${diagnosis.trim()}",
                  if (repair.trim().isNotEmpty)
                    "${gu ? 'સમારકામ' : 'Repair'}: ${repair.trim()}",
                  if (notes.trim().isNotEmpty) notes.trim(),
                ].join('\n'),
                'activityIds': selected.toList(),
                'components': [
                  for (final e in changes.entries)
                    if (e.value.isNotEmpty && e.value != job.components[e.key])
                      {'type': e.key, 'identifier': e.value},
                ],
              });
            },
            child: Text(context.tr('ui_complete_service')),
          ),
        ],
      ),
    );
  }
}
