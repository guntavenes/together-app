import 'package:supabase_flutter/supabase_flutter.dart';
import '../domain/models.dart';

abstract class CoupleRepository {
  Future<CoupleProfile> profile();
  Future<List<Memory>> memories();
  Future<List<CoupleEvent>> events();
  Future<void> addMemory(Memory memory);
  Future<void> addEvent(CoupleEvent event);
  Future<void> saveAnswer(String answer);
}

class DemoCoupleRepository implements CoupleRepository {
  final _memories = <Memory>[
    Memory(
      id: '1',
      title: 'Boğazda ilk günümüz',
      description: 'Uzun bir yürüyüş, kahve ve hiç bitmeyen sohbet.',
      date: DateTime(2024, 2, 14),
    ),
    Memory(
      id: '2',
      title: 'Kapadokya',
      description: 'Gün doğumunu balonlarla karşıladık.',
      date: DateTime(2025, 5, 18),
    ),
  ];
  final _events = <CoupleEvent>[
    CoupleEvent(
      id: '1',
      title: 'Yıldönümü yemeği',
      date: DateTime.now().add(const Duration(days: 12)),
      type: 'anniversary',
    ),
    CoupleEvent(
      id: '2',
      title: 'Birlikte sinema',
      date: DateTime.now().add(const Duration(days: 4)),
      type: 'date',
    ),
  ];
  @override
  Future<CoupleProfile> profile() async => CoupleProfile(
    userName: 'Deniz',
    partnerName: 'Ege',
    since: DateTime(2023, 8, 19),
  );
  @override
  Future<List<Memory>> memories() async => List.unmodifiable(_memories);
  @override
  Future<List<CoupleEvent>> events() async => List.unmodifiable(_events);
  @override
  Future<void> addMemory(Memory memory) async => _memories.insert(0, memory);
  @override
  Future<void> addEvent(CoupleEvent event) async => _events.add(event);
  @override
  Future<void> saveAnswer(String answer) async {}
}

class SupabaseCoupleRepository implements CoupleRepository {
  SupabaseCoupleRepository(this._client);
  final SupabaseClient _client;

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('authentication_required');
    return id;
  }

  Future<String> _coupleId() async {
    final result = await _client.rpc<Object?>('get_my_couple_context');
    if (result is! Map<String, dynamic> || result['couple_id'] is! String) {
      throw StateError('couple_not_found');
    }
    return result['couple_id'] as String;
  }

  @override
  Future<void> addEvent(CoupleEvent event) async {
    await _client.from('events').insert({
      'couple_id': await _coupleId(),
      'title': event.title,
      'kind': event.type,
      'starts_at': event.date.toUtc().toIso8601String(),
      'created_by': _userId,
    });
  }

  @override
  Future<void> addMemory(Memory memory) async {
    await _client.from('memories').insert({
      'couple_id': await _coupleId(),
      'title': memory.title,
      'description': memory.description,
      'happened_on': memory.date.toIso8601String().split('T').first,
      'created_by': _userId,
    });
  }

  @override
  Future<List<CoupleEvent>> events() async {
    final result = await _client.rpc<List<dynamic>>('get_my_events');
    final rows = result.cast<Map<String, dynamic>>();
    return rows
        .map(
          (row) => CoupleEvent(
            id: row['id'] as String,
            title: row['title'] as String,
            date: DateTime.parse(row['starts_at'] as String).toLocal(),
            type: row['kind'] as String,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<List<Memory>> memories() async {
    final result = await _client.rpc<List<dynamic>>('get_my_memories');
    final rows = result.cast<Map<String, dynamic>>();
    return rows
        .map(
          (row) => Memory(
            id: row['id'] as String,
            title: row['title'] as String,
            description: row['description'] as String,
            date: DateTime.parse(row['happened_on'] as String),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<CoupleProfile> profile() async {
    final result = await _client.rpc<Object?>('get_my_couple_profile');
    if (result is! Map<String, dynamic>) {
      throw StateError('couple_profile_not_found');
    }
    return CoupleProfile(
      userName: result['user_name'] as String,
      partnerName: result['partner_name'] as String,
      since: DateTime.parse(result['relationship_started_on'] as String),
    );
  }

  @override
  Future<void> saveAnswer(String answer) async {
    throw UnsupportedError('Daily questions will be connected next.');
  }
}
