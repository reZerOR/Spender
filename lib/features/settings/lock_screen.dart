import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  final _pinCtrl = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _tryBiometric() async {
    final settings = ref.read(settingsStreamProvider).value;
    if (settings?.biometricEnabled != true) return;
    final ok = await ref.read(appLockServiceProvider).authenticateBiometric();
    if (ok && mounted) {
      ref.read(isAppLockedProvider.notifier).setLocked(false);
    }
  }

  Future<void> _verifyPin() async {
    final ok = await ref
        .read(appLockServiceProvider)
        .verifyPin(_pinCtrl.text.trim());
    if (!mounted) return;
    if (ok) {
      ref.read(isAppLockedProvider.notifier).setLocked(false);
    } else {
      setState(() {
        _error = 'Incorrect PIN';
        _pinCtrl.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsStreamProvider).value;
    final str = ref.watch(appStringsProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                LucideIcons.lock,
                size: 48,
                color: AppColors.primary,
              ),
              const SizedBox(height: 16),
              Text(
                str.isBn ? 'স্পেন্ডার লক করা আছে' : 'Spendar Locked',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _pinCtrl,
                obscureText: true,
                maxLength: 6,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                onSubmitted: (_) => _verifyPin(),
                decoration: InputDecoration(
                  labelText: str.isBn ? 'পিন দিন' : 'Enter PIN',
                  errorText: _error,
                  counterText: '',
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _verifyPin,
                  child: Text(str.isBn ? 'আনলক করুন' : 'Unlock'),
                ),
              ),
              if (settings?.biometricEnabled == true) ...[
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: _tryBiometric,
                  icon: const Icon(LucideIcons.fingerprintPattern),
                  label: Text(
                    str.isBn
                        ? 'ফিঙ্গারপ্রিন্ট / বায়োমেট্রিক ব্যবহার করুন'
                        : 'Use Fingerprint / Biometric',
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
