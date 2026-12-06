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

  test('memory vote toggles without allowing duplicate votes', () async {
    final repository = DemoCoupleRepository();
    final memory = (await repository.memories()).first;

    await repository.toggleMemoryVote(memory.id);
    var updated = (await repository.memories()).first;
    expect(updated.votedByMe, isTrue);
    expect(updated.voteCount, memory.voteCount + 1);

    await repository.toggleMemoryVote(memory.id);
    updated = (await repository.memories()).first;
    expect(updated.votedByMe, isFalse);
    expect(updated.voteCount, memory.voteCount);
  });
}
