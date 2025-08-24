import 'package:flutter/material.dart';
import 'package:line_status/models/service.dart';
import 'package:line_status/models/room.dart';
import 'package:line_status/services/token_service.dart';
import 'package:line_status/services/auth_service.dart';
import 'package:line_status/User/Features/token_details_screen.dart';

class BookTokenScreen extends StatefulWidget {
  const BookTokenScreen({super.key});

  @override
  State<BookTokenScreen> createState() => _BookTokenScreenState();
}

class _BookTokenScreenState extends State<BookTokenScreen> {
  final TokenService _tokenService = TokenService();
  final AuthService _authService = AuthService();
  
  List<Map<String, dynamic>> _services = [];
  List<Map<String, dynamic>> _rooms = [];
  
  Map<String, dynamic>? _selectedService;
  Map<String, dynamic>? _selectedRoom;
  
  bool _isLoading = true;
  bool _isBooking = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  Future<void> _testDatabaseConnection() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _tokenService.testDatabaseConnection();
      setState(() {
        _errorMessage = result 
            ? '✅ Database connection test passed!'
            : '❌ Database connection test failed. Check console for details.';
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error testing database: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadServices() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final services = await _tokenService.getAvailableServices();
      setState(() {
        _services = services;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load services: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadRooms() async {
    if (_selectedService == null) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _selectedRoom = null;
    });

    try {
      final rooms = await _tokenService.getRoomsForService(_selectedService!['id']);
      setState(() {
        _rooms = rooms;
        _isLoading = false;
        if (rooms.isNotEmpty) {
          _selectedRoom = rooms.first;
        }
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load rooms: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _bookToken() async {
    if (_selectedService == null || _selectedRoom == null) {
      setState(() {
        _errorMessage = 'Please select a service and room';
      });
      return;
    }

    final user = _authService.getCurrentUser();
    if (user == null) {
      setState(() {
        _errorMessage = 'You must be logged in to book a token';
      });
      return;
    }

    setState(() {
      _isBooking = true;
      _errorMessage = null;
    });

    try {
      final token = await _tokenService.bookToken(
        user.id,
        _selectedService!['id'],
        _selectedRoom!['id'],
      );

      setState(() {
        _isBooking = false;
      });

      // Navigate to token details screen
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TokenDetailsScreen(tokenId: token.id),
        ),
      );
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to book token: $e';
        _isBooking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Book a Token'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_errorMessage != null)
                    Container(
                      padding: const EdgeInsets.all(8.0),
                      margin: const EdgeInsets.only(bottom: 16.0),
                      decoration: BoxDecoration(
                        color: Colors.red.shade100,
                        borderRadius: BorderRadius.circular(8.0),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(color: Colors.red.shade900),
                      ),
                    ),
                  const Text(
                    'Select a Service',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (_services.isEmpty)
                    const Text('No services available')
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(8.0),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<Map<String, dynamic>>(
                          isExpanded: true,
                          value: _selectedService,
                          hint: const Text('Select a service'),
                          items: _services.map((Map<String, dynamic> service) {
                            return DropdownMenuItem<Map<String, dynamic>>(
                              value: service,
                              child: Text(service['name']),
                            );
                          }).toList(),
                          onChanged: (Map<String, dynamic>? newValue) {
                            setState(() {
                              _selectedService = newValue;
                            });
                            _loadRooms();
                          },
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),
                  if (_selectedService != null) ...[                    
                    const Text(
                      'Select a Room',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    if (_rooms.isEmpty)
                      const Text('No rooms available for this service')
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12.0),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<Map<String, dynamic>>(
                            isExpanded: true,
                            value: _selectedRoom,
                            hint: const Text('Select a room'),
                            items: _rooms.map((Map<String, dynamic> room) {
                              return DropdownMenuItem<Map<String, dynamic>>(
                                value: room,
                                child: Text(room['name']),
                              );
                            }).toList(),
                            onChanged: (Map<String, dynamic>? newValue) {
                              setState(() {
                                _selectedRoom = newValue;
                              });
                            },
                          ),
                        ),
                      ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: _isBooking ? null : _bookToken,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16.0),
                      ),
                      child: _isBooking
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text(
                              'Book Token',
                              style: TextStyle(fontSize: 16),
                            ),
                    ),
                    const SizedBox(height: 16),
                    // Debug button - can be removed in production
                    OutlinedButton(
                      onPressed: _testDatabaseConnection,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12.0),
                      ),
                      child: const Text('Test Database Connection', style: TextStyle(fontSize: 14)),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}