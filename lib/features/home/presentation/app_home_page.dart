import 'package:flutter/material.dart';

import '../../manual_scoring/presentation/manual_scoring_page.dart';
import '../../multiplayer/presentation/multiplayer_page.dart';
import '../../photo_scoring/presentation/photo_scoring_page.dart';

class AppHomePage extends StatefulWidget {
  const AppHomePage({super.key});

  @override
  State<AppHomePage> createState() => _AppHomePageState();
}

class _AppHomePageState extends State<AppHomePage> {
  int _selectedIndex = 0;

  static const List<Widget> _pages = <Widget>[
    ManualScoringPage(embedInScaffold: true),
    MultiplayerPage(),
    PhotoScoringPage(),
  ];

  static const List<String> _titles = <String>[
    'Manual scoring',
    'Local multiplayer',
    'Photo scoring',
  ];

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        flexibleSpace: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: <Color>[
                theme.colorScheme.surface,
                theme.colorScheme.surfaceContainerLowest,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: SafeArea(
        minimum: const EdgeInsets.fromLTRB(14, 10, 14, 0),
        child: _pages[_selectedIndex],
      ),
      bottomNavigationBar: NavigationBar(
        height: 76,
        elevation: 2,
        selectedIndex: _selectedIndex,
        onDestinationSelected: (int index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.scoreboard),
            label: 'Manual',
          ),
          NavigationDestination(
            icon: Icon(Icons.wifi_tethering),
            label: 'Multiplayer',
          ),
          NavigationDestination(
            icon: Icon(Icons.camera_alt),
            label: 'Photo',
          ),
        ],
      ),
    );
  }
}
