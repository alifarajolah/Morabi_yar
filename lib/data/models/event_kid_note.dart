class EventKidNote {
  EventKidNote({
    required this.eventId,
    required this.kidId,
    required this.attended,
    this.note,
    this.request,
  });

  final String eventId;
  final String kidId;
  final bool attended;
  final String? note;
  final String? request;

  Map<String, dynamic> toJson() => {
        'eventId': eventId,
        'kidId': kidId,
        'attended': attended,
        'note': note,
        'request': request,
      };

  static EventKidNote fromJson(Map data) => EventKidNote(
        eventId: data['eventId'] as String,
        kidId: data['kidId'] as String,
        attended: (data['attended'] ?? false) as bool,
        note: data['note'] as String?,
        request: data['request'] as String?,
      );
}
