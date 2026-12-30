import 'package:flutter/material.dart';
import '../database/quran_database.dart';
import '../models/quran_models.dart';
import '../theme/app_theme.dart';
import 'quran_reader_screen.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  List<SurahModel> _surahs = [];
  List<SurahModel> _filtered = [];
  List<AyahModel> _searchAyahs = [];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadSurahs();
  }

  Future<void> _loadSurahs() async {
    final list = await QuranDatabase.getAllSurahs();
    if (!mounted) return;
    setState(() {
      _surahs = list;
      _filtered = list;
      _loading = false;
    });
  }

  Future<void> _onSearch(String value) async {
    final q = value.trim();
    setState(() => _query = q);
    if (q.isEmpty) {
      setState(() {
        _filtered = _surahs;
        _searchAyahs = [];
      });
      return;
    }

    final surahMatches = _surahs.where((s) {
      return s.nameLatin.toLowerCase().contains(q.toLowerCase()) ||
          s.translationId.toLowerCase().contains(q.toLowerCase()) ||
          s.number.toString() == q;
    }).toList();

    final ayahMatches = await QuranDatabase.searchAyahs(q);
    if (!mounted) return;
    setState(() {
      _filtered = surahMatches;
      _searchAyahs = ayahMatches;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Al-Quran Offline')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: _onSearch,
              decoration: InputDecoration(
                hintText: 'Cari surat, nomor, atau terjemahan ayat...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _surahs.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Database belum terisi. Pastikan assets/data/quran_id.json tersedia lalu pasang ulang aplikasi.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView(
                        children: [
                          ..._filtered.map((s) => ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: AppTheme.emerald.withOpacity(0.12),
                                  foregroundColor: AppTheme.emerald,
                                  child: Text('${s.number}'),
                                ),
                                title: Text(s.nameLatin, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text('${s.translationId} • ${s.ayahCount} ayat • ${s.revelationType}'),
                                trailing: Text(
                                  s.nameArabic,
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                                ),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => QuranReaderScreen(
                                      surahNumber: s.number,
                                      surahTitle: s.nameLatin,
                                    ),
                                  ),
                                ),
                              )),
                          if (_query.isNotEmpty && _searchAyahs.isNotEmpty) ...[
                            const Divider(),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Text('Kecocokan Ayat', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            ..._searchAyahs.map((a) => ListTile(
                                  title: Text('Surat ${a.surahNumber}:${a.ayahNumber} (Juz ${a.juz})'),
                                  subtitle: Text(a.translationId),
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => QuranReaderScreen(
                                        surahNumber: a.surahNumber,
                                        surahTitle: 'Surat ${a.surahNumber}',
                                        initialAyah: a.ayahNumber,
                                      ),
                                    ),
                                  ),
                                )),
                          ],
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}
