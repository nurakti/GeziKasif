

import 'package:flutter/material.dart';
import 'core/app_theme.dart';
import 'screens/map_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/route_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GeziApp());
}

class GeziApp extends StatelessWidget {
  const GeziApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GeziKeşif',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const MainShell(),
    );
  }
}


class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;


  final List<Widget> _screens = const [
    MapScreen(),
    RouteScreen(),
    ProfileScreen(),
  ];

  final List<BottomNavigationBarItem> _navItems = const [
    BottomNavigationBarItem(
      icon: Icon(Icons.map_outlined),
      activeIcon: Icon(Icons.map_rounded),
      label: 'Harita',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.route_outlined),
      activeIcon: Icon(Icons.route_rounded),
      label: 'Rota',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.person_outline_rounded),
      activeIcon: Icon(Icons.person_rounded),
      label: 'Profil',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: _navItems,
      ),
    );
  }
}
