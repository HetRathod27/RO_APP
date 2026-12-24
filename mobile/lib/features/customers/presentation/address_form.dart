import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/localization/app_localization.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/utils/phone_validator.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../auth/providers/auth_provider.dart';
import '../../reports/field_reports.dart';
import '../data/address_lookup.dart';

class CustomerFields {
  final key = GlobalKey<FormState>();
  Map<String, dynamic> original = const {};
  final _controllers = <String, TextEditingController>{};
  final _rejected = <String, String>{};
  TextEditingController operator [](String field) =>
      _controllers.putIfAbsent(field, TextEditingController.new);
  String value(String field) => this[field].text.trim();
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
  }

  bool validate() {
    final invalid = key.currentState!.validateGranularly();
    if (invalid.isEmpty) return true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (invalid.first.mounted) {
        Scrollable.ensureVisible(invalid.first.context, alignment: .3);
      }
    });
    return false;
  }

  bool serverErrors(Object error) {
    if (error is! ApiException || error.statusCode != 400) return false;
    _rejected.clear();
    for (final message in error.details) {
      final field = message.split(' ').first;
      if (_controllers.containsKey(field)) _rejected[field] = value(field);
    }
    return _rejected.isNotEmpty && !validate();
  }

  String? check(
    BuildContext context,
    String field, {
    bool requiredStreet = false,
  }) {
    final text = value(field);
    final gu = context.inGujarati;
    if (field != 'name' && field != 'phone' && original[field] == text) {
      return null;
    }
    if (field == 'name' && text.isEmpty) {
      return gu ? 'ગ્રાહકનું નામ જરૂરી છે' : 'Customer name is required';
    }
    if (field == 'phone' && !PhoneValidator.isValid(text)) {
      return context.tr(text.isEmpty ? 'phone_required' : 'phone_invalid');
    }
    if (requiredStreet && text.isEmpty) {
      return gu ? 'સરનામું લખો' : 'Enter a street address';
    }
    if (field == 'pincode' &&
        text.isNotEmpty &&
        !RegExp(r'^[1-9]\d{5}$').hasMatch(PhoneValidator.asciiDigits(text))) {
      return gu ? '૬ અંકનો માન્ય પિન કોડ લખો' : 'Enter a valid 6-digit PIN';
    }
    if (field == 'email' &&
        text.isNotEmpty &&
        !RegExp(r'^[^\s@]+@[^\s@.]+(?:\.[^\s@.]+)+$').hasMatch(text)) {
      return context.tr('valid_email');
    }
    final max = switch (field) {
      'name' || 'referrerName' => 120,
      'lines' || 'address' || 'referenceNotes' => 500,
      'notes' => 1000,
      'email' => 254,
      'phone' => null,
      _ => 100,
    };
    if (max != null && text.runes.length > max) {
      return gu ? 'વધુમાં વધુ $max અક્ષર' : 'Use at most $max characters';
    }
    if (_rejected[field] == text) {
      return gu ? 'આ વિગત તપાસો' : 'Check this value';
    }
    return null;
  }
}

class FieldGroup extends StatelessWidget {
  final String title;
  const FieldGroup(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );
}

class AddressFields extends StatefulWidget {
  final CustomerFields fields;
  final bool additional;
  const AddressFields(this.fields, {super.key, this.additional = false});
  @override
  State<AddressFields> createState() => _AddressFieldsState();
}

