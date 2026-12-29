class SyncChange {
  const SyncChange(this.entity, this.id, this.operation, this.record);
  final String entity, id, operation;
  final Map<String, dynamic>? record;

  factory SyncChange.fromJson(Map<String, dynamic> json) {
    final entity = json['entity'] as String;
    final id = json['id'] as String;
    final operation = json['op'] as String;
    final record = json['record'];
    if (!const {
          'course',
          'lesson',
          'enrollment',
          'progress',
          'note',
          'bookmark',
        }.contains(entity) ||
        id.isEmpty ||
        !const {'upsert', 'delete'}.contains(operation) ||
        (operation == 'upsert' && record is! Map)) {
      throw const FormatException('Invalid sync change');
    }
    return SyncChange(
      entity,
      id,
      operation,
      record is Map ? Map<String, dynamic>.from(record) : null,
    );
  }
}

class SyncPullPage {
  const SyncPullPage(this.changes, this.cursor, this.hasMore);
  final List<SyncChange> changes;
  final String cursor;
  final bool hasMore;

  factory SyncPullPage.fromJson(Map<String, dynamic> json) {
    final cursor = json['cursor'] as String;
    if (cursor.isEmpty) throw const FormatException('Empty sync cursor');
    return SyncPullPage(
      (json['changes'] as List)
          .map(
            (row) => SyncChange.fromJson(Map<String, dynamic>.from(row as Map)),
          )
          .toList(growable: false),
      cursor,
      json['hasMore'] as bool,
    );
  }
}
