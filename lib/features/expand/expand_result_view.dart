import 'package:flutter/material.dart';
import 'package:quish_engine/quish_engine.dart';

import '../../l10n/messages.dart';
import 'models.dart';

/// Displays the redirect chain, per-hop verdicts, and stop reason.
class ExpandResultView extends StatelessWidget {
  const ExpandResultView({
    required this.result,
    required this.initialVerdict,
    super.key,
  });

  final ExpansionResult result;
  final Verdict initialVerdict;

  bool get _hasWorseHop =>
      result.hops.any((h) => h.report.verdict.index > initialVerdict.index);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final stopMessage = AppMessages.textFor(
      AppMessages.expandStopReasonId(result.stop),
    );

    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Redirect chain', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          if (_hasWorseHop) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: scheme.errorContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'A redirect hop has a worse verdict than the initial link.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onErrorContainer,
                ),
              ),
            ),
          ],
          for (var i = 0; i < result.hops.length; i++)
            _HopTile(index: i, hop: result.hops[i]),
          if (result.terminalNonHttp != null) ...[
            const SizedBox(height: 8),
            Text(
              'Stopped at non-web destination:',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                result.terminalNonHttp!,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text('Stopped: $stopMessage', style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _HopTile extends StatelessWidget {
  const _HopTile({required this.index, required this.hop});

  final int index;
  final Hop hop;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (
      IconData icon,
      String label,
      Color color,
    ) = switch (hop.report.verdict) {
      Verdict.noFlags => (
        Icons.check_circle_outline,
        'No warning signs',
        scheme.secondary,
      ),
      Verdict.caution => (
        Icons.warning_amber_rounded,
        'Caution',
        scheme.tertiary,
      ),
      Verdict.dangerous => (Icons.dangerous_outlined, 'Danger', scheme.error),
    };

    final statusText = hop.status != null
        ? 'HTTP ${hop.status}'
        : 'no response';
    final addressText = hop.address ?? '—';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hop ${index + 1} · $statusText · $label',
                  style: theme.textTheme.bodyMedium?.copyWith(color: color),
                ),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    hop.url.toString(),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    'Address: $addressText',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
