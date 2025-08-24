import 'package:flutter/material.dart';
import 'package:line_status/models/token.dart';
import 'package:line_status/models/stage.dart';
import 'package:line_status/models/room.dart';
import 'package:line_status/services/auth_service.dart';
import 'package:line_status/services/staff_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
  bool _operationStarted = false;

  @override
  void initState() {
    super.initState();
    _loadStaffAssignment();
    _setupTokenSubscription();
    _checkOperationStatus();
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

  Future<void> _checkOperationStatus() async {
    if (_currentRoom == null) return;
    
    try {
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final response = await Supabase.instance.client
          .from('operations')
          .select('*')
          .eq('room_id', _currentRoom!.id)
          .eq('date', today)
          .maybeSingle();

      setState(() {
        _operationStarted = response?['started'] ?? false;
      });
    } catch (e) {
      print('Error checking operation status: $e');
    }
  }

  Future<void> _startOperation() async {
    if (_currentRoom == null) return;
    
    setState(() => _isLoading = true);
    
    try {
      final today = DateTime.now().toIso8601String().substring(0, 10);
      
      // Check if operation record exists for today
      final existingOp = await Supabase.instance.client
          .from('operations')
          .select()
          .eq('room_id', _currentRoom!.id)
          .eq('date', today)
          .maybeSingle();
      
      if (existingOp == null) {
        // Create new operation record
        await Supabase.instance.client
            .from('operations')
            .insert({
              'room_id': _currentRoom!.id,
              'date': today,
              'started': true,
              'start_time': DateTime.now().toIso8601String(),
              'created_by': _staffId,
            });
      } else {
        // Update existing operation
        await Supabase.instance.client
            .from('operations')
            .update({
              'started': true,
              'start_time': DateTime.now().toIso8601String(),
              'updated_by': _staffId,
            })
            .eq('id', existingOp['id']);
      }
      
      setState(() {
        _operationStarted = true;
      });
      
      if (!mounted) return;
      
      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Operation started successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error starting operation: $e');
      if (!mounted) return;
      
      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to start operation: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
  
  Future<void> _stopOperation() async {
    if (_currentRoom == null || _staffId == null) return;
    
    setState(() => _isLoading = true);
    
    try {
      final today = DateTime.now().toIso8601String().substring(0, 10);
      
      // Update operation status
      await Supabase.instance.client
          .from('operations')
          .update({
            'started': false,
            'end_time': DateTime.now().toIso8601String(),
            'updated_by': _staffId,
          })
          .eq('room_id', _currentRoom!.id)
          .eq('date', today);
      
      if (!mounted) return;
      
      setState(() {
        _operationStarted = false;
      });
      
      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Operation stopped successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error stopping operation: $e');
      if (!mounted) return;
      
      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to stop operation: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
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
        _isLoading = false;
      });
    } catch (error) {
      print('Error loading tokens: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load tokens')),
      );
      setState(() => _isLoading = false);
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
        const SnackBar(
          content: Text('Token processed successfully'),
          backgroundColor: Colors.green,
        ),
      );

      // Refresh token list
      await _loadTokens();
    } catch (error) {
      print('Error processing token: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to process token: $error'),
          backgroundColor: Colors.red,
        ),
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
        const SnackBar(
          content: Text('Token rejected'),
          backgroundColor: Colors.orange,
        ),
      );

      // Refresh token list
      await _loadTokens();
    } catch (error) {
      print('Error rejecting token: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to reject token: $error'),
          backgroundColor: Colors.red,
        ),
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
        const SnackBar(
          content: Text('Token transferred successfully'),
          backgroundColor: Colors.blue,
        ),
      );

      // Refresh token list
      await _loadTokens();
    } catch (error) {
      print('Error transferring token: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to transfer token: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _currentRoom == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Staff Dashboard'),
          backgroundColor: const Color(0xFF1976D2),
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading staff assignment...'),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Staff Dashboard'),
          backgroundColor: const Color(0xFF1976D2),
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Colors.red.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  _errorMessage!,
                  style: const TextStyle(fontSize: 18),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _loadStaffAssignment,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff Dashboard'),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await _authService.signOut();
              if (!mounted) return;
              Navigator.pushReplacementNamed(context, '/');
            },
            tooltip: 'Logout',
          ),
        ],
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
          child: Column(
            children: [
              // 📊 Header Section with Stats
              Container(
                width: double.infinity,
                margin: const EdgeInsets.all(16),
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
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1976D2).withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.work,
                            color: Color(0xFF1976D2),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _currentRoom?.name ?? 'Unknown Room',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1976D2),
                                ),
                              ),
                              Text(
                                'Stage: ${_currentStage?.name ?? 'Unknown'}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _operationStarted ? Colors.green : Colors.orange,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _operationStarted ? 'ACTIVE' : 'INACTIVE',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            'Pending',
                            '${_pendingTokens.length}',
                            Icons.pending,
                            Colors.orange,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildStatCard(
                            'Completed',
                            '${_completedTokens.length}',
                            Icons.check_circle,
                            Colors.green,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildStatCard(
                            'Total',
                            '${_pendingTokens.length + _completedTokens.length}',
                            Icons.confirmation_number,
                            Colors.blue,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 🚀 Action Buttons
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isLoading ? null : () async {
                          if (_operationStarted) {
                            await _stopOperation();
                          } else {
                            await _startOperation();
                          }
                          // Refresh the operation status and tokens
                          await _checkOperationStatus();
                          await _loadTokens();
                        },
                        icon: _isLoading 
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(_operationStarted ? Icons.stop : Icons.play_arrow),
                        label: Text(_isLoading 
                          ? 'Processing...' 
                          : _operationStarted ? 'Stop Operation' : 'Start Operation'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _operationStarted ? Colors.red : Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _loadTokens,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Refresh'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: const BorderSide(color: Color(0xFF1976D2)),
                          foregroundColor: const Color(0xFF1976D2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 📋 Pending Tokens Section
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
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
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            Icon(Icons.pending, color: Colors.orange.shade600),
                            const SizedBox(width: 8),
                            Text(
                              'Pending Tokens (${_pendingTokens.length})',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: _pendingTokens.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.check_circle_outline,
                                      size: 64,
                                      color: Colors.grey.shade400,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'No pending tokens',
                                      style: TextStyle(
                                        fontSize: 18,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'All tokens have been processed!',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                itemCount: _pendingTokens.length,
                                itemBuilder: (context, index) {
                                  final token = _pendingTokens[index];
                                  return _buildTokenCard(token, index);
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTokenCard(Token token, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: Colors.blue.shade700,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Token #${token.tokenNumber}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Service: ${token.serviceName ?? 'Unknown'}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      if (token.createdAt != null)
                        Text(
                          'Created: ${_formatDateTime(token.createdAt!)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _transferToken(token),
                    icon: const Icon(Icons.swap_horiz, size: 18),
                    label: const Text('Transfer'),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.orange),
                      foregroundColor: Colors.orange,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _rejectToken(token),
                    icon: const Icon(Icons.cancel, size: 18),
                    label: const Text('Reject'),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      foregroundColor: Colors.red,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _processToken(token),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Process'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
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