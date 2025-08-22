import 'package:flutter/material.dart';
import 'package:line_status/User/Features/service.dart';
import 'package:line_status/models/token.dart';

class TokenStatusView extends StatefulWidget {
  final int userTokenId;

  const TokenStatusView({super.key, required this.userTokenId});

  @override
  State<TokenStatusView> createState() => _TokenStatusViewState();
}

class _TokenStatusViewState extends State<TokenStatusView> {
  final SupabaseService _tokenService = SupabaseService();
  Token? userToken;
  int tokensAhead = 0;
  bool isLoading = true;

  bool shouldShowEstimatedTime(DateTime bookingDate, {int startHour = 10, int endHour = 17}) {
    final now = DateTime.now();
    final isSameDay = now.year == bookingDate.year &&
        now.month == bookingDate.month &&
        now.day == bookingDate.day;
    final isWithinHours = now.hour >= startHour && now.hour < endHour;
    return isSameDay && isWithinHours;
  }

  Widget statusBadge(String status) {
    Color color;
    switch (status.toLowerCase()) {
      case 'waiting':
        color = Colors.orange;
        break;
      case 'working':
        color = Colors.blue;
        break;
      case 'done':
        color = Colors.green;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(51), // 0.2 * 255 = 51
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(color: color, fontWeight: FontWeight.bold),
      ),
    );
  }

  Future<void> _loadToken() async {
    setState(() => isLoading = true);
    try {
      final token = await _tokenService.fetchTokenById(widget.userTokenId);
      final ahead = await _tokenService.fetchTokensAhead(widget.userTokenId);
      
      if (!mounted) return;
      setState(() {
        userToken = token;
        tokensAhead = ahead.length;
        isLoading = false;
      });
    } catch (e) {
      // Use a local function to show error message
      void showErrorMessage() {
        print('Error fetching token: $e');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load token status')),
        );
      }
      
      showErrorMessage();
      if (!mounted) return;
      setState(() => isLoading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _loadToken();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Token Status'),
        backgroundColor: const Color(0xFF1976D2),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : userToken == null
              ? const Center(child: Text('Token not found'))
              : Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Service: ${userToken!.serviceName}',
                          style: const TextStyle(fontSize: 18)),
                      const SizedBox(height: 10),
                      Text('Token Number: ${userToken!.tokenNumber}',
                          style: const TextStyle(fontSize: 18)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Text('Status: ', style: TextStyle(fontSize: 18)),
                          statusBadge(userToken!.status),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text('Position in Queue: ${userToken!.position}',
                          style: const TextStyle(fontSize: 18)),
                      const SizedBox(height: 10),
                      Text('Tokens Ahead: $tokensAhead',
                          style: const TextStyle(fontSize: 18)),
                      const SizedBox(height: 10),
                      shouldShowEstimatedTime(userToken!.bookingDate ?? DateTime.now())
                          ? Text('Estimated Wait: ${userToken!.estimatedTime} minutes',
                              style: const TextStyle(fontSize: 18))
                          : const Text(
                              'Estimated time will be available on your booking day during service hours',
                              style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic)),
                      const SizedBox(height: 30),
                      ElevatedButton.icon(
                        onPressed: _loadToken,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Refresh Status'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1976D2),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
