import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TokenStatusPage extends StatefulWidget {
  final String tokenId;

  const TokenStatusPage({required this.tokenId, super.key});

  @override
  State<TokenStatusPage> createState() => _TokenStatusPageState();
}

class _TokenStatusPageState extends State<TokenStatusPage> {
  final supabase = Supabase.instance.client;
  Map<String, dynamic>? tokenData;
  Map<String, dynamic>? serviceData;
  Map<String, dynamic>? roomData;
  Map<String, dynamic>? stageData;
  RealtimeChannel? _channel;
  bool operationStarted = false;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchTokenData();
    subscribeToTokenUpdates();
  }

  @override
  void dispose() {
    if (_channel != null) {
      supabase.removeChannel(_channel!);
    }
    super.dispose();
  }

  Future<void> fetchTokenData() async {
    try {
      setState(() => isLoading = true);
      
      // Fetch token data
      final tokenResponse = await supabase
          .from('tokens')
          .select()
          .eq('id', widget.tokenId)
          .single();

      // Fetch related data
      final serviceResponse = await supabase
          .from('services')
          .select()
          .eq('id', tokenResponse['service_id'])
          .maybeSingle();

      final roomResponse = await supabase
          .from('rooms')
          .select()
          .eq('id', tokenResponse['current_room_id'])
          .maybeSingle();

      final stageResponse = await supabase
          .from('stages')
          .select()
          .eq('id', tokenResponse['current_stage_id'])
          .maybeSingle();

      setState(() {
        tokenData = tokenResponse;
        serviceData = serviceResponse;
        roomData = roomResponse;
        stageData = stageResponse;
      });

      await checkOperationStarted();
    } catch (e) {
      print('Error fetching token data: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> checkOperationStarted() async {
    try {
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final roomId = tokenData?['current_room_id'];

      if (roomId == null) return;

      final response = await supabase
          .from('operations')
          .select('started')
          .eq('room_id', roomId)
          .eq('date', today)
          .maybeSingle();

      setState(() {
        operationStarted = response?['started'] ?? false;
      });
    } catch (e) {
      print('Error checking operation: $e');
    }
  }

  void subscribeToTokenUpdates() {
    _channel = supabase.channel('token_updates');
    _channel!
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'tokens',
          callback: (payload) {
            fetchTokenData();
          },
        )
        .subscribe();
  }

  String _getStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'waiting':
        return 'In Queue';
      case 'processing':
        return 'Currently Serving';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      case 'postponed':
        return 'Postponed';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'waiting':
        return Colors.orange;
      case 'processing':
        return Colors.blue;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      case 'postponed':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  // Calculate current position in queue
  Future<int> getCurrentPosition() async {
    try {
      final int? roomId = tokenData?['current_room_id'];
      final int? stageId = tokenData?['current_stage_id'];
      final int tokenNumber = tokenData?['token_number'] ?? 0;

      if (roomId == null || stageId == null) return 0;

      // Count tokens ahead in the same room/stage with status 'waiting'
      final response = await supabase
          .from('tokens')
          .select('token_number')
          .eq('current_room_id', roomId)
          .eq('current_stage_id', stageId)
          .eq('status', 'waiting')
          .lt('token_number', tokenNumber);

      return (response as List).length;
    } catch (e) {
      print('Error calculating position: $e');
      return 0;
    }
  }

  // Postpone token functionality
  Future<void> postponeToken() async {
    try {
      // Show confirmation dialog
      final bool? confirm = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: Row(
              children: [
                Icon(Icons.schedule, color: Colors.orange),
                const SizedBox(width: 8),
                const Text('Postpone Token'),
              ],
            ),
            content: const Text(
              'Are you sure you want to postpone this token? '
              'It will be moved to the end of the queue.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Postpone'),
              ),
            ],
          );
        },
      );

      if (confirm != true) return;

      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      try {
        // Get the current room and stage
        final int? roomId = tokenData!['current_room_id'];
        final int? stageId = tokenData!['current_stage_id'];

        if (roomId != null && stageId != null) {
          // Find the last position in the queue for this room/stage
          final lastTokenResponse = await supabase
              .from('tokens')
              .select('position')
              .eq('current_room_id', roomId)
              .eq('current_stage_id', stageId)
              .eq('status', 'waiting')
              .order('position', ascending: false)
              .limit(1)
              .maybeSingle();

          final int newPosition = (lastTokenResponse?['position'] ?? 0) + 1;

          // Update token status and position (only if position column exists)
          try {
            await supabase
                .from('tokens')
                .update({
                  'status': 'waiting', // Keep as waiting but at end of queue
                  'position': newPosition,
                })
                .eq('id', widget.tokenId);
          } catch (positionError) {
            // If position column doesn't exist, just update status
            print('Position column not available, updating status only: $positionError');
            await supabase
                .from('tokens')
                .update({
                  'status': 'waiting',
                })
                .eq('id', widget.tokenId);
          }
        } else {
          // If no room/stage info, just update status
          await supabase
              .from('tokens')
              .update({
                'status': 'postponed',
                // Remove updated_at if column doesn't exist
                // 'updated_at': DateTime.now().toIso8601String(),
              })
              .eq('id', widget.tokenId);
        }

        // Try to record in token history (optional)
        try {
          await supabase.from('token_history').insert({
            'token_id': widget.tokenId,
            'action': 'postpone',
            'from_status': tokenData!['status'],
            'to_status': 'waiting',
            'performed_by': supabase.auth.currentUser?.id,
            'timestamp': DateTime.now().toIso8601String(),
          });
        } catch (historyError) {
          print('Warning: Could not record token history: $historyError');
          // Continue even if history recording fails
        }

        // Close loading dialog
        Navigator.of(context).pop();

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Token postponed successfully! It has been moved to the end of the queue.'),
            backgroundColor: Colors.orange.shade700,
            action: SnackBarAction(
              label: 'OK',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );

        // Refresh token data
        await fetchTokenData();

      } catch (dbError) {
        // Close loading dialog
        Navigator.of(context).pop();
        
        // Show specific database error
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Database error: $dbError'),
            backgroundColor: Colors.red.shade700,
            action: SnackBarAction(
              label: 'OK',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );
      }

    } catch (e) {
      // Close loading dialog if open
      if (Navigator.canPop(context)) {
        Navigator.of(context).pop();
      }
      
      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error postponing token: $e'),
          backgroundColor: Colors.red.shade700,
          action: SnackBarAction(
            label: 'OK',
            textColor: Colors.white,
            onPressed: () {},
          ),
        ),
      );
    }
  }

  // Cancel token functionality
  Future<void> cancelToken() async {
    try {
      // Show confirmation dialog
      final bool? confirm = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: Row(
              children: [
                Icon(Icons.cancel, color: Colors.red),
                const SizedBox(width: 8),
                const Text('Cancel Token'),
              ],
            ),
            content: const Text(
              'Are you sure you want to cancel this token? '
              'This action cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Keep Token'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Cancel Token'),
              ),
            ],
          );
        },
      );

      if (confirm != true) return;

      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      try {
        // Update token status to cancelled
        await supabase
            .from('tokens')
            .update({
              'status': 'cancelled',
              // Remove updated_at if column doesn't exist
              // 'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', widget.tokenId);

        // Try to record in token history (optional)
        try {
          await supabase.from('token_history').insert({
            'token_id': widget.tokenId,
            'action': 'cancel',
            'from_status': tokenData!['status'],
            'to_status': 'cancelled',
            'performed_by': supabase.auth.currentUser?.id,
            'timestamp': DateTime.now().toIso8601String(),
          });
        } catch (historyError) {
          print('Warning: Could not record token history: $historyError');
          // Continue even if history recording fails
        }

        // Close loading dialog
        Navigator.of(context).pop();

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Token cancelled successfully!'),
            backgroundColor: Colors.red.shade700,
            action: SnackBarAction(
              label: 'OK',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );

        // Refresh token data
        await fetchTokenData();

      } catch (dbError) {
        // Close loading dialog
        Navigator.of(context).pop();
        
        // Show specific database error
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Database error: $dbError'),
            backgroundColor: Colors.red.shade700,
            action: SnackBarAction(
              label: 'OK',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );
      }

    } catch (e) {
      // Close loading dialog if open
      if (Navigator.canPop(context)) {
        Navigator.of(context).pop();
      }
      
      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error cancelling token: $e'),
          backgroundColor: Colors.red.shade700,
          action: SnackBarAction(
            label: 'OK',
            textColor: Colors.white,
            onPressed: () {},
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Token Status'),
          backgroundColor: const Color(0xFF1976D2),
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading token status...'),
            ],
          ),
        ),
      );
    }

    if (tokenData == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Token Status'),
          backgroundColor: const Color(0xFF1976D2),
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Text('Token not found'),
        ),
      );
    }

    final int tokenNumber = tokenData!['token_number'] ?? 0;
    final String status = tokenData!['status'] ?? 'waiting';
    final String serviceName = serviceData?['name'] ?? 'Unknown Service';
    final String roomName = roomData?['name'] ?? 'Unknown Room';
    final String stageName = stageData?['name'] ?? 'Unknown Stage';
    final String? bookingDate = tokenData!['booking_date'];
    final DateTime? createdAt = tokenData!['created_at'] != null 
        ? DateTime.parse(tokenData!['created_at']) 
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Token Status'),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1976D2), Color(0xFFF0F4FF)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // 🎫 Token Number Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1976D2).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.confirmation_number,
                          size: 48,
                          color: Color(0xFF1976D2),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Token #$tokenNumber',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1976D2),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: _getStatusColor(status).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _getStatusColor(status),
                            width: 2,
                          ),
                        ),
                        child: Text(
                          _getStatusText(status).toUpperCase(),
                          style: TextStyle(
                            color: _getStatusColor(status),
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 20),
                
                // 📋 Service Details Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Service Details',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1976D2),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildInfoRow(Icons.build, 'Service', serviceName),
                      const SizedBox(height: 8),
                      _buildInfoRow(Icons.room, 'Current Room', roomName),
                      const SizedBox(height: 8),
                      _buildInfoRow(Icons.timeline, 'Current Stage', stageName),
                      if (bookingDate != null) ...[
                        const SizedBox(height: 8),
                        _buildInfoRow(Icons.calendar_today, 'Booking Date', 
                            DateTime.parse(bookingDate).toString().split(' ')[0]),
                      ],
                      if (createdAt != null) ...[
                        const SizedBox(height: 8),
                        _buildInfoRow(Icons.access_time, 'Created At', 
                            '${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}'),
                      ],
                    ],
                  ),
                ),
                
                const SizedBox(height: 20),
                
                // ⏰ Queue Information Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Queue Information',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1976D2),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (operationStarted) ...[
                        FutureBuilder<int>(
                          future: getCurrentPosition(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return _buildQueueInfo(Icons.people, 'Position in Queue', 'Calculating...');
                            }
                            final position = snapshot.data ?? 0;
                            return _buildQueueInfo(Icons.people, 'Position in Queue', '${position + 1}');
                          },
                        ),
                        const SizedBox(height: 8),
                        _buildQueueInfo(Icons.timer, 'Estimated Wait', '${tokenData!['estimated_time'] ?? 'N/A'} minutes'),
                      ] else ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.orange),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.info_outline, color: Colors.orange.shade700),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Operation has not started yet. Estimated time will be shown once staff begins processing tokens.',
                                  style: TextStyle(
                                    color: Colors.orange.shade700,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                
                // 🔄 Action Buttons
                if (status == 'waiting' || status == 'processing') ...[
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: status == 'waiting' ? postponeToken : null,
                          icon: const Icon(Icons.schedule),
                          label: Text(status == 'waiting' ? 'Postpone' : 'Cannot Postpone'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            side: BorderSide(
                              color: status == 'waiting' ? Colors.orange : Colors.grey,
                            ),
                            foregroundColor: status == 'waiting' ? Colors.orange : Colors.grey,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: cancelToken,
                          icon: const Icon(Icons.cancel),
                          label: const Text('Cancel'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else if (status == 'postponed') ...[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.orange),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.orange.shade700),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'This token has been postponed and moved to the end of the queue.',
                            style: TextStyle(
                              color: Colors.orange.shade700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (status == 'cancelled') ...[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.red.shade700),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'This token has been cancelled and is no longer active.',
                            style: TextStyle(
                              color: Colors.red.shade700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.grey.shade600, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQueueInfo(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.blue.shade600, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
