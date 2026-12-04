// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/department_option.dart';

/// Department picker that stores the department's record ID, not its name.
class DepartmentDropdown extends StatelessWidget {
  final List<DepartmentOption> options;
  final String? value;
  final ValueChanged<String?> onChanged;
  final InputDecoration decoration;
  final bool loading;
  final bool required;

  const DepartmentDropdown({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    required this.decoration,
    this.loading = false,
    this.required = true,
  });

  @override
  Widget build(BuildContext context) {
    final selected = options.any((d) => d.id == value) ? value : null;
    final empty = !loading && options.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(required ? 'Department *' : 'Department (optional)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          // ignore: deprecated_member_use
          value: selected,
          isExpanded: true,
          decoration: decoration.copyWith(
            hintText: loading
                ? 'Loading departments...'
                : empty
                    ? 'No departments yet — add one in Academic Management'
                    : 'Select Department',
          ),
          items: [
            // When optional, the choice can be cleared (e.g. a university-wide Proctor).
            if (!required && options.isNotEmpty)
              const DropdownMenuItem<String>(
                value: null,
                child: Text('None (university-wide)', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
              ),
            ...options.map((d) => DropdownMenuItem(
                  value: d.id,
                  child: Text(d.label, style: const TextStyle(fontSize: 14), overflow: TextOverflow.ellipsis),
                )),
          ],
          onChanged: empty ? null : onChanged,
          validator: (v) => v == null && required ? (empty ? 'Create a department first' : 'Required field') : null,
        ),
        if (empty) ...[
          const SizedBox(height: 6),
          const Text(
            'Departments are managed on the Academic Management page.',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }
}
