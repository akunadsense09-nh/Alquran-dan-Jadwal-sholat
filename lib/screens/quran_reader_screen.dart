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
  bool _showTranslation = true;

  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _ayahKeys = {};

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

  Future<void> _load({bool scrollToInitial = true}) async {
    setState(() => _loading = true);

    try {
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

      // Scroll presisi menggunakan GlobalKey
      if (scrollToInitial && widget.initialAyah != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final key = _ayahKeys[widget.initialAyah];
          if (key?.currentContext != null) {
            Scrollable.ensureVisible(
              key!.currentContext!,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOut,
              alignment: 0.1, // Sedikit offset dari atas
            );
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memuat surat: $e')));
    }
  }

  Future<void> _navigateToSurah(int targetNumber) async {
    // Ambil nama surat asli dari database
    final surahName = await QuranDatabase.getSurahName(targetNumber);
    if (!mounted) return;

    setState(() {
      _surahNumber = targetNumber;
      _surahTitle = surahName ?? 'Surat $targetNumber';
    });
    await _load(scrollToInitial: false);

    // Scroll ke atas setelah ganti surat
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _toggleBookmark(AyahModel ayah) async {
    HapticFeedback.lightImpact();
    await QuranDatabase.toggleBookmark(_surahNumber, ayah.ayahNumber);
    final bm = await QuranDatabase.getBookmarkKeys();
    if (!mounted) return;
    setState(() => _bookmarks = bm);
  }

  void _showFontSizeDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Ukuran Huruf'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Huruf Arab',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              Slider(
                value: _arabicSize,
                min: 20,
                max: 48,
                divisions: 14,
                label: '${_arabicSize.toInt()}pt',
                activeColor: AppTheme.emerald,
                onChanged: (value) {
                  setDialogState(() => _arabicSize = value);
                  setState(() => _arabicSize = value);
                  PrefsService.setArabicFontSize(value);
                },
              ),
              const SizedBox(height: 16),
              const Text(
                'Terjemahan',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              Slider(
                value: _transSize,
                min: 12,
                max: 24,
                divisions: 12,
                label: '${_transSize.toInt()}pt',
                activeColor: AppTheme.emerald,
                onChanged: (value) {
                  setDialogState(() => _transSize = value);
                  setState(() => _transSize = value);
                  PrefsService.setTranslationFontSize(value);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: Navigator.of(context).pop,
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAyahItem(AyahModel a, int index) {
    final key = '$_surahNumber:${a.ayahNumber}';
    final isBookmarked = _bookmarks.contains(key);
    final isHighlighted = widget.initialAyah == a.ayahNumber;

    // Simpan GlobalKey untuk scroll presisi
    _ayahKeys[a.ayahNumber] = GlobalKey();

    return Container(
      key: _ayahKeys[a.ayahNumber],
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: isHighlighted
            ? AppTheme.emerald.withValues(alpha: 0.08)
            : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: isHighlighted
            ? Border.all(
                color: AppTheme.emerald.withValues(alpha: 0.3),
                width: 1.5,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Info ayat + aksi
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.emerald.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Ayat ${a.ayahNumber} • Juz ${a.juz}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.emerald,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                      color: AppTheme.goldAccent,
                      size: 22,
                    ),
                    onPressed: () => _toggleBookmark(a),
                    tooltip: 'Bookmark',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(6),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.flag_outlined, size: 22),
                    tooltip: 'Tandai terakhir dibaca',
                    onPressed: () async {
                      HapticFeedback.lightImpact();
                      await PrefsService.setLastRead(
                        _surahNumber,
                        a.ayahNumber,
                      );
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Ditandai: $_surahTitle ayat ${a.ayahNumber}',
                          ),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: AppTheme.emerald,
                        ),
                      );
                    },
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(6),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.copy_outlined, size: 22),
                    tooltip: 'Salin ayat',
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      Clipboard.setData(
                        ClipboardData(
                          text:
                              '${a.textArabic}\n\n${a.translationId}\n(QS. $_surahTitle: ${a.ayahNumber})',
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
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(6),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Teks Arab
          Text(
            a.textArabic,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontSize: _arabicSize,
              height: 1.9,
              fontWeight: FontWeight.w500,
            ),
          ),

          // Terjemahan (bisa di-toggle)
          if (_showTranslation) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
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
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('$_surahTitle ($_surahNumber)'),
        actions: [
          IconButton(
            icon: Icon(
              _showTranslation ? Icons.translate : Icons.translate_outlined,
            ),
            tooltip: _showTranslation
                ? 'Sembunyikan terjemahan'
                : 'Tampilkan terjemahan',
            onPressed: () =>
                setState(() => _showTranslation = !_showTranslation),
          ),
          IconButton(
            icon: const Icon(Icons.text_format_outlined),
            tooltip: 'Ukuran huruf',
            onPressed: _showFontSizeDialog,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _ayahs.length,
                    itemBuilder: (context, index) =>
                        _buildAyahItem(_ayahs[index], index),
                  ),
                ),

                // Footer navigasi
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, -3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _surahNumber > 1
                              ? () => _navigateToSurah(_surahNumber - 1)
                              : null,
                          icon: const Icon(Icons.chevron_left),
                          label: const Text('Sebelumnya'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            foregroundColor: AppTheme.emerald,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _surahNumber < 114
                              ? () => _navigateToSurah(_surahNumber + 1)
                              : null,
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
