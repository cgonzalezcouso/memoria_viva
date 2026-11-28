import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/app_providers.dart';
import '../../core/router/app_router.dart';
import '../../shared/widgets/info_banner.dart';
import '../../shared/widgets/memory_photo.dart';

class ReminiscenceAlbumScreen extends ConsumerStatefulWidget {
  const ReminiscenceAlbumScreen({super.key});

  @override
  ConsumerState<ReminiscenceAlbumScreen> createState() =>
      _ReminiscenceAlbumScreenState();
}

class _ReminiscenceAlbumScreenState extends ConsumerState<ReminiscenceAlbumScreen> {
  final _pageController = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final memories = ref.watch(familyMemoriesProvider);
    final theme = Theme.of(context);
    final isCaregiver = ref.watch(isCaregiverProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Álbum de recuerdos')),
      body: memories.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Padding(
          padding: EdgeInsets.all(20),
          child: InfoBanner(message: 'No se pudo abrir el álbum.'),
        ),
        data: (items) {
          if (items.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const InfoBanner(
                    message:
                        'Todavía no hay recuerdos. Un cuidador puede añadir nombres y una frase.',
                  ),
                  if (isCaregiver) ...[
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.push(AppRoutes.manageCare),
                      child: const Text('Añadir recuerdos'),
                    ),
                  ],
                ],
              ),
            );
          }

          final current = items[_index.clamp(0, items.length - 1)];
          final story = current.story?.trim();
          final spoken = story == null || story.isEmpty
              ? '${current.displayName}, ${current.relationship}.'
              : '${current.displayName}, ${current.relationship}. $story';

          return Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: items.length,
                  onPageChanged: (value) => setState(() => _index = value),
                  itemBuilder: (context, index) {
                    final memory = items[index];
                    final caption = memory.story?.trim();
                    return ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        AspectRatio(
                          aspectRatio: 1.2,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(24),
                              child: MemoryPhoto(
                                emoji: memory.emoji,
                                photoUrl: memory.photoUrl,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(memory.displayName, style: theme.textTheme.headlineMedium),
                        const SizedBox(height: 8),
                        Text(memory.relationship, style: theme.textTheme.titleLarge),
                        const SizedBox(height: 16),
                        Text(
                          caption == null || caption.isEmpty
                              ? 'Un recuerdo de la familia.'
                              : caption,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ],
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  children: [
                    Text('${_index + 1} de ${items.length}'),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => ref.read(speechServiceProvider).speak(spoken),
                        icon: const Icon(Icons.volume_up_outlined),
                        label: const Text('Escuchar este recuerdo'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _index == 0
                                ? null
                                : () => _pageController.previousPage(
                                      duration: const Duration(milliseconds: 250),
                                      curve: Curves.easeOut,
                                    ),
                            child: const Text('Anterior'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _index >= items.length - 1
                                ? null
                                : () => _pageController.nextPage(
                                      duration: const Duration(milliseconds: 250),
                                      curve: Curves.easeOut,
                                    ),
                            child: const Text('Siguiente'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
