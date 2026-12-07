import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GodOfWarThreeApp());
}

enum DifficultyLevel {
  spartan('SPARTAN (EASY)', 140, 1.25),
  god('GOD (NORMAL)', 100, 1.0),
  titan('TITAN (HARD)', 85, 0.85),
  chaos('CHAOS (VERY HARD)', 70, 0.72);

  final String label;
  final int enemyHp;
  final double damageMultiplier;

  const DifficultyLevel(this.label, this.enemyHp, this.damageMultiplier);
}

class StoryScene {
  final String title;
  final String subtitle;
  final String quote;
  final List<Color> gradient;

  const StoryScene({
    required this.title,
    required this.subtitle,
    required this.quote,
    required this.gradient,
  });
}

class EnemyUnit {
  int id;
  String name;
  double x;
  double hp;
  double maxHp;
  double hitFlash;

  EnemyUnit({
    required this.id,
    required this.name,
    required this.x,
    required this.hp,
    required this.maxHp,
    this.hitFlash = 0,
  });
}

class GodOfWarThreeApp extends StatelessWidget {
  const GodOfWarThreeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GOD OF WAR III • MOBILE',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFB91C1C),
          brightness: Brightness.dark,
          surface: const Color(0xFF140D0D),
        ),
        scaffoldBackgroundColor: const Color(0xFF090607),
      ),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const GowTitleScreen(),
    );
  }
}

class GowTitleScreen extends StatefulWidget {
  const GowTitleScreen({super.key});

  @override
  State<GowTitleScreen> createState() => _GowTitleScreenState();
}

