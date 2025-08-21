class TokenHistory {
  final int id;
  final String tokenId;
  final String action;
  final String? fromStatus;
  final String? toStatus;
  final int? fromStageId;
  final int? toStageId;
  final int? fromRoomId;
  final int? toRoomId;
  final String? performedBy;
  final DateTime timestamp;

  TokenHistory({
    required this.id,
    required this.tokenId,
    required this.action,
    this.fromStatus,
    this.toStatus,
    this.fromStageId,
    this.toStageId,
    this.fromRoomId,
    this.toRoomId,
    this.performedBy,
    required this.timestamp,
  });

  factory TokenHistory.fromJson(Map<String, dynamic> json) => TokenHistory(
        id: json['id'],
        tokenId: json['token_id'],
        action: json['action'],
        fromStatus: json['from_status'],
        toStatus: json['to_status'],
        fromStageId: json['from_stage_id'],
        toStageId: json['to_stage_id'],
        fromRoomId: json['from_room_id'],
        toRoomId: json['to_room_id'],
        performedBy: json['performed_by'],
        timestamp: DateTime.parse(json['timestamp']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'token_id': tokenId,
        'action': action,
        'from_status': fromStatus,
        'to_status': toStatus,
        'from_stage_id': fromStageId,
        'to_stage_id': toStageId,
        'from_room_id': fromRoomId,
        'to_room_id': toRoomId,
        'performed_by': performedBy,
        'timestamp': timestamp.toIso8601String(),
      };
}