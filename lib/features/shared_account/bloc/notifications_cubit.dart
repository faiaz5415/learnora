import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../networks/exception_handler/api_exception.dart';
import '../../../networks/exception_handler/api_feedback.dart';
import '../../../networks/realtime/realtime_service.dart';
import '../model/app_notification.dart';
import '../repository/notification_repository.dart';
import 'notification_badge_cubit.dart';

class NotificationsCubit extends Cubit<int> {
  NotificationsCubit(this.repository, this.realtime, this.badge) : super(0);
  final NotificationRepository repository;
  final RealtimeService realtime;
  final NotificationBadgeCubit badge;
  final Map<String, AppNotification> _items = {};
  List<AppNotification> get items =>
      _items.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  bool loading = false, marking = false, unreadOnly = false, hasNext = false;
  String? error, notice;
  int _page = 0;
  bool _queued = false;
  StreamSubscription<RealtimeEvent>? _events;
  StreamSubscription<SocketPhase>? _phases;
  StreamSubscription<bool>? _pushes;
  void _publish() {
    if (!isClosed) emit(state + 1);
  }

  void start({Stream<bool>? pushes}) {
    _pushes = pushes?.listen((_) => unawaited(refresh()));
    _events = realtime.events.listen((event) {
      if (event.type == 'notification.created') unawaited(refresh());
    });
    _phases = realtime.phases.listen((phase) {
      if (phase == SocketPhase.ready) unawaited(refresh());
    });
    unawaited(refresh());
  }

  void filter(bool unread) {
    if (unread == unreadOnly || loading || marking) return;
    unreadOnly = unread;
    _items.clear();
    _page = 0;
    hasNext = false;
    unawaited(refresh());
  }

  Future<void> refresh() async {
    if (isClosed) return;
    if (loading || marking) {
      _queued = true;
      return;
    }
    await _load(1);
  }

  Future<void> loadMore() async {
    if (!loading && !marking && hasNext && !isClosed) await _load(_page + 1);
  }

  Future<void> _load(int page) async {
    loading = true;
    error = null;
    _publish();
    try {
      final result = await repository.list(page: page, unreadOnly: unreadOnly);
      if (isClosed) return;
      if (page == 1) _items.clear();
      for (final item in result.items) {
        _items[item.id] = item;
      }
      _page = page;
      hasNext = result.hasNext;
      unawaited(badge.refresh());
    } on ApiException catch (e) {
      error = ApiFeedback.message(e);
    } finally {
      loading = false;
      _publish();
      _drain();
    }
  }

  void _drain() {
    if (_queued && !loading && !marking && !isClosed) {
      _queued = false;
      unawaited(refresh());
    }
  }

  Future<void> markRead(AppNotification item) async {
    if (item.unread) await _mark(item.id);
  }

  Future<void> markAllRead() => _mark(null);
  Future<void> _mark(String? id) async {
    if (loading || marking || isClosed) return;
    marking = true;
    notice = null;
    _publish();
    try {
      if (id == null) {
        await repository.markAllRead();
      } else {
        await repository.markRead(id);
      }
      if (isClosed) return;
      if (id == null) {
        _items.updateAll((_, item) => item.asRead());
      } else if (_items[id] case final item?) {
        _items[id] = item.asRead();
      }
      if (unreadOnly) _items.removeWhere((_, item) => !item.unread);
      _queued = true;
      if (id == null) notice = 'All notifications marked as read';
      unawaited(badge.refresh());
    } on ApiException catch (e) {
      notice = ApiFeedback.message(e);
    } finally {
      marking = false;
      _publish();
      _drain();
    }
  }

  void clearNotice() {
    notice = null;
  }

  @override
  Future<void> close() async {
    await _pushes?.cancel();
    await _events?.cancel();
    await _phases?.cancel();
    return super.close();
  }
}
