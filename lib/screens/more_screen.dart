
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../theme/app_theme.dart';

class MoreScreen extends StatelessWidget {
  final VoidCallback onToggleTheme;

  const MoreScreen({
    super.key,
    required this.onToggleTheme,
  });

  Future<void> _shareApp() async {
    await Share.share(
      'Assalamu’alaikum!\n\n'
      'Mari gunakan Nur Qalbu, aplikasi Al-Qur’an dan jadwal sholat '
      'untuk menemani aktivitas ibadah sehari-hari.\n\n'
      'Cari aplikasi Nur Qalbu di Google Play Store.',
      subject: 'Rekomendasi Aplikasi Nur Qalbu',
    );
  }

  void _showPrivacyInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Kebijakan Privasi'),
          content: const Text(
            'Dokumen Kebijakan Privasi resmi Nur Qalbu belum '
            'dihubungkan ke aplikasi ini.\n\n'
            'Sebelum aplikasi dipublikasikan, pengembang perlu '
            'menyediakan URL Kebijakan Privasi resmi yang menjelaskan '
            'data yang dikumpulkan, penggunaan data, penyimpanan, '
            'dan layanan pihak ketiga yang digunakan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Nur Qalbu',
      applicationVersion: '1.0.0',
      applicationLegalese: '© 2027 Nur Qalbu',
      children: const [
        SizedBox(height: 16),
        Text(
          'Aplikasi Al-Qur’an dan jadwal sholat '
          'untuk membantu menemani aktivitas ibadah sehari-hari.',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lainnya'),
      ),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(
              Icons.fingerprint,
              color: AppTheme.emerald,
            ),
            title: const Text('Tasbih Digital'),
            subtitle: const Text('Penghitung dzikir digital'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const TasbihScreen(),
                ),
              );
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(
              Icons.brightness_6,
              color: AppTheme.emerald,
            ),
            title: const Text('Mode Terang / Gelap'),
            subtitle: const Text(
              'Sesuaikan tampilan aplikasi',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: onToggleTheme,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(
              Icons.share,
              color: AppTheme.emerald,
            ),
            title: const Text('Bagikan Aplikasi'),
            subtitle: const Text(
              'Bagikan Nur Qalbu kepada keluarga dan teman',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _shareApp,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(
              Icons.privacy_tip_outlined,
              color: AppTheme.emerald,
            ),
            title: const Text('Kebijakan Privasi'),
            subtitle: const Text(
              'Informasi privasi dan penggunaan data',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showPrivacyInfo(context),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(
              Icons.info_outline,
              color: AppTheme.emerald,
            ),
            title: const Text('Tentang Nur Qalbu'),
            subtitle: const Text('Informasi aplikasi'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showAbout(context),
          ),
        ],
      ),
    );
  }
}

class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  int _count = 0;
  int _target = 33;

  bool get _isTargetReached => _count >= _target;

  void _incrementCount() {
    if (_count < 999999999) {
      setState(() {
        _count++;
      });
    }

    if (_isTargetReached && _count == _target) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.lightImpact();
    }
  }

  void _resetCount() {
    setState(() {
      _count = 0;
    });

    HapticFeedback.mediumImpact();
  }

  void _changeTarget(int target) {
    if (target == _target) return;

    setState(() {
      _target = target;
      _count = 0;
    });

    HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasbih Digital'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reset hitungan',
            onPressed: _resetCount,
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Pilih Target Dzikir',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment<int>(
                      value: 33,
                      label: Text('33'),
                    ),
                    ButtonSegment<int>(
                      value: 99,
                      label: Text('99'),
                    ),
                    ButtonSegment<int>(
                      value: 100,
                      label: Text('100'),
                    ),
                  ],
                  selected: {_target},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      _changeTarget(selection.first);
                    }
                  },
                ),
                const SizedBox(height: 40),
                Text(
                  _isTargetReached
                      ? 'Alhamdulillah, target tercapai'
                      : 'Ketuk lingkaran untuk berdzikir',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _isTargetReached
                        ? AppTheme.emerald
                        : Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 20),
                Material(
                  color: _isTargetReached
                      ? AppTheme.goldAccent
                      : AppTheme.emerald,
                  shape: const CircleBorder(),
                  elevation: 6,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _incrementCount,
                    child: SizedBox(
                      width: 220,
                      height: 220,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$_count',
                            style: const TextStyle(
                              fontSize: 58,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Target: $_target',
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          ),
                          if (_isTargetReached) ...[
                            const SizedBox(height: 10),
                            const Icon(
                              Icons.check_circle,
                              color: Colors.white,
                              size: 30,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Sisa hitungan: ${(_target - _count).clamp(0, _target)}',
                  style: TextStyle(
                    fontSize: 16,
                    color: isDark
                        ? Colors.white70
                        : Colors.black54,
                  ),
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: _resetCount,
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('Reset Hitungan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
