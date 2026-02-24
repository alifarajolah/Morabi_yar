class Kid {
  Kid({required this.id, required this.fullName});

  final String id;
  final String fullName;

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
      };

  static Kid fromJson(Map data) => Kid(
        id: data['id'] as String,
        fullName: (data['fullName'] ?? '') as String,
      );
}
