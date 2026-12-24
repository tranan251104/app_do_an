import 'package:flutter/material.dart';

AppBar anPayAppBar(
  BuildContext context, {
  required String title,
  bool showBackButton = false,
  List<Widget>? actions,
  PreferredSizeWidget? bottom,
}) {
  return AppBar(
    title: Text(title),
    centerTitle: true,
    automaticallyImplyLeading: showBackButton,
    backgroundColor: Theme.of(context).colorScheme.primary,
    foregroundColor: Colors.white,
    elevation: 0,
    scrolledUnderElevation: 0,
    actions: actions,
    bottom: bottom,
  );
}
