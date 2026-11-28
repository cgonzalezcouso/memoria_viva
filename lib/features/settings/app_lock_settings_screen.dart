import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_lock_providers.dart';
import '../../shared/widgets/info_banner.dart';
import '../../shared/widgets/section_header.dart';

class AppLockSettingsScreen extends ConsumerStatefulWidget {
  const AppLockSettingsScreen({super.key});

  @override
  ConsumerState<AppLockSettingsScreen> createState() =>
      _AppLockSettingsScreenState();
}

class _AppLockSettingsScreenState
    extends ConsumerState<AppLockSettingsScreen> {
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  final _disablePinController = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    _disablePinController.dispose();
    super.dispose();
  }

  Future<void> _enable() async {
    final pin = _pinController.text.trim();
    final confirm = _confirmController.text.trim();

    if (!RegExp(r'^\d{4,6}$').hasMatch(pin)) {
      _snack('El PIN debe tener entre 4 y 6 dígitos.');
      return;
    }
    if (pin != confirm) {
      _snack('Los PIN no coinciden.');
      return;
    }

    setState(() => _busy = true);
    try {
      final biometrics =
          ref.read(appLockControllerProvider).biometricsAvailable;
      await ref.read(appLockControllerProvider.notifier).enableWithPin(
            pin,
            biometric: biometrics,
          );
      _pinController.clear();
      _confirmController.clear();
      if (!mounted) return;
      _snack('Bloqueo activado');
    } catch (error) {
      if (!mounted) return;
      _snack(error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disable() async {
    final pin = _disablePinController.text.trim();
    if (pin.isEmpty) {
      _snack('Introduce tu PIN actual para desactivar el bloqueo.');
      return;
    }

    setState(() => _busy = true);
    try {
      await ref.read(appLockControllerProvider.notifier).disable(pin);
      _disablePinController.clear();
      if (!mounted) return;
      _snack('Bloqueo desactivado');
    } catch (error) {
      if (!mounted) return;
      _snack(error.toString().contains('PIN')
          ? 'PIN incorrecto'
          : error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lock = ref.watch(appLockControllerProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Bloqueo de la app')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SectionHeader(
            title: 'Protege medicación y rutinas',
            description:
                'Si dejas el teléfono un momento, Memoria Viva pedirá '
                'PIN o biometría al volver.',
          ),
          const SizedBox(height: 16),
          const InfoBanner(
            icon: Icons.security,
            message:
                'El PIN se guarda cifrado en este dispositivo. '
                'No se envía a Supabase.',
          ),
          const SizedBox(height: 24),
          if (!lock.config.enabled) ...[
            Text('Crear PIN', style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              controller: _pinController,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'PIN (4-6 dígitos)',
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirmController,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Repite el PIN',
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _busy ? null : _enable,
                child: const Text('Activar bloqueo'),
              ),
            ),
          ] else ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Bloqueo activo'),
              subtitle: const Text('La app se bloquea al volver del segundo plano'),
              value: true,
              onChanged: null,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Biometría'),
              subtitle: Text(
                lock.biometricsAvailable
                    ? 'Huella o Face ID además del PIN'
                    : 'No disponible en este dispositivo',
              ),
              value: lock.config.biometricEnabled,
              onChanged: !lock.biometricsAvailable || _busy
                  ? null
                  : (value) async {
                      await ref
                          .read(appLockControllerProvider.notifier)
                          .setBiometricEnabled(value);
                    },
            ),
            const SizedBox(height: 8),
            Text('Bloquear después de', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Al salir')),
                ButtonSegment(value: 60, label: Text('1 min')),
                ButtonSegment(value: 300, label: Text('5 min')),
              ],
              selected: {lock.config.lockAfterSeconds},
              onSelectionChanged: _busy
                  ? null
                  : (values) {
                      ref
                          .read(appLockControllerProvider.notifier)
                          .setLockAfterSeconds(values.first);
                    },
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () =>
                        ref.read(appLockControllerProvider.notifier).lockNow(),
                icon: const Icon(Icons.lock),
                label: const Text('Bloquear ahora'),
              ),
            ),
            const SizedBox(height: 32),
            Text('Desactivar bloqueo', style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              controller: _disablePinController,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'PIN actual',
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _busy ? null : _disable,
                child: const Text('Desactivar'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
