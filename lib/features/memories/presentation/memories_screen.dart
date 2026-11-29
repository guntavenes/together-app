import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/app_strings.dart';
import '../../../shared/widgets/common.dart';
import '../../shared/application/providers.dart';
import '../../shared/domain/models.dart';

class MemoriesScreen extends ConsumerWidget {
  const MemoriesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final value = ref.watch(memoriesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('Anılarımız', 'Our memories'))),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-memory-fab',
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add),
        label: Text(s.t('Anı ekle', 'Add memory')),
      ),
      body: value.when(
        data: (items) => items.isEmpty
            ? EmptyState(
                icon: Icons.photo_library_outlined,
                title: s.t('İlk anınızı ekleyin', 'Add your first memory'),
                body: s.t(
                  'Sizin için anlamlı anları burada saklayın.',
                  'Keep meaningful moments here.',
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                itemCount: items.length,
                itemBuilder: (_, i) {
                  final m = items[i];
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => showModalBottomSheet(
                        context: context,
                        showDragHandle: true,
                        builder: (_) => Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.title,
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                DateFormat.yMMMMd(
                                  s.tr ? 'tr' : 'en',
                                ).format(m.date),
                              ),
                              const SizedBox(height: 16),
                              Text(m.description),
                            ],
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            height: 120,
                            color: Theme.of(
                              context,
                            ).colorScheme.primaryContainer,
                            child: const Icon(
                              Icons.landscape_rounded,
                              size: 48,
                            ),
                          ),
                          ListTile(
                            title: Text(m.title),
                            subtitle: Text(
                              DateFormat.yMMMd(
                                s.tr ? 'tr' : 'en',
                              ).format(m.date),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.error_outline,
          title: s.t('Bir sorun oluştu', 'Something went wrong'),
          body: '$e',
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final s = AppStrings.of(context);
    final title = TextEditingController();
    final desc = TextEditingController();
    final form = GlobalKey<FormState>();
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          8,
          24,
          MediaQuery.viewInsetsOf(ctx).bottom + 24,
        ),
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                s.t('Yeni anı', 'New memory'),
                style: Theme.of(ctx).textTheme.headlineSmall,
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: title,
                decoration: InputDecoration(labelText: s.t('Başlık', 'Title')),
                validator: (v) => v == null || v.trim().length < 2
                    ? s.t('Başlık gerekli', 'Title is required')
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: desc,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: s.t('Bu anıyı anlat', 'Tell this memory'),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () async {
                  if (!form.currentState!.validate()) return;
                  await ref
                      .read(repositoryProvider)
                      .addMemory(
                        Memory(
                          id: DateTime.now().toIso8601String(),
                          title: title.text.trim(),
                          description: desc.text.trim(),
                          date: DateTime.now(),
                        ),
                      );
                  ref.invalidate(memoriesProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(s.t('Kaydet', 'Save')),
              ),
            ],
          ),
        ),
      ),
    );
    title.dispose();
    desc.dispose();
  }
}
