class StaffAssignment {
  final int id;
  final String staffId;
  final int roomId;
  final int stageId;
  final DateTime createdAt;
  final bool isActive;

  StaffAssignment({
    required this.id,
    required this.staffId,
    required this.roomId,
    required this.stageId,
    required this.createdAt,
    required this.isActive,
  });

  factory StaffAssignment.fromJson(Map<String, dynamic> json) => StaffAssignment(
        id: json['id'] as int,
        staffId: json['staff_id'] as String,
        roomId: json['room_id'] as int,
        stageId: json['stage_id'] as int,
        createdAt: DateTime.parse(json['created_at'] as String),
        isActive: json['is_active'] as bool? ?? true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'staff_id': staffId,
        'room_id': roomId,
        'stage_id': stageId,
        'created_at': createdAt.toIso8601String(),
        'is_active': isActive,
      };
}