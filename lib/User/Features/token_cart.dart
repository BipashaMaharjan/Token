import 'package:flutter/material.dart';
import 'package:line_status/models/token.dart';

class TokenCard extends StatelessWidget {
  final Token token;
  final bool isUserToken;

  const TokenCard({required this.token, required this.isUserToken, super.key});

  Color getStatusColor(String status) {
    switch (status) {
      case 'Completed':
        return Colors.green;
      case 'In Progress':
        return Colors.orange;
      case 'Waiting':
        return Colors.blue;
      case 'Halted':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Token #${token.id}",
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              "Status: ${token.status}",
              style: TextStyle(color: getStatusColor(token.status)),
            ),
            if (isUserToken)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text("👉 You are here", style: TextStyle(fontStyle: FontStyle.italic)),
              ),
          ],
        ),
      ),
    );
  }
}
