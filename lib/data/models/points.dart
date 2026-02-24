class KidPoints {
  KidPoints({
    required this.kidId,
    required this.points,
    required this.azan,
    required this.takbir,
  });

  final String kidId;
  final int points; // 0, 2, 4, 6, 8
  final bool azan;
  final bool takbir;

  Map<String, dynamic> toJson() => {
        'kidId': kidId,
        'points': points,
        'azan': azan,
        'takbir': takbir,
      };

  static KidPoints fromJson(Map data) => KidPoints(
        kidId: data['kidId'] as String,
        points: (data['points'] ?? 0) as int,
        azan: (data['azan'] ?? false) as bool,
        takbir: (data['takbir'] ?? false) as bool,
      );
}
