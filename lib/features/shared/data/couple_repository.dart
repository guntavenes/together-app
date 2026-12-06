import 'package:supabase_flutter/supabase_flutter.dart';
import '../domain/models.dart';

abstract class CoupleRepository {
  Future<CoupleProfile> profile();
  Future<List<Memory>> memories();
  Future<List<CoupleEvent>> events();
  Future<void> addMemory(Memory memory);
  Future<void> addEvent(CoupleEvent event);
  Future<void> toggleMemoryVote(String memoryId);
  Future<void> saveAnswer(String answer);
  Future<void> sendPartnerSignal(String kind);
  Future<List<PartnerSignal>> partnerSignals();
  Future<void> markPartnerSignalsRead();
  Stream<void> watchPartnerSignals();
  Future<StreakStatus> recordDailyCheckin(DateTime localDate);
  Future<void> createFutureMessage(String message, DateTime unlockAt);
  Future<List<FutureMessage>> futureMessages();
  Future<String> openFutureMessage(String id);
}

class DemoCoupleRepository implements CoupleRepository {
  final _signals = <PartnerSignal>[
    PartnerSignal(
      id: 'signal-1',
      kind: 'thinking',
      senderName: 'Ege',
      createdAt: DateTime.now().subtract(const Duration(minutes: 8)),
      isRead: false,
    ),
  ];
  final _memories = <Memory>[
    Memory(
      id: '1',
      title: 'Boğazda ilk günümüz',
      description: 'Uzun bir yürüyüş, kahve ve hiç bitmeyen sohbet.',
      date: DateTime(2024, 2, 14),
      latitude: 41.0422,
      longitude: 29.0083,
      placeName: 'Ortaköy Sahili',
      tag: 'İlk sarıldığımız yer',
      rating: 10,
    ),
    Memory(
      id: '2',
      title: 'Kapadokya',
      description: 'Gün doğumunu balonlarla karşıladık.',
      date: DateTime(2025, 5, 18),
      latitude: 38.6431,
      longitude: 34.8289,
      placeName: 'Göreme',
      tag: 'Unutulmaz gün doğumu',
      rating: 9,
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
  @override
  Future<void> toggleMemoryVote(String memoryId) async {
    final index = _memories.indexWhere((memory) => memory.id == memoryId);
    if (index < 0) return;
    final memory = _memories[index];
    _memories[index] = memory.copyWith(
      votedByMe: !memory.votedByMe,
      voteCount: memory.voteCount + (memory.votedByMe ? -1 : 1),
    );
  }

  @override
  Future<void> sendPartnerSignal(String kind) async {}
  @override
  Future<List<PartnerSignal>> partnerSignals() async =>
      List.unmodifiable(_signals);
  @override
  Future<void> markPartnerSignalsRead() async {
    for (var i = 0; i < _signals.length; i++) {
      final item = _signals[i];
      _signals[i] = PartnerSignal(
        id: item.id,
        kind: item.kind,
        senderName: item.senderName,
        createdAt: item.createdAt,
        isRead: true,
      );
    }
  }

  @override
  Stream<void> watchPartnerSignals() => const Stream<void>.empty();
  @override
  Future<StreakStatus> recordDailyCheckin(DateTime localDate) async =>
      const StreakStatus(
        currentStreak: 7,
        longestStreak: 12,
        checkedInToday: true,
      );
  @override
  Future<void> createFutureMessage(String message, DateTime unlockAt) async {}
  @override
  Future<List<FutureMessage>> futureMessages() async => [
    FutureMessage(
      id: 'future-1',
      senderName: 'Ege',
      unlockAt: DateTime.now().add(const Duration(days: 2)),
      isUnlocked: false,
      isOpened: false,
    ),
  ];
  @override
  Future<String> openFutureMessage(String id) async => 'İyi ki varsın.';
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
    await _client.rpc<Object?>(
      'add_my_event',
      params: {
        'p_title': event.title,
        'p_kind': event.type,
        'p_starts_at': event.date.toUtc().toIso8601String(),
      },
    );
  }

  @override
  Future<void> addMemory(Memory memory) async {
    if (memory.hasLocation) {
      String? photoPath;
      if (memory.photoBytes != null) {
        final coupleId = await _coupleId();
        photoPath =
            '$coupleId/${_userId}_${DateTime.now().microsecondsSinceEpoch}.jpg';
        await _client.storage
            .from('couple-media')
            .uploadBinary(
              photoPath,
              memory.photoBytes!,
              fileOptions: const FileOptions(contentType: 'image/jpeg'),
            );
      }
      try {
        await _client.rpc<Object?>(
          'add_my_map_memory',
          params: {
            'p_place_name': memory.placeName ?? memory.title,
            'p_tag': memory.tag ?? memory.title,
            'p_note': memory.description,
            'p_rating': memory.rating ?? 5,
            'p_latitude': memory.latitude,
            'p_longitude': memory.longitude,
            'p_happened_on': memory.date.toIso8601String().split('T').first,
            'p_photo_path': photoPath,
          },
        );
      } catch (_) {
        if (photoPath != null) {
          await _client.storage.from('couple-media').remove([photoPath]);
        }
        rethrow;
      }
      return;
    }
    final happenedOn = memory.date.toIso8601String().split('T').first;
    try {
      await _client.rpc<Object?>(
        'add_my_memory',
        params: {
          'p_title': memory.title,
          'p_description': memory.description,
          'p_happened_on': happenedOn,
        },
      );
    } on PostgrestException catch (error) {
      // Supabase can briefly keep an old API schema after a new RPC migration.
      // The existing table policy still securely limits this insert to the
      // signed-in user's own couple.
      if (error.code != 'PGRST202') rethrow;
      await _client.from('memories').insert({
        'couple_id': await _coupleId(),
        'title': memory.title,
        'description': memory.description,
        'happened_on': happenedOn,
        'created_by': _userId,
      });
    }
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
    final memories = <Memory>[];
    for (final row in rows) {
      final photoPath = row['photo_path'] as String?;
      String? photoUrl;
      if (photoPath != null) {
        photoUrl = await _client.storage
            .from('couple-media')
            .createSignedUrl(photoPath, 3600);
      }
      memories.add(
        Memory(
          id: row['id'] as String,
          title: row['title'] as String,
          description: row['description'] as String,
          date: DateTime.parse(row['happened_on'] as String),
          voteCount: (row['vote_count'] as num?)?.toInt() ?? 0,
          votedByMe: row['voted_by_me'] as bool? ?? false,
          latitude: (row['latitude'] as num?)?.toDouble(),
          longitude: (row['longitude'] as num?)?.toDouble(),
          placeName: row['place_name'] as String?,
          tag: row['tag'] as String?,
          rating: (row['rating'] as num?)?.toInt(),
          photoPath: photoPath,
          photoUrl: photoUrl,
        ),
      );
    }
    return List.unmodifiable(memories);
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
    await _client.rpc<Object?>(
      'save_my_daily_answer',
      params: {'p_answer': answer},
    );
  }

  @override
  Future<void> toggleMemoryVote(String memoryId) async {
    await _client.rpc<Object?>(
      'toggle_memory_vote',
      params: {'p_memory_id': memoryId},
    );
  }

  @override
  Future<void> sendPartnerSignal(String kind) async {
    await _client.rpc<Object?>('send_partner_signal', params: {'p_kind': kind});
  }

  @override
  Future<List<PartnerSignal>> partnerSignals() async {
    final result = await _client.rpc<List<dynamic>>('get_my_partner_signals');
    return result
        .cast<Map<String, dynamic>>()
        .map(
          (row) => PartnerSignal(
            id: row['id'] as String,
            kind: row['kind'] as String,
            senderName: row['sender_name'] as String,
            createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
            isRead: row['is_read'] as bool? ?? false,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> markPartnerSignalsRead() async {
    await _client.rpc<Object?>('mark_partner_signals_read');
  }

  @override
  Stream<void> watchPartnerSignals() => _client
      .from('partner_signals')
      .stream(primaryKey: ['id'])
      .map<void>((_) {});

  @override
  Future<StreakStatus> recordDailyCheckin(DateTime localDate) async {
    final date =
        '${localDate.year.toString().padLeft(4, '0')}-'
        '${localDate.month.toString().padLeft(2, '0')}-'
        '${localDate.day.toString().padLeft(2, '0')}';
    final result = await _client.rpc<Object?>(
      'record_daily_checkin',
      params: {'p_local_date': date},
    );
    if (result is! Map<String, dynamic>) {
      throw StateError('invalid_streak_response');
    }
    return StreakStatus(
      currentStreak: (result['current_streak'] as num?)?.toInt() ?? 1,
      longestStreak: (result['longest_streak'] as num?)?.toInt() ?? 1,
      checkedInToday: result['checked_in_today'] as bool? ?? true,
    );
  }

  @override
  Future<void> createFutureMessage(String message, DateTime unlockAt) async {
    await _client.rpc<Object?>(
      'create_future_message',
      params: {
        'p_message': message,
        'p_unlock_at': unlockAt.toUtc().toIso8601String(),
      },
    );
  }

  @override
  Future<List<FutureMessage>> futureMessages() async {
    final result = await _client.rpc<List<dynamic>>('get_my_future_messages');
    return result
        .cast<Map<String, dynamic>>()
        .map((row) {
          return FutureMessage(
            id: row['id'] as String,
            senderName: row['sender_name'] as String,
            unlockAt: DateTime.parse(row['unlock_at'] as String).toLocal(),
            isUnlocked: row['is_unlocked'] as bool? ?? false,
            isOpened: row['opened_at'] != null,
            message: row['message'] as String?,
          );
        })
        .toList(growable: false);
  }

  @override
  Future<String> openFutureMessage(String id) async {
    final result = await _client.rpc<Object?>(
      'open_future_message',
      params: {'p_message_id': id},
    );
    if (result is! String) throw StateError('message_open_failed');
    return result;
  }
}
