import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StaffOperationPage extends StatefulWidget {
  final int roomId;

  const StaffOperationPage({required this.roomId, super.key});

  @override
  State<StaffOperationPage> createState() => _StaffOperationPageState();
}

class _StaffOperationPageState extends State<StaffOperationPage> {
  final supabase = Supabase.instance.client;
  bool operationStarted = false;
  bool isLoading = true;

  Future<void> checkOperationStatus() async {
    try {
      final today = DateTime.now().toIso8601String().substring(0, 10);

      final response = await supabase
          .from('operations')
          .select()
          .eq('room_id', widget.roomId)
          .eq('date', today)
          .maybeSingle();

      print('Fetched operation: $response');

      setState(() {
        operationStarted = response?['started'] ?? false;
        isLoading = false;
      });
    } catch (error) {
      print('Error checking operation status: $error');
      setState(() => isLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to check operation status')),
      );
    }
  }

  Future<void> startOperation() async {
    try {
      setState(() => isLoading = true);
      final today = DateTime.now().toIso8601String().substring(0, 10);

      // Check if operation already exists
      final existing = await supabase
          .from('operations')
          .select()
          .eq('room_id', widget.roomId)
          .eq('date', today)
          .maybeSingle();

      if (existing != null) {
        // Update existing
        await supabase
            .from('operations')
            .update({'started': true, 'start_time': DateTime.now().toIso8601String()})
            .eq('room_id', widget.roomId)
            .eq('date', today);
      } else {
        // Insert new
        await supabase.from('operations').insert({
          'room_id': widget.roomId,
          'date': today,
          'started': true,
          'start_time': DateTime.now().toIso8601String(),
        });
      }

      setState(() {
        operationStarted = true;
        isLoading = false;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Operation started for today')),
      );
    } catch (error) {
      print('Error starting operation: $error');
      setState(() => isLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to start operation')),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    checkOperationStatus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Staff Operation')),
      body: Center(
        child: isLoading
            ? const CircularProgressIndicator()
            : operationStarted
                ? const Text(
                    'Operation already started for today',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  )
                : ElevatedButton(
                    onPressed: startOperation,
                    child: const Text('Start Today\'s Operation'),
                  ),
      ),
    );
  }
}
