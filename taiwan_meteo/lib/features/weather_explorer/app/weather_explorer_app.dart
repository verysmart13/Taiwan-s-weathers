import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../data/weather_repository.dart';
import '../shared_widgets/theme.dart';
import 'explorer_shell.dart';
import 'weather_controller.dart';

/// Root of the weather explorer. Owns its controller unless one is
/// injected (tests inject a controller with a fake repository and clock).
class WeatherExplorerApp extends StatefulWidget {
  const WeatherExplorerApp({
    super.key,
    this.controller,
    this.repository,
    this.httpClient,
    this.clock,
  });

  final WeatherController? controller;
  final WeatherRepository? repository;
  final http.Client? httpClient;
  final DateTime Function()? clock;

  @override
  State<WeatherExplorerApp> createState() => _WeatherExplorerAppState();
}

class _WeatherExplorerAppState extends State<WeatherExplorerApp> {
  late final WeatherController _controller =
      widget.controller ??
      WeatherController(
        repository: widget.repository,
        httpClient: widget.httpClient,
        clock: widget.clock,
      );

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '島嶼氣象',
      debugShowCheckedModeBanner: false,
      theme: buildExplorerTheme(),
      home: ExplorerShell(controller: _controller),
    );
  }
}
