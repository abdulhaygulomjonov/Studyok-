import 'package:flutter/material.dart';
import 'screens/focus_screen.dart';
import 'screens/garden_screen.dart';
import 'screens/plan_screen.dart';
import 'screens/stats_screen.dart';
import 'services/mindlog_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MindLogApp());
}

class MindLogApp extends StatefulWidget {
  const MindLogApp({super.key, this.controller});

  final MindLogController? controller;

  @override
  State<MindLogApp> createState() => _MindLogAppState();
}

class _MindLogAppState extends State<MindLogApp> with WidgetsBindingObserver {
  late final MindLogController _controller;
  late final bool _ownsController;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? MindLogController();
    _controller.init();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _controller.handleAppPaused();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final seed = _controller.accentColor;
        return MaterialApp(
          title: 'StudyNoodle',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: seed,
              surface: const Color(0xFFF8F6F0),
            ),
            scaffoldBackgroundColor: const Color(0xFFF6F3EC),
          ),
          home: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 720;
              final screens = [
                FocusScreen(controller: _controller),
                GardenScreen(controller: _controller),
                PlanScreen(
                  controller: _controller,
                  onStartTaskFocus: () => setState(() => _tabIndex = 0),
                ),
                StatsScreen(controller: _controller),
              ];

              return Scaffold(
                appBar: AppBar(
                  title: const Text(
                    'StudyNoodle',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  actions: [
                    Padding(
                      padding: const EdgeInsets.only(right: 14),
                      child: Center(
                        child: Text(
                          '${_controller.todayMinutes} daq bugun',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
                body: isWide
                    ? Row(
                        children: [
                          NavigationRail(
                            selectedIndex: _tabIndex,
                            onDestinationSelected: (i) => setState(() => _tabIndex = i),
                            labelType: NavigationRailLabelType.all,
                            destinations: const [
                              NavigationRailDestination(
                                icon: Icon(Icons.timer_outlined),
                                selectedIcon: Icon(Icons.timer),
                                label: Text('Fokus'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.park_outlined),
                                selectedIcon: Icon(Icons.park),
                                label: Text('Bog‘'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.checklist_outlined),
                                selectedIcon: Icon(Icons.checklist),
                                label: Text('Reja'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.bar_chart_outlined),
                                selectedIcon: Icon(Icons.bar_chart),
                                label: Text('Statistika'),
                              ),
                            ],
                          ),
                          const VerticalDivider(width: 1),
                          Expanded(child: screens[_tabIndex]),
                        ],
                      )
                    : screens[_tabIndex],
                bottomNavigationBar: isWide
                    ? null
                    : NavigationBar(
                        selectedIndex: _tabIndex,
                        onDestinationSelected: (i) => setState(() => _tabIndex = i),
                        destinations: const [
                          NavigationDestination(
                            icon: Icon(Icons.timer_outlined),
                            selectedIcon: Icon(Icons.timer),
                            label: 'Fokus',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.park_outlined),
                            selectedIcon: Icon(Icons.park),
                            label: 'Bog‘',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.checklist_outlined),
                            selectedIcon: Icon(Icons.checklist),
                            label: 'Reja',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.bar_chart_outlined),
                            selectedIcon: Icon(Icons.bar_chart),
                            label: 'Statistika',
                          ),
                        ],
                      ),
              );
            },
          ),
        );
      },
    );
  }
}
