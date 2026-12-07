import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StudyNoodleApp());
}

enum TreeSpecies {
  scholarsOak('Olim eman', Color(0xFF4C9574), Color(0xFF7BC49A)),
  cherryBlossom('Sakura', Color(0xFFD87C9C), Color(0xFFF6B7CB)),
  lilacDream('Siren orzusi', Color(0xFF8C72B8), Color(0xFFC5B3E6)),
  ivorySun('Quyosh daraxti', Color(0xFFD49B38), Color(0xFFF4D078)),
  crystalTime('Billur daraxt', Color(0xFF4E97B8), Color(0xFF9CD8F0)),
  cosmos('Kosmos daraxti', Color(0xFF5D539E), Color(0xFFA79DF0));

  const TreeSpecies(this.label, this.primaryColor, this.highlightColor);
  final String label;
  final Color primaryColor;
  final Color highlightColor;
}

enum IslandTheme {
  meadow('O‘tloq', Color(0xFFEDF4EC), Color(0xFF7BB369), Color(0xFF6B5344)),
  emerald('Zumrad', Color(0xFFE4F3EE), Color(0xFF4A9B7F), Color(0xFF5A4A42)),
  moonlight('Oydin tun', Color(0xFF1F273B), Color(0xFF4B7F78), Color(0xFF3E3B4F)),
  sakura('Sakura', Color(0xFFFCF0F4), Color(0xFF89B87A), Color(0xFF755754)),
  cosmic('Kosmos', Color(0xFF17142B), Color(0xFF6B5FA8), Color(0xFF352F56));

  const IslandTheme(this.label, this.skyColor, this.grassColor, this.rockColor);
  final String label;
  final Color skyColor;
  final Color grassColor;
  final Color rockColor;
}

enum NoodleHat {
  none('Oddiy'),
  headphones('Quloqchin'),
  graduate('Bitiruvchi'),
  wizard('Sehrgar'),
  party('Bayram'),
  zen('Zen');

  const NoodleHat(this.label);
  final String label;
}

class FocusSessionRecord {
  const FocusSessionRecord({
    required this.subject,
    required this.durationMinutes,
    required this.treeSpecies,
    required this.completedAt,
  });

  final String subject;
  final int durationMinutes;
  final TreeSpecies treeSpecies;
  final DateTime completedAt;
}

class StudyTask {
  const StudyTask({
    required this.id,
    required this.title,
    required this.subject,
    required this.targetMinutes,
    this.isCompleted = false,
  });

  final String id;
  final String title;
  final String subject;
  final int targetMinutes;
  final bool isCompleted;

  StudyTask copyWith({bool? isCompleted}) => StudyTask(
        id: id,
        title: title,
        subject: subject,
        targetMinutes: targetMinutes,
        isCompleted: isCompleted ?? this.isCompleted,
      );
}

class ExamCountdown {
  const ExamCountdown({
    required this.id,
    required this.title,
    required this.subject,
    required this.examDate,
    required this.targetHours,
  });

  final String id;
  final String title;
  final String subject;
  final DateTime examDate;
  final int targetHours;

  int get daysRemaining {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(examDate.year, examDate.month, examDate.day);
    return target.difference(today).inDays;
  }
}

class StudyNoodleApp extends StatefulWidget {
  const StudyNoodleApp({super.key});

  @override
  State<StudyNoodleApp> createState() => _StudyNoodleAppState();
}

class _StudyNoodleAppState extends State<StudyNoodleApp> with WidgetsBindingObserver {
  static const List<Color> _accentColors = [
    Color(0xFF4C9574),
    Color(0xFF3E6B89),
    Color(0xFF8C6BB1),
    Color(0xFFC96F63),
    Color(0xFFD1933A),
    Color(0xFF4F8A8B),
    Color(0xFFB86B8F),
    Color(0xFF5D6D7E),
  ];

  int _tabIndex = 0;
  int _focusMinutes = 25;
  int _remainingSeconds = 25 * 60;
  bool _isRunning = false;
  bool _isStrictMode = false;
  bool _strictInterrupted = false;
  String _currentSubject = 'Matematika';
  String? _activeSound;
  TreeSpecies _selectedTree = TreeSpecies.scholarsOak;
  IslandTheme _selectedIsland = IslandTheme.meadow;
  NoodleHat _selectedHat = NoodleHat.none;
  int _accentIndex = 0;
  int _waterCups = 2;
  int _coffeeCups = 1;
  Timer? _ticker;

