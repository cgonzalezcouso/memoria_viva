import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../shared/widgets/info_banner.dart';

class ErrandsScreen extends ConsumerStatefulWidget {
  const ErrandsScreen({super.key});

  @override
  ConsumerState<ErrandsScreen> createState() => _ErrandsScreenState();
}

class _ErrandsScreenState extends ConsumerState<ErrandsScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final errands = ref.watch(errandsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Encargos y compra')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const InfoBanner(
            message: 'Pan, farmacia u otros recados. Márcalo cuando esté hecho.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            decoration: const InputDecoration(
              labelText: 'Nuevo encargo',
              prefixIcon: Icon(Icons.shopping_bag_outlined),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () async {
              try {
                final auth = ref.read(authControllerProvider).value;
                await ref.read(errandServiceProvider).addErrand(
                      patientId: ref.read(activePatientIdProvider),
                      title: _controller.text,
                      createdBy: auth?.profile?.id,
                    );
                _controller.clear();
                ref.invalidate(errandsProvider);
              } catch (error) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$error')),
                  );
                }
              }
            },
            child: const Text('Añadir'),
          ),
          const SizedBox(height: 24),
          errands.when(
            loading: () => const CircularProgressIndicator(),
            error: (_, _) => const Text('No se pudieron cargar los encargos.'),
            data: (items) {
              if (items.isEmpty) return const Text('La lista está vacía.');
              return Column(
                children: items
                    .map(
                      (item) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: CheckboxListTile(
                          value: item.isDone,
                          title: Text(
                            item.title,
                            style: TextStyle(
                              decoration: item.isDone
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          onChanged: (value) async {
                            await ref
                                .read(errandServiceProvider)
                                .toggleDone(item, isDone: value ?? false);
                            ref.invalidate(errandsProvider);
                          },
                          secondary: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              await ref
                                  .read(errandServiceProvider)
                                  .deleteErrand(item);
                              ref.invalidate(errandsProvider);
                            },
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
