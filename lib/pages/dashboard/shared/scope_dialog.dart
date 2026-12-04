// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/skeleton.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/university_admin_service.dart';
import '../../../core/session/app_session.dart';

/// What the signed-in user has access to: the university and its departments.
Future<void> showScopeDialog(BuildContext context) => showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(AppSession().universityName ?? 'University', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        content: SizedBox(
          width: 420,
          child: StreamBuilder<QuerySnapshot>(
            stream: UniversityAdminService().streamDepartments(),
            builder: (ctx, snap) {
              if (!snap.hasData) return const SkeletonLines();
              final names = [for (final d in snap.data!.docs) '${(d.data() as Map)['name'] ?? d.id}']..sort();
              if (names.isEmpty) return const Text('No departments yet.');
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Departments (${names.length})', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    for (final n in names)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(children: [
                          const Icon(Icons.business_outlined, size: 18),
                          const SizedBox(width: 10),
                          Expanded(child: Text(n)),
                        ]),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
