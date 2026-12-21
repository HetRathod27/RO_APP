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
  Future<void> save(Map<String, dynamic> body, {bool defaults = false}) async {
    if (busy) return;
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
            data: body,
          );
      if (mounted) refresh();
    } catch (_) {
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
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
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
                    labelText: widget.models ? title : 'English',
                  ),
                ),
                if (!widget.models) ...[
                  TextFormField(
                    initialValue: local,
                    validator: requiredText,
                    maxLength: 100,
                    onChanged: (v) => local = v,
                    decoration: const InputDecoration(labelText: 'ગુજરાતી'),
                  ),
                  TextFormField(
                    initialValue: order,
                    keyboardType: TextInputType.number,
                    onChanged: (v) => order = v,
                    validator: (v) =>
                        int.tryParse(v ?? '') == null ? '0–9999' : null,
                    decoration: InputDecoration(
                      labelText: gu ? 'ક્રમ' : 'Display order',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: Text(gu ? 'સાચવો' : 'Save'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await save({
        'name': name.trim(),
        'active': item?['active'] ?? true,
        if (item != null) 'id': item['id'],
        if (!widget.models) ...{
          'category': category,
          'nameGu': local.trim(),
          'sortOrder': int.parse(order),
        },
      });
    }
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
                          ? const Icon(Icons.edit_outlined)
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
