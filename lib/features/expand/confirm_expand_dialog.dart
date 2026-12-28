import 'package:flutter/material.dart';

import 'models.dart';

/// Confirmation dialog shown before expanding a link's redirect chain.
///
/// Only this dialog mints a single-use, 60-second [ConsentToken] bound to [uri].
class ConfirmExpandDialog extends StatelessWidget {
  const ConfirmExpandDialog({required this.uri, this.readableHost, super.key});

  final Uri uri;
  final String? readableHost;

  /// Shows the dialog and returns a [ConsentToken] if the user confirms.
  static Future<ConsentToken?> show(
    BuildContext context, {
    required Uri uri,
    String? readableHost,
  }) {
    return showDialog<ConsentToken>(
      context: context,
      builder: (context) =>
          ConfirmExpandDialog(uri: uri, readableHost: readableHost),
    );
  }

  @override
  Widget build(BuildContext context) {
    final host = uri.host;
    final showReadable =
        readableHost != null &&
        readableHost!.isNotEmpty &&
        readableHost != host;

    return AlertDialog(
      title: const Text('Expand redirects?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'The link\'s server, and perhaps the person who sent the link, '
              'will see that it was opened, with your IP address. The page '
              'itself is not loaded, but one-time links may be used up.',
            ),
            const SizedBox(height: 12),
            const Text('Host contacted:'),
            const SizedBox(height: 4),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(host, style: Theme.of(context).textTheme.bodyLarge),
            ),
            if (showReadable) ...[
              const SizedBox(height: 4),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  readableHost!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        Semantics(
          button: true,
          label: 'Cancel expanding $host',
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ),
        Semantics(
          button: true,
          label: 'Expand redirects for $host',
          child: FilledButton(
            onPressed: () =>
                Navigator.of(context).pop(ConsentToken(uri, DateTime.now())),
            child: const Text('Expand'),
          ),
        ),
      ],
    );
  }
}
