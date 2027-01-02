import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Ditambahkan untuk HapticFeedback
import 'package:share_plus/share_plus.dart';
import '../theme/app_theme.dart';

class MoreScreen extends StatelessWidget {
  final VoidCallback onToggleTheme;

  const MoreScreen({super.key, required this.onToggleTheme});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lainnya')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.fingerprint, color: AppTheme.emerald),
            title: const Text('Tasbih Digital'),
            subtitle: const Text('Penghitung dzikir tanpa iklan'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TasbihScreen()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.brightness_6, color: AppTheme.emerald),
            title: const Text('Mode Terang / Gelap'),
            subtitle: const Text('Sesuaikan dengan kenyamanan mata'),
            onTap: onToggleTheme,
          ),
          ListTile(
            leading: const Icon(Icons.share, color: AppTheme.emerald),
            title: const Text('Bagikan Aplikasi'),
            subtitle: const Text('Ajak keluarga mendapatkan pahala jariyah'),
            onTap: () => Share.share(
              'Assalamu\'alaikum! Coba aplikasi Nur Qalbu – Al-Quran dan Jadwal Sholat Offline yang ringan dan praktis.\n\nUnduh di: id.nurqalbu.app',
              subject: 'Rekomendasi Aplikasi Nur Qalbu',
            ),
          ),
          ListTile(
            leading: const Icon(
              Icons.privacy_tip_outlined,
              color: AppTheme.emerald,
            ),
            title: const Text('Kebijakan Privasi'),
            subtitle: const Text(
              'Data disimpan lokal, lokasi hanya untuk jadwal sholat.',
            ),
            onTap: () {
              // Opsional: Ganti dengan Navigator ke halaman Privacy Policy atau URL
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Halaman Kebijakan Privasi akan segera hadir.'),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.info_outline, color: AppTheme.emerald),
            title: const Text('Tentang Nur Qalbu'),
            subtitle: const Text('Package: id.nurqalbu.app • Versi 1.0.0'),
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'Nur Qalbu',
                applicationVersion: '1.0.0',
                applicationLegalese:
                    '© 2027 Nur Qalbu. Dibuat dengan ❤️ untuk Umat.',
                children: const [
                  SizedBox(height: 16),
                  Text(
                    'Aplikasi Al-Quran dan jadwal sholat yang berfokus pada privasi, offline-first, dan tanpa iklan yang mengganggu.',
                  ),
                ],
              );
            },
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

  void _incrementCount() {
    setState(() {
      _count++;
      // Berikan getaran berbeda jika target tercapai
      if (_count == _target) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.lightImpact();
      }
    });
  }

  void _resetCount() {
    setState(() {
      _count = 0;
    });
    HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    // Cek apakah sudah mencapai target untuk perubahan visual opsional
    final bool isTargetReached = _count >= _target && _count > 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasbih Digital'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reset Hitungan',
            onPressed: _resetCount,
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 33, label: Text('33')),
                ButtonSegment(value: 99, label: Text('99')),
                ButtonSegment(value: 100, label: Text('100')),
              ],
              selected: {_target},
              onSelectionChanged: (Set<int> selection) {
                setState(() {
                  _target = selection.first;
                  // Opsional: reset count saat ganti target, atau biarkan saja
                });
              },
            ),
            const SizedBox(height: 48),

            // Menggunakan widget Ink agar efek ripple (splash) mengikuti bentuk lingkaran dengan sempurna
            Ink(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isTargetReached ? AppTheme.goldAccent : AppTheme.emerald,
                border: Border.all(
                  color: isTargetReached
                      ? AppTheme.emerald
                      : AppTheme.goldAccent,
                  width: 4,
                ),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _incrementCount,
                child: SizedBox(
                  width: 200,
                  height: 200,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$_count',
                        style: const TextStyle(
                          fontSize: 56,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Target: $_target',
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.white70,
                        ),
                      ),
                      if (isTargetReached) ...[
                        const SizedBox(height: 8),
                        const Icon(
                          Icons.check_circle,
                          color: Colors.white,
                          size: 28,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),
            TextButton.icon(
              icon: const Icon(Icons.restart_alt),
              label: const Text('Reset Hitungan'),
              onPressed: _resetCount,
            ),
          ],
        ),
      ),
    );
  }
}
