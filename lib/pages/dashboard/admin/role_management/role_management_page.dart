// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../shared/filterable_list.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/auth/rbac_models.dart';
import '../../../../core/auth/rbac_service.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../shared/admin_page_header.dart';
import '../../shared/summary_stat_card.dart';
import '../../shared/list_preset.dart';
import 'widgets/add_role_dialog.dart';

/// Lists the built-in staff roles and this university's custom positions,
/// and lets Admin Panel Members create, edit and delete positions.
class RoleManagementPage extends StatefulWidget {
  const RoleManagementPage({super.key});

  @override
  State<RoleManagementPage> createState() => _RoleManagementPageState();
}

class _RoleManagementPageState extends State<RoleManagementPage> {
  ListPreset? _preset;
  void _show(Map<String, String> filters) => setState(() => _preset = ListPreset(filters));

  void _openDialog(BuildContext context, [RbacRole? existing]) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AddRoleDialog(existing: existing),
    );
  }

  Future<void> _confirmDelete(BuildContext context, RbacRole role) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Position', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: Colors.redAccent)),
        content: Text('Delete "${role.name}"? Positions still assigned to users cannot be deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await UniversityAdminService().deleteCustomRole(role.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Position "${role.name}" deleted.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  void _showPermissions(BuildContext context, RbacRole role) {
    final perms = role.permissions.where((p) => p != 'dashboard.view').toList()..sort();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(role.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        content: SizedBox(
          width: 420,
          child: perms.isEmpty
              ? const Text('No module access.', style: TextStyle(color: AppColors.textSecondary))
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in perms)
                      Chip(
                        label: Text(p, style: const TextStyle(fontSize: 12)),
                        backgroundColor: AppColors.background,
                        side: const BorderSide(color: AppColors.border),
                      ),
                  ],
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rbac = RbacService();
    final canCreate = rbac.can('roles', RbacAction.create);
    final canEdit = rbac.can('roles', RbacAction.edit);
    final canDelete = rbac.can('roles', RbacAction.delete);
    final systemRoles = RbacService.systemRolesOfTier(RoleTier.staff);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.start,
            runSpacing: 12,
            children: [
              const AdminPageHeader(
                title: 'Positions & Roles',
                description: 'Create staff positions for your university and choose what each one can do.',
              ),
              if (canCreate)
                ElevatedButton.icon(
                  onPressed: () => _openDialog(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.textPrimary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Create Position', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          StreamBuilder<QuerySnapshot>(
            stream: UniversityAdminService().streamCustomRoles(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Error loading positions: ${snapshot.error}', style: const TextStyle(color: Colors.red)),
                );
              }
              if (!snapshot.hasData) {
                return const SkeletonPage(cards: 3);
              }

              final custom = snapshot.data!.docs
                  .map((d) => RbacService.customRoleFromDoc(d as DocumentSnapshot<Map<String, dynamic>>))
                  .toList()
                ..sort((a, b) => a.name.compareTo(b.name));

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final count = constraints.maxWidth >= 1024 ? 3 : (constraints.maxWidth >= 600 ? 2 : 1);
                      return GridView(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: count, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: SummaryStatCard.height),
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
                        children: [
                          SummaryStatCard(title: 'Total Roles', value: '${systemRoles.length + custom.length}', icon: Icons.shield_outlined, onTap: () => _show({})),
                          SummaryStatCard(title: 'Built-in Roles', value: '${systemRoles.length}', icon: Icons.admin_panel_settings_outlined, onTap: () => _show({'Type': 'Built-in'})),
                          SummaryStatCard(title: 'Custom Positions', value: '${custom.length}', icon: Icons.tune_outlined, onTap: () => _show({'Type': 'Custom'})),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 32),
                  const Text('Roles & Positions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  const SizedBox(height: 6),
                  Text(
                    custom.isEmpty && canCreate
                        ? 'No custom positions yet. Use "Create Position" to add one, such as "Exam Officer".'
                        : 'Custom positions can be edited; built-in roles are fixed.',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  FilterableList<RbacRole>(
                    preset: _preset,
                    items: [...custom, ...systemRoles],
                    searchHint: 'Search role or description',
                    searchText: (r) => '${r.name} ${r.description}',
                    filters: [
                      ListFilter('Type', (r) => r.isSystem ? 'Built-in' : 'Custom'),
                      ListFilter('Status', (r) => r.isActive ? 'Active' : 'Disabled'),
                    ],
                    sorts: [
                      ListSort('Name', (r) => r.name),
                      ListSort('Type', (r) => r.isSystem ? 'Built-in' : 'Custom'),
                      ListSort('Most permissions', (r) => r.permissions.length, descending: true),
                    ],
                    builder: (context, roles) => Column(
                      children: [
                        for (final role in roles) ...[
                          _RoleCard(
                            role: role,
                            onView: () => _showPermissions(context, role),
                            onEdit: !role.isSystem && canEdit ? () => _openDialog(context, role) : null,
                            onDelete: !role.isSystem && canDelete ? () => _confirmDelete(context, role) : null,
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final RbacRole role;
  final VoidCallback onView;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _RoleCard({required this.role, required this.onView, this.onEdit, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final moduleCount = role.permissions.where((p) => p != 'dashboard.view').length;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: role.isSystem ? AppColors.accent.withValues(alpha: 0.15) : AppColors.border.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(role.isSystem ? Icons.admin_panel_settings : Icons.badge_outlined, color: AppColors.textPrimary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(role.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: role.isSystem ? Colors.amber.shade100 : Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        role.isSystem ? 'Built-in' : 'Custom',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: role.isSystem ? Colors.amber.shade900 : Colors.blue.shade900),
                      ),
                    ),
                  ],
                ),
                if (role.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(role.description, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                ],
                const SizedBox(height: 8),
                Text('Data Scope: ${role.defaultDataScope} • $moduleCount permissions',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
            onSelected: (value) {
              if (value == 'view') onView();
              if (value == 'edit') onEdit?.call();
              if (value == 'delete') onDelete?.call();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'view', child: Text('View Permissions', style: TextStyle(fontSize: 13))),
              if (onEdit != null) const PopupMenuItem(value: 'edit', child: Text('Edit Position', style: TextStyle(fontSize: 13))),
              if (onDelete != null)
                const PopupMenuItem(value: 'delete', child: Text('Delete Position', style: TextStyle(fontSize: 13, color: Colors.redAccent))),
            ],
          ),
        ],
      ),
    );
  }
}
