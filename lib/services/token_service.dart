import 'package:line_status/models/token.dart';
import 'package:line_status/models/room.dart';
import 'package:line_status/models/stage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TokenService {
  final _supabase = Supabase.instance.client;

  // Get all available services
  Future<List<Map<String, dynamic>>> getAvailableServices() async {
    try {
      final response = await _supabase
          .from('services')
          .select()
          .eq('is_active', true)
          .order('name');

      return (response as List)
          .map((item) => {
                'id': item['id'],
                'name': item['name'],
                'description': item['description'],
                'average_time_per_token': item['average_time_per_token'],
              })
          .toList();
    } catch (error) {
      print('Error getting services: $error');
      throw Exception('Failed to get services');
    }
  }

  // Get all rooms for a service
  Future<List<Map<String, dynamic>>> getRoomsForService(int serviceId) async {
    try {
      final response = await _supabase
          .from('rooms')
          .select()
          .eq('service_id', serviceId)
          .eq('is_active', true)
          .order('name');

      return (response as List)
          .map((item) => {
                'id': item['id'],
                'name': item['name'],
                'service_id': item['service_id'],
                'is_active': item['is_active'],
              })
          .toList();
    } catch (error) {
      print('Error getting rooms: $error');
      throw Exception('Failed to get rooms');
    }
  }

  // Get first stage for a service
  Future<Stage> getFirstStageForService(int serviceId) async {
    try {
      final response = await _supabase
          .from('stages')
          .select()
          .eq('service_id', serviceId)
          .order('stage_number')
          .limit(1)
          .single();

      return Stage.fromJson(response);
    } catch (error) {
      print('Error getting first stage: $error');
      throw Exception('Failed to get first stage');
    }
  }

  // Book a new token
  Future<Token> bookToken(String userId, int serviceId, int roomId) async {
    try {
      // Get the first stage for this service
      final firstStage = await getFirstStageForService(serviceId);
      // Get service to capture name (optional convenience field)
      final serviceResp = await _supabase
          .from('services')
          .select()
          .eq('id', serviceId)
          .single();
      final String serviceName = (serviceResp['name'] ?? '') as String;

      // Get the next token number for today (max + 1)
      final dateStr = DateTime.now().toIso8601String().split('T')[0];
      final maxResp = await _supabase
          .from('tokens')
          .select('token_number')
          .gte('created_at', '${dateStr}T00:00:00')
          .lt('created_at', '${dateStr}T23:59:59')
          .order('token_number', ascending: false)
          .limit(1)
          .maybeSingle();
      final int tokenNumber = (maxResp != null ? (maxResp['token_number'] as int? ?? 0) : 0) + 1;

      // Create the token
      final tokenData = {
        'user_id': userId,
        'service_id': serviceId,
        'service_name': serviceName,
        'current_room_id': roomId,
        'current_stage_id': firstStage.id,
        'token_number': tokenNumber,
        'status': 'waiting',
        'completed_stages': [],
      };

      final response = await _supabase
          .from('tokens')
          .insert(tokenData)
          .select()
          .single();

      return Token.fromMap(response);
    } catch (error) {
      print('Error booking token: $error');
      throw Exception('Failed to book token');
    }
  }

  // Get user's active tokens
  Future<List<Token>> getUserActiveTokens(String userId) async {
    try {
      final response = await _supabase
          .from('tokens')
          .select()
          .eq('user_id', userId)
          .inFilter('status', ['waiting', 'processing'])
          .order('created_at', ascending: false);

      return (response as List).map((item) => Token.fromMap(item)).toList();
    } catch (error) {
      print('Error getting active tokens: $error');
      throw Exception('Failed to get active tokens');
    }
  }

  // Get user's completed tokens
  Future<List<Token>> getUserCompletedTokens(String userId) async {
    try {
      final response = await _supabase
          .from('tokens')
          .select()
          .eq('user_id', userId)
          .inFilter('status', ['completed', 'rejected'])
          .order('updated_at', ascending: false)
          .limit(10);

      return (response as List).map((item) => Token.fromMap(item)).toList();
    } catch (error) {
      print('Error getting completed tokens: $error');
      throw Exception('Failed to get completed tokens');
    }
  }

  // Get token details
  Future<Map<String, dynamic>> getTokenDetails(String tokenId) async {
    try {
      final tokenResponse = await _supabase
          .from('tokens')
          .select()
          .eq('id', tokenId)
          .single();

      final token = Token.fromMap(tokenResponse);

      // Get service details
      Map<String, dynamic>? service;
      if (token.serviceId != null) {
        final serviceResponse = await _supabase
            .from('services')
            .select()
            .eq('id', token.serviceId as Object)
            .single();
        service = serviceResponse;
      }

      // Get room details
      Room? room;
      if (token.currentRoomId != null) {
        final roomResponse = await _supabase
            .from('rooms')
            .select()
            .eq('id', token.currentRoomId as Object)
            .single();
        room = Room.fromJson(roomResponse);
      }

      // Get stage details
      Stage? stage;
      if (token.currentStageId != null) {
        final stageResponse = await _supabase
            .from('stages')
            .select()
            .eq('id', token.currentStageId as Object)
            .single();
        stage = Stage.fromJson(stageResponse);
      }

      // Get token history
      final historyResponse = await _supabase
          .from('token_history')
          .select()
          .eq('token_id', tokenId)
          .order('timestamp', ascending: false);

      return {
        'token': token,
        'service': service,
        'room': room,
        'stage': stage,
        'history': historyResponse,
      };
    } catch (error) {
      print('Error getting token details: $error');
      throw Exception('Failed to get token details');
    }
  }

  // Get latest token for a user
  Future<Token?> getLatestTokenForUser(String userId) async {
    try {
      final response = await _supabase
          .from('tokens')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      if (response == null) return null;
      return Token.fromMap(response);
    } catch (error) {
      print('Error getting latest token: $error');
      return null;
    }
  }

  // Get number of tokens ahead in the same stage/room
  Future<int> getTokensAheadCount(Token token) async {
    try {
      if (token.currentStageId == null || token.currentRoomId == null) return 0;
      final int currentStageId = token.currentStageId!;
      final int currentRoomId = token.currentRoomId!;
      final response = await _supabase
          .from('tokens')
          .select('id')
          .eq('current_stage_id', currentStageId)
          .eq('current_room_id', currentRoomId)
          .eq('status', 'waiting')
          .lt('token_number', token.tokenNumber);
      return (response as List).length;
    } catch (error) {
      print('Error getting tokens ahead: $error');
      return 0;
    }
  }

  // Cancel a token
  Future<void> cancelToken(String tokenId, String userId) async {
    try {
      // Update token status
      await _supabase
          .from('tokens')
          .update({'status': 'cancelled'})
          .eq('id', tokenId)
          .eq('user_id', userId); // Ensure the token belongs to this user

      // Record token history
      await _supabase.from('token_history').insert({
        'token_id': tokenId,
        'action': 'cancel',
        'from_status': 'waiting',
        'to_status': 'cancelled',
        'performed_by': userId,
      });
    } catch (error) {
      print('Error cancelling token: $error');
      throw Exception('Failed to cancel token');
    }
  }
}