class _GowTitleScreenState extends State<GowTitleScreen>
    with SingleTickerProviderStateMixin {
  DifficultyLevel _difficulty = DifficultyLevel.god;
  bool _musicEnabled = true;
  bool _hasSavedGame = false;
  late final AnimationController _emberController;

  @override
  void initState() {
    super.initState();
    _emberController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();
    _loadPrefs();
  }

  @override
  void dispose() {
    _emberController.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final diffName = prefs.getString('gow3_diff') ?? DifficultyLevel.god.name;
    final music = prefs.getBool('gow3_music') ?? true;
    final savedWave = prefs.getInt('gow3_saved_wave') ?? 0;
    if (!mounted) return;
    setState(() {
      _difficulty = DifficultyLevel.values.firstWhere(
        (d) => d.name == diffName,
        orElse: () => DifficultyLevel.god,
      );
      _musicEnabled = music;
      _hasSavedGame = savedWave > 0;
    });
  }

  Future<void> _savePrefs({int? wave}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('gow3_diff', _difficulty.name);
    await prefs.setBool('gow3_music', _musicEnabled);
    if (wave != null) {
      await prefs.setInt('gow3_saved_wave', wave);
    }
  }

  void _startNewGame() {
    _savePrefs(wave: 1);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GowStoryAndCombatScreen(
          difficulty: _difficulty,
          musicEnabled: _musicEnabled,
          startingWave: 1,
        ),
      ),
    ).then((_) => _loadPrefs());
  }

  void _continueGame() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GowStoryAndCombatScreen(
          difficulty: _difficulty,
          musicEnabled: _musicEnabled,
          startingWave: 1,
        ),
      ),
    );
  }

  void _openOptions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1A1012),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'إعدادات الصعوبة والموسيقى (OPTIONS)',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 14),
                  ...DifficultyLevel.values.map(
                    (lvl) => ListTile(
                      leading: Icon(
                        _difficulty == lvl
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: const Color(0xFFEF4444),
                      ),
                      title: Text(lvl.label),
                      onTap: () {
                        setState(() => _difficulty = lvl);
                        setModalState(() {});
                        _savePrefs();
                      },
                    ),
                  ),
                  SwitchListTile(
                    value: _musicEnabled,
                    activeTrackColor: const Color(0xFFEF4444),
                    title: const Text('موسيقى أوليمبوس الملحمية'),
                    onChanged: (val) {
                      setState(() => _musicEnabled = val);
                      setModalState(() {});
                      _savePrefs();
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.35, -0.25),
                radius: 1.2,
                colors: [
                  Color(0xFF7F1D1D),
                  Color(0xFF2A090B),
                  Color(0xFF070506),
                ],
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _emberController,
            builder: (_, __) {
              return CustomPaint(
                painter: _EmberParticlesPainter(_emberController.value),
              );
            },
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'GOD OF WAR',
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                            color: Color(0xFFFCA5A5),
                          ),
                        ),
                        const Text(
                          'III • OLYMPUS ASCENSION',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                            color: Color(0xFFFBBF24),
                          ),
                        ),
                        const SizedBox(height: 24),
                        _MenuActionButton(
                          label: 'NEW GAME',
                          subtitle: 'بدء المقدمة والمشاهد والقتال',
                          highlighted: true,
                          onTap: _startNewGame,
                        ),
                        const SizedBox(height: 10),
                        _MenuActionButton(
                          label: 'LOAD',
                          subtitle: _hasSavedGame ? 'متابعة التقدم المحفوظ' : 'لا يوجد حفظ سابق',
                          onTap: _continueGame,
                        ),
                        const SizedBox(height: 10),
                        _MenuActionButton(
                          label: 'OPTIONS',
                          subtitle: 'الصعوبة: ${_difficulty.label}',
                          onTap: _openOptions,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 5,
                    child: CustomPaint(
                      painter: _KratosEmblemPainter(),
                      child: const SizedBox(height: 260),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuActionButton extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool highlighted;
  final VoidCallback onTap;

  const _MenuActionButton({
    required this.label,
    required this.subtitle,
    this.highlighted = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlighted
          ? const Color(0xFF991B1B).withValues(alpha: 0.55)
          : Colors.white.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: highlighted ? const Color(0xFFEF4444) : Colors.white24,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class GowStoryAndCombatScreen extends StatefulWidget {
  final DifficultyLevel difficulty;
  final bool musicEnabled;
  final int startingWave;

  const GowStoryAndCombatScreen({
    super.key,
    required this.difficulty,
    required this.musicEnabled,
    required this.startingWave,
  });

  @override
  State<GowStoryAndCombatScreen> createState() => _GowStoryAndCombatScreenState();
}

class _GowStoryAndCombatScreenState extends State<GowStoryAndCombatScreen>
    with TickerProviderStateMixin {
  static const List<StoryScene> _introScenes = [
    StoryScene(
      title: 'THE MOUNTAIN & OLYMPUS',
      subtitle: 'المقدمة: صعود الجبل نحو عرش زيوس',
      quote: '"My vengeance ends now."',
      gradient: [Color(0xFF3B0D11), Color(0xFF1A1318), Color(0xFF08070A)],
    ),
    StoryScene(
      title: 'ZEUS & THE TITANS',
      subtitle: 'مشهد المعركة الكبرى ضد آلهة أوليمبوس',
      quote: '"ZEUS! YOUR SON HAS RETURNED! I BRING THE DESTRUCTION OF OLYMPUS!"',
      gradient: [Color(0xFF1E3A5F), Color(0xFF3B1219), Color(0xFF09070B)],
    ),
    StoryScene(
      title: 'BLADES OF ATHENA',
      subtitle: 'انطلاق القتال المباشر على جبل أوليمبوس',
      quote: '"THE TITANS WILL FAIL AGAIN!"',
      gradient: [Color(0xFF6B1D14), Color(0xFF281214), Color(0xFF080607)],
    ),
  ];

  bool _inIntro = true;
  int _sceneIndex = 0;
  Timer? _introTimer;

  double _kratosX = -0.35;
  double _kratosHp = 100;
  double _rageMeter = 35;
  int _comboCount = 0;
  int _score = 0;
  int _wave = 1;
  bool _facingRight = true;
  String _actionLabel = 'BLADES READY';
  double _slashEffect = 0;
  double _rageAuraEffect = 0;

  final List<EnemyUnit> _enemies = [];
  Timer? _gameLoopTimer;
  late final AnimationController _musicPulseController;
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _wave = widget.startingWave;
    _musicPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.musicEnabled) {
      _musicPulseController.repeat(reverse: true);
    }
    _startIntroSequence();
  }

  @override
  void dispose() {
    _introTimer?.cancel();
    _gameLoopTimer?.cancel();
    _musicPulseController.dispose();
    super.dispose();
  }

  void _startIntroSequence() {
    _introTimer?.cancel();
    _introTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted) return;
      if (_sceneIndex + 1 < _introScenes.length) {
        setState(() => _sceneIndex++);
      } else {
        timer.cancel();
        _enterCombatGameplay();
      }
    });
  }

  void _enterCombatGameplay() {
    _introTimer?.cancel();
    setState(() {
      _inIntro = false;
      _kratosHp = 100;
      _kratosX = -0.35;
      _comboCount = 0;
      _score = 0;
      _enemies.clear();
    });
    _spawnEnemyWave();

    _gameLoopTimer?.cancel();
    _gameLoopTimer = Timer.periodic(const Duration(milliseconds: 40), (_) {
      if (!mounted) return;
      setState(() {
        if (_slashEffect > 0) _slashEffect = (_slashEffect - 0.12).clamp(0.0, 1.0);
        if (_rageAuraEffect > 0) _rageAuraEffect = (_rageAuraEffect - 0.08).clamp(0.0, 1.0);

        for (final enemy in _enemies) {
          if (enemy.hitFlash > 0) {
            enemy.hitFlash = (enemy.hitFlash - 0.14).clamp(0.0, 1.0);
          }
          final dx = _kratosX - enemy.x;
          if (dx.abs() > 0.18) {
            enemy.x += dx.sign * 0.008;
          } else if (_rng.nextDouble() < 0.04) {
            _kratosHp = (_kratosHp - (3.5 * widget.difficulty.damageMultiplier))
                .clamp(0.0, 100.0);
            _actionLabel = 'ENEMY STRIKE!';
          }
        }

        _enemies.removeWhere((e) => e.hp <= 0);
      });

      if (_kratosHp <= 0) {
        _showEndDialog(victory: false);
      } else if (_enemies.isEmpty) {
        setState(() {
          _wave++;
          _score += 250;
          _kratosHp = (_kratosHp + 20).clamp(0.0, 100.0);
        });
        _spawnEnemyWave();
      }
    });
  }

  void _spawnEnemyWave() {
    final count = (2 + _wave).clamp(2, 5);
    final baseHp = widget.difficulty.enemyHp + (_wave - 1) * 20;
    for (int i = 0; i < count; i++) {
      final side = i.isEven ? 0.75 : -0.75;
      _enemies.add(
        EnemyUnit(
          id: _rng.nextInt(999999),
          name: i == 0 ? 'OLYMPUS SENTINEL' : 'LEGIONNAIRE',
          x: side + (_rng.nextDouble() - 0.5) * 0.25,
          hp: baseHp.toDouble(),
          maxHp: baseHp.toDouble(),
        ),
      );
    }
  }

  void _moveKratos(double delta) {
    if (_inIntro) return;
    setState(() {
      _kratosX = (_kratosX + delta).clamp(-0.85, 0.85);
      _facingRight = delta >= 0;
    });
  }

  void _performSquareCombo() {
    if (_inIntro) return;
    setState(() {
      _slashEffect = 1.0;
      _comboCount++;
      _rageMeter = (_rageMeter + 8).clamp(0.0, 100.0);
      _actionLabel = 'BLADE SLASH (□)';
    });
    _damageEnemiesInRange(range: 0.45, damage: 24);
  }

  void _performTriangleHeavy() {
    if (_inIntro) return;
    setState(() {
      _slashEffect = 1.0;
      _comboCount += 2;
      _rageMeter = (_rageMeter + 14).clamp(0.0, 100.0);
      _actionLabel = 'PLUME OF PROMETHEUS (△)';
    });
    _damageEnemiesInRange(range: 0.55, damage: 38);
  }

  void _performJumpEvade() {
    if (_inIntro) return;
    setState(() {
      _kratosX = (_kratosX + (_facingRight ? 0.22 : -0.22)).clamp(-0.85, 0.85);
      _actionLabel = 'EVADE / JUMP (×)';
    });
  }

  void _performSpartanRage() {
    if (_inIntro || _rageMeter < 25) return;
    setState(() {
      _rageMeter = (_rageMeter - 25).clamp(0.0, 100.0);
      _rageAuraEffect = 1.0;
      _comboCount += 3;
      _kratosHp = (_kratosHp + 10).clamp(0.0, 100.0);
      _actionLabel = 'RAGE OF SPARTA (○)';
    });
    _damageEnemiesInRange(range: 1.5, damage: 55);
  }

  void _damageEnemiesInRange({required double range, required double damage}) {
    for (final enemy in _enemies) {
      if ((enemy.x - _kratosX).abs() <= range) {
        enemy.hp -= damage;
        enemy.hitFlash = 1.0;
        _score += 50;
      }
    }
  }

  void _showEndDialog({required bool victory}) {
    _gameLoopTimer?.cancel();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A0F12),
          title: Text(victory ? 'VICTORY ON OLYMPUS' : 'KRATOS HAS FALLEN'),
          content: Text(
            'الموجة: $_wave • أعلى كومبو: $_comboCount • النقاط: $_score',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
              child: const Text('القائمة الرئيسية'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                _enterCombatGameplay();
              },
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF991B1B)),
              child: const Text('إعادة القتال'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scene = _introScenes[_sceneIndex];

    return Scaffold(
      body: SafeArea(
        child: _inIntro
            ? _buildIntroView(scene)
            : Column(
                children: [
                  _buildHudBar(),
                  Expanded(child: _buildArenaView()),
                  _buildMobileControllerPad(),
                ],
              ),
      ),
    );
  }

  Widget _buildIntroView(StoryScene scene) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: scene.gradient,
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_sceneIndex + 1} / ${_introScenes.length} • ${widget.difficulty.label}',
                style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
              ),
              TextButton.icon(
                onPressed: _enterCombatGameplay,
                icon: const Icon(Icons.skip_next, color: Color(0xFFFBBF24)),
                label: const Text(
                  'تخطي إلى القتال',
                  style: TextStyle(color: Color(0xFFFBBF24), fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          Column(
            children: [
              Text(
                scene.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFCA5A5),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                scene.subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, color: Colors.white70),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.5)),
                ),
                child: Text(
                  scene.quote,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontStyle: FontStyle.italic,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const Text(
            '♪ موسيقى أوليمبوس الملحمية قيد التشغيل ♪',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildHudBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: const Color(0xFF140B0D),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'HEALTH • ${_kratosHp.toInt()}%',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFFCA5A5)),
                ),
                const SizedBox(height: 3),
                LinearProgressIndicator(
                  value: _kratosHp / 100,
                  color: const Color(0xFFDC2626),
                  backgroundColor: Colors.white12,
                ),
                const SizedBox(height: 5),
                Text(
                  'SPARTAN RAGE • ${_rageMeter.toInt()}%',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFFBBF24)),
                ),
                const SizedBox(height: 3),
                LinearProgressIndicator(
                  value: _rageMeter / 100,
                  color: const Color(0xFFF59E0B),
                  backgroundColor: Colors.white12,
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'WAVE $_wave • SCORE $_score',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
              ),
              Text(
                'COMBO: $_comboCount HITS',
                style: const TextStyle(color: Color(0xFFFBBF24), fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ],
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildArenaView() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final kratosPx = ((_kratosX + 1) / 2) * (w - 80) + 10;

        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF2E1216), Color(0xFF171115), Color(0xFF0A0708)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: 12,
                right: 14,
                child: Text(
                  _actionLabel,
                  style: const TextStyle(
                    color: Color(0xFFFCA5A5),
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
              ),
              ..._enemies.map((enemy) {
                final ex = ((enemy.x + 1) / 2) * (w - 80) + 10;
                return Positioned(
                  left: ex,
                  bottom: 24,
                  child: Column(
                    children: [
                      SizedBox(
                        width: 54,
                        child: LinearProgressIndicator(
                          value: (enemy.hp / enemy.maxHp).clamp(0.0, 1.0),
                          color: Colors.amber,
                          backgroundColor: Colors.white24,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 52,
                        height: 68,
                        decoration: BoxDecoration(
                          color: enemy.hitFlash > 0
                              ? Colors.orangeAccent
                              : const Color(0xFF334155),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white38),
                        ),
                        child: const Icon(Icons.shield, color: Colors.white, size: 28),
                      ),
                    ],
                  ),
                );
              }),
              Positioned(
                left: kratosPx,
                bottom: 24,
                child: Column(
                  children: [
                    if (_rageAuraEffect > 0)
                      Container(
                        width: 72,
                        height: 10,
                        margin: const EdgeInsets.only(bottom: 4),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: _rageAuraEffect),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 60,
                          height: 76,
                          decoration: BoxDecoration(
                            color: const Color(0xFF991B1B),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFBBF24), width: 2),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.whatshot, color: Color(0xFFFBBF24), size: 28),
                              Text(
                                'KRATOS',
                                style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                        if (_slashEffect > 0)
                          Container(
                            width: 110,
                            height: 60,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(40),
                              border: Border.all(
                                color: Colors.orangeAccent.withValues(alpha: _slashEffect),
                                width: 4,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(height: 24, color: const Color(0xFF1F1618)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMobileControllerPad() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      color: const Color(0xFF120B0D),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              _PadIconButton(
                icon: Icons.arrow_back_ios_new,
                onTap: () => _moveKratos(-0.16),
              ),
              const SizedBox(width: 10),
              _PadIconButton(
                icon: Icons.arrow_forward_ios,
                onTap: () => _moveKratos(0.16),
              ),
            ],
          ),
          Row(
            children: [
              _ActionShapeButton(
                symbol: '□',
                color: Colors.pinkAccent,
                onTap: _performSquareCombo,
              ),
              const SizedBox(width: 8),
              _ActionShapeButton(
                symbol: '△',
                color: Colors.greenAccent,
                onTap: _performTriangleHeavy,
              ),
              const SizedBox(width: 8),
              _ActionShapeButton(
                symbol: '×',
                color: Colors.lightBlueAccent,
                onTap: _performJumpEvade,
              ),
              const SizedBox(width: 8),
              _ActionShapeButton(
                symbol: '○',
                color: Colors.amberAccent,
                onTap: _performSpartanRage,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PadIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _PadIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF26171B),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 52,
          height: 52,
          child: Icon(icon, color: Colors.white),
        ),
      ),
    );
  }
}

class _ActionShapeButton extends StatelessWidget {
  final String symbol;
  final Color color;
  final VoidCallback onTap;

  const _ActionShapeButton({
    required this.symbol,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF26171B),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.8),
          ),
          child: Text(
            symbol,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

class _KratosEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFB91C1C).withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width * 0.72,
      height: size.height * 0.78,
    );
    canvas.drawRRect(RRect.fromRectXY(rect, 28, 28), paint);

    final omegaPaint = Paint()
      ..color = const Color(0xFFFBBF24).withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2 - 10),
        width: 90,
        height: 90,
      ),
      3.14 * 0.85,
      3.14 * 1.3,
      false,
      omegaPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _EmberParticlesPainter extends CustomPainter {
  final double progress;

  _EmberParticlesPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFEF4444).withValues(alpha: 0.35);
    for (int i = 0; i < 18; i++) {
      final x = ((i * 73.0) + progress * 120) % size.width;
      final y = size.height - (((progress * size.height) + i * 47.0) % size.height);
      canvas.drawCircle(Offset(x, y), 2.2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _EmberParticlesPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
