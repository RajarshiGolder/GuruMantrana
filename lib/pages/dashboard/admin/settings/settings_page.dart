// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../shared/admin_page_header.dart';
import '../../../../core/constants/app_colors.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminPageHeader(
            title: 'Settings',
            description: 'Configure university-level settings and administrator preferences.',
          ),
          _buildSectionTitle('A. University Information'),
          _buildSettingsCard([
            _buildTextField('University Name'),
            _buildTextField('Contact Email'),
            _buildTextField('Contact Number'),
            _buildTextField('Address'),
          ]),
          const SizedBox(height: 24),
          
          _buildSectionTitle('B. Academic Configuration'),
          _buildSettingsCard([
            _buildTextField('Departments (Comma separated)'),
            _buildTextField('Academic Sessions'),
          ]),
          const SizedBox(height: 24),
          
          _buildSectionTitle('C. Account Preferences'),
          _buildSettingsCard([
            _buildTextField('Admin Full Name'),
            _buildTextField('New Password', obscureText: true),
          ]),
          const SizedBox(height: 32),
          
          Row(
            children: [
              ElevatedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('University settings saved successfully.')),
                  );
                },
                child: const Text('Save Changes'),
              ),
              const SizedBox(width: 16),
              TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Changes cancelled.')),
                  );
                },
                child: const Text('Cancel'),
              ),
            ],
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      ),
    );
  }

  Widget _buildSettingsCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Column(
        children: children.expand((w) => [w, const SizedBox(height: 16)]).toList()..removeLast(),
      ),
    );
  }

  Widget _buildTextField(String label, {bool obscureText = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label, 
          style: const TextStyle(
            fontSize: 14, 
            fontWeight: FontWeight.w500, 
            color: AppColors.textPrimary
          )
        ),
        const SizedBox(height: 8),
        TextFormField(
          obscureText: obscureText,
          decoration: InputDecoration(
            hintText: 'Enter value',
            filled: true,
            fillColor: AppColors.inputBackground,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.textPrimary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
