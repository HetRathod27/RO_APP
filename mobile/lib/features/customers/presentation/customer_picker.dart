import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/localization/app_localization.dart';
import '../models/customer_model.dart';
import '../providers/customers_provider.dart';

/// Common customer selection for service, AMC, billing and reminder forms.
/// Keep the short dropdown for recent customers and page the rest on demand.
class CustomerPicker extends ConsumerWidget {
  const CustomerPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.optional = false,
    this.showReference = false,
    this.label = false,
  });
  final String? value;
  final ValueChanged<String?>? onChanged;
  final bool optional, showReference, label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final options = ref.watch(customerPickerProvider);
    final gu = context.inGujarati;
    Widget retry(VoidCallback callback) => TextButton.icon(
      onPressed: callback,
      icon: const Icon(Icons.refresh),
      label: Text(context.tr('ui_retry')),
    );
    return options.when(
      loading: () => const LinearProgressIndicator(),
      error: (_, __) => retry(() => ref.invalidate(customerPickerProvider)),
      data: (items) {
        final id = value;
        CustomerModel? selected = items.where((c) => c.id == id).firstOrNull;
        if (id != null && id.isNotEmpty && selected == null) {
          final detail = ref.watch(customerDetailProvider(id));
          if (detail.hasError) {
            return retry(() => ref.invalidate(customerDetailProvider(id)));
          }
          if (!detail.hasValue) return const LinearProgressIndicator();
          selected = detail.requireValue;
        }
        final customers = [
          if (selected != null && !items.any((c) => c.id == id)) selected,
          ...items,
        ];
        final source = selected?.referenceSource;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    isDense: false,
                    itemHeight: null,
                    key: ValueKey(id),
                    initialValue: selected?.id,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: label
                          ? context.tr('ui_select_customer')
                          : null,
                      prefixIcon: showReference || optional
                          ? const Icon(Icons.person_outline)
                          : null,
                    ),
                    hint: label
                        ? null
                        : Text(
                            context.tr(
                              optional
                                  ? 'general_reminder'
                                  : showReference
                                  ? 'select_customer'
                                  : 'ui_select_customer',
                            ),
                          ),
                    items: [
                      if (optional)
                        DropdownMenuItem<String>(
                          value: null,
                          child: Text(context.tr('general_task')),
                        ),
                      for (final customer in customers)
                        DropdownMenuItem(
                          value: customer.id,
                          child: Text(
                            '${customer.name} (${label || showReference || optional ? '' : '+91 '}${customer.phone})',
                            softWrap: true,
                          ),
                        ),
                    ],
                    onChanged: onChanged,
                    validator: (v) => !optional && v == null
                        ? context.tr('select_customer')
                        : null,
                  ),
                ),
                if (items.length >= customerPageSize)
                  IconButton(
                    tooltip: gu
                        ? 'બધા ગ્રાહકોમાં શોધો'
                        : 'Search all customers',
                    icon: const Icon(Icons.person_search_outlined),
                    onPressed: onChanged == null
                        ? null
                        : () async {
                            final customer = await showDialog<CustomerModel>(
                              context: context,
                              builder: (_) => const _SearchCustomers(),
                            );
                            if (context.mounted &&
                                customer != null &&
                                customer.id != id) {
                              onChanged?.call(customer.id);
                            }
                          },
                  ),
              ],
            ),
            if (showReference && source != null && source.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  [
                    gu ? 'સંદર્ભ' : 'Ref.',
                    context.tr(source),
                    ?selected?.referrerName,
                  ].join(' · '),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SearchCustomers extends ConsumerStatefulWidget {
  const _SearchCustomers();
  @override
  ConsumerState<_SearchCustomers> createState() => _SearchCustomersState();
}

class _SearchCustomersState extends ConsumerState<_SearchCustomers> {
  String query = '';
  int page = 1;
  @override
  Widget build(BuildContext context) {
    final provider = customerSearchPageProvider((query, page));
    final result = ref.watch(provider);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    autofocus: true,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: context.inGujarati
                          ? 'નામ, મોબાઇલ કે સરનામું'
                          : 'Name, phone or address',
                    ),
                    onChanged: (text) => setState(() {
                      query = text.trim();
                      page = 1;
                    }),
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Expanded(
              child: result.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => Center(
                  child: TextButton(
                    onPressed: () => ref.invalidate(provider),
                    child: Text(context.tr('ui_retry')),
                  ),
                ),
                data: (items) => items.isEmpty
                    ? Center(child: Text(context.tr('no_customers')))
                    : ListView.builder(
                        key: ValueKey((query, page)),
                        itemCount: items.length,
                        itemBuilder: (context, i) {
                          final c = items[i];
                          return ListTile(
                            key: ValueKey(c.id),
                            title: Text(c.name),
                            subtitle: Text([c.phone, ?c.city].join(' · ')),
                            onTap: () => Navigator.pop(context, c),
                          );
                        },
                      ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: MaterialLocalizations.of(
                    context,
                  ).previousPageTooltip,
                  icon: const Icon(Icons.chevron_left),
                  onPressed: page > 1 ? () => setState(() => page--) : null,
                ),
                Text('$page'),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).nextPageTooltip,
                  icon: const Icon(Icons.chevron_right),
                  onPressed: result.value?.length == customerPageSize
                      ? () => setState(() => page++)
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
