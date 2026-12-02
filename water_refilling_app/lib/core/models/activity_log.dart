class ActivityLog {
  final int? id;
  final String action;
  final String description;
  final String category;
  final String createdAt; // ISO-8601
  final int? userId;

  const ActivityLog({
    this.id,
    required this.action,
    required this.description,
    required this.category,
    required this.createdAt,
    this.userId,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'action': action,
        'description': description,
        'category': category,
        'created_at': createdAt,
        'user_id': userId,
      };

  factory ActivityLog.fromMap(Map<String, dynamic> m) => ActivityLog(
        id: m['id'] as int?,
        action: m['action'] as String,
        description: m['description'] as String,
        category: m['category'] as String,
        createdAt: m['created_at'] as String,
        userId: m['user_id'] as int?,
      );

  DateTime get dateTime => DateTime.parse(createdAt);
}
