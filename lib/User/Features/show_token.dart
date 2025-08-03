import 'package:flutter/material.dart';

class ShowTokensScreen extends StatelessWidget {
  const ShowTokensScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Placeholder UI; you'll connect it to Supabase token data later
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        title: const Text('My Tokens'),
        backgroundColor: const Color(0xFF1976D2),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'Your booked tokens will appear here.',
              style: TextStyle(fontSize: 18),
            ),
            SizedBox(height: 20),
            // Later: fetch and display token cards here
            Center(
              child: Text(
                'No tokens found.',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
