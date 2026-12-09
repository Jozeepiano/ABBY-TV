import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shared Android TV exit action with an explicit confirmation step.
class TvExitButton extends StatelessWidget {
  const TvExitButton({super.key, this.compact = false});

  final bool compact;

  Future<void> _confirmExit(BuildContext context) async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Exit ESPOIR TV?'),
        content: const Text('Do you want to close the app?'),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('CANCEL'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.exit_to_app_rounded),
            label: const Text('EXIT APP'),
          ),
        ],
      ),
    );
    if (shouldExit == true) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return IconButton(
        tooltip: 'Exit app',
        onPressed: () => _confirmExit(context),
        icon: const Icon(Icons.exit_to_app_rounded),
      );
    }
    return OutlinedButton.icon(
      onPressed: () => _confirmExit(context),
      icon: const Icon(Icons.exit_to_app_rounded),
      label: const Text('EXIT APP'),
    );
  }
}

/// Directional focus traversal enables Android TV D-pad arrow navigation.
class TvFocusScope extends StatelessWidget {
  const TvFocusScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FocusTraversalGroup(
      policy: ReadingOrderTraversalPolicy(),
      child: child,
    );
  }
}
