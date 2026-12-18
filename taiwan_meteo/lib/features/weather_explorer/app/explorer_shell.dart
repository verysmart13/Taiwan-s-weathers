import 'package:flutter/material.dart';

import '../astronomy/astronomy_page.dart';
import '../catalog/product_entry_card.dart';
import '../climate/climate_page.dart';
import '../domain/counties.dart';
import '../domain/explorer_category.dart';
import '../domain/taiwan_time.dart';
import '../forecast/forecast_page.dart';
import '../hazards/earthquake_page.dart';
import '../hazards/warnings_page.dart';
import '../observations/observations_page.dart';
import '../overview/overview_page.dart';
import '../settings/authorization_dialog.dart';
import '../shared_widgets/dialog_trigger_button.dart';
import '../shared_widgets/layout.dart';
import '../shared_widgets/section_card.dart';
import '../shared_widgets/theme.dart';
import 'weather_controller.dart';

IconData categoryIcon(ExplorerCategory category) => switch (category) {
  ExplorerCategory.overview => Icons.dashboard_outlined,
  ExplorerCategory.forecast => Icons.wb_cloudy_outlined,
  ExplorerCategory.observation => Icons.thermostat_outlined,
  ExplorerCategory.earthquake => Icons.waves_outlined,
  ExplorerCategory.climate => Icons.bar_chart_rounded,
  ExplorerCategory.warning => Icons.warning_amber_rounded,
  ExplorerCategory.numerical => Icons.grid_on_rounded,
  ExplorerCategory.astronomy => Icons.wb_twilight_rounded,
};

String _subtitle(ExplorerCategory category) => switch (category) {
  ExplorerCategory.overview => '從一座城市開始，讀懂島嶼的每一種天氣。',
  ExplorerCategory.forecast => '今明 36 小時縣市預報，時段依官方起訖時間。',
  ExplorerCategory.observation => '10 分鐘綜觀氣象測站的即時觀測。',
  ExplorerCategory.earthquake => '全臺顯著有感地震報告與海嘯資訊入口。',
  ExplorerCategory.climate => '所選測站最近每日平均氣溫統計。',
  ExplorerCategory.warning => '生效中的天氣警特報與最新公報。',
  ExplorerCategory.numerical => '數值模式產品的官方資料入口。',
  ExplorerCategory.astronomy => '所選縣市今日日出與日沒時刻。',
};

/// Responsive shell: sidebar on wide viewports, bottom navigation with an
/// "全部分類" sheet on phones.
class ExplorerShell extends StatelessWidget {
  const ExplorerShell({super.key, required this.controller});

