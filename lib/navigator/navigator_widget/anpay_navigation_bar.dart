import 'package:flutter/material.dart';

class AnPayNavigationBar extends StatelessWidget {
  const AnPayNavigationBar({
    super.key,
    required this.index,
    required this.onSelect,
  });

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return NavigationBar(
      selectedIndex: index,
      onDestinationSelected: onSelect,
      backgroundColor: colors.surfaceContainerLowest,
      indicatorColor: colors.primaryContainer,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => Theme.of(context).textTheme.labelMedium?.copyWith(
          color: states.contains(WidgetState.selected)
              ? colors.primary
              : colors.onSurfaceVariant,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        ),
      ),
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home, color: colors.primary),
          label: 'Trang chủ',
        ),
        NavigationDestination(
          icon: const Icon(Icons.local_activity_outlined),
          selectedIcon: Icon(Icons.local_activity, color: colors.primary),
          label: 'Ưu đãi',
        ),
        NavigationDestination(
          icon: const Icon(Icons.qr_code_scanner),
          selectedIcon: Icon(Icons.qr_code_scanner, color: colors.primary),
          label: 'QR',
        ),
        NavigationDestination(
          icon: const Icon(Icons.history),
          selectedIcon: Icon(Icons.history, color: colors.primary),
          label: 'Lịch sử',
        ),
        NavigationDestination(
          icon: const Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person, color: colors.primary),
          label: 'Cá nhân',
        ),
      ],
    );
  }
}
