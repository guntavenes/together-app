import 'dart:typed_data';

class Memory {
  const Memory({
    required this.id,
    required this.title,
    required this.description,
    required this.date,
    this.voteCount = 0,
    this.votedByMe = false,
    this.latitude,
    this.longitude,
    this.placeName,
    this.tag,
    this.rating,
    this.photoPath,
    this.photoUrl,
    this.photoBytes,
  });
  final String id;
  final String title;
  final String description;
  final DateTime date;
  final int voteCount;
  final bool votedByMe;
  final double? latitude;
  final double? longitude;
  final String? placeName;
  final String? tag;
  final int? rating;
  final String? photoPath;
  final String? photoUrl;
  final Uint8List? photoBytes;

  bool get hasLocation => latitude != null && longitude != null;

  Memory copyWith({int? voteCount, bool? votedByMe}) => Memory(
    id: id,
    title: title,
    description: description,
    date: date,
    voteCount: voteCount ?? this.voteCount,
    votedByMe: votedByMe ?? this.votedByMe,
    latitude: latitude,
    longitude: longitude,
    placeName: placeName,
    tag: tag,
    rating: rating,
    photoPath: photoPath,
    photoUrl: photoUrl,
    photoBytes: photoBytes,
  );
}

class CoupleEvent {
  const CoupleEvent({
    required this.id,
    required this.title,
    required this.date,
    required this.type,
  });
  final String id;
  final String title;
  final DateTime date;
  final String type;
}

class CoupleProfile {
  const CoupleProfile({
    required this.userName,
    required this.partnerName,
    required this.since,
  });
  final String userName;
  final String partnerName;
  final DateTime since;
}

class PartnerSignal {
  const PartnerSignal({
    required this.id,
    required this.kind,
    required this.senderName,
    required this.createdAt,
    required this.isRead,
  });

  final String id;
  final String kind;
  final String senderName;
  final DateTime createdAt;
  final bool isRead;
}

class StreakStatus {
  const StreakStatus({
    required this.currentStreak,
    required this.longestStreak,
    required this.checkedInToday,
  });

  final int currentStreak;
  final int longestStreak;
  final bool checkedInToday;
}

class FutureMessage {
  const FutureMessage({
    required this.id,
    required this.senderName,
    required this.unlockAt,
    required this.isUnlocked,
    required this.isOpened,
    this.message,
  });

  final String id;
  final String senderName;
  final DateTime unlockAt;
  final bool isUnlocked;
  final bool isOpened;
  final String? message;
}
