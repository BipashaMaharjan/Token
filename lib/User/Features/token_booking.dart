import 'package:flutter/material.dart';
import 'package:line_status/User/Features/token_status.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TokenBookingScreen extends StatefulWidget {
  const TokenBookingScreen({super.key});

  @override
  State<TokenBookingScreen> createState() => _TokenBookingScreenState();
}

class _TokenBookingScreenState extends State<TokenBookingScreen> {
  String selectedService = 'License Renewal';
  DateTime selectedDate = DateTime.now();
  bool _isBooking = false;

  final List<String> services = [
    'License Renewal',
    // Add more services here as needed
  ];

  // ⛏ Auto-generate token number based on service + date
  Future<int> _generateTokenNumber(String service, DateTime date) async {
    try {
      final response = await Supabase.instance.client
          .from('tokens')
          .select()
          .eq('service_name', service)
          .eq('booking_date', date.toLocal().toString().split(' ')[0]);

      final data = response as List;
      return data.length + 1;
    } catch (error) {
      print('Token query error: $error');
      return 1;
    }
  }

  // 🎟 Token booking logic
  Future<void> _bookToken() async {
    setState(() => _isBooking = true);

    final tokenNumber =
        await _generateTokenNumber(selectedService, selectedDate);

    try {
      final response = await Supabase.instance.client
          .from('tokens')
          .insert({
            'service_name': selectedService,
            'booking_date': selectedDate.toLocal().toString().split(' ')[0],
            'token_number': tokenNumber,
            'status': 'booked',
          })
          .select(); // 👉 fetch inserted row

      final tokenId = response[0]['id']; // 👉 grab ID

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('✅ Token Confirmed'),
          content: Text(
            'Service: $selectedService\n'
            'Date: ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}\n'
            'Token Number: $tokenNumber',
          ),
          actions: [
            TextButton(
              child: const Text('Track Status'),
              onPressed: () {
                // Navigator.pop(context); // Close dialog
                // Navigator.push(
                //   context,
                //   MaterialPageRoute(
                //       builder: (_) => TokenStatusView(userTokenId: tokenId.toString()),
                //   ),
                // );
              },
            ),
          ],
        ),
      );
    } catch (error) {
      print('Booking failed: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking failed. Please try again.')),
      );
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
            DropdownButtonFormField<String>(
              value: selectedService,
              items: services.map((service) {
                return DropdownMenuItem(
                  value: service,
                  child: Text(service),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedService = value!;
                });
              },
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.business_center),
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
}
