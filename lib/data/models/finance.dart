class FinanceEntry {
  FinanceEntry({
    required this.id,
    required this.eventId,
    required this.title,
    required this.amount,
    required this.at,
  });

  final String id;
  final String eventId;
  final String title;
  final int amount; // تومان
  final DateTime at;

  Map<String, dynamic> toJson() => {
        'id': id,
        'eventId': eventId,
        'title': title,
        'amount': amount,
        'at': at.millisecondsSinceEpoch,
      };

  static FinanceEntry fromJson(Map data) => FinanceEntry(
        id: data['id'] as String,
        eventId: data['eventId'] as String,
        title: (data['title'] ?? '') as String,
        amount: (data['amount'] ?? 0) as int,
        at: DateTime.fromMillisecondsSinceEpoch((data['at'] ?? 0) as int),
      );
}
