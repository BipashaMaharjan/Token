import 'package:flutter/material.dart';
import 'package:line_status/User/Features/login.dart';
import 'package:line_status/services/staff_service.dart';
import 'package:line_status/services/auth_service.dart';
import 'package:line_status/models/user.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CompleteProfileScreen extends StatefulWidget {
final String email;
const CompleteProfileScreen({super.key, required this.email});

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();
  String _selectedRole = 'user';
  final StaffService _staffService = StaffService();
  final AuthService _authService = AuthService(); // Added AuthService instance

  bool isLoading = false;

  Future<void> _completeProfile() async {
    final name = nameController.text.trim();
    final password = passwordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();

    if (name.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    if (password != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passwords do not match')),
      );
      return;
    }

    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password must be at least 6 characters')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;

      if (user == null) {
        throw Exception('No authenticated user found');
      }

      // Update user metadata with role
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(
          data: {
            'name': name,
            'phone': widget.email,
            'user_type': _selectedRole,
          },
          password: password,
        ),
      );

      // Also save user data to the database
      try {
        final appUser = AppUser(
          id: user.id,
          email: widget.email,
          fullName: name,
          phoneNumber: widget.email,
          userType: _selectedRole,
          createdAt: DateTime.now(),
        );
        await _authService.saveUserToDatabase(appUser);
        print('User data saved to database');
      } catch (error) {
        print('Failed to save user to database: $error');
        // Continue anyway - auth metadata is already saved
      }

      // If staff, create automatic assignment
      if (_selectedRole == 'staff') {
        try {
          // Show loading message for staff assignment
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Setting up staff dashboard...'),
                backgroundColor: Colors.blue,
                duration: Duration(seconds: 2),
              ),
            );
          }
          
          await _staffService.createStaffAssignment(user.id);
          print('Staff assignment created for user: ${user.id}');
        } catch (error) {
          print('Failed to create staff assignment: $error');
          // Continue anyway - assignment can be created later
        }
      }

      // Show success message and redirect to login for all users
      if (!mounted) return;
      
      String successMessage = _selectedRole == 'staff' 
          ? 'Staff account created successfully! 🎉\nPlease login to access your staff dashboard.'
          : 'User account created successfully! 🎉\nPlease login to start booking tokens.';
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            successMessage,
            style: const TextStyle(fontSize: 14),
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 5),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );

      // All users (including staff) go to login page first
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } catch (error) {
      print('Profile update error: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update profile: $error')),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 80),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Complete Your Profile',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0D47A1),
              ),
            ),
            const SizedBox(height: 30),

            TextField(
              controller: TextEditingController(text: widget.email),
              enabled: false,
              decoration: const InputDecoration(
                labelText: 'Verified Phone Number',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone_android),
              ),
            ),
            const SizedBox(height: 20),

            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 20),

            // Role selection
            const Text('Register as', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedRole,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.verified_user),
              ),
              items: const [
                DropdownMenuItem(value: 'user', child: Text('User')), 
                DropdownMenuItem(value: 'staff', child: Text('Staff')),
              ],
              onChanged: (v) => setState(() => _selectedRole = v ?? 'user'),
            ),
            const SizedBox(height: 20),

            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock),
              ),
            ),
            const SizedBox(height: 20),

            TextField(
              controller: confirmPasswordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Confirm Password',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isLoading ? null : _completeProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1976D2),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Create Account'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
