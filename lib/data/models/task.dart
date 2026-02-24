enum TaskCategory {
  followUp,
  camp,
  parentsMeeting,
  kidsHeyat,
  specialProgram,
  other,
}

String taskCategoryLabel(TaskCategory c) {
  switch (c) {
    case TaskCategory.followUp:
      return 'پیگیری';
    case TaskCategory.camp:
      return 'اردو';
    case TaskCategory.parentsMeeting:
      return 'جلسه اولیا';
    case TaskCategory.kidsHeyat:
      return 'هیئت بچه‌ها';
    case TaskCategory.specialProgram:
      return 'ویژه برنامه';
    case TaskCategory.other:
      return 'متفرقه';
  }
}

TaskCategory taskCategoryFromString(String s) {
  return TaskCategory.values.firstWhere(
    (e) => e.name == s,
    orElse: () => TaskCategory.other,
  );
}

class TaskItem {
  TaskItem({
    required this.id,
    required this.title,
    required this.category,
    required this.dueAt,
    required this.done,
    required this.createdAt,
    this.description,
  });

  final String id;
  final String title;
  final String? description;
  final TaskCategory category;
  final DateTime dueAt;
  final bool done;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category.name,
        'dueAt': dueAt.millisecondsSinceEpoch,
        'done': done,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  static TaskItem fromJson(Map data) => TaskItem(
        id: data['id'] as String,
        title: (data['title'] ?? '') as String,
        description: data['description'] as String?,
        category: taskCategoryFromString((data['category'] ?? 'other') as String),
        dueAt:
            DateTime.fromMillisecondsSinceEpoch((data['dueAt'] ?? 0) as int),
        done: (data['done'] ?? false) as bool,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch((data['createdAt'] ?? 0) as int),
      );

  TaskItem copyWith({
    String? title,
    String? description,
    TaskCategory? category,
    DateTime? dueAt,
    bool? done,
  }) {
    return TaskItem(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      dueAt: dueAt ?? this.dueAt,
      done: done ?? this.done,
      createdAt: createdAt,
    );
  }
}
