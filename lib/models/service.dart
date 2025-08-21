class Service {
  final int id;
  final String name;
  final String? description;
  final int averageTimePerToken;
  final bool isActive;
  final DateTime createdAt;

  Service({
    required this.id,
    required this.name,
    this.description,
    required this.averageTimePerToken,
    required this.isActive,
    required this.createdAt,
  });

  factory Service.fromJson(Map<String, dynamic> json) => Service(
        id: json['id'],
        name: json['name'],
        description: json['description'],
        averageTimePerToken: json['average_time_per_token'],
        isActive: json['is_active'] ?? true,
        createdAt: DateTime.parse(json['created_at']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'average_time_per_token': averageTimePerToken,
        'is_active': isActive,
        'created_at': createdAt.toIso8601String(),
      };
}