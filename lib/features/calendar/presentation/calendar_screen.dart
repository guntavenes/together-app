import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/app_strings.dart';
import '../../../shared/widgets/common.dart';
import '../../shared/application/providers.dart';
import '../../shared/domain/models.dart';

class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final value = ref.watch(eventsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('Ortak takvim', 'Shared calendar'))),
      floatingActionButton: FloatingActionButton(
        heroTag: 'add-event-fab',
        onPressed: () => _add(context, ref),
        child: const Icon(Icons.add),
      ),
      body: value.when(
        data: (items) {
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.event,
              title: s.t('Henüz plan yok', 'No plans yet'),
              body: s.t(
                'Birlikte bekleyeceğiniz bir gün ekleyin.',
                'Add a day to look forward to.',
              ),
            );
          }
          final sortedItems = [...items]
            ..sort((a, b) => a.date.compareTo(b.date));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: List.generate(5, (i) {
                      final d = DateTime.now().add(Duration(days: i));
                      return Column(
                        children: [
                          Text(DateFormat.E(s.tr ? 'tr' : 'en').format(d)),
                          const SizedBox(height: 8),
                          CircleAvatar(
                            backgroundColor: i == 0
                                ? Theme.of(context).colorScheme.primary
                                : Colors.transparent,
                            foregroundColor: i == 0 ? Colors.white : null,
                            child: Text('${d.day}'),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ...sortedItems.map(
                (e) => Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    leading: CircleAvatar(
                      child: Icon(
                        e.type == 'anniversary'
                            ? Icons.auto_awesome
                            : Icons.local_activity_outlined,
                      ),
                    ),
                    title: Text(e.title),
                    subtitle: Text(
                      DateFormat.yMMMMd(
                        s.tr ? 'tr' : 'en',
                      ).add_Hm().format(e.date),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final s = AppStrings.of(context);
    final controller = TextEditingController();
    final form = GlobalKey<FormState>();
    var saving = false;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(s.t('Yeni etkinlik', 'New event')),
            content: Form(
              key: form,
              child: TextFormField(
                controller: controller,
                decoration: InputDecoration(
                  labelText: s.t('Etkinlik adı', 'Event name'),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? s.t('Bu alan gerekli', 'Required')
                    : null,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(s.t('Vazgeç', 'Cancel')),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!form.currentState!.validate()) return;
                        setDialogState(() => saving = true);
                        try {
                          await ref
                              .read(repositoryProvider)
                              .addEvent(
                                CoupleEvent(
                                  id: DateTime.now().toIso8601String(),
                                  title: controller.text.trim(),
                                  date: DateTime.now().add(
                                    const Duration(days: 7),
                                  ),
                                  type: 'date',
                                ),
                              );
                          ref.invalidate(eventsProvider);
                          if (ctx.mounted) Navigator.pop(ctx);
                        } catch (_) {
                          if (ctx.mounted) {
                            setDialogState(() => saving = false);
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text(
                                  s.t(
                                    'Plan eklenemedi. Lütfen tekrar dene.',
                                    'Could not add the plan. Please try again.',
                                  ),
                                ),
                              ),
                            );
                          }
                        }
                      },
                child: saving
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(s.t('Ekle', 'Add')),
              ),
            ],
          );
        },
      ),
    );
    controller.dispose();
  }
}
