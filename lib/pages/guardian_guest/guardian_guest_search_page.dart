// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/geometric_background.dart';
import 'services/guardian_guest_service.dart';
import '../../core/services/guardian_card_service.dart';
import 'guardian_guest_profile_page.dart';

class GuardianGuestSearchPage extends StatefulWidget {
  const GuardianGuestSearchPage({super.key});

  @override
  State<GuardianGuestSearchPage> createState() => _GuardianGuestSearchPageState();
}

class _GuardianGuestSearchPageState extends State<GuardianGuestSearchPage> {
  final _formKey = GlobalKey<FormState>();
  final _studentIdController = TextEditingController();
  final _codeController = TextEditingController();
  bool _showCode = false;

  bool _isLoading = false;
  String? _errorMessage;

  // After repeated wrong details, searching pauses for a while to slow down
  // guessing (the access code itself already makes guessing hopeless).
  static const _maxAttempts = 5;
  static const _lockDuration = Duration(minutes: 1);
  int _failedAttempts = 0;
  DateTime? _lockedUntil;

  @override
  void dispose() {
    _studentIdController.dispose();
    super.dispose();
  }

  void _handleSearch() async {
    final lockedUntil = _lockedUntil;
    if (lockedUntil != null && DateTime.now().isBefore(lockedUntil)) {
      final secs = lockedUntil.difference(DateTime.now()).inSeconds + 1;
      setState(() => _errorMessage = 'Too many unsuccessful attempts. Please wait $secs seconds and try again.');
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await GuardianGuestService.verifyAndFetchProfile(
        studentId: _studentIdController.text,
        accessCode: _codeController.text,
      );
      if (!mounted) return;
      setState(() => _isLoading = false);

      if (result != null) {
        _failedAttempts = 0;
        _lockedUntil = null;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => GuardianGuestProfilePage(profile: result)),
        );
        return;
      }

      _failedAttempts++;
      setState(() {
        if (_failedAttempts >= _maxAttempts) {
          _failedAttempts = 0;
          _lockedUntil = DateTime.now().add(_lockDuration);
          _errorMessage = 'Too many unsuccessful attempts. Please wait a minute and try again.';
        } else {
          _errorMessage = "We couldn't verify the student information. Please check the Student ID and the guardian access code.";
        }
      });
    } on GuardianAccessException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Could not reach the server. Check your connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GeometricBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 40.0, horizontal: 24.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 40.0),
                  decoration: BoxDecoration(
                    color: AppColors.inputBackground,
                    borderRadius: BorderRadius.circular(24.0),
                    border: Border.all(color: AppColors.containerBorder, width: 1.0),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Branding Header
                        const Center(child: AppLogo(size: 110)),
                        const SizedBox(height: 12),
                        const Text(
                          'Guru Mantrana',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Title
                        Text(
                          'Guardian Portal',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 22),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Enter the Student ID and the guardian access code from the university to see the student\'s progress.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                        ),
                        const SizedBox(height: 32),

                        // Error Banner
                        if (_errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.red.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.error_outline, color: Colors.red.shade900, size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _errorMessage!,
                                    style: TextStyle(color: Colors.red.shade900, fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Student ID Input
                        const Text('Student ID *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _studentIdController,
                          decoration: const InputDecoration(
                            hintText: 'e.g. 0242310005101001',
                          ),
                          validator: (v) => v == null || v.trim().isEmpty ? 'Student ID is required' : null,
                        ),
                        const SizedBox(height: 20),

                        // Guardian access code (given by the university)
                        const Text('Guardian Access Code *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _codeController,
                          obscureText: !_showCode,
                          autocorrect: false,
                          enableSuggestions: false,
                          textCapitalization: TextCapitalization.characters,
                          onFieldSubmitted: (_) => _handleSearch(),
                          decoration: InputDecoration(
                            hintText: 'e.g. K7QM-4XPA',
                            suffixIcon: IconButton(
                              tooltip: _showCode ? 'Hide code' : 'Show code',
                              icon: Icon(_showCode ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
                              onPressed: () => setState(() => _showCode = !_showCode),
                            ),
                          ),
                          validator: (v) => GuardianCardService.normalizeCode(v ?? '').length != GuardianCardService.codeLength
                              ? 'Enter the ${GuardianCardService.codeLength}-character code from the university'
                              : null,
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Don\'t have it? Ask the student\'s mentor or the department office.',
                          style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 28),

                        // Submit Button
                        ElevatedButton(
                          onPressed: _isLoading ? null : _handleSearch,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: AppColors.textPrimary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.textPrimary),
                                  ),
                                )
                              : const Text('Find Student', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(height: 24),

                        // Privacy Disclaimer Notice
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.shield_outlined, size: 16, color: AppColors.textSecondary),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Privacy notice: guardians see the student\'s profile, mentor contact, published grades and completed meeting summaries. Counselling requests, meeting notes and contact details are never shown.',
                                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.3),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Return to Login
                        Center(
                          child: TextButton.icon(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.arrow_back, size: 16),
                            label: const Text('Return to Login'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
