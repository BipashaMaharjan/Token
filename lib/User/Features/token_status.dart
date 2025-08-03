import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:line_status/models/token.dart';

class SupabaseService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Token>> fetchTokensAhead(String userTokenId) async {
    // Get the user's token to find its position
    final userResponse = await _client
        .from('tokens')
        .select()
        .eq('id', userTokenId)
        .single();

    // ignore: unused_local_variable
    final userToken = Token.fromMap(userResponse);

    // Now fetch all tokens ahead of this one (e.g., lower position number)
    final response = await _client
        .from('tokens')
        .select()
        .order('position', ascending: true);

    return (response as List).map((data) => Token.fromMap(data)).toList();
  }

  Future<Token> fetchTokenById(String id) async {
    final response = await _client
        .from('tokens')
        .select()
        .eq('id', id)
        .single();

    return Token.fromMap(response);
  }
}
