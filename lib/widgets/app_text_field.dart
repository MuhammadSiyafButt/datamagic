import 'package:flutter/material.dart';
import 'package:datamagic_lite/theme/app_style.dart';

/// A consistent text field used throughout the app. Border, fill and focus
/// colors come from the app theme.
///
/// Uses a [TextFormField] so an optional [validator] can be provided for form
/// validation.
class AppTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? prefix;
  final Widget? suffix;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;

  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.prefix,
    this.suffix,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      style: kBodyStyle,
      cursorColor: kPrimaryColor,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: prefix != null ? Icon(prefix, size: 21) : null,
        suffixIcon: suffix,
      ),
    );
  }
}
