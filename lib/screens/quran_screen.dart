
import 'dart:async';

import 'package:flutter/material.dart';

import '../database/quran_database.dart';
import '../models/quran_models.dart';
import '../services/prefs_service.dart';
import 'quran_reader_screen.dart';

const Color _emerald = Color(0xFF50C878);
const Color _goldAccent = Color(0xFFFFD700);

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  List<SurahModel> _surahs = [];
  List<SurahModel> _filteredSurahs = [];
  List<AyahModel> _searchAyahs = [];

  bool _loading = true;
  bool _searchingAyahs = false;

  String _query = '';
  String? _lastReadSurah;

  Timer? _debounce;
  int _searchRequest = 0;

  final TextEditingController _searchController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // ==========================================
  // LOAD DATA
  // ==========================================

  Future<void> _loadData() async {
    if (mounted) {
      setState(() {
        _loading = true;
      });
    }

    try {
      final surahs = await QuranDatabase.getAllSurahs();
      final lastRead = await PrefsService.getLastRead();

      if (!mounted) return;

      setState(() {
        _surahs = surahs;
        _filteredSurahs = surahs;

        // getLastRead() menggunakan named record.
        _lastReadSurah = lastRead?.surah.toString();

        _loading = false;
      });
    } catch (e, stackTrace) {
      debugPrint('QuranScreen load error: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memuat database Al-Quran.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ==========================================
  // SEARCH
  // ==========================================

  void _onSearchChanged(String value) {
    _debounce?.cancel();

    _debounce = Timer(
      const Duration(milliseconds: 300),
      () {
        _performSearch(value);
      },
    );
  }

  Future<void> _performSearch(String value) async {
    final q = value.trim().toLowerCase();
    final requestId = ++_searchRequest;

    if (!mounted) return;

    if (q.isEmpty) {
      setState(() {
        _query = '';
        _filteredSurahs = _surahs;
        _searchAyahs = [];
        _searchingAyahs = false;
      });
      return;
    }

    setState(() {
      _query = q;
      _searchingAyahs = true;
      _searchAyahs = [];
    });

    final surahMatches = _surahs.where((surah) {
      return surah.nameLatin.toLowerCase().contains(q) ||
          surah.translationId.toLowerCase().contains(q) ||
          surah.nameArabic.contains(q) ||
          surah.number.toString() == q;
    }).toList();

    try {
      final ayahMatches = await QuranDatabase.searchAyahs(q);

      if (!mounted || requestId != _searchRequest) return;

      setState(() {
        _filteredSurahs = surahMatches;
        _searchAyahs = ayahMatches;
        _searchingAyahs = false;
      });
    } catch (e, stackTrace) {
      debugPrint('Quran search error: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted || requestId != _searchRequest) return;

      setState(() {
        _filteredSurahs = surahMatches;
        _searchAyahs = [];
        _searchingAyahs = false;
      });
    }
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchRequest++;

    _searchController.clear();

    setState(() {
      _query = '';
      _filteredSurahs = _surahs;
      _searchAyahs = [];
      _searchingAyahs = false;
    });
  }

  // ==========================================
  // BUILD
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Al-Quran Offline'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(70),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Cari surat, nomor, atau terjemahan...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: _clearSearch,
                      )
                    : null,
                filled: true,
                fillColor: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 12,
                ),
              ),
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _surahs.isEmpty
              ? _buildEmptyDatabase()
              : _buildContent(),
    );
  }

  // ==========================================
  // DATABASE KOSONG
  // ==========================================

  Widget _buildEmptyDatabase() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 80,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            const Text(
              'Database Belum Terisi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Pastikan file assets/data/quran_id.json tersedia '
              'dan sudah terdaftar di pubspec.yaml.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // CONTENT
  // ==========================================

  Widget _buildContent() {
    final hasSurahResults = _filteredSurahs.isNotEmpty;
    final hasAyahResults = _searchAyahs.isNotEmpty;

    final noResults = _query.isNotEmpty &&
        !hasSurahResults &&
        !hasAyahResults &&
        !_searchingAyahs;

    if (noResults) {
      return _buildNoResults();
    }

    return CustomScrollView(
      slivers: [
        if (hasSurahResults) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.menu_book,
                    color: _emerald,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Surat',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '(${_filteredSurahs.length})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                return _buildSurahCard(
                  _filteredSurahs[index],
                );
              },
              childCount: _filteredSurahs.length,
            ),
          ),
        ],

        if (_query.isNotEmpty &&
            (hasAyahResults || _searchingAyahs)) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.format_quote,
                    color: _emerald,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Kecocokan Ayat',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_searchingAyahs) ...[
                    const SizedBox(width: 12),
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    ),
                  ] else ...[
                    const SizedBox(width: 8),
                    Text(
                      '(${_searchAyahs.length})',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          if (_searchingAyahs)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  return _buildAyahCard(
                    _searchAyahs[index],
                  );
                },
                childCount: _searchAyahs.length,
              ),
            ),
        ],

        const SliverToBoxAdapter(
          child: SizedBox(height: 16),
        ),
      ],
    );
  }

  // ==========================================
  // NO RESULTS
  // ==========================================

  Widget _buildNoResults() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 80,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            const Text(
              'Tidak Ditemukan',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Coba kata kunci lain atau periksa ejaan.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // SURAH CARD
  // ==========================================

  Widget _buildSurahCard(SurahModel surah) {
    final isLastRead =
        _lastReadSurah == surah.number.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 4,
      ),
      child: Card(
        elevation: 0,
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _navigateToSurah(surah),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.hexagon_outlined,
                      size: 48,
                      color: _emerald.withValues(alpha: 0.2),
                    ),
                    Text(
                      '${surah.number}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: _emerald,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              surah.nameLatin,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (isLastRead)
                            Container(
                              padding:
                                  const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _goldAccent.withValues(
                                  alpha: 0.2,
                                ),
                                borderRadius:
                                    BorderRadius.circular(8),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.bookmark,
                                    size: 12,
                                    color: _goldAccent,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Terakhir',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: _goldAccent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${surah.translationId} • '
                        '${surah.ayahCount} ayat • '
                        '${surah.revelationType}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  surah.nameArabic,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: _emerald,
                    fontFamily: 'KFGQPC Uthman Taha Naskh',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // AYAH CARD
  // ==========================================

  Widget _buildAyahCard(AyahModel ayah) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 4,
      ),
      child: Card(
        elevation: 0,
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _navigateToAyah(ayah),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _emerald.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'QS. ${ayah.surahNumber}:'
                    '${ayah.ayahNumber} • Juz ${ayah.juz}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _emerald,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _truncateText(ayah.textArabic, 100),
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    height: 1.8,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'KFGQPC Uthman Taha Naskh',
                  ),
                ),
                const SizedBox(height: 12),
                _highlightQuery(
                  ayah.translationId,
                  _query,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  defaultColor: Colors.grey.shade700,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // HIGHLIGHT SEARCH
  // ==========================================

  String _truncateText(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}...';
  }

  Widget _highlightQuery(
    String text,
    String query, {
    int? maxLines,
    TextOverflow? overflow,
    Color? defaultColor,
  }) {
    final baseStyle = TextStyle(
      fontSize: 14,
      height: 1.5,
      color: defaultColor ?? Colors.grey.shade700,
    );

    if (query.isEmpty) {
      return Text(
        text,
        maxLines: maxLines,
        overflow: overflow,
        style: baseStyle,
      );
    }

    final lowerText = text.toLowerCase();
    final lowerQuery = query.toLowerCase();

    final index = lowerText.indexOf(lowerQuery);

    if (index == -1) {
      return Text(
        text,
        maxLines: maxLines,
        overflow: overflow,
        style: baseStyle,
      );
    }

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          TextSpan(
            text: text.substring(0, index),
          ),
          TextSpan(
            text: text.substring(
              index,
              index + query.length,
            ),
            style: const TextStyle(
              backgroundColor: Colors.yellow,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          TextSpan(
            text: text.substring(index + query.length),
          ),
        ],
      ),
      maxLines: maxLines,
      overflow: overflow,
    );
  }

  // ==========================================
  // NAVIGATION
  // ==========================================

  void _navigateToSurah(SurahModel surah) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuranReaderScreen(
          surahNumber: surah.number,
          surahTitle: surah.nameLatin,
        ),
      ),
    );
  }

  void _navigateToAyah(AyahModel ayah) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuranReaderScreen(
          surahNumber: ayah.surahNumber,
          surahTitle: 'Surat ${ayah.surahNumber}',
          initialAyah: ayah.ayahNumber,
        ),
      ),
    );
  }
}