  final WeatherController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final width = MediaQuery.sizeOf(context).width;
        final mobile = width <= Breakpoints.mobileMax;
        final content = _MainContent(controller: controller, mobile: mobile);
        if (mobile) {
          return Scaffold(
            body: SafeArea(bottom: false, child: content),
            bottomNavigationBar: _BottomNav(controller: controller),
          );
        }
        final sidebar = width >= Breakpoints.wideMin ? 222.0 : 188.0;
        return Scaffold(
          body: SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: sidebar,
                  child: _Sidebar(controller: controller),
                ),
                Expanded(child: content),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        ExcludeSemantics(
          child: Icon(Icons.landscape_rounded, color: AppColors.hero, size: 28),
        ),
        SizedBox(width: Gap.s),
        Flexible(
          child: Text(
            '島嶼氣象',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final ExplorerCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          key: ValueKey('nav-${category.label}'),
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: minTouchTarget),
            padding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? AppColors.hero : null,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  categoryIcon(category),
                  size: 22,
                  color: selected ? Colors.white : AppColors.muted,
                ),
                const SizedBox(width: Gap.m),
                Expanded(
                  child: Text(
                    category.label,
                    style: TextStyle(
                      color: selected ? Colors.white : AppColors.ink,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.controller});

  final WeatherController controller;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: Semantics(
        label: '主要導覽',
        container: true,
        child: ListView(
          padding: const EdgeInsets.all(Gap.l),
          children: [
            const _Brand(),
            const SizedBox(height: Gap.xxl),
            for (final category in ExplorerCategory.values)
              _NavItem(
                category: category,
                selected: controller.category == category,
                onTap: () => controller.selectCategory(category),
              ),
            const SizedBox(height: Gap.xxl),
            Text(
              controller.isLive ? '氣象署API資料' : '示範資料・非即時資訊',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.controller});

  final WeatherController controller;

  static const _items = [
    (ExplorerCategory.overview, '總覽'),
    (ExplorerCategory.forecast, '預報'),
    (ExplorerCategory.observation, '觀測'),
    (ExplorerCategory.warning, '警特報'),
  ];

  Future<void> _openAll(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.l),
          children: [
            Semantics(
              header: true,
              child: Text(
                '全部分類',
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: Gap.s),
            for (final category in ExplorerCategory.officialTopics)
              ListTile(
                key: ValueKey('all-${category.label}'),
                minTileHeight: minTouchTarget + 4,
                leading: Icon(categoryIcon(category)),
                title: Text(category.label),
                selected: controller.category == category,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  controller.selectCategory(category);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final inBar = _items.any((item) => item.$1 == controller.category);
    return Material(
      color: AppColors.surface,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (category, label) in _items)
              Expanded(
                child: _BottomItem(
                  key: ValueKey('nav-${category.label}'),
                  icon: categoryIcon(category),
                  label: label,
                  selected: controller.category == category,
                  onTap: () => controller.selectCategory(category),
                ),
              ),
            Expanded(
              child: _BottomItem(
                key: const ValueKey('nav-全部分類'),
                icon: Icons.apps_rounded,
                label: '全部分類',
                selected: !inBar,
                onTap: () => _openAll(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomItem extends StatelessWidget {
  const _BottomItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.hero : AppColors.muted;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MainContent extends StatelessWidget {
  const _MainContent({required this.controller, required this.mobile});

  final WeatherController controller;
  final bool mobile;

  void _openSettings(BuildContext context) =>
      showAuthorizationDialog(context, controller);

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = mobile
        ? 18.0
        : width >= Breakpoints.wideMin
        ? 42.0
        : Gap.xxl;
    return SingleChildScrollView(
      key: const ValueKey('main-scroll'),
      padding: EdgeInsets.fromLTRB(horizontal, Gap.l, horizontal, Gap.xxxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TopBar(controller: controller, mobile: mobile),
          const SizedBox(height: Gap.xl),
          _PageHead(controller: controller),
          const SizedBox(height: Gap.xl),
          _page(context),
        ],
      ),
    );
  }

  Widget _page(BuildContext context) {
    void open() => _openSettings(context);
    return switch (controller.category) {
      ExplorerCategory.overview => OverviewPage(
        controller: controller,
        onOpenSettings: open,
      ),
      ExplorerCategory.forecast => ForecastPage(
        controller: controller,
        onOpenSettings: open,
      ),
      ExplorerCategory.observation => ObservationsPage(
        controller: controller,
        onOpenSettings: open,
      ),
      ExplorerCategory.earthquake => EarthquakePage(
        controller: controller,
        onOpenSettings: open,
      ),
      ExplorerCategory.climate => ClimatePage(
        controller: controller,
        onOpenSettings: open,
      ),
      ExplorerCategory.warning => WarningsPage(
        controller: controller,
        onOpenSettings: open,
      ),
      ExplorerCategory.numerical => const NumericalPage(),
      ExplorerCategory.astronomy => AstronomyPage(
        controller: controller,
        onOpenSettings: open,
      ),
    };
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.controller, required this.mobile});

  final WeatherController controller;
  final bool mobile;

  @override
  Widget build(BuildContext context) {
    final refreshing = controller.isRefreshing;
    return Wrap(
      spacing: Gap.m,
      runSpacing: Gap.m,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (mobile)
          const _Brand()
        else
          Text(
            '氣象資料 / ${controller.category.label}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        Wrap(
          spacing: Gap.s,
          runSpacing: Gap.s,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _CountySelector(controller: controller),
            DialogTriggerButton(
              key: const ValueKey('api-settings-button'),
              label: authStatusLabel(controller.authStatus),
              icon: Icons.key_rounded,
              semanticLabel:
                  '開啟 API 設定，手動輸入 Authorization（${authStatusLabel(controller.authStatus)}）',
              onOpen: (context) => showAuthorizationDialog(context, controller),
            ),
            Tooltip(
              message: '重新整理',
              child: OutlinedButton.icon(
                key: const ValueKey('refresh-button'),
                onPressed: refreshing ? null : controller.refresh,
                icon: const Icon(Icons.refresh_rounded, size: 22),
                label: Text(refreshing ? '讀取中' : '重新整理'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CountySelector extends StatelessWidget {
  const _CountySelector({required this.controller});

  final WeatherController controller;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '選擇縣市',
      child: Container(
        constraints: const BoxConstraints(minHeight: minTouchTarget),
        padding: const EdgeInsets.symmetric(horizontal: Gap.m),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            key: const ValueKey('county-select'),
            value: controller.county,
            icon: const Icon(Icons.expand_more_rounded),
            items: [
              for (final county in taiwanCounties)
                DropdownMenuItem(value: county, child: Text(county)),
            ],
            onChanged: (county) {
              if (county != null) controller.selectCounty(county);
            },
          ),
        ),
      ),
    );
  }
}

class _PageHead extends StatelessWidget {
  const _PageHead({required this.controller});

  final WeatherController controller;

  @override
  Widget build(BuildContext context) {
    final category = controller.category;
    final title = category == ExplorerCategory.overview
        ? '今天，天氣如何？'
        : category.label;
    return Wrap(
      spacing: Gap.l,
      runSpacing: Gap.m,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                key: const ValueKey('page-title'),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: Gap.xs),
            Text(_subtitle(category)),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            OriginTag(
              key: const ValueKey('page-origin'),
              origin: controller.origin,
            ),
            const SizedBox(height: Gap.xs),
            Text(
              '${formatTaiwanLongDate(controller.now())}・所有時間 UTC+8',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ],
    );
  }
}
