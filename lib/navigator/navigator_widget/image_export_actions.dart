import 'package:flutter/material.dart';

class ImageExportActions extends StatelessWidget {
  const ImageExportActions({
    super.key,
    required this.saveLabel,
    required this.shareLabel,
    required this.onSave,
    required this.onShare,
    this.showSave = true,
    this.showShare = true,
  });

  final String saveLabel;
  final String shareLabel;
  final VoidCallback? onSave;
  final VoidCallback? onShare;
  final bool showSave;
  final bool showShare;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = FilledButton.styleFrom(
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
    return Row(
      spacing: 12,
      children: [
        if (showSave)
          Expanded(
            child: OutlinedButton.icon(
              style: style.copyWith(
                backgroundColor: const WidgetStatePropertyAll(Colors.white),
                side: WidgetStatePropertyAll(
                  BorderSide(color: colors.outlineVariant),
                ),
              ),
              onPressed: onSave,
              icon: const Icon(Icons.download_outlined),
              label: Text(saveLabel, textAlign: TextAlign.center),
            ),
          ),
        if (showShare)
          Expanded(
            child: FilledButton.icon(
              style: style,
              onPressed: onShare,
              icon: const Icon(Icons.ios_share),
              label: Text(shareLabel, textAlign: TextAlign.center),
            ),
          ),
      ],
    );
  }
}
