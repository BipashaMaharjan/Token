import 'package:flutter/material.dart';
import 'package:line_status/models/token.dart';
import 'package:line_status/models/stage.dart';
import 'package:line_status/models/room.dart';
import 'package:line_status/services/auth_service.dart';
import 'package:line_status/services/staff_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:line_status/staff/operation.dart';

class StaffDashboard extends StatefulWidget {
  const StaffDashboard({super.key});

  @override
  State<StaffDashboard> createState() => _StaffDashboardState();
}

class _StaffDashboardState extends State<StaffDashboard> {
  final AuthService _authService = AuthService();
  final StaffService _staffService = StaffService();
  List<Token> _pendingTokens = [];
  List<Token> _completedTokens = [];
  Room? _currentRoom;
  Stage? _currentStage;
  bool _isLoading = true;
  String? _errorMessage;
  String? _staffId;

  @override
  void initState() {
    super.initState();
    _loadStaffAssignment();
    _setupTokenSubscription();
  }

  Future<void> _loadStaffAssignment() async {
    setState(() => _isLoading = true);
    try {
      final user = _authService.getCurrentUser();
      if (user == null) {
        throw Exception('User not authenticated');
      }
      
      _staffId = user.id;

      // Get staff assignment for the current user
      final assignmentData = await _staffService.getStaffAssignment(user.id);
      
      setState(() {
        _currentRoom = assignmentData['room'] as Room;
        _currentStage = assignmentData['stage'] as Stage;
        _errorMessage = null;
      });

      // Load tokens for this room and stage
      await _loadTokens();
    } catch (error) {
      print('Error loading staff assignment: $error');
      setState(() {
        _errorMessage = 'No assignment found. Please contact administrator.';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadTokens() async {
    if (_currentRoom == null || _currentStage == null || _staffId == null) return;

    try {
      // Get pending tokens for this room and stage
      final pendingTokens = await _staffService.getPendingTokens(
        _currentRoom!.id, 
        _currentStage!.id
      );

      // Get completed tokens (processed by this staff today)
      final completedTokens = await _staffService.getCompletedTokens(
        _currentRoom!.id, 
        _currentStage!.id
      );

      setState(() {
        _pendingTokens = pendingTokens;
        _completedTokens = completedTokens;
      });
    } catch (error) {
      print('Error loading tokens: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load tokens')),
      );
    }
  }

  void _setupTokenSubscription() {
    Supabase.instance.client
        .channel('public:tokens')
        .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'tokens',
            callback: (payload) {
              _loadTokens();
            })
        .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'tokens',
            callback: (payload) {
              _loadTokens();
            })
        .subscribe();
  }