class _AddressFieldsState extends State<AddressFields> {
  bool busy = false;
  String? notice;
  Future<void> fetch() async {
    if (busy) return;
    final gu = context.inGujarati;
    setState(() {
      busy = true;
      notice = null;
    });
    try {
      final fix = await locate();
      if (!mounted) return;
      final suggestion = await reverseAddress(
        fix.latitude,
        fix.longitude,
        separateArea: widget.additional,
      );
      if (!mounted) return;
      if (suggestion.isEmpty) throw StateError('EMPTY');
      for (final entry in suggestion.entries) {
        final field = !widget.additional && entry.key == 'lines'
            ? 'address'
            : entry.key;
        final controller = widget.fields[field];
        if (controller.text.trim().isEmpty) controller.text = entry.value;
      }
      notice = fix.accuracy > 50
          ? (gu
                ? 'સ્થાન અચોક્કસ છે. સરનામું તપાસો.'
                : 'Low GPS accuracy. Check the address.')
          : (gu
                ? 'સાચવતાં પહેલાં સરનામું તપાસો.'
                : 'Check the address before saving.');
    } catch (error) {
      notice = switch (error is StateError ? error.message : '') {
        'GPS_DISABLED' =>
          gu
              ? 'GPS ચાલુ કરો અથવા સરનામું લખો.'
              : 'Turn on GPS or enter the address manually.',
        'LOCATION_DENIED' || 'LOCATION_DENIED_FOREVER' =>
          gu
              ? 'સ્થાનની પરવાનગી નથી. સરનામું લખો.'
              : 'Location permission denied. Enter the address manually.',
        _ =>
          gu
              ? 'સરનામું મળ્યું નથી. જાતે લખો.'
              : 'Address unavailable. Enter it manually.',
      };
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gu = context.inGujarati;
    final fields = widget.fields;
    final extra = widget.additional;
    Widget field(String id, String label, {String? hint}) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppTextField(
        controller: fields[id],
        label: label,
        hint: hint,
        keyboardType: id == 'pincode'
            ? TextInputType.number
            : TextInputType.streetAddress,
        maxLines: id == 'lines' || id == 'address' ? 2 : 1,
        validator: (_) =>
            fields.check(context, id, requiredStreet: id == 'lines'),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (extra)
          field(
            'label',
            gu ? 'ઓળખ (ઘર, દુકાન, ઓફિસ)' : 'Label (home, shop, office)',
          ),
        FieldGroup(
          extra
              ? context.tr('ui_service_address')
              : gu
              ? 'સરનામું (વૈકલ્પિક)'
              : 'Address (optional)',
        ),
        OutlinedButton.icon(
          onPressed: busy ? null : fetch,
          icon: const Icon(Icons.my_location),
          label: Text(
            busy
                ? (gu ? 'શોધી રહ્યાં છીએ…' : 'Finding address…')
                : (gu ? 'હાલનું સરનામું મેળવો' : 'Fetch Current Address'),
          ),
        ),
        Text(
          gu
              ? 'GPS સ્થાન Photon સાથે શેર થશે · © OpenStreetMap contributors'
              : 'Shares GPS coordinates with Photon · © OpenStreetMap contributors',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (notice != null) Semantics(liveRegion: true, child: Text(notice!)),
        const SizedBox(height: 16),
        field(
          extra ? 'lines' : 'address',
          gu
              ? (extra ? 'શેરીનું સરનામું *' : 'શેરીનું સરનામું')
              : (extra ? 'Street address *' : 'Street address'),
          hint: gu ? 'ઘર, સોસાયટી, રસ્તો' : 'House, society, road',
        ),
        if (extra) field('area', gu ? 'વિસ્તાર' : 'Area'),
        field('city', context.tr('ui_city'), hint: context.tr('example_city')),
        field('pincode', gu ? 'પિન કોડ' : 'PIN code', hint: '380001'),
      ],
    );
  }
}

class AddAddressDialog extends ConsumerStatefulWidget {
  final String customerId;
  const AddAddressDialog({super.key, required this.customerId});
  @override
  ConsumerState<AddAddressDialog> createState() => _AddAddressDialogState();
}

class _AddAddressDialogState extends ConsumerState<AddAddressDialog> {
  final fields = CustomerFields();
  bool saving = false, failed = false;
  @override
  void dispose() {
    fields.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !fields.validate()) return;
    setState(() {
      saving = true;
      failed = false;
    });
    try {
      final data = {
        for (final id in ['label', 'lines', 'area', 'city', 'pincode'])
          if (fields.value(id).isNotEmpty)
            id: id == 'pincode'
                ? PhoneValidator.asciiDigits(fields.value(id))
                : fields.value(id),
      };
      await ref
          .read(apiClientProvider)
          .post('/customers/${widget.customerId}/addresses', data: data);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      final inline = fields.serverErrors(error);
      setState(() {
        saving = false;
        failed = !inline;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final gu = context.inGujarati;
    return AlertDialog(
      insetPadding: const EdgeInsets.all(16),
      title: Text(gu ? 'બીજું સરનામું ઉમેરો' : 'Add another address'),
      content: SingleChildScrollView(
        child: Form(
          key: fields.key,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: AddressFields(fields, additional: true),
        ),
      ),
      actions: [
        if (failed) Text(context.tr('save_failed')),
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: saving ? null : save,
          child: Text(gu ? 'સાચવો' : 'Save'),
        ),
      ],
    );
  }
}
