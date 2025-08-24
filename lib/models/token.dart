class Token {
  final String id;
  final String status;
  final int tokenNumber;
  final String? serviceName;
  final int? serviceId;
  final DateTime? bookingDate;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final int? position;
  final int? estimatedTime;
  final int? currentStageId;
  final int? currentRoomId;
  final List<int> completedStages;
  final String? userId;
  final String? notes;
  
  Token({
    required this.id,
    required this.status,
    required this.tokenNumber,
    this.serviceName,
    this.serviceId,
    this.bookingDate,
    required this.createdAt,
    this.updatedAt,
    this.position,
    this.estimatedTime,
    this.currentStageId,
    this.currentRoomId,
    required this.completedStages,
    this.userId,
    this.notes,
  });

  factory Token.fromMap(Map<String, dynamic> data) {
    DateTime? parseBookingDate(dynamic date) {
      if (date == null) return null;
      if (date is DateTime) return date;
      if (date is String) {
        // Handle both date and datetime strings
        if (date.contains('T')) {
          return DateTime.parse(date);
        } else {
          // Handle date-only format (YYYY-MM-DD)
          return DateTime.parse('${date}T00:00:00Z');
        }
      }
      return null;
    }

    return Token(
      id: data['id'] as String,
      status: (data['status'] ?? 'waiting') as String,
      tokenNumber: (data['token_number'] ?? 0) as int,
      serviceName: data['service_name'] as String?,
      serviceId: data['service_id'] as int?,
      bookingDate: parseBookingDate(data['booking_date']),
      createdAt: DateTime.parse(data['created_at'] as String),
      updatedAt: data['updated_at'] != null ? DateTime.parse(data['updated_at'] as String) : null,
      position: data['position'] as int?,
      estimatedTime: data['estimated_time'] as int?,
      currentStageId: data['current_stage_id'] as int?,
      currentRoomId: data['current_room_id'] as int?,
      completedStages: List<int>.from(data['completed_stages'] ?? []),
      userId: data['user_id'] as String?,
      notes: data['notes'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'status': status,
      'token_number': tokenNumber,
      'service_name': serviceName,
      'service_id': serviceId,
      'booking_date': bookingDate?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'position': position,
      'estimated_time': estimatedTime,
      'current_stage_id': currentStageId,
      'current_room_id': currentRoomId,
      'completed_stages': completedStages,
      'user_id': userId,
      'notes': notes,
    };
  }
  
  Token copyWith({
    String? id,
    String? status,
    int? tokenNumber,
    String? serviceName,
    int? serviceId,
    DateTime? bookingDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? position,
    int? estimatedTime,
    int? currentStageId,
    int? currentRoomId,
    List<int>? completedStages,
    String? userId,
    String? notes,
  }) {
    return Token(
      id: id ?? this.id,
      status: status ?? this.status,
      tokenNumber: tokenNumber ?? this.tokenNumber,
      serviceName: serviceName ?? this.serviceName,
      serviceId: serviceId ?? this.serviceId,
      bookingDate: bookingDate ?? this.bookingDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      position: position ?? this.position,
      estimatedTime: estimatedTime ?? this.estimatedTime,
      currentStageId: currentStageId ?? this.currentStageId,
      currentRoomId: currentRoomId ?? this.currentRoomId,
      completedStages: completedStages ?? this.completedStages,
      userId: userId ?? this.userId,
      notes: notes ?? this.notes,
    );
  }
}
