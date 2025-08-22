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
                        _buildQueueInfo(Icons.people, 'Position in Queue', '${tokenData!['position'] ?? 'N/A'}'),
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
                
                const SizedBox(height: 20),
                
                // 🔄 Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          // TODO: Implement postpone functionality
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Postpone functionality coming soon')),
                          );
                        },
                        icon: const Icon(Icons.schedule),
                        label: const Text('Postpone'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: const BorderSide(color: Colors.orange),
                          foregroundColor: Colors.orange,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          // TODO: Implement cancel functionality
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Cancel functionality coming soon')),
                          );
                        },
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
