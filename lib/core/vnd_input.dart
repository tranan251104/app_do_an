import 'package:flutter/services.dart';

final _separator = RegExp(r'\B(?=(?:\d{3})+$)');
String formatVndInput(int amount) =>
    amount.toString().replaceAll(_separator, '.');
int? parseVndInput(String text) => int.tryParse(text.replaceAll('.', ''));

class VndInputFormatter extends TextInputFormatter {
  const VndInputFormatter({this.maxDigits = 19});
  final int maxDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    final raw = text.replaceAll(RegExp(r'[.\s,]'), '');
    if (raw.isEmpty) return TextEditingValue.empty;
    if (!RegExp(r'^\d+$').hasMatch(raw) ||
        raw.length > maxDigits ||
        int.tryParse(raw) == null) {
      return oldValue;
    }
    final formatted = raw.replaceAll(_separator, '.');
    int offset(int position) {
      if (position < 0) return formatted.length;
      final count = text
          .substring(0, position)
          .replaceAll(RegExp(r'\D'), '')
          .length;
      if (count == 0) return 0;
      return formatted.length -
          (raw.length - count) -
          (raw.length - count) ~/ 3;
    }

    final selection = newValue.selection;
    return TextEditingValue(
      text: formatted,
      selection: TextSelection(
        baseOffset: offset(selection.baseOffset),
        extentOffset: offset(selection.extentOffset),
      ),
    );
  }
}
