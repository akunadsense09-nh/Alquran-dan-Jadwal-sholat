import 'package:flutter/material.dart';
import '../services/hijri_service.dart';
import '../services/prefs_service.dart';
import '../theme/app_theme.dart';

class HijriScreen extends StatefulWidget {
  const HijriScreen({super.key});

  @override
  State<HijriScreen> createState() => _HijriScreenState();
}

class _HijriScreenState extends State<HijriScreen> {
  int _correction = 0;

  @override
  void initState() {
    super.initState();
    _loadCorrection();
  }

  Future<void> _loadCorrection() async {
    final c = await PrefsService.getHijriCorrection();
    if (mounted) setState(() => _correction = c);
  }

  Future<void> _setCorrection(int value) async {
    await PrefsService.setHijriCorrection(value);
    setState(() => _correction = value);
  }

  @override
  Widget build(BuildContext context) {
    final h = HijriService.getToday(correctionDays: _correction);

    return Scaffold(
      appBar: AppBar(title: const Text('Kalender Hijriyah')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Text(
                    'Hari Ini',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${h.hDay} ${h.longMonthName} ${h.hYear} H',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.emerald,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Koreksi Tanggal (Offline)'),
                  const SizedBox(height: 8),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: -1, label: Text('-1 Hari')),
                      ButtonSegment(value: 0, label: Text('0 Hari')),
                      ButtonSegment(value: 1, label: Text('+1 Hari')),
                    ],
                    selected: {_correction},
                    onSelectionChanged: (s) => _setCorrection(s.first),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Catatan: Perhitungan kalender menggunakan algoritma lokal. '
                'Penetapan resmi awal bulan dapat berbeda sesuai rukyatul hilal '
                'dan keputusan pemerintah.',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
