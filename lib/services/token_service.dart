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

  // Simple test method to check database connectivity
  Future<bool> testDatabaseConnection() async {
    try {
      print('=== TESTING DATABASE CONNECTION ===');
      bool allTestsPassed = true;
      
      // Test 1: Check if we can read from services
      try {
        final services = await _supabase.from('services').select('id, name').limit(1);
        print('✅ Services table accessible: ${services.length} rows');
      } catch (e) {
        print('❌ Error accessing services table: $e');
        allTestsPassed = false;
      }
      
      // Test 2: Check if we can read from stages
      try {
        final stages = await _supabase.from('stages').select('id, name, service_id').limit(1);
        print('✅ Stages table accessible: ${stages.length} rows');
      } catch (e) {
        print('❌ Error accessing stages table: $e');
        allTestsPassed = false;
      }
      
      // Test 3: Check if we can read from rooms
      try {
        final rooms = await _supabase.from('rooms').select('id, name, service_id').limit(1);
        print('✅ Rooms table accessible: ${rooms.length} rows');
      } catch (e) {
        print('❌ Error accessing rooms table: $e');
        allTestsPassed = false;
      }
      
      // Test 4: Check tokens table
      try {
        // First check if we can query the tokens table
        await _supabase.from('tokens').select('id').limit(1);
        print('✅ Tokens table is accessible');
        
        // Verify required columns exist by trying to insert a test record
        final testData = {
          'user_id': 'test_user',
          'service_id': 1,
          'service_name': 'Test Service',
          'current_room_id': 1,
          'current_stage_id': 1,
          'token_number': 9999,
          'status': 'test',
          'completed_stages': [],
          'booking_date': DateTime.now().toIso8601String().split('T')[0],
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        };
        
        try {
          // Try to insert a test record
          final result = await _supabase.from('tokens').insert(testData).select().single();
          await _supabase.from('tokens').delete().eq('id', result['id']);
          print('✅ Tokens table schema is valid');
        } catch (e) {
          print('❌ Error testing tokens table schema: $e');
          allTestsPassed = false;
        }
        
      } catch (e) {
        print('❌ Error accessing tokens table: $e');
        print('Please make sure the tokens table exists with the correct schema.');
        allTestsPassed = false;
      }
      
      if (allTestsPassed) {
        print('=== DATABASE CONNECTION TEST PASSED ===');
      } else {
        print('=== DATABASE CONNECTION TEST COMPLETED WITH ERRORS ===');
      }
      
      return allTestsPassed;
      
    } catch (e) {
      print('=== DATABASE CONNECTION TEST FAILED ===');
      print('Error: $e');
      print('Please check your Supabase connection and make sure the tables exist with the correct schema.');
      return false;
    }
  }

  // Debug method to check database content
  Future<void> debugDatabaseContent() async {
    try {
      print('=== DEBUGGING DATABASE CONTENT ===');
      
      // Check services
      final services = await _supabase.from('services').select();
      print('Services: $services');
      
      // Check stages
      final stages = await _supabase.from('stages').select();
      print('Stages: $stages');
      
      // Check rooms
      final rooms = await _supabase.from('rooms').select();
      print('Rooms: $rooms');
      
      print('=== END DEBUG ===');
    } catch (e) {
      print('Debug error: $e');
    }
  }

  // Get first stage for a service
  Future<Stage> getFirstStageForService(int serviceId) async {
    try {
      print('Looking for stages for service ID: $serviceId');
      
      // First, let's see what stages exist
      final allStages = await _supabase
          .from('stages')
          .select()
          .order('stage_number');
      
      print('All stages in database: $allStages');
      
      // Filter stages for this service
      final serviceStages = allStages.where((stage) => stage['service_id'] == serviceId).toList();
      print('Stages for service $serviceId: $serviceStages');
      
      if (serviceStages.isEmpty) {
        throw Exception('No stages found for service ID: $serviceId');
      }
      
      // Get the first stage (lowest stage_number)
      final firstStage = serviceStages.reduce((a, b) => 
          (a['stage_number'] as int) < (b['stage_number'] as int) ? a : b);
      
      print('Selected first stage: $firstStage');
      
      // No need for null check since Stage.id is non-nullable
      return Stage.fromJson(firstStage);
      
    } catch (error) {
      print('Error getting first stage: $error');
      throw Exception('Failed to get first stage: $error');
    }
  }

  // Book a new token
  Future<Token> bookToken(String userId, int serviceId, int roomId) async {
    print('=== BOOKING TOKEN DEBUG START ===');
    try {
      print('1. Starting token booking process');
      print('   - User ID: $userId');
      print('   - Service ID: $serviceId');
      print('   - Room ID: $roomId');
      
      if (userId.isEmpty) {
        throw Exception('User ID is empty');
      }
      
      // Get the first stage for this service
      print('2. Getting first stage for service...');
      final firstStage = await getFirstStageForService(serviceId);
      print('   - First stage ID: ${firstStage.id}');
      
      // Get service to capture name
      print('3. Getting service details...');
      final serviceResp = await _supabase
          .from('services')
          .select()
          .eq('id', serviceId)
          .maybeSingle();
      
      if (serviceResp == null) {
        throw Exception('Service with ID $serviceId not found');
      }
      
      final String serviceName = (serviceResp['name'] ?? '') as String;
      print('   - Service name: $serviceName');

      // Get the next token number for today
      print('4. Calculating token number...');
      final now = DateTime.now();
      final dateStr = now.toIso8601String().split('T')[0];
      print('   - Date string: $dateStr');
      final maxResp = await _supabase
          .from('tokens')
          .select('token_number')
          .gte('created_at', '${dateStr}T00:00:00')
          .lt('created_at', '${dateStr}T23:59:59')
          .order('token_number', ascending: false)
          .limit(1)
          .maybeSingle();
      
      final int tokenNumber = (maxResp != null ? (maxResp['token_number'] as int? ?? 0) : 0) + 1;
      print('Token number: $tokenNumber');

      // Create the token
      print('Creating token data...');
      final tokenData = {
        'user_id': userId,
        'service_id': serviceId,
        'service_name': serviceName,
        'current_room_id': roomId,
        'current_stage_id': firstStage.id,
        'token_number': tokenNumber,
        'status': 'waiting',
        'completed_stages': [],
        'booking_date': dateStr,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      };
      
      print('5. Inserting token into database...');
      print('   - Token data: $tokenData');
      
      try {
        final response = await _supabase
            .from('tokens')
            .insert(tokenData)
            .select()
            .single()
            .timeout(const Duration(seconds: 10));
            
        if (response == null) {
          throw Exception('Failed to create token: No response from server');
        }
            
        print('6. Token created successfully!');
        print('   - Response: $response');
        
        // Convert the response to a Token object and return it
        final token = Token.fromMap(response);
        print('   - Token ID: ${token.id}');
        print('=== BOOKING COMPLETED SUCCESSFULLY ===');
        return token;
      } catch (e) {
        print('6. ERROR inserting token: $e');
        print('=== BOOKING FAILED ===');
        rethrow;
      }
    } catch (error) {
      print('=== BOOKING ERROR ===');
      print('Error type: ${error.runtimeType}');
      print('Error message: $error');
      print('=== END ERROR ===');
      throw Exception('Failed to book token: $error');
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
      if (token.currentStageId == null || token.currentRoomId == null || token.tokenNumber == null) return 0;
      
      final int currentStageId = token.currentStageId!;
      final int currentRoomId = token.currentRoomId!;
      final int currentTokenNumber = token.tokenNumber!;
      
      final response = await _supabase
          .from('tokens')
          .select('id')
          .eq('current_stage_id', currentStageId)
          .eq('current_room_id', currentRoomId)
          .eq('status', 'waiting')
          .lt('token_number', currentTokenNumber);
      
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