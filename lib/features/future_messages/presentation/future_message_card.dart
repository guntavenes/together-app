import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/app_strings.dart';
import '../../shared/application/providers.dart';
import '../../shared/domain/models.dart';

class FutureMessageCard extends ConsumerWidget {
  const FutureMessageCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final messages = ref.watch(futureMessagesProvider);
    final lockedCount =
        messages.asData?.value.where((m) => !m.isUnlocked).length ?? 0;
    final readyCount =
        messages.asData?.value
            .where((m) => m.isUnlocked && !m.isOpened)
            .length ??
        0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: .12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.lock_clock_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('Geleceğe mesaj', 'Message to the future'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      s.t(
                        'Zamanı gelince yalnızca partnerin açabilir.',
                        'Only your partner can open it when the time comes.',
                      ),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (readyCount > 0)
                Badge(
                  label: Text('$readyCount'),
                  child: const Icon(Icons.mark_email_unread_rounded),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _compose(context),
                  icon: const Icon(Icons.edit_note_rounded),
                  label: Text(s.t('Mesaj bırak', 'Leave message')),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showInbox(
                    context,
                    ref,
                    messages.asData?.value ?? const [],
                  ),
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: Text(
                    s.t(
                      'Kapsüller${lockedCount > 0 ? ' ($lockedCount)' : ''}',
                      'Capsules${lockedCount > 0 ? ' ($lockedCount)' : ''}',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _compose(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _ComposeMessageSheet(),
    );
  }

  Future<void> _showInbox(
    BuildContext context,
    WidgetRef ref,
    List<FutureMessage> messages,
  ) async {
    final s = AppStrings.of(context);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * .58,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 12),
                child: Text(
                  s.t('Sana bırakılan kapsüller', 'Capsules left for you'),
                  style: Theme.of(sheetContext).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              Expanded(
                child: messages.isEmpty
                    ? Center(
                        child: Text(
                          s.t(
                            'Henüz bir mesaj kapsülü yok.',
                            'No message capsules yet.',
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                        itemCount: messages.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, index) {
                          final item = messages[index];
                          return ListTile(
                            leading: CircleAvatar(
                              child: Icon(
                                item.isUnlocked
                                    ? Icons.lock_open_rounded
                                    : Icons.lock_rounded,
                              ),
                            ),
                            title: Text(
                              item.isUnlocked
                                  ? s.t(
                                      '${item.senderName}’dan bir mesaj',
                                      'A message from ${item.senderName}',
                                    )
                                  : s.t('Henüz kilitli', 'Still locked'),
                            ),
                            subtitle: Text(
                              DateFormat.yMMMMd(
                                s.tr ? 'tr' : 'en',
                              ).add_Hm().format(item.unlockAt),
                            ),
                            trailing: item.isUnlocked
                                ? const Icon(Icons.arrow_forward_rounded)
                                : null,
                            onTap: item.isUnlocked
                                ? () => _openMessage(sheetContext, ref, item)
                                : null,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openMessage(
    BuildContext context,
    WidgetRef ref,
    FutureMessage item,
  ) async {
    final message =
        item.message ??
        await ref.read(repositoryProvider).openFutureMessage(item.id);
    ref.invalidate(futureMessagesProvider);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.mark_email_read_rounded, size: 38),
        title: Text('${item.senderName} 💌'),
        content: Text(
          message,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İyi ki varsın'),
          ),
        ],
      ),
    );
  }
}

class _ComposeMessageSheet extends ConsumerStatefulWidget {
  const _ComposeMessageSheet();
  @override
  ConsumerState<_ComposeMessageSheet> createState() =>
      _ComposeMessageSheetState();
}

class _ComposeMessageSheetState extends ConsumerState<_ComposeMessageSheet> {
  final controller = TextEditingController();
  DateTime unlockAt = DateTime.now().add(const Duration(days: 1));
  bool saving = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        22,
        4,
        22,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.t('Geleceğe bir mesaj bırak', 'Leave a message for the future'),
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              s.t(
                'Partnerin seçtiğin zamandan önce içeriği göremez.',
                'Your partner cannot see it before the time you choose.',
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: controller,
              autofocus: true,
              minLines: 4,
              maxLines: 8,
              maxLength: 2000,
              decoration: InputDecoration(
                hintText: s.t(
                  'İçinden geçenleri yaz…',
                  'Write what is in your heart…',
                ),
              ),
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: _pickDateTime,
              borderRadius: BorderRadius.circular(18),
              child: Ink(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.event_rounded),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.t('Açılma zamanı', 'Unlock time'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            DateFormat.yMMMMd(
                              s.tr ? 'tr' : 'en',
                            ).add_Hm().format(unlockAt),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.edit_calendar_outlined),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: saving ? null : _save,
              icon: saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.lock_rounded),
              label: Text(s.t('Mesajı kilitle', 'Lock message')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: unlockAt,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 1825)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(unlockAt),
    );
    if (time == null) return;
    setState(
      () => unlockAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  Future<void> _save() async {
    final s = AppStrings.of(context);
    if (controller.text.trim().isEmpty) return;
    if (unlockAt.isBefore(DateTime.now().add(const Duration(minutes: 1)))) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.t(
              'En az bir dakika sonrasını seç.',
              'Choose at least one minute from now.',
            ),
          ),
        ),
      );
      return;
    }
    setState(() => saving = true);
    try {
      await ref
          .read(repositoryProvider)
          .createFutureMessage(controller.text.trim(), unlockAt);
      ref.invalidate(futureMessagesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.t('Mesaj kilitlendi 🔐', 'Message locked 🔐')),
        ),
      );
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.t(
              'Mesaj kaydedilemedi. Tekrar dene.',
              'Could not save the message. Try again.',
            ),
          ),
        ),
      );
    }
  }
}
