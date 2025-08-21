import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TokenStatusPage extends StatefulWidget {
  final String tokenId; // UUID from Supabase

  const TokenStatusPage({required this.tokenId, super.key});

  @override
  State<TokenStatusPage> createState() => _TokenStatusPageState();
}

class _TokenStatusPageState extends State<TokenStatusPage> {
  final supabase = Supabase.instance.client;
  Map<String, dynamic>? tokenData;
  RealtimeChannel? _channel;
  bool operationStarted = false;

  @override
  void initState() {
    super.initState();
    fetchTokenData();
    subscribeToTokenUpdates();
  }

  @override
  void dispose() {
    if (_channel != null) {
      supabase.removeChannel(_channel!);
    }
    super.dispose();
  }

  Future<void> fetchTokenData() async {
    final response = await supabase
        .from('tokens')
        .select()
        .eq('id', widget.tokenId)
        .single();

    setState(() {
      tokenData = response;
    });

    await checkOperationStarted(); // 👈 Check operation status after token fetch
  }

  Future<void> checkOperationStarted() async {
    final today = DateTime.now().toIso8601String().substring(0, 10); // YYYY-MM-DD
    final roomId = tokenData?['current_room_id'];

    if (roomId == null) return;

    final response = await supabase
        .from('operations')
        .select('started')
        .eq('room_id', roomId)
        .eq('date', today)
        .maybeSingle();

    setState(() {
      operationStarted = response?['started'] ?? false;
    });
  }

  void subscribeToTokenUpdates() {
    _channel = supabase.channel('token_updates');

    _channel!
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'tokens',
          callback: (payload) {
            fetchTokenData(); // Refresh on update
          },
        )
        .subscribe();
  }

  Future<void> updateStatus(String field) async {
    await supabase
        .from('tokens')
        .update({'status': field})
        .eq('id', widget.tokenId);

    await fetchTokenData(); // Refresh UI
  }

  bool shouldShowEstimatedTime(DateTime bookingDate) {
    final now = DateTime.now();
    final isToday = now.year == bookingDate.year &&
        now.month == bookingDate.month &&
        now.day == bookingDate.day;

    return isToday && operationStarted;
  }

  int calculateEstimatedTime(int currentServing, int userTokenNumber, {int avgTime = 5}) {
    final tokensAhead = userTokenNumber - currentServing;
    return tokensAhead > 0 ? tokensAhead * avgTime : 0;
  }

  @override
  Widget build(BuildContext context) {
    if (tokenData == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final int tokenNumber = tokenData!['token_number'] ?? 0;
    final int currentServing = tokenData!['current_serving'] ?? 0;
    final int position = tokenData!['position'] ?? 0;
    final DateTime bookingDate = DateTime.parse(tokenData!['booking_date']);

    final bool showTime = shouldShowEstimatedTime(bookingDate);
    final int estimatedTime = calculateEstimatedTime(currentServing, tokenNumber);

    return Scaffold(
      appBar: AppBar(title: const Text('Token Status')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text("Your Token Number: $tokenNumber", style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 8),
            Text("Current Serving: $currentServing", style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 8),
            Text("$position People In Waiting", style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 8),
            showTime
                ? Text("Estimated Wait: $estimatedTime MIN", style: const TextStyle(fontSize: 18))
                : const Text("Estimated time will be shown once today's operation starts",
                    style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic)),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: () => updateStatus('postponed'),
                  child: const Text('POSTPONE'),
                ),
                ElevatedButton(
                  onPressed: () => updateStatus('cancelled'),
                  child: const Text('CANCEL'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
