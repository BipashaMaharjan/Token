import 'package:flutter/material.dart';
import 'package:line_status/User/Features/service.dart';
import 'package:line_status/User/Features/show_token.dart';
import 'package:line_status/User/Features/token_booking.dart';
import 'package:line_status/User/Features/token_status.dart';
import 'package:line_status/models/token.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserDashboard extends StatefulWidget {
  const UserDashboard({super.key});

  @override
  State<UserDashboard> createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard> {
  final SupabaseService _supabaseService = SupabaseService();
  Token? userToken;
  List<Token> tokensAhead = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTokenAndQueue();
  }

  Future<void> _loadTokenAndQueue() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      // Fetch latest token
      final response = await Supabase.instance.client
          .from('tokens')
          .select()
          .eq('user_id', user.id)
          .order('booking_date', ascending: false)
          .limit(1)
          .single();

      final latestToken = Token.fromMap(response);

      // Fetch tokens ahead
final ahead = await _supabaseService.fetchTokensAhead(latestToken.id);

      setState(() {
        userToken = latestToken;
        tokensAhead = ahead;
        isLoading = false;
      });
    } catch (e) {
      print('Error loading token: $e');
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Token Dashboard'),
        backgroundColor: const Color(0xFF1976D2),
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Color(0xFF1976D2)),
              child: Text('Menu', style: TextStyle(color: Colors.white, fontSize: 24)),
            ),
            ListTile(
              leading: const Icon(Icons.add_box),
              title: const Text('Book Token'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TokenBookingScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.confirmation_number),
              title: const Text('Show Tokens'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ShowTokensScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text('Booking History'),
              onTap: () {
                Navigator.pushNamed(context, '/history');
              },
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Profile'),
              onTap: () {
                Navigator.pushNamed(context, '/profile');
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () {
                Navigator.pushReplacementNamed(context, '/');
              },
            ),
          ],
        ),
      ),
      body: Container(
        color: const Color(0xFFF0F4FF),
        padding: const EdgeInsets.all(20),
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Welcome to Line ko Status!',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0D47A1),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Manage your driving license token bookings easily.',
                    style: TextStyle(fontSize: 16, color: Colors.black87),
                  ),
                  const SizedBox(height: 30),

                  // 🔔 Live Token Status
                  if (userToken != null)
                    Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      margin: const EdgeInsets.only(bottom: 20),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Your Latest Token', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            Text('Token Number: ${userToken!.tokenNumber}', style: const TextStyle(fontSize: 16)),
                            Text('Service: ${userToken!.serviceName}', style: const TextStyle(fontSize: 16)),
                            Text('Status: ${userToken!.status}', style: TextStyle(
                              fontSize: 16,
                              color: userToken!.status == 'active' ? Colors.green : Colors.orange,
                            )),
                            Text('Date: ${userToken!.bookingDate.toLocal().toString().split(' ')[0]}', style: const TextStyle(fontSize: 16)),
                            const SizedBox(height: 10),
                            Text('Queue Position: ${tokensAhead.length + 1}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: Colors.red[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade300),
                      ),
                      child: Row(
                        children: const [
                          Icon(Icons.warning, color: Colors.red),
                          SizedBox(width: 10),
                          Expanded(child: Text('No token found. Please book one to get started.')),
                        ],
                      ),
                    ),

                  // 📦 Dashboard Cards
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _dashboardCard(
                        icon: Icons.add_box,
                        label: 'Book Token',
                        color: Colors.green,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const TokenBookingScreen()),
                          );
                        },
                      ),
                      _dashboardCard(
                        icon: Icons.confirmation_number,
                        label: 'Show Tokens',
                        color: Colors.orange,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const ShowTokensScreen()),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _dashboardCard(
                        icon: Icons.history,
                        label: 'History',
                        color: Colors.blue,
                        onTap: () {
                          Navigator.pushNamed(context, '/history');
                        },
                      ),
                      _dashboardCard(
                        icon: Icons.person,
                        label: 'Profile',
                        color: Colors.purple,
                        onTap: () {
                          Navigator.pushNamed(context, '/profile');
                        },
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  Widget _dashboardCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Container(
          width: 140,
          height: 140,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
