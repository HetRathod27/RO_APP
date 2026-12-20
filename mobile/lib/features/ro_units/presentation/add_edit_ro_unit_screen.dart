import '../../auth/providers/auth_provider.dart';
import '../../customers/providers/customers_provider.dart';
import '../../shell/presentation/catalogue_screen.dart';
import '../../../app/localization/app_localization.dart';
import 'package:sterling_ro/features/dashboard/providers/dashboard_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../models/ro_unit_model.dart';
import '../providers/ro_units_provider.dart';

class AddEditROUnitScreen extends ConsumerStatefulWidget {
  final String customerId;
  final String? unitId;

  const AddEditROUnitScreen({super.key, required this.customerId, this.unitId});

  bool get isEdit => unitId != null;

  @override
  ConsumerState<AddEditROUnitScreen> createState() =>
      _AddEditROUnitScreenState();
}

class _AddEditROUnitScreenState extends ConsumerState<AddEditROUnitScreen> {
  bool get gu => Localizations.localeOf(context).languageCode == 'gu';
  String? siteId, modelId, replaceId;
  late Future<List> catalogue = loadCatalogue();
  Future<List> loadCatalogue() async =>
      await ref.read(apiClientProvider).get('/catalogue/models') as List;
  final _formKey = GlobalKey<FormState>();
  String category = 'RO', type = 'ELECTRIC';
  final colour = TextEditingController(), capacity = TextEditingController();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _serialNumberController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime? _installationDate;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.isEdit) _loadUnit();
  }

  Future<void> _loadUnit() async {
    setState(() => _isLoading = true);
    try {
      final u = await ref
          .read(roUnitsRepositoryProvider)
          .getROUnitById(widget.unitId!);
      if (!mounted) return;
      category = u.category;
      modelId = u.roModelId;
      _brandController.text = u.brand;
      _modelController.text = u.model ?? '';
      _serialNumberController.text = u.serialNumber ?? '';
      _notesController.text = u.notes ?? '';
      _addressController.text = u.address ?? '';
      _installationDate = u.installationDate;
      setState(() => _isLoading = false);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to load purifier')),
        );
        context.pop();
      }
    }
  }

  @override
  void dispose() {
    colour.dispose();
    capacity.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _serialNumberController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _installationDate ?? DateTime.now(),
      firstDate: DateTime(2010),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() => _installationDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final unit = ROUnitModel(
        id: widget.unitId ?? '',
        customerId: widget.customerId,
        brand: _brandController.text.trim(),
        category: category,
        addressId: siteId,
        roModelId: category == 'RO' ? modelId : null,
        replacesId: replaceId,
        color: category == 'RO' ? colour.text.trim() : null,
        geyserType: category == 'GEYSER' ? type : null,
        capacityLitres: category == 'SOLAR'
            ? int.tryParse(capacity.text)
            : null,
        model: category != 'RO' || _modelController.text.trim().isEmpty
            ? null
            : _modelController.text.trim(),
        serialNumber: _serialNumberController.text.trim().isEmpty
            ? null
            : _serialNumberController.text.trim(),
        installationDate: _installationDate,
        address: _addressController.text.trim().isEmpty
            ? null
            : _addressController.text.trim(),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );

      final repo = ref.read(roUnitsRepositoryProvider);
      if (widget.isEdit) {
        await repo.updateROUnit(widget.unitId!, unit);
        if (!mounted) return;
        ref.invalidate(roUnitDetailProvider(widget.unitId!));
      } else {
        await repo.createROUnit(unit);
      }

      if (!mounted) return;
      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(roUnitsByCustomerProvider(widget.customerId));
      ref.invalidate(customerDetailProvider(widget.customerId));
      if (mounted) context.pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final customer = ref.watch(customerDetailProvider(widget.customerId));
    final sites = customer.value?.sites ?? const <Map>[];
    final previous =
        ref
            .watch(roUnitsByCustomerProvider(widget.customerId))
            .value
            ?.where((u) => u.status == 'ACTIVE')
            .toList() ??
        <ROUnitModel>[];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          widget.isEdit
              ? (gu ? 'ઉત્પાદન સુધારો' : 'Edit product')
              : (gu ? 'ઉત્પાદન ઉમેરો' : 'Register product'),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.unitId == null) ...[
                      if (sites.isNotEmpty) ...[
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: siteId ?? sites.first['id'],
                          decoration: InputDecoration(
                            labelText: gu ? 'સરનામું' : 'Installation address',
                          ),
                          items: [
                            for (final a in sites)
                              DropdownMenuItem(
                                value: a['id'].toString(),
                                child: Text(
                                  [
                                        a['label'],
                                        a['lines'],
                                        a['city'],
                                      ].whereType<String>().join(' · ').isEmpty
                                      ? (gu
                                            ? 'મુખ્ય સરનામું'
                                            : 'Primary address')
                                      : [
                                          a['label'],
                                          a['lines'],
                                          a['city'],
                                        ].whereType<String>().join(' · '),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (v) => siteId = v,
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (previous.isNotEmpty) ...[
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: '',
                          decoration: InputDecoration(
                            labelText: gu
                                ? 'જૂનું મશીન બદલવું'
                                : 'Replacing a machine',
                          ),
                          items: [
                            DropdownMenuItem(
                              value: '',
                              child: Text(
                                gu ? 'વધારાનું મશીન' : 'Additional machine',
                              ),
                            ),
                            for (final u in previous)
                              DropdownMenuItem(
                                value: u.id,
                                child: Text(
                                  u.displayName,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (v) => replaceId = v == '' ? null : v,
                        ),
                        const SizedBox(height: 16),
                      ],
                      DropdownButtonFormField<String>(
                        initialValue: category,
                        decoration: InputDecoration(
                          labelText: context.tr('category'),
                        ),
                        items: [
                          for (final v in ['RO', 'SOLAR', 'GEYSER'])
                            DropdownMenuItem(
                              value: v,
                              child: Text(
                                v == 'RO' ? v : context.tr(v.toLowerCase()),
                              ),
                            ),
                        ],
                        onChanged: (v) => setState(() => category = v!),
                      ),
                      if (category == 'GEYSER')
                        DropdownButtonFormField<String>(
                          initialValue: type,
                          items: [
                            for (final v in ['ELECTRIC', 'GAS'])
                              DropdownMenuItem(
                                value: v,
                                child: Text(context.tr(v.toLowerCase())),
                              ),
                          ],
                          onChanged: (v) => setState(() => type = v!),
                        ),
                      const SizedBox(height: 16),
                      if (category == 'RO')
                        AppTextField(
                          controller: colour,
                          label: context.tr('colour'),
                        )
                      else if (category == 'SOLAR')
                        DropdownButtonFormField<int>(
                          initialValue: int.tryParse(capacity.text),
                          decoration: InputDecoration(
                            labelText: context.tr('capacity'),
                          ),
                          items: [
                            for (final n in [150, 200, 250, 300, 500])
                              DropdownMenuItem(value: n, child: Text('$n L')),
                          ],
                          onChanged: (v) => capacity.text = v.toString(),
                          validator: (v) =>
                              v == null ? context.tr('capacity') : null,
                        ),
                      if (category == 'RO') ...[
                        const SizedBox(height: 16),
                        FutureBuilder<List>(
                          future: catalogue,
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return TextButton(
                                onPressed: () => setState(() {
                                  catalogue = loadCatalogue();
                                }),
                                child: Text(context.tr('ui_retry')),
                              );
                            }
                            if (!snapshot.hasData) {
                              return const LinearProgressIndicator();
                            }
                            final models = snapshot.data!
                                .where((m) => m['active'] == true)
                                .toList();
                            return DropdownButtonFormField<String>(
                              key: ValueKey(modelId),
                              isExpanded: true,
                              initialValue:
                                  models.any((m) => m['id'] == modelId)
                                  ? modelId
                                  : null,
                              decoration: InputDecoration(
                                labelText: gu ? 'આરઓ મોડલ' : 'RO model',
                              ),
                              items: [
                                for (final m in models)
                                  DropdownMenuItem(
                                    value: m['id'].toString(),
                                    child: Text(m['name']),
                                  ),
                              ],
                              onChanged: (v) => modelId = v,
                            );
                          },
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    const CatalogueScreen(models: true),
                              ),
                            );
                            if (mounted) {
                              setState(() {
                                modelId = null;
                                catalogue = loadCatalogue();
                              });
                            }
                          },
                          icon: const Icon(Icons.edit_outlined),
                          label: Text(gu ? 'મોડલ સૂચિ' : 'Manage models'),
                        ),
                      ],
                    ],
                    if (widget.isEdit && category == 'RO' && modelId == null)
                      AppTextField(
                        controller: _modelController,
                        label: context.tr('ui_model_name_specifications'),
                      ),
                    if (category == 'RO')
                      AppTextField(
                        controller: _serialNumberController,
                        label: context.tr('ui_serial_number_optional'),
                      ),
                    const SizedBox(height: 16),
                    // Installation Date Picker
                    Text(
                      context.tr('ui_installation_date'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: _selectDate,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _installationDate == null
                                  ? (Localizations.localeOf(
                                              context,
                                            ).languageCode ==
                                            'gu'
                                        ? 'તારીખ પસંદ કરો'
                                        : 'Select date')
                                  : DateFormatter.formatDate(_installationDate),
                              style: const TextStyle(
                                fontSize: 15,
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (_installationDate != null)
                              IconButton(
                                onPressed: () =>
                                    setState(() => _installationDate = null),
                                icon: const Icon(Icons.clear),
                              )
                            else
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                                color: AppColors.primary,
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    AppTextField(
                      controller: _notesController,
                      label: context.tr('ui_technical_remarks'),
                      hint: 'e.g. Membrane type 80 GPD, Raw TDS 650',
                      maxLines: 2,
                    ),
                    const SizedBox(height: 28),

                    AppButton(
                      text: gu ? 'સાચવો' : 'Save product',
                      isLoading: _isLoading,
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
