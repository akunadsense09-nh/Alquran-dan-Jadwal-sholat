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
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCorrection();
  }

  Future<void> _loadCorrection() async {
    try {
      final c = await PrefsService.getHijriCorrection();
      if (mounted) {
        setState(() {
          _correction = c;
          _isLoading = false;
        });
      }
    } catch (e) {
      // Fallback jika terjadi error saat membaca prefs
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _setCorrection(int value) async {
    try {
      await PrefsService.setHijriCorrection(value);
      if (mounted) setState(() => _correction = value);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan pengaturan koreksi')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Hitung tanggal hijriyah berdasarkan koreksi saat ini
    final h = HijriService.getToday(correctionDays: _correction);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kalender Hijriyah'),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildDateCard(h),
                const SizedBox(height: 16),
                _buildCorrectionCard(),
                const SizedBox(height: 16),
                _buildDisclaimerCard(),
              ],
            ),
    );
  }

  // --- WIDGET BUILDERS ---

  Widget _buildDateCard(dynamic h) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.calendar_month, color: AppTheme.emerald, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Hari Ini',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${h.hDay} ${h.longMonthName} ${h.hYear} H',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: AppTheme.emerald,
                letterSpacing: 0.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCorrectionCard() {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Koreksi Tanggal (Offline)',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Sesuaikan jika terdapat perbedaan 1 hari dengan rukyatul hilal.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: -1, label: Text('-1 Hari')),
                  ButtonSegment(value: 0, label: Text('Standar')),
                  ButtonSegment(value: 1, label: Text('+1 Hari')),
                ],
                selected: {_correction},
                onSelectionChanged: (s) => _setCorrection(s.first),
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith<Color?>(
                    (Set<WidgetState> states) {
                      if (states.contains(WidgetState.selected)) {
                        return AppTheme.emerald.withOpacity(0.1);
                      }
                      return null;
                    },
                  ),
                  foregroundColor: WidgetStateProperty.resolveWith<Color?>(
                    (Set<WidgetState> states) {
                      if (states.contains(WidgetState.selected)) {
                        return AppTheme.emerald;
                      }
                      return null;
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDisclaimerCard() {
    return Card(
      color: Colors.amber.shade50, // Warna latar berbeda untuk catatan
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.amber.shade200, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: Colors.amber.shade800, size: 20),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Catatan: Perhitungan kalender menggunakan algoritma lokal. '
                'Penetapan resmi awal bulan dapat berbeda sesuai rukyatul hilal '
                'dan keputusan pemerintah.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.black87,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
