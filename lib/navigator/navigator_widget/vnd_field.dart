import 'package:flutter/material.dart';

const vndFieldStyle = TextStyle(fontSize: 16, fontWeight: FontWeight.w500);

InputDecoration vndDecoration(
  BuildContext context,
  String label, {
  String hint = '0',
}) {
  final colors = Theme.of(context).colorScheme;
  final border = OutlineInputBorder(borderRadius: BorderRadius.circular(14));
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: Icon(Icons.payments_outlined, color: colors.primary, size: 22),
    suffixIcon: Padding(
      padding: const EdgeInsetsDirectional.only(start: 8, end: 16),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          'VND',
          style: vndFieldStyle.copyWith(color: colors.onSurfaceVariant),
        ),
      ),
    ),
    filled: true,
    fillColor: colors.surfaceContainerLowest,
    border: border,
    enabledBorder: border.copyWith(
      borderSide: BorderSide(color: colors.outlineVariant),
    ),
    focusedBorder: border.copyWith(
      borderSide: BorderSide(color: colors.primary, width: 2),
    ),
  );
}