  final List<FocusSessionRecord> _sessions = [];
  final List<StudyTask> _tasks = [
    const StudyTask(
      id: 't1',
      title: 'Test savollarini ishlash',
      subject: 'Matematika',
      targetMinutes: 25,
    ),
    const StudyTask(
      id: 't2',
      title: 'Konspekt takrorlash',
      subject: 'Biologiya',
      targetMinutes: 50,
    ),
  ];
  final List<ExamCountdown> _exams = [
    ExamCountdown(
      id: 'e1',
      title: 'Yakuniy imtihon',
      subject: 'Matematika',
      examDate: DateTime.now().add(const Duration(days: 18)),
      targetHours: 30,
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _isRunning && _isStrictMode) {
      _giveUpTimer(fromStrictMode: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  double get _progress {
    final total = _focusMinutes * 60;
    if (total <= 0) return 0;
    return ((total - _remainingSeconds) / total).clamp(0.0, 1.0);
  }

  String get _formattedRemaining {
    final m = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  int get _todayMinutes {
    final now = DateTime.now();
    return _sessions
        .where((s) =>
            s.completedAt.year == now.year &&
            s.completedAt.month == now.month &&
            s.completedAt.day == now.day)
        .fold(0, (sum, s) => sum + s.durationMinutes);
  }

  int get _totalMinutes => _sessions.fold(0, (sum, s) => sum + s.durationMinutes);

  double _hoursForSubject(String subject) {
    final mins = _sessions
        .where((s) => s.subject.toLowerCase() == subject.toLowerCase())
        .fold(0, (sum, s) => sum + s.durationMinutes);
    return mins / 60.0;
  }

  void _startTimer() {
    if (_isRunning) return;
    setState(() {
      _strictInterrupted = false;
      _isRunning = true;
    });
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remainingSeconds > 1) {
        setState(() => _remainingSeconds--);
      } else {
        _completeSession();
      }
    });
  }

  void _pauseTimer() {
    _ticker?.cancel();
    setState(() => _isRunning = false);
  }

  void _giveUpTimer({bool fromStrictMode = false}) {
    _ticker?.cancel();
    setState(() {
      _isRunning = false;
      _remainingSeconds = _focusMinutes * 60;
      _strictInterrupted = fromStrictMode;
    });
  }

  void _completeSession() {
    _ticker?.cancel();
    setState(() {
      _isRunning = false;
      _remainingSeconds = _focusMinutes * 60;
      _sessions.insert(
        0,
        FocusSessionRecord(
          subject: _currentSubject,
          durationMinutes: _focusMinutes,
          treeSpecies: _selectedTree,
          completedAt: DateTime.now(),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final seed = _accentColors[_accentIndex % _accentColors.length];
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
      home: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('StudyNoodle', style: TextStyle(fontWeight: FontWeight.w800)),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Center(
                  child: Text(
                    '$_todayMinutes daq bugun',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
          body: IndexedStack(
            index: _tabIndex,
            children: [
              _buildFocusScreen(),
              _buildGardenScreen(),
              _buildPlanScreen(context),
              _buildStatsScreen(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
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
        ),
      ),
    );
  }

  Widget _buildFocusScreen() {
    final isDarkSky = _selectedIsland.skyColor.computeLuminance() < 0.3;
    final headerTextColor = isDarkSky ? Colors.white : const Color(0xFF1F2A24);
    const subjects = ['Matematika', 'Biologiya', 'Ingliz tili', 'Tarix', 'Dasturlash'];
    const sounds = [
      ('Yomg‘ir', Icons.water_drop_outlined),
      ('Kafe', Icons.coffee_outlined),
      ('Gulxan', Icons.local_fire_department_outlined),
      ('To‘lqin', Icons.waves_outlined),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        if (_strictInterrupted)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.red),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Qat’iy rejimda ilovadan chiqqaningiz uchun sessiya bekor qilindi.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          decoration: BoxDecoration(
            color: _selectedIsland.skyColor,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Chip(
                    label: Text(_currentSubject),
                    avatar: const Icon(Icons.menu_book_rounded, size: 16),
                  ),
                  Row(
                    children: [
                      Text(
                        'Qat’iy rejim',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: headerTextColor,
                        ),
                      ),
                      Switch(
                        value: _isStrictMode,
                        onChanged: _isRunning
                            ? null
                            : (v) => setState(() => _isStrictMode = v),
                      ),
                    ],
                  ),
                ],
              ),
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CustomPaint(
                    painter: _IslandPainter(
                      islandTheme: _selectedIsland,
                      treeSpecies: _selectedTree,
                      growthProgress: _isRunning ? _progress : 0.15,
                      plantedCount: _sessions.length,
                    ),
                    size: const Size(double.infinity, 220),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 16, bottom: 18),
                    child: SizedBox(
                      width: 74,
                      height: 74,
                      child: CustomPaint(
                        painter: _NoodlePainter(
                          hat: _selectedHat,
                          isFocusing: _isRunning,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _formattedRemaining,
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                  color: headerTextColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _isRunning
                    ? '${_selectedTree.label} o‘smoqda...'
                    : 'Fokusni boshlang va daraxt eking',
                style: TextStyle(fontSize: 13, color: headerTextColor.withOpacity(0.75)),
              ),
              const SizedBox(height: 16),
              if (!_isRunning) ...[
                Wrap(
                  spacing: 8,
                  children: [15, 25, 50, 90].map((m) {
                    return ChoiceChip(
                      label: Text('$m daq'),
                      selected: _focusMinutes == m,
                      onSelected: (_) => setState(() {
                        _focusMinutes = m;
                        _remainingSeconds = m * 60;
                      }),
                    );
                  }).toList(),
                ),
                Slider(
                  value: _focusMinutes.toDouble(),
                  min: 5,
                  max: 120,
                  divisions: 23,
                  label: '$_focusMinutes daqiqa',
                  onChanged: (v) => setState(() {
                    _focusMinutes = v.round();
                    _remainingSeconds = _focusMinutes * 60;
                  }),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!_isRunning)
                    FilledButton.icon(
                      onPressed: _startTimer,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Boshlash'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                      ),
                    )
                  else ...[
                    FilledButton.tonalIcon(
                      onPressed: _pauseTimer,
                      icon: const Icon(Icons.pause_rounded),
                      label: const Text('Pauza'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: () => _giveUpTimer(),
                      icon: const Icon(Icons.stop_rounded),
                      label: const Text('To‘xtatish'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Fan tanlash', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: subjects.map((subj) {
                    return ChoiceChip(
                      label: Text(subj),
                      selected: _currentSubject == subj,
                      onSelected: (_) => setState(() => _currentSubject = subj),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Fokus tovushlari', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: sounds.map((item) {
                    return FilterChip(
                      avatar: Icon(item.$2, size: 18),
                      label: Text(item.$1),
                      selected: _activeSound == item.$1,
                      onSelected: (_) => setState(() {
                        _activeSound = _activeSound == item.$1 ? null : item.$1;
                      }),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.local_drink_outlined),
                  title: Text('$_waterCups stakan suv'),
                  subtitle: const Text('Kunlik me’yor'),
                  trailing: IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () => setState(() => _waterCups++),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.coffee_outlined),
                  title: Text('$_coffeeCups chashka'),
                  subtitle: const Text('Qahva / Choy'),
                  trailing: IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () => setState(() => _coffeeCups++),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGardenScreen() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _selectedIsland.skyColor,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${_selectedIsland.label} oroli',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _selectedIsland.skyColor.computeLuminance() < 0.3
                          ? Colors.white
                          : const Color(0xFF1F2A24),
                    ),
                  ),
                  Chip(
                    avatar: const Icon(Icons.park_outlined, size: 16),
                    label: Text('${_sessions.length} ta daraxt'),
                  ),
                ],
              ),
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CustomPaint(
                    painter: _IslandPainter(
                      islandTheme: _selectedIsland,
                      treeSpecies: _selectedTree,
                      growthProgress: 1.0,
                      plantedCount: _sessions.length,
                    ),
                    size: const Size(double.infinity, 220),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 16, bottom: 18),
                    child: SizedBox(
                      width: 74,
                      height: 74,
                      child: CustomPaint(
                        painter: _NoodlePainter(
                          hat: _selectedHat,
                          isFocusing: _todayMinutes > 0,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Orol mavzusi', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: IslandTheme.values.map((theme) {
                    return ChoiceChip(
                      label: Text(theme.label),
                      selected: _selectedIsland == theme,
                      onSelected: (_) => setState(() => _selectedIsland = theme),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Daraxt turi', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: TreeSpecies.values.map((tree) {
                    return ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: tree.primaryColor, radius: 7),
                      label: Text(tree.label),
                      selected: _selectedTree == tree,
                      onSelected: (_) => setState(() => _selectedTree = tree),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Noodle garderobi', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: NoodleHat.values.map((hat) {
                    return ChoiceChip(
                      label: Text(hat.label),
                      selected: _selectedHat == hat,
                      onSelected: (_) => setState(() => _selectedHat = hat),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPlanScreen(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Imtihonlar sanagichi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            FilledButton.tonalIcon(
              onPressed: () => _showAddExamDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('Imtihon'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ..._exams.map((exam) {
          final studied = _hoursForSubject(exam.subject);
          final ratio = (studied / exam.targetHours).clamp(0.0, 1.0);
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${exam.title} (${exam.subject})',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                      Chip(label: Text('${exam.daysRemaining} kun qoldi')),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: () => setState(() => _exams.removeWhere((e) => e.id == exam.id)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(value: ratio, minHeight: 8, borderRadius: BorderRadius.circular(8)),
                  const SizedBox(height: 6),
                  Text('${studied.toStringAsFixed(1)} / ${exam.targetHours} soat', style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Kunlik vazifalar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            FilledButton.tonalIcon(
              onPressed: () => _showAddTaskDialog(context),
              icon: const Icon(Icons.add_task),
              label: const Text('Vazifa'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ..._tasks.map((task) {
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Checkbox(
                value: task.isCompleted,
                onChanged: (_) => setState(() {
                  final i = _tasks.indexWhere((t) => t.id == task.id);
                  if (i != -1) _tasks[i] = task.copyWith(isCompleted: !task.isCompleted);
                }),
              ),
              title: Text(
                task.title,
                style: TextStyle(decoration: task.isCompleted ? TextDecoration.lineThrough : null),
              ),
              subtitle: Text('${task.subject} • ${task.targetMinutes} daqiqa'),
              trailing: IconButton(
                icon: const Icon(Icons.play_circle_outline),
                onPressed: () => setState(() {
                  _currentSubject = task.subject;
                  _focusMinutes = task.targetMinutes;
                  _remainingSeconds = task.targetMinutes * 60;
                  _tabIndex = 0;
                }),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildStatsScreen() {
    final subjectTotals = <String, int>{};
    for (final s in _sessions) {
      subjectTotals[s.subject] = (subjectTotals[s.subject] ?? 0) + s.durationMinutes;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Row(
          children: [
            Expanded(child: _StatCard(title: 'Bugun', value: '$_todayMinutes daq', icon: Icons.today_rounded)),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                title: 'Jami',
                value: '${(_totalMinutes / 60).toStringAsFixed(1)} soat',
                icon: Icons.timer_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: _StatCard(title: 'Daraxtlar', value: '${_sessions.length}', icon: Icons.park_outlined)),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Fanlar bo‘yicha taqsimot', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 10),
                if (subjectTotals.isEmpty)
                  const Text('Statistika sessiyalar yakunlangach paydo bo‘ladi.')
                else
                  ...subjectTotals.entries.map((e) {
                    final total = _totalMinutes == 0 ? 1 : _totalMinutes;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text('${e.value} daq'),
                            ],
                          ),
                          const SizedBox(height: 4),
                          LinearProgressIndicator(
                            value: (e.value / total).clamp(0.0, 1.0),
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Ilova rangi (8 xil)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: List.generate(_accentColors.length, (i) {
                    return GestureDetector(
                      onTap: () => setState(() => _accentIndex = i),
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: _accentColors[i],
                        child: _accentIndex == i
                            ? const Icon(Icons.check, color: Colors.white, size: 18)
                            : null,
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showAddTaskDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final subjectCtrl = TextEditingController(text: 'Matematika');
    var mins = 25;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Yangi vazifa'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Vazifa nomi')),
              const SizedBox(height: 8),
              TextField(controller: subjectCtrl, decoration: const InputDecoration(labelText: 'Fan')),
              const SizedBox(height: 12),
              Text('Davomiyligi: $mins daqiqa'),
              Slider(
                value: mins.toDouble(),
                min: 10,
                max: 90,
                divisions: 16,
                onChanged: (v) => setDialogState(() => mins = v.round()),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Bekor qilish')),
            FilledButton(
              onPressed: () {
                final title = titleCtrl.text.trim();
                if (title.isNotEmpty) {
                  setState(() {
                    _tasks.insert(
                      0,
                      StudyTask(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        title: title,
                        subject: subjectCtrl.text.trim().isEmpty ? 'Umumiy' : subjectCtrl.text.trim(),
                        targetMinutes: mins,
                      ),
                    );
                  });
                }
                Navigator.pop(ctx);
              },
              child: const Text('Qo‘shish'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddExamDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final subjectCtrl = TextEditingController(text: 'Matematika');
    var days = 14;
    var hours = 20;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Yangi imtihon'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Imtihon nomi')),
              const SizedBox(height: 8),
              TextField(controller: subjectCtrl, decoration: const InputDecoration(labelText: 'Fan')),
              const SizedBox(height: 12),
              Text('Necha kundan keyin: $days kun'),
              Slider(value: days.toDouble(), min: 1, max: 120, onChanged: (v) => setDialogState(() => days = v.round())),
              Text('Maqsad: $hours soat'),
              Slider(
                value: hours.toDouble(),
                min: 5,
                max: 100,
                divisions: 19,
                onChanged: (v) => setDialogState(() => hours = v.round()),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Bekor qilish')),
            FilledButton(
              onPressed: () {
                final title = titleCtrl.text.trim();
                if (title.isNotEmpty) {
                  setState(() {
                    _exams.add(
                      ExamCountdown(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        title: title,
                        subject: subjectCtrl.text.trim().isEmpty ? 'Umumiy' : subjectCtrl.text.trim(),
                        examDate: DateTime.now().add(Duration(days: days)),
                        targetHours: hours,
                      ),
                    );
                  });
                }
                Navigator.pop(ctx);
              },
              child: const Text('Saqlash'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.title, required this.value, required this.icon});

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        child: Column(
          children: [
            Icon(icon, size: 22),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(title, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _IslandPainter extends CustomPainter {
  _IslandPainter({
    required this.islandTheme,
    required this.treeSpecies,
    required this.growthProgress,
    required this.plantedCount,
  });

  final IslandTheme islandTheme;
  final TreeSpecies treeSpecies;
  final double growthProgress;
  final int plantedCount;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final islandY = size.height * 0.72;

    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, size.height * 0.92), width: 150, height: 18),
      Paint()
        ..color = Colors.black.withOpacity(0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    final rockPath = Path()
      ..moveTo(cx - 95, islandY)
      ..quadraticBezierTo(cx - 72, islandY + 42, cx - 18, islandY + 52)
      ..quadraticBezierTo(cx, islandY + 58, cx + 22, islandY + 50)
      ..quadraticBezierTo(cx + 76, islandY + 40, cx + 95, islandY)
      ..close();
    canvas.drawPath(rockPath, Paint()..color = islandTheme.rockColor);

    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, islandY), width: 196, height: 36),
      Paint()..color = islandTheme.grassColor,
    );

    final miniOffsets = [
      Offset(cx - 64, islandY - 4),
      Offset(cx + 62, islandY - 3),
      Offset(cx - 42, islandY + 4),
      Offset(cx + 40, islandY + 5),
    ];
    for (var i = 0; i < math.min(plantedCount, miniOffsets.length); i++) {
      final b = miniOffsets[i];
      canvas.drawLine(
        b,
        Offset(b.dx, b.dy - 14),
        Paint()
          ..color = const Color(0xFF6B4C35)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        Offset(b.dx, b.dy - 18),
        8,
        Paint()..color = treeSpecies.primaryColor.withOpacity(0.85),
      );
    }

    final growth = 0.22 + (growthProgress * 0.78);
    final base = Offset(cx, islandY - 6);
    final top = Offset(base.dx, base.dy - (24 + growth * 68));
    canvas.drawLine(
      base,
      top,
      Paint()
        ..color = const Color(0xFF6B4C35)
        ..strokeWidth = 4 + growth * 7
        ..strokeCap = StrokeCap.round,
    );

    if (growth < 0.35) {
      final leaf = Paint()..color = treeSpecies.highlightColor;
      canvas.drawOval(Rect.fromCenter(center: Offset(top.dx - 8, top.dy - 2), width: 14, height: 8), leaf);
      canvas.drawOval(Rect.fromCenter(center: Offset(top.dx + 8, top.dy - 2), width: 14, height: 8), leaf);
      return;
    }

    final r = 18 + (growth * 28);
    final mainLeaf = Paint()..color = treeSpecies.primaryColor;
    canvas.drawCircle(Offset(top.dx - r * 0.55, top.dy + r * 0.12), r * 0.68, mainLeaf);
    canvas.drawCircle(Offset(top.dx + r * 0.55, top.dy + r * 0.12), r * 0.68, mainLeaf);
    canvas.drawCircle(Offset(top.dx, top.dy - r * 0.22), r * 0.85, mainLeaf);
    canvas.drawCircle(
      Offset(top.dx - r * 0.18, top.dy - r * 0.38),
      r * 0.45,
      Paint()..color = treeSpecies.highlightColor,
    );
  }

  @override
  bool shouldRepaint(covariant _IslandPainter old) =>
      old.islandTheme != islandTheme ||
      old.treeSpecies != treeSpecies ||
      old.growthProgress != growthProgress ||
      old.plantedCount != plantedCount;
}

class _NoodlePainter extends CustomPainter {
  _NoodlePainter({required this.hat, required this.isFocusing});

  final NoodleHat hat;
  final bool isFocusing;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.58;
    final r = size.width * 0.34;

    if (isFocusing) {
      canvas.drawCircle(
        Offset(cx, cy),
        r * 1.25,
        Paint()
          ..color = const Color(0xFFFFD88A).withOpacity(0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
    }

    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy), width: r * 2.1, height: r * 1.75),
      Paint()..color = const Color(0xFFF3B199),
    );

    final eye = Paint()..color = const Color(0xFF2B2320);
    canvas.drawCircle(Offset(cx - r * 0.35, cy + r * 0.05), r * 0.11, eye);
    canvas.drawCircle(Offset(cx + r * 0.35, cy + r * 0.05), r * 0.11, eye);

    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, cy + r * 0.22), width: r * 0.44, height: r * 0.26),
      0.2,
      2.7,
      false,
      Paint()
        ..color = const Color(0xFF2B2320)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    if (hat == NoodleHat.none) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy - r * 0.96), width: r * 0.38, height: r * 0.22),
        Paint()..color = const Color(0xFF5FA876),
      );
    } else if (hat == NoodleHat.graduate) {
      final path = Path()
        ..moveTo(cx, cy - r * 1.25)
        ..lineTo(cx + r * 0.9, cy - r * 0.92)
        ..lineTo(cx, cy - r * 0.62)
        ..lineTo(cx - r * 0.9, cy - r * 0.92)
        ..close();
      canvas.drawPath(path, Paint()..color = const Color(0xFF2E4359));
    } else if (hat == NoodleHat.wizard) {
      final cone = Path()
        ..moveTo(cx, cy - r * 1.5)
        ..lineTo(cx + r * 0.72, cy - r * 0.74)
        ..lineTo(cx - r * 0.72, cy - r * 0.74)
        ..close();
      final p = Paint()..color = const Color(0xFF473B8C);
      canvas.drawPath(cone, p);
      canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy - r * 0.74), width: r * 1.75, height: r * 0.24), p);
    } else if (hat == NoodleHat.headphones) {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, cy - r * 0.1), width: r * 2.15, height: r * 1.9),
        3.2,
        3.0,
        false,
        Paint()
          ..color = const Color(0xFF5C4B8A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    } else if (hat == NoodleHat.party) {
      final cone = Path()
        ..moveTo(cx, cy - r * 1.45)
        ..lineTo(cx + r * 0.48, cy - r * 0.76)
        ..lineTo(cx - r * 0.48, cy - r * 0.76)
        ..close();
      canvas.drawPath(cone, Paint()..color = const Color(0xFFE06C57));
    } else if (hat == NoodleHat.zen) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy - r * 1.1), width: r * 1.15, height: r * 0.3),
        Paint()
          ..color = const Color(0xFF9AC9A6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _NoodlePainter old) => old.hat != hat || old.isFocusing != isFocusing;
}
