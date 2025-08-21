import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Get current user
  AppUser? getCurrentUser() {
    final authUser = _supabase.auth.currentUser;
    if (authUser == null) return null;

    return AppUser(
      id: authUser.id,
      email: authUser.email ?? '',
      fullName: authUser.userMetadata?['name'] ?? '',
      phoneNumber: authUser.userMetadata?['phone'],
      userType: authUser.userMetadata?['user_type'] ?? 'user',
      createdAt: DateTime.parse(authUser.createdAt),
    );
  }

  // Get user data from database
  Future<AppUser?> getUserFromDatabase(String userId) async {
    try {
      print('Attempting to fetch user from database: $userId');
      
      final response = await _supabase
          .from('users')
          .select()
          .eq('id', userId)
          .single();

      print('Database response: $response');

      return AppUser(
        id: response['id'],
        email: response['email'] ?? '',
        fullName: response['full_name'] ?? '',
        phoneNumber: response['phone_number'],
        userType: response['user_type'] ?? 'user',
        createdAt: DateTime.parse(response['created_at'] ?? DateTime.now().toIso8601String()),
      );
    } catch (e) {
      print('Error getting user from database: $e');
      // If table doesn't exist, return null
      if (e.toString().contains('relation "public.users" does not exist')) {
        print('Users table does not exist. Please create it first.');
      }
      return null;
    }
  }

  // Check if user is logged in
  bool isLoggedIn() {
    return _supabase.auth.currentUser != null;
  }

  // Sign in with email and password
  Future<AuthResponse> signInWithPassword(String email, String password) async {
    return await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  // Sign up with email OTP
  Future<void> signUpWithOtp(String email) async {
    await _supabase.auth.signInWithOtp(
      email: email,
      shouldCreateUser: true,
    );
  }

  // Verify OTP
  Future<AuthResponse> verifyOtp(String email, String otp) async {
    return await _supabase.auth.verifyOTP(
      type: OtpType.email,
      email: email,
      token: otp,
    );
  }

  // Update user profile
  Future<UserResponse> updateUserProfile({
    required String fullName,
    String? phoneNumber,
    String? password,
    String userType = 'user',
  }) async {
    return await _supabase.auth.updateUser(
      UserAttributes(
        data: {
          'name': fullName,
          'phone': phoneNumber,
          'user_type': userType,
        },
        password: password,
      ),
    );
  }

  // Sign out
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  // Get user role
  Future<String> getUserRole() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return 'guest';

    try {
      final response = await _supabase
          .from('users')
          .select('user_type')
          .eq('id', user.id)
          .single();
      
      return response['user_type'] ?? 'user';
    } catch (e) {
      return user.userMetadata?['user_type'] ?? 'user';
    }
  }

  // Check if user is staff
  Future<bool> isStaff() async {
    final role = await getUserRole();
    return role == 'staff' || role == 'admin';
  }

  // Check if user is admin
  Future<bool> isAdmin() async {
    final role = await getUserRole();
    return role == 'admin';
  }

  // Create or update user in the users table
  Future<void> saveUserToDatabase(AppUser user) async {
    try {
      print('Saving user to database: ${user.id}, ${user.fullName}, ${user.email}');
      
      await _supabase.from('users').upsert({
        'id': user.id,
        'email': user.email,
        'full_name': user.fullName,
        'phone_number': user.phoneNumber,
        'user_type': user.userType,
        'created_at': user.createdAt.toIso8601String(),
      });
      
      print('User saved to database successfully');
    } catch (e) {
      print('Error saving user to database: $e');
      // If table doesn't exist, log it but don't throw
      if (e.toString().contains('relation "public.users" does not exist')) {
        print('Users table does not exist. Please create it first.');
      }
    }
  }
}