// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/forms/input_checks.dart';

/// A Bangladeshi phone number box: "+88" is fixed, the user types 11 digits
/// starting with 01. Read the value with [BdPhone.save].
class PhoneField extends StatelessWidget {
  final TextEditingController controller;
  final InputDecoration decoration;
  final bool required;
  final String label;
  final bool enabled;

  const PhoneField({
    super.key,
    required this.controller,
    required this.decoration,
    this.required = false,
    this.label = 'Phone number',
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        enabled: enabled,
        keyboardType: TextInputType.phone,
        inputFormatters: Typing.phone,
        autovalidateMode: AutovalidateMode.onUnfocus,
        decoration: decoration.copyWith(
          hintText: '01XXXXXXXXX',
          // Always visible (a prefixText hides until the box is used).
          prefixIcon: const Padding(
            padding: EdgeInsets.only(left: 16, right: 8),
            child: Text(BdPhone.prefix, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ),
          prefixIconConstraints: const BoxConstraints(),
          errorMaxLines: 1,
        ),
        validator: (v) => BdPhone.problem(v, required: required, label: label),
      );
}
