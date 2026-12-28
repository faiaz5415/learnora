import 'package:flutter/material.dart';
import 'status_banner.dart';

/// These states must be supplied by real repository/player/sync state, not inferred from a timer.
enum ReliabilityState {
  refreshing,
  cachedOffline,
  offlineNoCache,
  reconnecting,
  pendingSync,
  synced,
  syncFailed,
  serverError,
  downloadFailed,
  storageFull,
  lessonUnavailable,
  paymentPending,
  quizDisconnected,
  quizExpired,
  chatReconnect,
  buffering,
  sessionUnverified,
  sessionChecking;

  String get title => switch (this) {
    refreshing => 'Refreshing...',
    cachedOffline => 'You are offline',
    offlineNoCache => 'No saved content',
    reconnecting => 'Reconnecting...',
    pendingSync => 'Changes waiting to sync',
    synced => 'Progress synced',
    syncFailed => 'Unable to sync',
    serverError => 'Unable to load',
    downloadFailed => 'Download failed',
    storageFull => 'Storage is full',
    lessonUnavailable => 'Lesson unavailable',
    paymentPending => 'Awaiting payment confirmation',
    quizDisconnected => 'Quiz connection interrupted',
    quizExpired => 'Quiz time expired',
    chatReconnect => 'Reconnecting to discussion',
    buffering => 'Buffering lesson...',
    sessionUnverified => 'Session not verified',
    sessionChecking => 'Checking your session...',
  };

  StatusTone get tone => switch (this) {
    synced => StatusTone.success,
    refreshing ||
    reconnecting ||
    chatReconnect ||
    buffering ||
    sessionChecking => StatusTone.info,
    cachedOffline ||
    offlineNoCache ||
    pendingSync ||
    paymentPending ||
    quizDisconnected ||
    sessionUnverified => StatusTone.warning,
    syncFailed ||
    serverError ||
    downloadFailed ||
    storageFull ||
    lessonUnavailable ||
    quizExpired => StatusTone.error,
  };

  IconData get icon => switch (this) {
    cachedOffline ||
    offlineNoCache ||
    quizDisconnected ||
    sessionUnverified => Icons.wifi_off,
    refreshing ||
    reconnecting ||
    chatReconnect ||
    sessionChecking => Icons.sync,
    pendingSync || syncFailed => Icons.cloud_off_outlined,
    synced => Icons.cloud_done_outlined,
    downloadFailed => Icons.download_outlined,
    storageFull => Icons.storage_outlined,
    lessonUnavailable => Icons.lock_outline,
    paymentPending => Icons.payments_outlined,
    quizExpired => Icons.timer_off_outlined,
    buffering => Icons.play_circle_outline,
    serverError => Icons.error_outline,
  };
}

class ReliabilityBanner extends StatelessWidget {
  const ReliabilityBanner({
    super.key,
    required this.state,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.announce = false,
  });
  final ReliabilityState state;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool announce;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: announce,
    child: StatusBanner(
      title: state.title,
      message: message,
      tone: state.tone,
      icon: state.icon,
      actionLabel: actionLabel,
      onAction: onAction,
    ),
  );
}
