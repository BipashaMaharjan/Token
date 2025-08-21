class Stage {
  final int id;
  final int stageNumber;
  final int roomId;
  final String name;
  final String? description;
  final int serviceId;
  final int? nextStageId;
  final bool isFinal;

  Stage({
    required this.id,
    required this.stageNumber,
    required this.roomId,
    required this.name,
    this.description,
    required this.serviceId,
    this.nextStageId,
    required this.isFinal,
  });

  factory Stage.fromJson(Map<String, dynamic> json) => Stage(
        id: json['id'],
        stageNumber: json['stage_number'],
        roomId: json['room_id'],
        name: json['name'],
        description: json['description'],
        serviceId: json['service_id'],
        nextStageId: json['next_stage_id'],
        isFinal: json['is_final'] ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'stage_number': stageNumber,
        'room_id': roomId,
        'name': name,
        'description': description,
        'service_id': serviceId,
        'next_stage_id': nextStageId,
        'is_final': isFinal,
      };
}
