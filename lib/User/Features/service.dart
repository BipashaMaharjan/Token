import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:line_status/models/token.dart';

class SupabaseService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Token>> fetchTokensAhead(int userTokenId) async {
    // Get the user's token to find its position
    final userResponse = await _client
        .from('tokens')
        .select()
        .eq('id', userTokenId)
        .single();

    final userToken = Token.fromMap(userResponse);
    final userPosition = userToken.position; // assuming this field exists

    // Now fetch all tokens ahead of this one (lower position)
    final response = await _client
        .from('tokens')
        .select()
        .lt('position', userPosition) // ✅ only those ahead
        .order('position', ascending: true);

    return (response as List).map((data) => Token.fromMap(data)).toList();
  }

  Future<Token> fetchTokenById(int id) async {
    final response = await _client
        .from('tokens')
        .select()
        .eq('id', id)
        .single();

    return Token.fromMap(response);
  }
}