  Future<void> _processToken(Token token) async {
    if (_currentStage == null || _staffId == null) return;

    setState(() => _isLoading = true);
    try {
      await _staffService.processToken(token, _currentStage!, _staffId!);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Token processed successfully')),
      );

      // Refresh token list
      await _loadTokens();
    } catch (error) {
      print('Error processing token: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to process token')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _rejectToken(Token token) async {
    if (_staffId == null) return;

    // Show dialog to get rejection reason
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => _RejectTokenDialog(),
    );

    if (reason == null || reason.isEmpty || !mounted) return;

    setState(() => _isLoading = true);
    try {
      await _staffService.rejectToken(token, reason, _staffId!);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Token rejected')),
      );

      // Refresh token list
      await _loadTokens();
    } catch (error) {
      print('Error rejecting token: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to reject token')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _transferToken(Token token) async {
    if (_staffId == null) return;

    // Show dialog to select target room and stage
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => _TransferTokenDialog(),
    );

    if (result == null) return;

    final targetRoomId = result['roomId'];
    final targetStageId = result['stageId'];

    if (targetRoomId == null || targetStageId == null) return;

    setState(() => _isLoading = true);
    try {
      await _staffService.transferToken(
        token, 
        int.parse(targetRoomId), 
        int.parse(targetStageId), 
        _staffId!
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Token transferred')),
      );

      // Refresh token list
      await _loadTokens();
    } catch (error) {
      print('Error transferring token: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to transfer token')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _signOut() async {
    try {
      await _authService.signOut();
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/login');
    } catch (error) {
      print('Sign out error: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to sign out')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Staff Dashboard')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_errorMessage!),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _signOut,
                child: const Text('Sign Out'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff Dashboard'),
        backgroundColor: const Color(0xFF1976D2),
        actions: [
          IconButton(onPressed: _signOut, icon: const Icon(Icons.logout)),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Assignment info
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.blue.shade50,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Room: ${_currentRoom?.name ?? 'Unknown'}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Stage: ${_currentStage?.name ?? 'Unknown'}',
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 12),
                if (_currentRoom != null)
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StaffOperationPage(roomId: _currentRoom!.id),
                        ),
                      );
                    },
                    icon: const Icon(Icons.play_circle_fill),
                    label: const Text("Start Today's Operation"),
                  ),
              ],
            ),
          ),

          // Pending tokens
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Pending Tokens (${_pendingTokens.length})',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: _pendingTokens.isEmpty
                ? const Center(child: Text('No pending tokens'))
                : ListView.builder(
                    itemCount: _pendingTokens.length,
                    itemBuilder: (context, index) {
                      final token = _pendingTokens[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        child: ListTile(
                          title: Text('Token #${token.tokenNumber}'),
                          subtitle: Text('Created: ${_formatDateTime(token.createdAt)}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.swap_horiz, color: Colors.orange),
                                onPressed: () => _transferToken(token),
                                tooltip: 'Transfer',
                              ),
                              IconButton(
                                icon: const Icon(Icons.cancel, color: Colors.red),
                                onPressed: () => _rejectToken(token),
                                tooltip: 'Reject',
                              ),
                              ElevatedButton(
                                onPressed: () => _processToken(token),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                ),
                                child: const Text('Process'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Completed tokens
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Recently Completed (${_completedTokens.length})',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: _completedTokens.isEmpty
                ? const Center(child: Text('No completed tokens'))
                : ListView.builder(
                    itemCount: _completedTokens.length,
                    itemBuilder: (context, index) {
                      final token = _completedTokens[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        color: Colors.grey.shade100,
                        child: ListTile(
                          title: Text('Token #${token.tokenNumber}'),
                          subtitle: Text(
                              'Completed: ${_formatDateTime(token.updatedAt)}'),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return 'Unknown';
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute}';
  }
}

class _RejectTokenDialog extends StatefulWidget {
  @override
  _RejectTokenDialogState createState() => _RejectTokenDialogState();
}

class _RejectTokenDialogState extends State<_RejectTokenDialog> {
  final TextEditingController _reasonController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reject Token'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Please provide a reason for rejection:'),
          const SizedBox(height: 16),
          TextField(
            controller: _reasonController,
            decoration: const InputDecoration(
              labelText: 'Reason',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final reason = _reasonController.text.trim();
            if (reason.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Please provide a reason')),
              );
              return;
            }
            if (!mounted) return;
            Navigator.pop(context, reason);
          },
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          child: const Text('Reject'),
        ),
      ],
    );
  }
}

class _TransferTokenDialog extends StatefulWidget {
  @override
  _TransferTokenDialogState createState() => _TransferTokenDialogState();
}

class _TransferTokenDialogState extends State<_TransferTokenDialog> {
  final StaffService _staffService = StaffService();
  List<Room> _rooms = [];
  List<Stage> _stages = [];
  int? _selectedRoomId;
  int? _selectedStageId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  Future<void> _loadRooms() async {
    try {
      final rooms = await _staffService.getAllRooms();
      setState(() {
        _rooms = rooms;
        _isLoading = false;
      });
    } catch (error) {
      print('Error loading rooms: $error');
      if (!mounted) return;
      Navigator.pop(context);
    }
  }

  Future<void> _loadStages(int roomId) async {
    setState(() => _isLoading = true);
    try {
      final stages = await _staffService.getStagesForRoom(roomId);
      setState(() {
        _stages = stages;
        _selectedStageId = stages.isNotEmpty ? stages.first.id : null;
        _isLoading = false;
      });
    } catch (error) {
      print('Error loading stages: $error');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Transfer Token'),
      content: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Select target room and stage:'),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  decoration: const InputDecoration(
                    labelText: 'Room',
                    border: OutlineInputBorder(),
                  ),
                  value: _selectedRoomId,
                  items: _rooms.map((room) {
                    return DropdownMenuItem<int>(
                      value: room.id,
                      child: Text(room.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedRoomId = value);
                      _loadStages(value);
                    }
                  },
                ),
                const SizedBox(height: 16),
                if (_selectedRoomId != null)
                  DropdownButtonFormField<int>(
                    decoration: const InputDecoration(
                      labelText: 'Stage',
                      border: OutlineInputBorder(),
                    ),
                    value: _selectedStageId,
                    items: _stages.map((stage) {
                      return DropdownMenuItem<int>(
                        value: stage.id,
                        child: Text(stage.name),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedStageId = value);
                      }
                    },
                  ),
              ],
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _selectedRoomId != null && _selectedStageId != null
              ? () {
                  if (!mounted) return;
                  Navigator.pop(context, {
                    'roomId': _selectedRoomId.toString(),
                    'stageId': _selectedStageId.toString(),
                  });
                }
              : null,
          child: const Text('Transfer'),
        ),
      ],
    );
  }
}