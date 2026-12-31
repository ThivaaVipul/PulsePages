import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pulsepages/components/navbar.dart';
import 'package:pulsepages/screens/journal_page.dart';
import 'package:pulsepages/screens/profile_page.dart';
import 'package:pulsepages/screens/today_page.dart';
import 'package:pulsepages/theme.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  bool _writeJournal = false;

  void _open(int index, {bool writeJournal = false}) {
    setState(() {
      _selectedIndex = index;
      _writeJournal = writeJournal;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: nightTheme,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: switch (_selectedIndex) {
              0 => TodayPage(
                onWriteJournal: () => _open(1, writeJournal: true),
              ),
              1 => JournalPage(writeToday: _writeJournal),
              _ => const ProfilePage(),
            },
          ),
          bottomNavigationBar: Navbar(
            currentIndex: _selectedIndex,
            onTap: _open,
          ),
        ),
      ),
    );
  }
}
