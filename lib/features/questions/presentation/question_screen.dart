import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_strings.dart';
import '../../shared/application/providers.dart';

class QuestionScreen extends ConsumerStatefulWidget {
  const QuestionScreen({super.key});
  @override
  ConsumerState<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends ConsumerState<QuestionScreen> {
  final answer = TextEditingController();
  bool saved = false;
  bool saving = false;
  @override
  void dispose() {
    answer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('Günün sorusu', 'Question of the day'))),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Column(
              children: [
                const Icon(Icons.format_quote, size: 42),
                const SizedBox(height: 18),
                Text(
                  s.t(
                    'Bende en çok hangi özelliğimi seviyorsun ve neden?',
                    'What quality do you love most about me, and why?',
                  ),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          if (!saved) ...[
            TextField(
              controller: answer,
              minLines: 4,
              maxLines: 7,
              decoration: InputDecoration(
                hintText: s.t(
                  'İçinden geldiği gibi yaz…',
                  'Write from the heart…',
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (answer.text.trim().length < 3) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              s.t(
                                'Biraz daha anlatır mısın?',
                                'Tell us a little more.',
                              ),
                            ),
                          ),
                        );
                        return;
                      }
                      try {
                        setState(() => saving = true);
                        await ref
                            .read(repositoryProvider)
                            .saveAnswer(answer.text.trim());
                        if (mounted) setState(() => saved = true);
                      } catch (_) {
                        if (context.mounted) {
                          setState(() => saving = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                s.t(
                                  'Cevabın kaydedilemedi. Lütfen tekrar dene.',
                                  'Your answer could not be saved. Please try again.',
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
                  : Text(s.t('Cevabımı sakla', 'Save my answer')),
            ),
          ] else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(Icons.lock_clock_outlined, size: 42),
                    const SizedBox(height: 12),
                    Text(
                      s.t('Cevabın güvende', 'Your answer is safe'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      s.t(
                        'Ege cevapladığında ikinizin cevabı da açılacak.',
                        'Both answers will unlock when Ege responds.',
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
