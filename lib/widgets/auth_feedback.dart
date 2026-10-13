import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

void authMessage(BuildContext context, Object message) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message.toString())));
}

Future<T?> authTask<T>(
    BuildContext context, Future<T> Function() action) async {
  showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
          canPop: false,
          child: Center(
              child: CircularProgressIndicator(color: AppColors.cyan500))));
  try {
    final result = await action();
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
    return result;
  } catch (error) {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      authMessage(context, error);
    }
    return null;
  }
}
