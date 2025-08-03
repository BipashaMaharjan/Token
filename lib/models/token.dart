class Token {
  final int id;
  final String status;
  final int tokenNumber;
  final String serviceName;
  final DateTime bookingDate;

  Token({
    required this.id,
    required this.status,
    required this.tokenNumber,
    required this.serviceName,
    required this.bookingDate,
  });

  factory Token.fromMap(Map<String, dynamic> data) {
    return Token(
      id: data['id'] as int,
      status: data['status'] as String,
      tokenNumber: data['token_number'] as int,
      serviceName: data['service_name'] as String,
      bookingDate: DateTime.parse(data['booking_date'] as String),
    );
  }

  get position => null;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'status': status,
      'token_number': tokenNumber,
      'service_name': serviceName,
      'booking_date': bookingDate.toIso8601String(),
    };
  }

  @override
  String toString() => 'Token(id: $id, tokenNumber: $tokenNumber, status: $status)';
}
