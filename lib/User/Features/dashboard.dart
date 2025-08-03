import 'package:flutter/material.dart';
import 'package:line_status/User/Features/show_token.dart';
import 'package:line_status/User/Features/token_booking.dart';

class UserDashboard extends StatelessWidget {
  const UserDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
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
            leading: Icon(Icons.add_box),
            title: Text('Book Token'), // ✅ Clear and accurate
            onTap: () {
              Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const TokenBookingScreen()),
                  );            },
          ),

            ListTile(
              leading: const Icon(Icons.confirmation_number),
              title: const Text('Show Tokens'),
              onTap: () {
 Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ShowTokensScreen()),
                  );              },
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
      body: const Center(
        child: Text(
          'Welcome to your dashboard!',
          style: TextStyle(fontSize: 20, color: Color(0xFF0D47A1)),
        ),
      ),
    );
  }
}
