
import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';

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
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadCorrection();
  }

  Future<void> _loadCorrection() async {
    try {
      final correction = await PrefsService.getHijriCorrection();

      if (!mounted) return;

      setState(() {
        _correction = correction.clamp(-1, 1);
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      debugPrint('Gagal memuat koreksi Hijriah: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _setCorrection(int value) async {
    if (_saving || value < -1 || value > 1) return;

    setState(() {
      _saving = true;
    });

    try {
      await PrefsService.setHijriCorrection(value);

      if (!mounted) return;

      setState(() {
        _correction = value;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Koreksi tanggal Hijriah berhasil disimpan.'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('Gagal menyimpan koreksi Hijriah: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menyimpan pengaturan koreksi.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final adjustedDate = DateTime.now().add(
      Duration(days: _correction),
    );

    final HijriCalendar hijriDate =
        HijriService.fromGregorian(adjustedDate);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kalender Hijriyah'),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                _buildDateCard(hijriDate),
                const SizedBox(height: 16),
                _buildCorrectionCard(),
                const SizedBox(height: 16),
                _buildDisclaimerCard(),
              ],
            ),
    );
  }

  // ==========================================
  // KARTU TANGGAL HIJRIYAH
  // ==========================================

  Widget _buildDateCard(HijriCalendar hijriDate) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 28,
          horizontal: 20,
        ),
        child: Column(
          children: [
            const Icon(
              Icons.calendar_month,
              color: AppTheme.emerald,
              size: 42,
            ),
            const SizedBox(height: 12),
            const Text(
              'Hari Ini',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${hijriDate.hDay} '
              '${hijriDate.getLongMonthName()} '
              '${hijriDate.hYear} H',
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: AppTheme.emerald,
                letterSpacing: 0.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Koreksi: ${_correction > 0 ? '+' : ''}$_correction hari',
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // PENGATURAN KOREKSI
  // ==========================================

  Widget _buildCorrectionCard() {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Koreksi Tanggal Hijriyah',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Sesuaikan tanggal jika terdapat perbedaan '
              'dengan pengumuman resmi pemerintah.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment<int>(
                    value: -1,
                    label: Text('-1 Hari'),
                  ),
                  ButtonSegment<int>(
                    value: 0,
                    label: Text('Standar'),
                  ),
                  ButtonSegment<int>(
                    value: 1,
                    label: Text('+1 Hari'),
                  ),
                ],
                selected: {_correction},
                onSelectionChanged: _saving
                    ? null
                    : (selection) {
                        _setCorrection(selection.first);
                      },
                style: ButtonStyle(
                  foregroundColor:
                      WidgetStateProperty.resolveWith<Color?>(
                    (states) {
                      if (states.contains(WidgetState.selected)) {
                        return AppTheme.emerald;
                      }
                      return null;
                    },
                  ),
                  backgroundColor:
                      WidgetStateProperty.resolveWith<Color?>(
                    (states) {
                      if (states.contains(WidgetState.selected)) {
                        return AppTheme.emerald.withValues(
                          alpha: 0.12,
                        );
                      }
                      return null;
                    },
                  ),
                ),
              ),
            ),
            if (_saving) ...[
              const SizedBox(height: 14),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }

  // ==========================================
  // CATATAN
  // ==========================================

  Widget _buildDisclaimerCard() {
    return Card(
      color: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF3A321B)
          : Colors.amber.shade50,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: Colors.amber.shade700.withValues(alpha: 0.35),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline,
              color: Colors.amber.shade800,
              size: 22,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Catatan: Kalender Hijriyah dihitung secara offline. '
                'Hasil perhitungan dapat berbeda dengan penetapan '
                'awal bulan berdasarkan rukyatul hilal dan keputusan '
                'pemerintah.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
