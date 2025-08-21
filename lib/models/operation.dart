class Operation {
  final int id;
  final int roomId;
  final DateTime operationDate;
  final bool started;
  final bool ended;
  final DateTime? startTime;
  final DateTime? endTime;
  final String? notes;

  Operation({
    required this.id,
    required this.roomId,
    required this.operationDate,
    required this.started,
    required this.ended,
    this.startTime,
    this.endTime,
    this.notes,
  });

  factory Operation.fromJson(Map<String, dynamic> json) => Operation(
        id: json['id'],
        roomId: json['room_id'],
        operationDate: DateTime.parse(json['operation_date']),
        started: json['started'] ?? false,
        ended: json['ended'] ?? false,
        startTime: json['start_time'] != null
            ? DateTime.parse(json['start_time'])
            : null,
        endTime:
            json['end_time'] != null ? DateTime.parse(json['end_time']) : null,
        notes: json['notes'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'room_id': roomId,
        'operation_date': operationDate.toIso8601String(),
        'started': started,
        'ended': ended,
        'start_time': startTime?.toIso8601String(),
        'end_time': endTime?.toIso8601String(),
        'notes': notes,
      };
}