// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/auth/rbac_models.dart';
import '../../../../../core/auth/rbac_service.dart';
import '../../../../../core/services/university_admin_service.dart';

/// Creates or edits a custom staff position. Only modules in
/// [RbacService.customRoleModules] are offered, so admin-level access can't
/// be granted from here.
class AddRoleDialog extends StatefulWidget {
  /// The position to edit, or null to create a new one.
  final RbacRole? existing;

  const AddRoleDialog({super.key, this.existing});

  @override
  State<AddRoleDialog> createState() => _AddRoleDialogState();
}

class _AddRoleDialogState extends State<AddRoleDialog> {
  static const _scopes = ['University', 'Department', 'Assigned Students', 'Self'];
  static const _actionLabels = {
    RbacAction.view: 'View',
    RbacAction.create: 'Create',
    RbacAction.edit: 'Edit',
    RbacAction.delete: 'Delete',
  };

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _dataScope = 'Department';
  final Set<String> _selected = {};
  bool _isSubmitting = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final role = widget.existing;
    if (role != null) {
      _nameController.text = role.name;
      _descriptionController.text = role.description;
      _dataScope = _scopes.contains(role.defaultDataScope) ? role.defaultDataScope : 'Department';
      _selected.addAll(role.permissions);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _toggle(String module, String action, bool on) {
    setState(() {
      final perm = '$module.$action';
      if (on) {
        _selected.add(perm);
        // Any write access needs view access too.
        if (action != RbacAction.view) _selected.add('$module.${RbacAction.view}');
      } else {
        _selected.remove(perm);
        // Removing view removes every action on the module.
        if (action == RbacAction.view) {
          _selected.removeWhere((p) => p.startsWith('$module.'));
        }
      }
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSubmitting = true);

    final service = UniversityAdminService();
    final name = _nameController.text.trim();
    try {
      if (_isEdit) {
        await service.updateCustomRole(
          widget.existing!.id,
          name: name,
          description: _descriptionController.text,
          permissions: _selected.toList(),
          dataScope: _dataScope,
        );
      } else {
        await service.createCustomRole(
          name: name,
          description: _descriptionController.text,
          permissions: _selected.toList(),
          dataScope: _dataScope,
        );
      }
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEdit ? 'Position "$name" updated.' : 'Position "$name" created.'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;
    final double dialogWidth = screenSize.width > 900 ? 800 : screenSize.width * 0.95;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        width: dialogWidth,
        constraints: const BoxConstraints(maxHeight: 850),
        padding: EdgeInsets.all(screenSize.width < 600 ? 16 : 28),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.containerBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isEdit ? 'Edit Position' : 'Create Position',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 16),
            Flexible(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Position Name *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _nameController,
                        decoration: _inputDecoration('e.g. Exam Officer'),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Required field' : null,
                      ),
                      const SizedBox(height: 16),
                      const Text('Description', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _descriptionController,
                        decoration: _inputDecoration('Responsibilities of this position...'),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),
                      const Text('Data Scope *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        // ignore: deprecated_member_use
                        value: _dataScope,
                        decoration: _inputDecoration('Select Data Scope'),
                        items: _scopes
                            .map((s) => DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 14))))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _dataScope = val);
                        },
                      ),
                      const SizedBox(height: 24),
                      const Text('Permissions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                      const SizedBox(height: 6),
                      const Text(
                        'Choose what this position can do in each module. Positions can never manage admins, '
                        'other positions, universities or audit logs — those stay with the University Admin and Admin Panel.',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 16),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: DataTable(
                            headingRowColor: WidgetStateProperty.all(AppColors.background),
                            columns: [
                              const DataColumn(label: Text('Module', style: TextStyle(fontWeight: FontWeight.w600))),
                              for (final a in RbacAction.all) DataColumn(label: Text(_actionLabels[a]!)),
                            ],
                            rows: [
                              for (final m in RbacService.customRoleModules)
                                DataRow(cells: [
                                  DataCell(Text(m.label, style: const TextStyle(fontWeight: FontWeight.w500))),
                                  for (final a in RbacAction.all) _checkboxCell(m, a),
                                ]),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.textPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textPrimary))
                      : Text(_isEdit ? 'Save Changes' : 'Create Position', style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  DataCell _checkboxCell(RbacModule module, String action) {
    if (!module.actions.contains(action)) {
      return const DataCell(Center(child: Text('-', style: TextStyle(color: AppColors.textSecondary))));
    }
    return DataCell(
      Center(
        child: Checkbox(
          value: _selected.contains('${module.key}.$action'),
          activeColor: AppColors.accent,
          checkColor: AppColors.textPrimary,
          onChanged: (val) => _toggle(module.key, action, val ?? false),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.inputBackground,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.textPrimary, width: 1.5)),
    );
  }
}
