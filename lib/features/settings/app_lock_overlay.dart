import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_lock_providers.dart';

/// Cubre toda la app cuando el bloqueo está activo.
class AppLockOverlay extends ConsumerStatefulWidget {
  const AppLockOverlay({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockOverlay> createState() => _AppLockOverlayState();
}

class _AppLockOverlayState extends ConsumerState<AppLockOverlay> {
  final _pinController = TextEditingController();
  String? _error;
  bool _busy = false;
  bool _biometricAttempted = false;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _tryBiometric() async {
    final lock = ref.read(appLockControllerProvider);
    if (!lock.config.biometricEnabled || !lock.biometricsAvailable) return;

    setState(() => _busy = true);
    final ok =
        await ref.read(appLockControllerProvider.notifier).unlockWithBiometrics();
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!ok) _error = 'No se pudo usar la biometría. Prueba el PIN.';
    });
  }

  Future<void> _submitPin() async {
    final pin = _pinController.text.trim();
    if (pin.length < 4) {
      setState(() => _error = 'Introduce tu PIN');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final ok =
        await ref.read(appLockControllerProvider.notifier).unlockWithPin(pin);
    if (!mounted) return;

    if (ok) {
      _pinController.clear();
      setState(() {
        _busy = false;
        _error = null;
      });
    } else {
      setState(() {
        _busy = false;
        _error = 'PIN incorrecto';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lock = ref.watch(appLockControllerProvider);

    ref.listen(appLockControllerProvider, (previous, next) {
      if (next.isLocked &&
          !(previous?.isLocked ?? false) &&
          next.config.biometricEnabled &&
          !_biometricAttempted) {
        _biometricAttempted = true;
        WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
      }
      if (!next.isLocked) {
        _biometricAttempted = false;
      }
    });

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (lock.ready && lock.isLocked)
          Material(
            color: const Color(0xFFF7F4EF),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Spacer(),
                    Image.asset(
                      'assets/branding/app_icon.png',
                      width: 96,
                      height: 96,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Memoria Viva bloqueada',
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Introduce tu PIN o usa biometría para continuar.',
                      style: Theme.of(context).textTheme.bodyLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    TextField(
                      controller: _pinController,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      enabled: !_busy,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: InputDecoration(
                        labelText: 'PIN',
                        counterText: '',
                        errorText: _error,
                        prefixIcon: const Icon(Icons.lock_outline),
                      ),
                      onSubmitted: (_) => _submitPin(),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _busy ? null : _submitPin,
                        child: _busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Desbloquear'),
                      ),
                    ),
                    if (lock.config.biometricEnabled &&
                        lock.biometricsAvailable) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _tryBiometric,
                          icon: const Icon(Icons.fingerprint),
                          label: const Text('Usar biometría'),
                        ),
                      ),
                    ],
                    const Spacer(),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
