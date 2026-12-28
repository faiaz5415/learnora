import 'package:flutter/material.dart';
import '../constants/app_sizes.dart';
import 'reliability_banner.dart';
import 'skeleton_card.dart';
import 'state_view.dart';

enum ContentPhase {
  loading,
  ready,
  refreshing,
  cachedOffline,
  offlineNoCache,
  failed,
  empty,
  noResults,
}

/// A small UI contract for future repository-backed lists. Existing content remains
/// visible during refresh, offline cache display and recoverable failures.
class RecoverableContent extends StatelessWidget {
  const RecoverableContent({
    super.key,
    required this.phase,
    this.content,
    this.cachedContent = false,
    this.message,
    this.onRetry,
    this.emptyTitle,
    this.retryLabel = 'Retry',
    this.emptyMessage = 'Content will appear here when available.',
    this.emptyIcon = Icons.inbox_outlined,
    this.loadingCount = 3,
  });
  final ContentPhase phase;
  final Widget? content;
  final bool cachedContent;
  final String? message;
  final VoidCallback? onRetry;
  final String? emptyTitle;
  final String emptyMessage, retryLabel;
  final IconData emptyIcon;
  final int loadingCount;

  Widget _retryState(String title, String detail, IconData icon) => StateView(
    title: title,
    message: detail,
    icon: icon,
    actionLabel: onRetry == null ? null : retryLabel,
    onAction: onRetry,
  );

  // Stable wrapper preserves widget identity and text/scroll state when
  // ready content transitions to a refresh or cached failure.
  Widget _withContent(Widget body, {Widget? notice}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      notice ?? const SizedBox.shrink(),
      SizedBox(height: notice == null ? 0 : AppSizes.md),
      KeyedSubtree(key: const ValueKey('recoverable-content'), child: body),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final body = content;
    switch (phase) {
      case ContentPhase.loading:
        return Column(
          children: [
            for (var i = 0; i < loadingCount; i++) ...[
              SkeletonCard(semanticLabel: 'Loading item ${i + 1}'),
              const SizedBox(height: AppSizes.sm),
            ],
          ],
        );
      case ContentPhase.ready:
        return _withContent(body ?? const SizedBox.shrink());
      case ContentPhase.refreshing:
      case ContentPhase.cachedOffline:
      case ContentPhase.failed:
        if (body != null && cachedContent) {
          final state = switch (phase) {
            ContentPhase.refreshing => ReliabilityState.refreshing,
            ContentPhase.cachedOffline => ReliabilityState.cachedOffline,
            _ => ReliabilityState.serverError,
          };
          return _withContent(
            body,
            notice: ReliabilityBanner(
              state: state,
              message: message ?? 'Showing previously loaded content.',
              actionLabel: onRetry == null || phase == ContentPhase.refreshing
                  ? null
                  : retryLabel,
              onAction: phase == ContentPhase.refreshing ? null : onRetry,
              announce: true,
            ),
          );
        }
        if (phase == ContentPhase.refreshing) {
          return const SkeletonCard(semanticLabel: 'Refreshing content');
        }
        if (phase == ContentPhase.cachedOffline) {
          return _retryState(
            'No saved content',
            message ?? 'Connect once to load this content.',
            Icons.wifi_off,
          );
        }
        return _retryState(
          'Unable to load',
          message ?? 'Please check your connection and try again.',
          Icons.error_outline,
        );
      case ContentPhase.offlineNoCache:
        return _retryState(
          'No saved content',
          message ?? 'Connect once to load this content.',
          Icons.wifi_off,
        );
      case ContentPhase.empty:
      case ContentPhase.noResults:
        return StateView(
          title:
              emptyTitle ??
              (phase == ContentPhase.noResults
                  ? 'No matching results'
                  : 'Nothing here yet'),
          message: message ?? emptyMessage,
          icon: phase == ContentPhase.noResults ? Icons.search_off : emptyIcon,
          actionLabel: onRetry == null ? null : retryLabel,
          onAction: onRetry,
        );
    }
  }
}
