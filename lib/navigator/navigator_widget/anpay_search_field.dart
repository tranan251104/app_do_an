import 'package:flutter/material.dart';

class AnPaySearchField extends StatefulWidget {
  const AnPaySearchField({
    super.key,
    required this.hintText,
    required this.onChanged,
    this.controller,
    this.onClear,
    this.borderSide = BorderSide.none,
  });

  final String hintText;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final VoidCallback? onClear;
  final BorderSide borderSide;

  @override
  State<AnPaySearchField> createState() => _AnPaySearchFieldState();
}

class _AnPaySearchFieldState extends State<AnPaySearchField> {
  TextEditingController? _local;

  @override
  void dispose() {
    _local?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final controller =
        widget.controller ?? (_local ??= TextEditingController());
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: widget.borderSide,
    );
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        onChanged: widget.onChanged,
        onTapOutside: (_) => FocusScope.of(context).unfocus(),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: widget.hintText,
          hintMaxLines: 1,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          prefixIcon: Icon(Icons.search, color: colors.primary),
          filled: true,
          fillColor: colors.surfaceContainerLowest,
          enabledBorder: border,
          border: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(color: colors.primary, width: 2),
          ),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Xóa tìm kiếm',
                  onPressed: () {
                    controller.clear();
                    if (widget.onClear != null) {
                      widget.onClear!();
                    } else {
                      widget.onChanged('');
                    }
                  },
                  icon: const Icon(Icons.close),
                ),
        ),
      ),
    );
  }
}
