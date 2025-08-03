import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:line_status/models/token.dart';

class SupabaseService {
  final SupabaseClient _client = Supabase.instance.client;

  /// Format date to YYYY-MM-DD for Supabase
  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
           '${date.month.toString().padLeft(2, '0')}-'
           '${date.day.toString().padLeft(2, '0')}';
  }

  /// Get next position in queue for a service on a given date
  Future<int> getNextPosition(String serviceName, DateTime bookingDate) async {
    final formattedDate = _formatDate(bookingDate);

    final response = await _client
        .from('tokens')
        .select('id')
        .eq('service_name', serviceName)
        .eq('booking_date', formattedDate)
        .eq('status', 'waiting');

    if (response is List) {
      return response.length + 1;
    } else {
      return 1;
    }
  }

  /// Estimate wait time based on position
  int estimateWaitTime(int position, {int averageTimePerToken = 5}) {
    return position * averageTimePerToken;
  }

  /// Fetch a single token by its ID
  Future<Token> fetchTokenById(int id) async {
    final response = await _client
        .from('tokens')
        .select('id, status, token_number, service_name, booking_date, position, estimated_time')
        .eq('id', id)
        .single();

    if (response == null) {
      throw Exception('Token not found');
    }

    return Token.fromMap(response);
  }

  /// Fetch tokens ahead of the user's token based on position
  Future<List<Token>> fetchTokensAhead(int userTokenId) async {
    final userResponse = await _client
        .from('tokens')
        .select('id, status, token_number, service_name, booking_date, position, estimated_time')
        .eq('id', userTokenId)
        .single();

    if (userResponse == null || userResponse['position'] == null) {
      throw Exception('User token or position not found');
    }

    final userToken = Token.fromMap(userResponse);
    final userPosition = userToken.position;

    final response = await _client
        .from('tokens')
        .select('id, status, token_number, service_name, booking_date, position, estimated_time')
        .lt('position', userPosition)
        .order('position', ascending: true);

    if (response is List) {
      return response.map((data) => Token.fromMap(data)).toList();
    } else {
      return [];
    }
  }

  /// Fetch all tokens for a specific service and date
  Future<List<Token>> fetchTokensForService(String serviceName, DateTime date) async {
    final formattedDate = _formatDate(date);

    final response = await _client
        .from('tokens')
        .select('id, status, token_number, service_name, booking_date, position, estimated_time')
        .eq('service_name', serviceName)
        .eq('booking_date', formattedDate)
        .order('position', ascending: true);

    if (response is List) {
      return response.map((data) => Token.fromMap(data)).toList();
    } else {
      return [];
    }
  }
  bool shouldShowEstimatedTime(DateTime bookingDate, {int startHour = 10, int endHour = 17}) {
  final now = DateTime.now();
  final isSameDay = now.year == bookingDate.year &&
                    now.month == bookingDate.month &&
                    now.day == bookingDate.day;

  final isWithinHours = now.hour >= startHour && now.hour < endHour;

  return isSameDay && isWithinHours;
}

}
