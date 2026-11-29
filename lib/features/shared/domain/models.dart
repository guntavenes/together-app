class Memory {
  const Memory({
    required this.id,
    required this.title,
    required this.description,
    required this.date,
  });
  final String id;
  final String title;
  final String description;
  final DateTime date;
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
