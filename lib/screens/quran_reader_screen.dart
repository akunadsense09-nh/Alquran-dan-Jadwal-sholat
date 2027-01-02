import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../database/quran_database.dart';
import '../models/quran_models.dart';
import '../services/prefs_service.dart';
import '../theme/app_theme.dart';

class QuranReaderScreen extends StatefulWidget {
  final int surahNumber;
  final String surahTitle;
  final int? initialAyah;

  const QuranReaderScreen({
    super.key,
    required this.surahNumber,
    required this.surahTitle,
    this.initialAyah,
  });

  @override
  State<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends State<QuranReaderScreen> {
  late int _surahNumber;
  late String _surahTitle;
  List<AyahModel> _ayahs = [];
  Set<String> _bookmarks = {};
  double _arabicSize = 28;
  double _transSize = 15;
  bool _loading = true;

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _surahNumber = widget.surahNumber;
    _surahTitle = widget.surahTitle;
    _load();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    
    // Ambil data secara paralel untuk performa lebih baik
    final results = await Future.wait([
      QuranDatabase.getAyahsBySurah(_surahNumber),
      QuranDatabase.getBookmarkKeys(),
      PrefsService.getArabicFontSize(),
      PrefsService.getTranslationFontSize(),
    ]);

    if (!mounted) return;

    setState(() {
      _ayahs = results[0] as List<AyahModel>;
      _bookmarks = results[1] as Set<String>;
      _arabicSize = results[2] as double;
      _transSize = results[3] as double;
      _loading = false;
    });

    // Auto-scroll ke ayat yang ditandai jika ada
    if (widget.initialAyah != null && _ayahs.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final targetIndex = _ayahs.indexWhere((a) => a.ayahNumber == widget.initialAyah);
        if (targetIndex != -1 && _scrollController.hasClients) {
          _scrollController.animateTo(
            targetIndex * 150.0, // Estimasi tinggi per item (bisa disesuaikan)
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
        }
      });
    }
  }

  Future<void> _toggleBookmark(AyahModel ayah) async {
    HapticFeedback.lightImpact();
    await QuranDatabase.toggleBookmark(_surahNumber, ayah.ayahNumber);
    final bm = await QuranDatabase.getBookmarkKeys();
    if (!mounted) return;
    setState(() => _bookmarks = bm);
  }

  void _showFontSizeSettings() {
    showModalBottomSheet(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Pengaturan Ukuran Font', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              const Text('Teks Arab', style: TextStyle(fontWeight: FontWeight.w600)),
              Slider(
                value: _arabicSize,
                min: 16,
                max: 48,
                divisions: 8,
                activeColor: AppTheme.emerald,
                onChanged: (value) {
                  setModalState(() => _arabicSize = value);
                  setState(() => _arabicSize = value);
                  PrefsService.setArabicFontSize(value);
                },
              ),
              const SizedBox(height: 16),
              const Text('Terjemahan', style: TextStyle(fontWeight: FontWeight.w600)),
              Slider(
                value: _transSize,
                min: 12,
                max: 24,
                divisions: 6,
                activeColor: AppTheme.emerald,
                onChanged: (value) {
                  setModalState(() => _transSize = value);
                  setState(() => _transSize = value);
                  PrefsService.setTranslationFontSize(value);
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.emerald),
                  onPressed: Navigator.of(context).pop,
                  child: const Text('Tutup', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToSurah(int targetSurahNumber) {
    // Menggunakan pushReplacement agar state di-reset bersih dan nama surat tetap akurat
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => QuranReaderScreen(
          surahNumber: targetSurahNumber,
          surahTitle: 'Surat $targetSurahNumber', // Idealnya ambil dari DB: await QuranDatabase.getSurahName(targetSurahNumber)
        ),
      ),
    );
  }

  Widget _buildAyahItem(AyahModel a, int index) {
    final key = '$_surahNumber:${a.ayahNumber}';
    final isBookmarked = _bookmarks.contains(key);
    final isHighlighted = widget.initialAyah == a.ayahNumber;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isHighlighted ? AppTheme.emerald.withValues(alpha: 0.08) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: isHighlighted ? Border.all(color: AppTheme.emerald.withValues(alpha: 0.3)) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Ayat ${a.ayahNumber} • Juz ${a.juz}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.emerald,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: Icon(isBookmarked ? Icons.bookmark : Icons.bookmark_border, color: AppTheme.goldAccent),
                    onPressed: () => _toggleBookmark(a),
                    tooltip: 'Bookmark',
                  ),
                  IconButton(
                    icon: const Icon(Icons.flag_outlined),
                    tooltip: 'Tandai terakhir dibaca',
                    onPressed: () async {
                      HapticFeedback.lightImpact();
                      await PrefsService.setLastRead(_surahNumber, a.ayahNumber);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Ditandai: $_surahTitle ayat ${a.ayahNumber}'),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: AppTheme.emerald,
                        ),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy_outlined),
                    tooltip: 'Salin ayat',
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      Clipboard.setData(
                        ClipboardData(
                          text: '${a.textArabic}\n\n${a.translationId}\n(QS. $_surahNumber: ${a.ayahNumber})',
                        ),
                      );
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Ayat dan terjemahan disalin'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            a.textArabic,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontSize: _arabicSize,
              height: 1.8,
              fontWeight: FontWeight.w500,
              fontFamily: 'KFGQPC Uthman Taha Naskh', // Opsional: Pastikan font Arab yang bagus digunakan
            ),
          ),
          const SizedBox(height: 12),
          Text(
            a.translationId,
            style: TextStyle(
              fontSize: _transSize, 
              height: 1.5,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_surahTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.text_format_outlined),
            tooltip: 'Pengaturan Ukuran Font',
            onPressed: _showFontSizeSettings,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _ayahs.length,
                    separatorBuilder: (_, __) => const Divider(height: 32, thickness: 0.5),
                    itemBuilder: (context, index) => _buildAyahItem(_ayahs[index], index),
                  ),
                ),
                
                // Footer Navigasi Surat
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _surahNumber > 1 ? () => _navigateToSurah(_surahNumber - 1) : null,
                          icon: const Icon(Icons.chevron_left),
                          label: const Text('Sebelumnya'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _surahNumber < 114 ? () => _navigateToSurah(_surahNumber + 1) : null,
                          icon: const Icon(Icons.chevron_right),
                          label: const Text('Berikutnya'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.emerald,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
