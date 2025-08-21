class StaffAssignment {
  final int id;
  final String staffId;
  final int roomId;
  final int? stageId;
  final DateTime assignmentDate;
  final bool isActive;

  StaffAssignment({
    required this.id,
    required this.staffId,
    required this.roomId,
    this.stageId,
    required this.assignmentDate,
    required this.isActive,
  });

  factory StaffAssignment.fromJson(Map<String, dynamic> json) => StaffAssignment(
        id: json['id'],
        staffId: json['staff_id'],
        roomId: json['room_id'],
        stageId: json['stage_id'],
        assignmentDate: DateTime.parse(json['assignment_date']),
        isActive: json['is_active'] ?? true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'staff_id': staffId,
        'room_id': roomId,
        'stage_id': stageId,
        'assignment_date': assignmentDate.toIso8601String(),
        'is_active': isActive,
      };
}