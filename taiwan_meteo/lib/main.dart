import 'package:flutter/material.dart';

import 'features/weather_explorer/app/weather_explorer_app.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const WeatherExplorerApp();
  }
}
