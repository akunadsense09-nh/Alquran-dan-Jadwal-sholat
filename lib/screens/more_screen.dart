import 'package:flutter/material.dart';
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
            onTap: onToggleTheme,
          ),
          ListTile(
            leading: const Icon(Icons.share, color: AppTheme.emerald),
            title: const Text('Bagikan Aplikasi'),
            onTap: () => Share.share(
              'Coba aplikasi Nur Qalbu – Al-Quran dan Jadwal Sholat Offline (id.nurqalbu.app)',
            ),
          ),
          const ListTile(
            leading: Icon(Icons.privacy_tip_outlined, color: AppTheme.emerald),
            title: Text('Kebijakan Privasi'),
            subtitle: Text('Data ayat & jadwal disimpan lokal; lokasi hanya untuk waktu sholat.'),
          ),
          const ListTile(
            leading: Icon(Icons.info_outline, color: AppTheme.emerald),
            title: Text('Tentang Nur Qalbu'),
            subtitle: Text('Package: id.nurqalbu.app • Versi 1.0.0'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasbih Digital'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() => _count = 0),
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
              onSelectionChanged: (s) => setState(() => _target = s.first),
            ),
            const SizedBox(height: 36),
            InkWell(
              customBorder: const CircleBorder(),
              onTap: () => setState(() => _count++),
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.emerald,
                  border: Border.all(color: AppTheme.goldAccent, width: 4),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$_count',
                      style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    Text('Target: $_target', style: const TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
