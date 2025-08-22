import 'package:flutter/material.dart';
import 'package:line_status/services/token_service.dart';
import 'package:line_status/User/Features/token_statuspage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TokenBookingScreen extends StatefulWidget {
  const TokenBookingScreen({super.key});

  @override
  State<TokenBookingScreen> createState() => _TokenBookingScreenState();
}

class _TokenBookingScreenState extends State<TokenBookingScreen> {
  final TokenService _tokenService = TokenService();

  String selectedService = 'License Renewal';
  DateTime selectedDate = DateTime.now();
  bool _isBooking = false;

  List<Map<String, dynamic>> availableServices = [];
  int? selectedServiceId;
  List<Map<String, dynamic>> availableRooms = [];
  int? selectedRoomId;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    try {
      final services = await _tokenService.getAvailableServices();
      setState(() {
        availableServices = services
            .map((s) => {'id': s['id'] as int, 'name': s['name'] as String})
            .toList();
        if (availableServices.isNotEmpty) {
          selectedServiceId = availableServices.first['id'] as int;
        }
      });
      if (selectedServiceId != null) {
        final rooms = await _tokenService.getRoomsForService(selectedServiceId!);
        setState(() {
          availableRooms = rooms.map((r) => {'id': r['id'] as int, 'name': r['name'] as String}).toList();
          if (availableRooms.isNotEmpty) {
            selectedRoomId = availableRooms.first['id'] as int;
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load services')),
      );
    }
  }

  Future<void> _bookToken() async {
    setState(() => _isBooking = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) throw Exception('Not authenticated');
      if (selectedServiceId == null || selectedRoomId == null) throw Exception('Select service/room');

      final token = await _tokenService.bookToken(user.id, selectedServiceId!, selectedRoomId!);

      // Get user profile data
      final userProfile = await Supabase.instance.client
          .from('users')
          .select('full_name, email')
          .eq('id', user.id)
          .single();

      // Get selected service and room names
      final selectedServiceName = availableServices
          .firstWhere((s) => s['id'] == selectedServiceId)['name'] as String;
      final selectedRoomName = availableRooms
          .firstWhere((r) => r['id'] == selectedRoomId)['name'] as String;

      // Use a local function to show the confirmation dialog
      void showConfirmationDialog() {
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green, size: 28),
                SizedBox(width: 8),
                Text('✅ Token Confirmed', style: TextStyle(color: Colors.green)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoRow('👤 Name', userProfile['full_name'] ?? 'N/A'),
                _buildInfoRow('📧 Email', userProfile['email'] ?? 'N/A'),
                _buildInfoRow('🏢 Service', selectedServiceName),
                _buildInfoRow('🚪 Room', selectedRoomName),
                _buildInfoRow('📅 Date', '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}'),
                _buildInfoRow('🔢 Token Number', '${token.tokenNumber}'),
                _buildInfoRow('⏰ Status', 'Waiting in Queue'),
                SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue.shade700, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Your token is now in the queue. Staff will call you when ready.',
                          style: TextStyle(
                            color: Colors.blue.shade700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                child: Text('Close'),
                onPressed: () => Navigator.pop(context),
              ),
              ElevatedButton.icon(
                icon: Icon(Icons.track_changes),
                label: Text('Track Status'),
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => TokenStatusPage(tokenId: token.id),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade600,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        );
      }
      
      showConfirmationDialog();
    } catch (error) {
      // Use a local function to show error message
      void showErrorMessage() {
        print('Booking failed: $error');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking failed. Please try again.')),
        );
      }
      
      showErrorMessage();
    }

    setState(() => _isBooking = false);
  }

  void _pickDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        title: const Text('Token Booking'),
        backgroundColor: const Color(0xFF1976D2),
      ),
      body: Padding(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select a service',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              value: selectedServiceId,
              items: availableServices
                  .map((s) => DropdownMenuItem<int>(
                        value: s['id'] as int,
                        child: Text(s['name'] as String),
                      ))
                  .toList(),
              onChanged: (value) async {
                setState(() {
                  selectedServiceId = value;
                  availableRooms = [];
                  selectedRoomId = null;
                });
                if (value != null) {
                  final rooms = await _tokenService.getRoomsForService(value);
                  if (!mounted) return;
                  setState(() {
                    availableRooms = rooms.map((r) => {'id': r['id'] as int, 'name': r['name'] as String}).toList();
                    if (availableRooms.isNotEmpty) selectedRoomId = availableRooms.first['id'] as int;
                  });
                }
              },
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.business_center),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Select a room',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              value: selectedRoomId,
              items: availableRooms
                  .map((r) => DropdownMenuItem<int>(
                        value: r['id'] as int,
                        child: Text(r['name'] as String),
                      ))
                  .toList(),
              onChanged: (value) {
                setState(() => selectedRoomId = value);
              },
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.meeting_room),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Choose a date',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: () => _pickDate(context),
              icon: const Icon(Icons.calendar_today),
              label: Text(
                  '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(255, 207, 210, 215),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: _isBooking
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _bookToken,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1976D2),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Book Token'),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
                fontSize: 13,
              ),
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
