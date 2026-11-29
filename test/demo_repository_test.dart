import 'package:flutter_test/flutter_test.dart';
import 'package:together/features/shared/data/couple_repository.dart';
import 'package:together/features/shared/domain/models.dart';

void main() {
  test('demo repository adds a memory', () async {
    final repository = DemoCoupleRepository();
    final before = (await repository.memories()).length;
    await repository.addMemory(
      Memory(id: 'new', title: 'Test', description: '', date: DateTime(2026)),
    );
    expect((await repository.memories()).length, before + 1);
  });
  test('demo profile has a valid date', () async {
    final profile = await DemoCoupleRepository().profile();
    expect(profile.since.isBefore(DateTime.now()), isTrue);
    expect(profile.partnerName, isNotEmpty);
  });
}
