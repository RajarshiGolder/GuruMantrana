// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../shared/filterable_list.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/auth/rbac_models.dart';
import '../../../../core/auth/rbac_service.dart';
import '../../../../core/services/audit_service.dart';
import '../../shared/admin_page_header.dart';
import '../../shared/empty_state.dart';

/// Audit trail of administrative actions. What each viewer sees is decided by
/// [AuditService.streamVisible]: Master Admin sees platform actions, the
/// University Admin sees their whole university, and other admins only the
/// modules (and department) they have access to.
class AuditLogsPage extends StatefulWidget {
  const AuditLogsPage({super.key});

  @override
  State<AuditLogsPage> createState() => _AuditLogsPageState();
}

class _AuditLogsPageState extends State<AuditLogsPage> {
  late final Stream<List<AuditLogEntry>> _stream = AuditService().streamVisible();

  String get _description {
    final tier = RbacService().currentRole.tier;
    if (tier == RoleTier.platform) {
      return 'Platform actions: university registrations, suspensions, renewals and deletions.';
    }
    if (tier == RoleTier.universityOwner) {
      return 'Every recorded administrative action in your university.';
    }
    return 'Administrative actions in the areas you have access to.';
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(title: 'Audit Logs', description: _description),
          const SizedBox(height: 16),
          StreamBuilder<List<AuditLogEntry>>(
            stream: _stream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text('Error loading audit logs: ${snapshot.error}', style: const TextStyle(color: Colors.red));
              }
              if (!snapshot.hasData) {
                return const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
              }

              final all = snapshot.data!;
              if (all.isEmpty) {
                return const EmptyState(icon: Icons.history, message: 'No administrative actions recorded yet.');
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (all.length >= AuditService.pageSize)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text('The newest ${AuditService.pageSize} entries are loaded.',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ),
                  FilterableList<AuditLogEntry>(
                    items: all,
                    searchHint: 'Search action, record or person',
                    searchText: (e) => '${e.action} ${e.target} ${e.actor} ${e.details}',
                    filters: [
                      ListFilter('Module', (e) => AuditModule.labels[e.module] ?? e.module),
                      ListFilter('Person', (e) => e.actor),
                    ],
                    sorts: [
                      ListSort('Newest first', (e) => e.timestamp, descending: true),
                      ListSort('Module', (e) => AuditModule.labels[e.module] ?? e.module),
                      ListSort('Person', (e) => e.actor),
                      ListSort('Action', (e) => e.action),
                    ],
                    builder: (context, entries) => Column(
                      children: [
                        for (final entry in entries) ...[
                          _AuditTile(entry: entry),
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

class _AuditTile extends StatelessWidget {
  final AuditLogEntry entry;

  const _AuditTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final t = entry.timestamp;
    final when = '${t.day}/${t.month}/${t.year} at ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(entry.action, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      AuditModule.labels[entry.module] ?? entry.module,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                    ),
                  ),
                ],
              ),
              Text(when, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 8),
          Text(entry.target, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          Text(
            'By ${entry.actor}${entry.actorRole.isEmpty ? '' : ' (${entry.actorRole})'}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          if (entry.details.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10)),
              child: Text(entry.details, style: const TextStyle(fontSize: 12)),
            ),
          ],
        ],
      ),
    );
  }
}
