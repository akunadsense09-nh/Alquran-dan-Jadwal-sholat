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

  @override
  void initState() {
    super.initState();
    _surahNumber = widget.surahNumber;
    _surahTitle = widget.surahTitle;
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final ayahs = await QuranDatabase.getAyahsBySurah(_surahNumber);
    final bm = await QuranDatabase.getBookmarkKeys();
    final arSize = await PrefsService.getArabicFontSize();
    final trSize = await PrefsService.getTranslationFontSize();

    if (!mounted) return;
    setState(() {
      _ayahs = ayahs;
      _bookmarks = bm;
      _arabicSize = arSize;
      _transSize = trSize;
      _loading = false;
    });
  }

  Future<void> _toggleBookmark(AyahModel ayah) async {
    await QuranDatabase.toggleBookmark(_surahNumber, ayah.ayahNumber);
    final bm = await QuranDatabase.getBookmarkKeys();
    if (!mounted) return;
    setState(() => _bookmarks = bm);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('$_surahTitle ($_surahNumber)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.format_size),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final nextAr = _arabicSize >= 38 ? 24.0 : _arabicSize + 4.0;
              await PrefsService.setArabicFontSize(nextAr);
              if (!mounted) return;
              setState(() => _arabicSize = nextAr);
              messenger.showSnackBar(
                SnackBar(content: Text('Ukuran huruf Arab: ${nextAr.toInt()}pt')),
              );
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _ayahs.length,
                    separatorBuilder: (_, __) => const Divider(height: 24),
                    itemBuilder: (context, index) {
                      final a = _ayahs[index];
                      final key = '$_surahNumber:${a.ayahNumber}';
                      final isBookmarked = _bookmarks.contains(key);
                      final isHighlighted = widget.initialAyah == a.ayahNumber;

                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: isHighlighted
                            ? BoxDecoration(
                                color: AppTheme.emerald.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                              )
                            : null,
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
                                      icon: Icon(
                                        isBookmarked
                                            ? Icons.bookmark
                                            : Icons.bookmark_border,
                                        color: AppTheme.goldAccent,
                                      ),
                                      onPressed: () => _toggleBookmark(a),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.flag_outlined),
                                      tooltip: 'Tandai terakhir dibaca',
                                      onPressed: () async {
                                        final messenger = ScaffoldMessenger.of(context);
                                        await PrefsService.setLastRead(
                                          _surahNumber,
                                          a.ayahNumber,
                                        );
                                        if (!mounted) return;
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Ditandai: Surat $_surahNumber Ayat ${a.ayahNumber}',
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.copy),
                                      onPressed: () {
                                        final messenger = ScaffoldMessenger.of(context);
                                        Clipboard.setData(
                                          ClipboardData(
                                            text:
                                                '${a.textArabic}\n\n${a.translationId} (QS $_surahNumber:${a.ayahNumber})',
                                          ),
                                        );
                                        messenger.showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Ayat dan terjemahan disalin',
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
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
                            const SizedBox(height: 10),
                            Text(
                              a.translationId,
                              style: TextStyle(fontSize: _transSize, height: 1.5),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  color: Theme.of(context).cardTheme.color,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: _surahNumber > 1
                            ? () {
                                setState(() {
                                  _surahNumber--;
                                  _surahTitle = 'Surat $_surahNumber';
                                });
                                _load();
                              }
                            : null,
                        icon: const Icon(Icons.chevron_left),
                        label: const Text('Sebelumnya'),
                      ),
                      TextButton.icon(
                        onPressed: _surahNumber < 114
                            ? () {
                                setState(() {
                                  _surahNumber++;
                                  _surahTitle = 'Surat $_surahNumber';
                                });
                                _load();
                              }
                            : null,
                        icon: const Icon(Icons.chevron_right),
                        label: const Text('Berikutnya'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
