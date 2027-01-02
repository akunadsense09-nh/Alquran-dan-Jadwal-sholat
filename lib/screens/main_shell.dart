import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'quran_screen.dart';
import 'prayer_screen.dart';
import 'hijri_screen.dart';
import 'more_screen.dart';

class MainShell extends StatefulWidget {
  final VoidCallback onToggleTheme;
  
  const MainShell({super.key, required this.onToggleTheme});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  // Ekstrak logika navigasi agar bisa dipakai berulang (reusable)
  void _navigateToTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        // Langsung definisikan children di sini, lebih clean tanpa late final
        children: [
          HomeScreen(onNavigate: _navigateToTab),
          const QuranScreen(),
          const PrayerScreen(),
          const HijriScreen(),
          MoreScreen(onToggleTheme: widget.onToggleTheme),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _navigateToTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
            tooltip: 'Beranda', // Penting untuk aksesibilitas
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Al-Quran',
            tooltip: 'Al-Quran',
          ),
          NavigationDestination(
            icon: Icon(Icons.access_time_outlined),
            selectedIcon: Icon(Icons.access_time_filled),
            label: 'Sholat',
            tooltip: 'Jadwal Sholat',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Hijriyah',
            tooltip: 'Kalender Hijriyah',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Lainnya',
            tooltip: 'Menu Lainnya',
          ),
        ],
      ),
    );
  }
}
