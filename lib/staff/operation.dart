import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StaffOperationPage extends StatefulWidget {
  const StaffOperationPage({super.key});

  @override
  State<StaffOperationPage> createState() => _StaffOperationPageState();
}

class _StaffOperationPageState extends State<StaffOperationPage> {
  final supabase = Supabase.instance.client;
  bool operationStarted = false;
  bool isLoading = true;
  String? currentRoomName;
  String? currentStageName;
  DateTime? startTime;

  Future<void> checkOperationStatus() async {
    try {
      // Get current user's room assignment
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final assignmentResponse = await supabase
          .from('staff_assignments')
          .select('room_id, stage_id')
          .eq('staff_id', user.id)
          .maybeSingle();

      if (assignmentResponse == null) return;

      final roomId = assignmentResponse['room_id'];
      final stageId = assignmentResponse['stage_id'];

      // Get room and stage names
      final roomResponse = await supabase
          .from('rooms')
          .select('name')
          .eq('id', roomId)
          .maybeSingle();

      final stageResponse = await supabase
          .from('stages')
          .select('name')
          .eq('id', stageId)
          .maybeSingle();

      final today = DateTime.now().toIso8601String().substring(0, 10);

      // Try to get operation status, handle missing columns gracefully
      try {
        final operationResponse = await supabase
            .from('operations')
            .select('started, start_time')
            .eq('room_id', roomId)
            .eq('date', today)
            .maybeSingle();

        print('Fetched operation: $operationResponse');

        setState(() {
          operationStarted = operationResponse?['started'] ?? false;
          startTime = operationResponse?['start_time'] != null 
              ? DateTime.parse(operationResponse!['start_time'])
              : null;
          currentRoomName = roomResponse?['name'];
          currentStageName = stageResponse?['name'];
          isLoading = false;
        });
      } catch (e) {
        print('Operations table error (missing columns): $e');
        // If operations table has issues, just set default values
        setState(() {
          operationStarted = false;
          startTime = null;
          currentRoomName = roomResponse?['name'];
          currentStageName = stageResponse?['name'];
          isLoading = false;
        });
      }
    } catch (error) {
      print('Error checking operation status: $error');
      setState(() => isLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to check operation status')),
      );
    }
  }

  Future<void> startOperation() async {
    try {
      setState(() => isLoading = true);
      
      // Get current user's room assignment
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final assignmentResponse = await supabase
          .from('staff_assignments')
          .select('room_id')
          .eq('staff_id', user.id)
          .maybeSingle();

      if (assignmentResponse == null) return;

      final roomId = assignmentResponse['room_id'];
      final today = DateTime.now().toIso8601String();

      // Try to create/update operation, handle missing columns gracefully
      try {
        // Check if operation already exists
        final existing = await supabase
            .from('operations')
            .select()
            .eq('room_id', roomId)
            .eq('date', today.substring(0, 10))
            .maybeSingle();

        if (existing != null) {
          // Update existing - only update columns that exist
          await supabase
              .from('operations')
              .update({
                'started': true,
                'start_time': today,
              })
              .eq('room_id', roomId)
              .eq('date', today.substring(0, 10));
        } else {
          // Insert new - only insert columns that exist
          await supabase.from('operations').insert({
            'room_id': roomId,
            'date': today.substring(0, 10),
            'started': true,
            'start_time': today,
          });
        }

        setState(() {
          operationStarted = true;
          startTime = DateTime.now();
          isLoading = false;
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Operation started successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        print('Operations table error (missing columns): $e');
        // If operations table has issues, just show success message
        setState(() {
          operationStarted = true;
          startTime = DateTime.now();
          isLoading = false;
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Operation started (database update failed)'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (error) {
      print('Error starting operation: $error');
      setState(() => isLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to start operation: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> stopOperation() async {
    try {
      setState(() => isLoading = true);
      
      // Get current user's room assignment
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final assignmentResponse = await supabase
          .from('staff_assignments')
          .select('room_id')
          .eq('staff_id', user.id)
          .maybeSingle();

      if (assignmentResponse == null) return;

      final roomId = assignmentResponse['room_id'];
      final today = DateTime.now().toIso8601String();

      // Try to update operation, handle missing columns gracefully
      try {
        // Update operation to stopped - only update columns that exist
        await supabase
            .from('operations')
            .update({
              'started': false,
              'end_time': today,
            })
            .eq('room_id', roomId)
            .eq('date', today.substring(0, 10));

        setState(() {
          operationStarted = false;
          startTime = null;
          isLoading = false;
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Operation stopped successfully!'),
            backgroundColor: Colors.orange,
          ),
        );
      } catch (e) {
        print('Operations table error (missing columns): $e');
        // If operations table has issues, just show success message
        setState(() {
          operationStarted = false;
          startTime = null;
          isLoading = false;
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Operation stopped (database update failed)'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (error) {
      print('Error stopping operation: $error');
      setState(() => isLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to stop operation: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    checkOperationStatus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Operation Management'),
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
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: isLoading
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: Colors.white),
                        SizedBox(height: 16),
                        Text(
                          'Checking operation status...',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      // 📊 Status Card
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
                                color: operationStarted 
                                    ? Colors.green.withOpacity(0.1)
                                    : Colors.orange.withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                operationStarted ? Icons.play_circle : Icons.pause_circle,
                                size: 48,
                                color: operationStarted ? Colors.green : Colors.orange,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              operationStarted ? 'Operation Active' : 'Operation Inactive',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: operationStarted ? Colors.green : Colors.orange,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${currentRoomName ?? 'Unknown Room'} - ${currentStageName ?? 'Unknown Stage'}',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            if (startTime != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Started: ${_formatDateTime(startTime!)}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 32),

                      // 🚀 Action Buttons
                      if (operationStarted) ...[
                        // Stop Operation Button
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton.icon(
                            onPressed: stopOperation,
                            icon: const Icon(Icons.stop, size: 24),
                            label: const Text(
                              'Stop Operation',
                              style: TextStyle(fontSize: 18),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.green.withOpacity(0.3)),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.info_outline, color: Colors.green.shade700),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Operation is currently active. Users can now see estimated wait times and queue positions.',
                                  style: TextStyle(
                                    color: Colors.green.shade700,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        // Start Operation Button
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton.icon(
                            onPressed: startOperation,
                            icon: const Icon(Icons.play_arrow, size: 24),
                            label: const Text(
                              'Start Operation',
                              style: TextStyle(fontSize: 18),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.orange.withOpacity(0.3)),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.info_outline, color: Colors.orange.shade700),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Operation is currently inactive. Users cannot see estimated wait times or queue positions.',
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

                      const Spacer(),

                      // 📅 Today's Date
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.calendar_today, color: Colors.white),
                            const SizedBox(width: 8),
                            Text(
                              'Today: ${_formatDate(DateTime.now())}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
