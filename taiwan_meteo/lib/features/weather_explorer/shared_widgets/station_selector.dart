import 'package:flutter/material.dart';

import '../app/weather_controller.dart';
import 'theme.dart';

/// Station picker for the selected county (ordered by StationId).
class StationSelector extends StatelessWidget {
  const StationSelector({super.key, required this.controller});

  final WeatherController controller;

  @override
  Widget build(BuildContext context) {
    final stations = controller.countyStations;
    final selected = controller.selectedStation;
    if (stations.isEmpty || selected == null) {
      return const Text('此縣市無可用測站', key: ValueKey('no-station'));
    }
    return Semantics(
      label: '選擇測站',
      child: Container(
        constraints: const BoxConstraints(minHeight: minTouchTarget),
        padding: const EdgeInsets.symmetric(horizontal: Gap.m),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            key: const ValueKey('station-select'),
            isExpanded: true,
            value: selected.stationId,
            items: [
              for (final station in stations)
                DropdownMenuItem(
                  value: station.stationId,
                  child: Text(
                    '${station.stationName}（${station.stationId}）',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (id) {
              if (id != null) controller.selectStation(id);
            },
          ),
        ),
      ),
    );
  }
}
