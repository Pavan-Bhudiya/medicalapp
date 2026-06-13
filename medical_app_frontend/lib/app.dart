import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'features/dashboard/home_screen.dart';

class DiabeTrackApp extends StatelessWidget {
  const DiabeTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DiabeTrack Care',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: HomeScreen(),
    );
  }
}