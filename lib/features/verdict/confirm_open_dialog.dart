import 'package:flutter/material.dart';

import '../../platform/guarded_launcher.dart';

/// Confirmation dialog shown before opening an http(s) URL externally.
class ConfirmOpenDialog extends StatefulWidget {
  const ConfirmOpenDialog({
    required this.uri,
    required this.isDangerous,
    this.registrableDomain,
    super.key,
  });

  final Uri uri;
  final String? registrableDomain;
  final bool isDangerous;

  /// Shows the dialog and returns an [OpenConfirmation] if the user confirms.
  static Future<OpenConfirmation?> show(
    BuildContext context, {
    required Uri uri,
    required bool isDangerous,
    String? registrableDomain,
  }) {
    return showDialog<OpenConfirmation>(
      context: context,
      builder: (context) => ConfirmOpenDialog(
        uri: uri,
        isDangerous: isDangerous,
        registrableDomain: registrableDomain,
      ),
    );
  }

  @override
  State<ConfirmOpenDialog> createState() => _ConfirmOpenDialogState();
}

class _ConfirmOpenDialogState extends State<ConfirmOpenDialog> {
  bool _understoodRisk = false;

  @override
  Widget build(BuildContext context) {
    final canOpen = !widget.isDangerous || _understoodRisk;
    final host = widget.uri.host;
    final registrable = widget.registrableDomain;

    return AlertDialog(
      title: const Text('Open in browser?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('You are about to open:'),
            const SizedBox(height: 8),
            Directionality(
              textDirection: TextDirection.ltr,
              child: _HighlightedHost(
                host: host,
                registrableDomain: registrable,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            if (widget.isDangerous) ...[
              const SizedBox(height: 16),
              CheckboxListTile(
                value: _understoodRisk,
                onChanged: (value) {
                  setState(() {
                    _understoodRisk = value ?? false;
                  });
                },
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                title: const Text('I understand the risk'),
              ),
            ],
          ],
        ),
      ),
      actions: [
        Semantics(
          button: true,
          label: 'Cancel opening $host',
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ),
        Semantics(
          button: true,
          label: 'Open $host in browser',
          child: FilledButton(
            onPressed: canOpen
                ? () =>
                      Navigator.of(context)
                          .pop(OpenConfirmation.confirmed(widget.uri))
                : null,
            child: const Text('Open'),
          ),
        ),
      ],
    );
  }
}

class _HighlightedHost extends StatelessWidget {
  const _HighlightedHost({
    required this.host,
    this.registrableDomain,
    this.style,
  });

  final String host;
  final String? registrableDomain;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final reg = registrableDomain;
    if (reg == null || reg.isEmpty) {
      return Text(host, style: style, softWrap: true);
    }

    final idx = host.toLowerCase().lastIndexOf(reg.toLowerCase());
    if (idx < 0) {
      return Text(host, style: style, softWrap: true);
    }

    final prefix = host.substring(0, idx);
    final match = host.substring(idx, idx + reg.length);
    final suffix = host.substring(idx + reg.length);

    return Text.rich(
      TextSpan(
        style: style,
        children: [
          if (prefix.isNotEmpty) TextSpan(text: prefix),
          TextSpan(
            text: match,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          if (suffix.isNotEmpty) TextSpan(text: suffix),
        ],
      ),
      softWrap: true,
    );
  }
}
