import 'package:sterling_ro/app/localization/app_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../technicians/providers/technicians_provider.dart';

class AssignTechnicianDialog extends ConsumerStatefulWidget {
  const AssignTechnicianDialog({super.key});

  static Future<String?> show({required BuildContext context}) async {
    return showDialog<String>(
      context: context,
      builder: (context) => const AssignTechnicianDialog(),
    );
  }

  @override
  ConsumerState<AssignTechnicianDialog> createState() =>
      _AssignTechnicianDialogState();
}

class _AssignTechnicianDialogState
    extends ConsumerState<AssignTechnicianDialog> {
  String? _selectedTechId;

  @override
  Widget build(BuildContext context) {
    final techniciansAsync = ref.watch(techniciansListProvider);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        context.tr('assign_staff'),
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
      ),
      content: techniciansAsync.when(
        loading: () => const SizedBox(
          height: 100,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => Text(context.tr('load_failed')),
        data: (techs) {
          if (techs.isEmpty) {
            return Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                context.tr('add_staff_first'),
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            );
          }

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: techs.map((t) {
                final isSelected = _selectedTechId == t.membershipId;
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  selected: isSelected,
                  selectedTileColor: AppColors.primary.withOpacity(0.08),
                  title: Text(
                    t.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    '+91 ${t.phone}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: isSelected
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.primary,
                          size: 20,
                        )
                      : null,
                  onTap: () => setState(() => _selectedTechId = t.membershipId),
                );
              }).toList(),
            ),
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(
            context.tr('cancel'),
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          onPressed: _selectedTechId == null
              ? null
              : () => Navigator.of(context).pop(_selectedTechId),
          child: Text(context.tr('assign_staff_action')),
        ),
      ],
    );
  }
}
