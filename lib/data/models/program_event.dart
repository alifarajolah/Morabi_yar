enum ProgramType { parentsMeeting, camp, special }

String programTypeLabel(ProgramType t) {
  switch (t) {
    case ProgramType.parentsMeeting:
      return 'جلسه اولیا';
    case ProgramType.camp:
      return 'اردو';
    case ProgramType.special:
      return 'ویژه برنامه';
  }
}

ProgramType programTypeFromString(String s) {
  return ProgramType.values.firstWhere(
    (e) => e.name == s,
    orElse: () => ProgramType.special,
  );
}

class ProgramEvent {
  ProgramEvent({
    required this.id,
    required this.type,
    required this.title,
    required this.dateTime,
    this.location,
    this.goals,
    this.audioPath,
    required this.createdAt,
  });

  final String id;
  final ProgramType type;
  final String title;
  final DateTime dateTime;
  final String? location;
  final String? goals;
  final String? audioPath;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'title': title,
        'dateTime': dateTime.millisecondsSinceEpoch,
        'location': location,
        'goals': goals,
        'audioPath': audioPath,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  static ProgramEvent fromJson(Map data) => ProgramEvent(
        id: data['id'] as String,
        type: programTypeFromString((data['type'] ?? 'special') as String),
        title: (data['title'] ?? '') as String,
        dateTime:
            DateTime.fromMillisecondsSinceEpoch((data['dateTime'] ?? 0) as int),
        location: data['location'] as String?,
        goals: data['goals'] as String?,
        audioPath: data['audioPath'] as String?,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch((data['createdAt'] ?? 0) as int),
      );

  ProgramEvent copyWith({
    String? title,
    DateTime? dateTime,
    String? location,
    String? goals,
    String? audioPath,
  }) {
    return ProgramEvent(
      id: id,
      type: type,
      title: title ?? this.title,
      dateTime: dateTime ?? this.dateTime,
      location: location ?? this.location,
      goals: goals ?? this.goals,
      audioPath: audioPath ?? this.audioPath,
      createdAt: createdAt,
    );
  }
}
