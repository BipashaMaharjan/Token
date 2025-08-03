import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OtpScreen extends StatefulWidget {
  final String phone;
  const OtpScreen({super.key, required this.phone});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final TextEditingController otpController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final String phone = widget.phone;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 80),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Verify OTP',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0D47A1),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'OTP sent to $phone',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 40),

            TextField(
              controller: otpController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'Enter 6-digit OTP',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.verified),
              ),
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final otp = otpController.text.trim();

                  if (otp.length != 6 || !RegExp(r'^[0-9]+$').hasMatch(otp)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please enter a valid 6-digit OTP')),
                    );
                    return;
                  }

                  try {
                    // ignore: unused_local_variable
                    final response = await Supabase.instance.client.auth.verifyOTP(
                      type: OtpType.sms,
                      phone: phone,
                      token: otp,
                    );

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('OTP verified successfully')),
                    );

                    // TODO: Navigate to next screen
                    // Navigator.pushReplacement(context, MaterialPageRoute(
                    //   builder: (_) => CompleteProfileScreen(phone: phone),
                    // ));
                  } catch (error) {
                    print('OTP verification error: $error');
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Invalid OTP or verification failed')),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1976D2),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Verify'),
              ),
            ),
            const SizedBox(height: 20),

            Center(
              child: TextButton(
                onPressed: () async {
                  try {
                    await Supabase.instance.client.auth.signInWithOtp(
                      phone: phone,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('OTP resent')),
                    );
                  } catch (error) {
                    print('OTP resend error: $error');
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Failed to resend OTP')),
                    );
                  }
                },
                child: const Text(
                  'Resend OTP',
                  style: TextStyle(color: Color(0xFF0D47A1)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
