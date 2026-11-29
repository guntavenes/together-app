import 'package:supabase_flutter/supabase_flutter.dart';

abstract class PairingRepository {
  Future<String> createInvite();
  Future<String> consumeInvite(String code);
  Future<bool> hasPartner();
}

class SupabasePairingRepository implements PairingRepository {
  SupabasePairingRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<String> createInvite() async {
    final result = await _client.rpc<Object?>('create_partner_invite');
    if (result is! String || result.isEmpty) {
      throw const FormatException('Invalid invite response.');
    }
    return result;
  }

  @override
  Future<String> consumeInvite(String code) async {
    final result = await _client.rpc<Object?>(
      'consume_partner_invite',
      params: {'raw_code': code.trim().toUpperCase()},
    );
    if (result is! String || result.isEmpty) {
      throw const FormatException('Invalid pairing response.');
    }
    return result;
  }

  @override
  Future<bool> hasPartner() async {
    if (_client.auth.currentUser == null) return false;
    final result = await _client.rpc<Object?>('get_my_couple_context');
    if (result is! Map<String, dynamic>) return false;
    return (result['member_count'] as num?)?.toInt() == 2;
  }
}
