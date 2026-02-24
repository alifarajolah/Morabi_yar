class KidEvaluation {
  KidEvaluation({
    required this.kidId,
    required this.scores,
  });

  final String kidId;
  final Map<String, int> scores; // criterion -> 1..10

  double get average {
    if (scores.isEmpty) return 0;
    final sum = scores.values.fold<int>(0, (a, b) => a + b);
    return sum / scores.length;
  }

  Map<String, dynamic> toJson() => {
        'kidId': kidId,
        'scores': scores,
      };

  static KidEvaluation fromJson(Map data) => KidEvaluation(
        kidId: data['kidId'] as String,
        scores: Map<String, int>.from((data['scores'] ?? {}) as Map),
      );
}
