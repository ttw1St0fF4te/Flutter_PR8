import 'package:flutter/material.dart';

import 'data/app_repository.dart';
import 'pages/gallery_page.dart';
import 'pages/music_page.dart';

class GalleryMusicApp extends StatelessWidget {
  const GalleryMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Галерея + музыка',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const RootScreen(),
    );
  }
}

class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  final _repository = AppRepository();
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      GalleryPage(repository: _repository),
      MusicPage(repository: _repository),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.photo_library_outlined),
            selectedIcon: Icon(Icons.photo_library),
            label: 'Галерея',
          ),
          NavigationDestination(
            icon: Icon(Icons.library_music_outlined),
            selectedIcon: Icon(Icons.library_music),
            label: 'Музыка',
          ),
        ],
      ),
    );
  }
}
