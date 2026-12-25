import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import '../../ro_units/presentation/model_thumbnail.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../app/localization/app_localization.dart';

class CatalogueScreen extends ConsumerStatefulWidget {
  final bool models;
  const CatalogueScreen({super.key, required this.models});
  @override
  ConsumerState<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends ConsumerState<CatalogueScreen> {
  String category = 'RO';
  bool busy = false;
  bool get gu => Localizations.localeOf(context).languageCode == 'gu';
  String get path =>
      widget.models ? '/catalogue/models' : '/catalogue/activities';
  late Future<List> rows = load();
  Future<List> load() async =>
      await ref.read(apiClientProvider).get(path) as List;
  void refresh() => setState(() {
    rows = load();
  });
  Future<bool> save(
    Map<String, dynamic> body, {
    bool defaults = false,
    Uint8List? image,
  }) async {
    if (busy) return false;
    setState(() => busy = true);
    try {
      await ref
          .read(apiClientProvider)
          .post(
            body.containsKey('ids')
                ? '/catalogue/activities/order'
                : defaults
                ? '/catalogue/defaults'
                : widget.models
                ? path
                : '/jobs/activities',
            data: image == null
                ? body
                : FormData.fromMap({
                    ...body,
                    'photo': MultipartFile.fromBytes(
                      image,
                      filename: 'reference.jpg',
                    ),
                  }),
          );
      if (mounted) refresh();
      return true;
    } catch (_) {
      if (image != null) return false;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              gu
                  ? 'નામ તપાસીને ફરી પ્રયાસ કરો'
                  : 'Check the name and try again',
            ),
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> editRow([Map? item]) async {
    String name = item?['name'] ?? '',
        local = item?['nameGu'] ?? '',
        order = (item?['sortOrder'] ?? 0).toString();
    final key = GlobalKey<FormState>();
    final title = widget.models
        ? (gu ? 'આરઓ મોડલ' : 'RO model')
        : (gu ? 'સર્વિસ કાર્ય' : 'Service activity');
    String? requiredText(String? value) =>
        (value ?? '').trim().isEmpty ? (gu ? 'જરૂરી' : 'Required') : null;
    Uint8List? image;
    bool removed = false, pending = false;
    String? problem;
    final previous = item?['referenceThumbnail'] as String?;
    await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, redraw) => PopScope(
          canPop: !pending,
          child: AlertDialog(
            title: Text(title),
            content: SingleChildScrollView(
              child: Form(
                key: key,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      initialValue: name,
                      autofocus: true,
                      maxLength: 100,
                      validator: requiredText,
                      onChanged: (v) => name = v,
                      decoration: InputDecoration(
                        labelText: widget.models
                            ? '$title *'
                            : (gu ? 'અંગ્રેજી નામ *' : 'English name *'),
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                      ),
                    ),
                    if (widget.models) ...[
                      if (image != null)
                        Image.memory(
                          image!,
                          height: 80,
                          cacheWidth: 192,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.broken_image_outlined),
                        )
                      else if (!removed && previous != null)
                        ModelThumbnail(previous),
                      TextButton.icon(
                        icon: const Icon(Icons.image_outlined),
                        label: Text(
                          gu
                              ? 'સંદર્ભ ચિત્ર (વૈકલ્પિક)'
                              : 'Reference image (optional)',
                        ),
                        onPressed: pending
                            ? null
                            : () async {
                                redraw(() {
                                  pending = true;
                                  problem = null;
                                });
                                try {
                                  final file = await ImagePicker().pickImage(
                                    source: ImageSource.gallery,
                                    maxWidth: 640,
                                    maxHeight: 640,
                                    imageQuality: 80,
                                    requestFullMetadata: false,
                                  );
                                  if (file != null) {
                                    if (await file.length() > 8000000) {
                                      throw const FormatException();
                                    }
                                    image = await file.readAsBytes();
                                    removed = false;
                                  }
                                } catch (_) {
                                  if (ctx.mounted) {
                                    problem = gu
                                        ? 'બીજું ચિત્ર પસંદ કરો'
                                        : 'Choose another image';
                                  }
                                } finally {
                                  if (ctx.mounted) {
                                    redraw(() => pending = false);
                                  }
                                }
                              },
                      ),
                      if (image != null || (!removed && previous != null))
                        TextButton(
                          onPressed: pending
                              ? null
                              : () => redraw(() {
                                  image = null;
                                  removed = true;
                                  problem = null;
                                }),
                          child: Text(gu ? 'ચિત્ર દૂર કરો' : 'Remove image'),
                        ),
                    ],
                    if (!widget.models) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        initialValue: local,
                        validator: requiredText,
                        maxLength: 100,
                        onChanged: (v) => local = v,
                        decoration: InputDecoration(
                          labelText: gu ? 'ગુજરાતી નામ *' : 'Gujarati name *',
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        initialValue: order,
                        keyboardType: TextInputType.number,
                        onChanged: (v) => order = v,
                        validator: (v) =>
                            int.tryParse(v ?? '') == null ? '0–9999' : null,
                        decoration: InputDecoration(
                          labelText: gu ? 'ક્રમ *' : 'Display order *',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              if (problem != null) Text(problem!),
              TextButton(
                onPressed: pending ? null : () => Navigator.pop(ctx, false),
                child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
              ),
              FilledButton(
                onPressed: pending
                    ? null
                    : () async {
                        if (!key.currentState!.validate()) return;
                        redraw(() {
                          pending = true;
                          problem = null;
                        });
                        final success = await save({
                          'name': name.trim(),
                          'active': item?['active'] ?? true,
                          if (item != null) 'id': item['id'],
                          if (removed && previous != null) 'removeImage': true,
                          if (!widget.models) ...{
                            'category': category,
                            'nameGu': local.trim(),
                            'sortOrder': int.parse(order),
                          },
                        }, image: image);
                        if (!ctx.mounted) return;
                        if (success) {
                          Navigator.pop(ctx, true);
                        } else {
                          redraw(() {
                            pending = false;
                            problem = ctx.tr('save_failed');
                          });
                        }
                      },
                child: Text(gu ? 'સાચવો' : 'Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.models
        ? (gu ? 'આરઓ મોડલ' : 'RO models')
        : (gu ? 'સર્વિસ કાર્યો' : 'Service activities');
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: busy ? null : () => editRow(),
        icon: const Icon(Icons.add),
        label: Text(gu ? 'ઉમેરો' : 'Add'),
      ),
      body: Column(
        children: [
          if (!widget.models)
            Padding(
              padding: const EdgeInsets.all(16),
              child: DropdownButtonFormField<String>(
                initialValue: category,
                items: [
                  for (final v in ['RO', 'SOLAR', 'GEYSER'])
                    DropdownMenuItem(
                      value: v,
                      child: Text(v == 'RO' ? v : context.tr(v.toLowerCase())),
                    ),
                ],
                onChanged: (v) => setState(() => category = v!),
              ),
            ),
          if (busy) const LinearProgressIndicator(),
          Expanded(
            child: FutureBuilder<List>(
              future: rows,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: refresh,
                      child: Text(context.tr('ui_retry')),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snapshot.data!
                    .where((a) => widget.models || a['category'] == category)
                    .toList();
                if (items.isEmpty) {
                  return Center(
                    child: widget.models
                        ? Text(gu ? 'હજુ કોઈ મોડલ નથી' : 'No models yet')
                        : OutlinedButton(
                            onPressed: busy
                                ? null
                                : () => save({}, defaults: true),
                            child: Text(
                              gu
                                  ? 'બધાં ઉત્પાદનો માટે સૂચિ ઉમેરો'
                                  : 'Add default lists for all products',
                            ),
                          ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final item = items[i] as Map;
                    return ListTile(
                      key: ValueKey(item['id']),
                      onTap: busy ? null : () => editRow(item),
                      leading: widget.models
                          ? item['referenceThumbnail'] == null
                                ? const Icon(Icons.edit_outlined)
                                : ModelThumbnail(item['referenceThumbnail'])
                          : PopupMenuButton<int>(
                              tooltip: gu ? 'ક્રમ બદલો' : 'Change order',
                              icon: const Icon(Icons.swap_vert),
                              enabled: !busy && items.length > 1,
                              itemBuilder: (_) => [
                                if (i > 0)
                                  PopupMenuItem(
                                    value: -1,
                                    child: Text(gu ? 'ઉપર ખસેડો' : 'Move up'),
                                  ),
                                if (i + 1 < items.length)
                                  PopupMenuItem(
                                    value: 1,
                                    child: Text(
                                      gu ? 'નીચે ખસેડો' : 'Move down',
                                    ),
                                  ),
                              ],
                              onSelected: (delta) {
                                final ids = items
                                    .map((row) => row['id'])
                                    .toList();
                                final id = ids.removeAt(i);
                                ids.insert(i + delta, id);
                                save({'category': category, 'ids': ids});
                              },
                            ),
                      title: Text(item['name']),
                      subtitle: widget.models
                          ? null
                          : Text(
                              "${item['sortOrder']} · ${item['nameGu'] ?? ''}",
                            ),
                      trailing: Switch(
                        value: item['active'],
                        onChanged: busy
                            ? null
                            : (v) => save({
                                'id': item['id'],
                                'name': item['name'],
                                'active': v,
                                if (!widget.models) ...{
                                  'category': category,
                                  'nameGu': item['nameGu'],
                                  'sortOrder': item['sortOrder'],
                                },
                              }),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
