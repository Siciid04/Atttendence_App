import 'package:flutter/material.dart';
import '../utils/error_messages.dart';

/// Shows a friendly error dialog instead of technical messages.
void showErrorDialog(
  BuildContext context, {
  required String title,
  required String message,
  bool isAuthError = false,
}) {
  final friendlyMessage =
      isAuthError ? ErrorMessages.auth(message) : ErrorMessages.generic(message);

  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      icon: Icon(
        Icons.error_outline,
        size: 48,
        color: Theme.of(context).colorScheme.error,
      ),
      title: Text(title),
      content: Text(friendlyMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

/// Shows a friendly error SnackBar (for non-critical errors).
void showFriendlySnackBar(
  BuildContext context, {
  required String message,
  bool isError = true,
}) {
  final friendlyMessage = ErrorMessages.generic(message);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(friendlyMessage),
      backgroundColor: isError ? Colors.red : null,
    ),
  );
}
