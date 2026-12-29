import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';

/// Maximum number of distinct QR entries shown in [QrPickerPage].
const int maxQrPickerEntries = 20;

/// Strips ASCII control characters and Unicode bidi overrides for safe display.
String sanitizeQrPreviewText(String raw) {
  final buffer = StringBuffer();
  for (final rune in raw.runes) {
    final isControl = rune <= 0x1F || (rune >= 0x7F && rune <= 0x9F);
    final isBidi =
        rune == 0x061C ||
        (rune >= 0x200B && rune <= 0x200F) ||
        (rune >= 0x202A && rune <= 0x202E) ||
        rune == 0x2060 ||
        (rune >= 0x2066 && rune <= 0x2069) ||
        rune == 0xFEFF;
    if (isControl || isBidi) {
      buffer.write(' ');
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString().trim();
}

/// Deduplicates [raw] values in first-seen order and caps at [maxQrPickerEntries].
List<String> dedupeQrCandidates(Iterable<String> raw) {
  final seen = <String>{};
  final result = <String>[];
  for (final item in raw) {
    if (item.isEmpty || !seen.add(item)) {
      continue;
    }
    result.add(item);
    if (result.length >= maxQrPickerEntries) {
      break;
    }
  }
  return result;
}

/// Route arguments for `/picker`.
class QrPickerRouteArgs {
  const QrPickerRouteArgs({required this.candidates});

  final List<String> candidates;
}

/// Lets the user choose one QR payload when multiple codes are found.
class QrPickerPage extends StatelessWidget {
  const QrPickerPage({required this.candidates, super.key});

  final List<String> candidates;

  @override
  Widget build(BuildContext context) {
    final items = dedupeQrCandidates(candidates);
    return Scaffold(
      appBar: AppBar(title: const Text('Choose a QR code')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTheme.maxContentWidth,
            ),
            child: ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final raw = items[index];
                final display = sanitizeQrPreviewText(raw);
                return Card(
                  child: ListTile(
                    title: Text(
                      display,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.pop(raw),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
