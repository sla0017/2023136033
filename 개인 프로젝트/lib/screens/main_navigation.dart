import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'cafeteria_screen.dart';
import 'history_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  // 하단 바 탭별 화면 3개
  final List<Widget> _screens = const [
    HomeScreen(),
    CafeteriaScreen(),
    HistoryScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        selectedItemColor: Theme.of(context).primaryColor,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.casino),
            label: '메뉴 결정',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.restaurant),
            label: '서관·창의관 학식',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bookmark),
            label: '저장/메모',
          ),
        ],
      ),
    );
  }
}
