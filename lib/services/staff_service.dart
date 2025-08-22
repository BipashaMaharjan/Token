import 'package:line_status/models/token.dart';
import 'package:line_status/models/stage.dart';
import 'package:line_status/models/room.dart';
import 'package:line_status/models/staff_assignment.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StaffService {
  final _supabase = Supabase.instance.client;

  // Get current staff assignment
  Future<Map<String, dynamic>> getStaffAssignment(String staffId) async {
    try {
      print('Getting staff assignment for: $staffId');
      
      // First get the staff assignment - handle multiple assignments
      var assignmentResponse = await _supabase
          .from('staff_assignments')
          .select()
          .eq('staff_id', staffId)
          .eq('is_active', true)
          .order('created_at', ascending: false) // Get the most recent one
          .limit(1)
          .maybeSingle();

      print('Assignment response: $assignmentResponse');

      if (assignmentResponse == null) {
        // If no assignment found, create one automatically
        print('No assignment found, creating automatic assignment...');
        await createStaffAssignment(staffId);
        
        // Try to get the assignment again
        final newAssignment = await _supabase
            .from('staff_assignments')
            .select()
            .eq('staff_id', staffId)
            .eq('is_active', true)
            .maybeSingle();
            
        if (newAssignment == null) {
          throw Exception('Failed to create staff assignment');
        }
        
        assignmentResponse = newAssignment;
      }

      // Validate required fields
      if (assignmentResponse!['room_id'] == null || assignmentResponse!['stage_id'] == null) {
        throw Exception('Invalid assignment data: missing room_id or stage_id');
      }

      final roomId = assignmentResponse!['room_id'] as int;
      final stageId = assignmentResponse!['stage_id'] as int;

      print('Room ID: $roomId, Stage ID: $stageId');

      // Get room data separately
      final roomResponse = await _supabase
          .from('rooms')
          .select()
          .eq('id', roomId)
          .maybeSingle();

      // Get stage data separately
      final stageResponse = await _supabase
          .from('stages')
          .select()
          .eq('id', stageId)
          .maybeSingle();

      print('Room data: $roomResponse');
      print('Stage data: $stageResponse');

      // Validate room and stage data
      if (roomResponse == null) {
        throw Exception('Room not found: $roomId');
      }
      if (stageResponse == null) {
        throw Exception('Stage not found: $stageId');
      }

      return {
        'assignment': StaffAssignment.fromJson(assignmentResponse!),
        'room': Room.fromJson(roomResponse),
        'stage': Stage.fromJson(stageResponse),
      };
    } catch (error) {
      print('Error getting staff assignment: $error');
      throw Exception('Failed to get staff assignment: $error');
    }
  }

  // Get pending tokens for a room and stage
  Future<List<Token>> getPendingTokens(int roomId, int stageId) async {
    try {
      final response = await _supabase
          .from('tokens')
          .select()
          .eq('current_room_id', roomId)
          .eq('current_stage_id', stageId)
          .eq('status', 'waiting')
          .order('created_at');

      return (response as List).map((item) => Token.fromMap(item)).toList();
    } catch (error) {
      print('Error getting pending tokens: $error');
      throw Exception('Failed to get pending tokens');
    }
  }

  // Get completed tokens for a room and stage
  Future<List<Token>> getCompletedTokens(int roomId, int stageId) async {
    try {
      final response = await _supabase
          .from('tokens')
          .select()
          .eq('current_room_id', roomId)
          .eq('status', 'completed')
          .contains('completed_stages', [stageId])
          .gte('updated_at', DateTime.now().subtract(const Duration(days: 1)).toIso8601String())
          .order('updated_at', ascending: false);

      return (response as List).map((item) => Token.fromMap(item)).toList();
    } catch (error) {
      print('Error getting completed tokens: $error');
      throw Exception('Failed to get completed tokens');
    }
  }

  // Process a token
  Future<void> processToken(Token token, Stage currentStage, String staffId) async {
    try {
      // Determine the next stage
      final nextStageId = currentStage.nextStageId;
      final isFinal = currentStage.isFinal;

      // Update token status
      int? nextRoomId = token.currentRoomId;
      if (!isFinal && nextStageId != null) {
        final nextStage = await _supabase
            .from('stages')
            .select()
            .eq('id', nextStageId)
            .single();
        nextRoomId = nextStage['room_id'] as int? ?? token.currentRoomId;
      }

      final updatedToken = token.copyWith(
        status: isFinal ? 'completed' : 'waiting',
        currentStageId: nextStageId,
        currentRoomId: nextRoomId,
        completedStages: token.completedStages.isEmpty ? [currentStage.id] : [...token.completedStages, currentStage.id],
      );

      // Update token in database
      await _supabase
          .from('tokens')
          .update(updatedToken.toMap())
          .eq('id', token.id);

      // Record token history
      await _supabase.from('token_history').insert({
        'token_id': token.id,
        'action': 'process',
        'from_status': token.status,
        'to_status': updatedToken.status,
        'from_stage_id': token.currentStageId,
        'to_stage_id': nextStageId,
        'from_room_id': token.currentRoomId,
        'to_room_id': nextRoomId,
        'performed_by': staffId,
      });

      // Create notification for user
      await _supabase.from('notifications').insert({
        'user_id': token.userId,
        'token_id': token.id,
        'title': isFinal ? 'Token Completed' : 'Token Processed',
        'message': isFinal
            ? 'Your token has been completed.'
            : 'Your token has been processed and moved to the next stage.',
      });
    } catch (error) {
      print('Error processing token: $error');
      throw Exception('Failed to process token');
    }
  }

  // Reject a token
  Future<void> rejectToken(Token token, String reason, String staffId) async {
    try {
      // Update token status
      final updatedToken = token.copyWith(
        status: 'rejected',
        notes: '${token.notes ?? ""}\nRejected: $reason',
      );

      // Update token in database
      await _supabase
          .from('tokens')
          .update(updatedToken.toMap())
          .eq('id', token.id);

      // Record token history
      await _supabase.from('token_history').insert({
        'token_id': token.id,
        'action': 'reject',
        'from_status': token.status,
        'to_status': 'rejected',
        'from_stage_id': token.currentStageId,
        'to_stage_id': token.currentStageId,
        'from_room_id': token.currentRoomId,
        'to_room_id': token.currentRoomId,
        'performed_by': staffId,
        'notes': reason,
      });

      // Create notification for user
      await _supabase.from('notifications').insert({
        'user_id': token.userId,
        'token_id': token.id,
        'title': 'Token Rejected',
        'message': 'Your token has been rejected. Reason: $reason',
      });
    } catch (error) {
      print('Error rejecting token: $error');
      throw Exception('Failed to reject token');
    }
  }

  // Transfer a token to another room
  Future<void> transferToken(Token token, int targetRoomId, int targetStageId, String staffId) async {
    try {
      // Update token status
      final updatedToken = token.copyWith(
        currentRoomId: targetRoomId,
        currentStageId: targetStageId,
      );

      // Update token in database
      await _supabase
          .from('tokens')
          .update(updatedToken.toMap())
          .eq('id', token.id);

      // Record token history
      await _supabase.from('token_history').insert({
        'token_id': token.id,
        'action': 'transfer',
        'from_status': token.status,
        'to_status': token.status,
        'from_stage_id': token.currentStageId,
        'to_stage_id': targetStageId,
        'from_room_id': token.currentRoomId,
        'to_room_id': targetRoomId,
        'performed_by': staffId,
      });

      // Create notification for user
      await _supabase.from('notifications').insert({
        'user_id': token.userId,
        'token_id': token.id,
        'title': 'Token Transferred',
        'message': 'Your token has been transferred to another room.',
      });
    } catch (error) {
      print('Error transferring token: $error');
      throw Exception('Failed to transfer token');
    }
  }

  // Get all rooms
  Future<List<Room>> getAllRooms() async {
    try {
      final response = await _supabase
          .from('rooms')
          .select()
          .order('name');

      return (response as List).map((item) => Room.fromJson(item)).toList();
    } catch (error) {
      print('Error getting rooms: $error');
      throw Exception('Failed to get rooms');
    }
  }

  // Get stages for a specific room
  Future<List<Stage>> getStagesForRoom(int roomId) async {
    try {
      final response = await _supabase
          .from('stages')
          .select()
          .eq('room_id', roomId)
          .order('stage_number');

      return (response as List).map((item) => Stage.fromJson(item)).toList();
    } catch (error) {
      print('Error getting stages for room: $error');
      throw Exception('Failed to get stages for room');
    }
  }

  // Create staff assignment
  Future<void> createStaffAssignment(String staffId) async {
    try {
      print('Creating staff assignment for: $staffId');
      
      // Get the first available room and stage
      final rooms = await getAllRooms();
      if (rooms.isEmpty) {
        throw Exception('No rooms available');
      }

      final firstRoom = rooms.first;
      print('Using room: ${firstRoom.name} (ID: ${firstRoom.id})');
      
      final stages = await getStagesForRoom(firstRoom.id);
      if (stages.isEmpty) {
        throw Exception('No stages available for room ${firstRoom.name}');
      }

      final firstStage = stages.first;
      print('Using stage: ${firstStage.name} (ID: ${firstStage.id})');

      // Create new assignment
      await _supabase.from('staff_assignments').insert({
        'staff_id': staffId,
        'room_id': firstRoom.id,
        'stage_id': firstStage.id,
        'is_active': true,
        'created_at': DateTime.now().toIso8601String(),
      });

      print('Staff assignment created successfully');
    } catch (error) {
      print('Error creating staff assignment: $error');
      throw Exception('Failed to create staff assignment: $error');
    }
  }
}