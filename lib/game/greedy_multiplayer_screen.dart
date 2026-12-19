import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

/// Fresh Live - Greedy Game screen.
///
/// This file recreates the layout shown in the user's reference image:
/// 8 circular food slots around a central 20-second round timer,
/// Salad/Pizza side labels, four bet buttons, reward bar, result history,
/// and today's reward ranking.
///
/// The game state in this screen is local/demo state. Connect the methods
/// marked with TODO to your Supabase multiplayer game RPC/realtime tables
/// before using it as a live multiplayer game.

class GreedyMultiplayerScreen extends StatefulWidget {
  const GreedyMultiplayerScreen({super.key});

  @override
  State<GreedyMultiplayerScreen> createState() =>
      _GreedyMultiplayerScreenState();
}

class _GreedyMultiplayerScreenState extends State<GreedyMultiplayerScreen>
    with TickerProviderStateMixin {
  static const Color _background = Color(0xFF100D13);
  static const Color _mint = Color(0xFFDDF4D9);
  static const Color _mintBorder = Color(0xFFB9D9B7);
  static const Color _orange = Color(0xFFFFA62B);
  static const Color _darkText = Color(0xFF39291D);

  static const List<_FoodOption> _foods = [
    _FoodOption(id: 'tomato', emoji: '🍅', multiplier: 5),
    _FoodOption(id: 'hotdog', emoji: '🌭', multiplier: 10),
    _FoodOption(id: 'skewer', emoji: '🍖🍖', multiplier: 15),
    _FoodOption(id: 'chicken', emoji: '🍗', multiplier: 25),
    _FoodOption(id: 'steak', emoji: '🥩', multiplier: 45),
    _FoodOption(id: 'carrot', emoji: '🥕', multiplier: 5),
    _FoodOption(id: 'corn', emoji: '🌽', multiplier: 5),
    _FoodOption(id: 'leaf', emoji: '🥬', multiplier: 5),
  ];

  static const List<int> _betAmounts = [1000, 5000, 10000, 50000];

  final Random _random = Random();
  final List<_ResultItem> _history = [
    const _ResultItem('hotdog', '🌭'),
    const _ResultItem('carrot', '🥕'),
    const _ResultItem('corn', '🌽'),
    const _ResultItem('hotdog', '🌭'),
    const _ResultItem('steak', '🥩'),
    const _ResultItem('corn', '🍖'),
    const _ResultItem('hotdog', '🌭'),
    const _ResultItem('leaf', '🥬'),
  ];

  Timer? _timer;
  int _seconds = 20;
  int _round = 119;
  int _selectedAmount = 1000;
  String? _selectedFood;
  int _todayReward = 0;
  int _coins = 700;
  bool _roundFinished = false;
  bool _soundOn = true;
  bool _isBettingOpen = true;
  final Map<String, int> _bets = {};

  @override
  void initState() {
    super.initState();
    _startRoundTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startRoundTimer() {
    _timer?.cancel();
    _seconds = 20;
    _roundFinished = false;
    _isBettingOpen = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_seconds > 0) {
        setState(() => _seconds--);
      } else {
        timer.cancel();
        _finishRound();
      }
    });
  }

  void _finishRound() {
    if (!mounted || _roundFinished) return;
    setState(() {
      _roundFinished = true;
      _isBettingOpen = false;
      final result = _foods[_random.nextInt(_foods.length)];
      _history.insert(0, _ResultItem(result.id, result.emoji));
      if (_history.length > 8) _history.removeLast();

      final winningBet = _bets[result.id] ?? 0;
      if (winningBet > 0) {
        final reward = winningBet * result.multiplier;
        _todayReward += reward;
        _coins += reward;
      }
    });

    // TODO: Send the result to the server and subscribe to the authoritative
    // multiplayer round result using your Supabase game service.
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() {
        _round++;
        _bets.clear();
        _selectedFood = null;
      });
      _startRoundTimer();
    });
  }

  void _selectFood(_FoodOption food) {
    if (!_isBettingOpen) {
      _showMessage('এই রাউন্ডের বেট নেওয়া বন্ধ হয়েছে');
      return;
    }
    setState(() => _selectedFood = food.id);
  }

  void _placeBet() {
    if (!_isBettingOpen) {
      _showMessage('বেট নেওয়ার সময় শেষ');
      return;
    }
    if (_selectedFood == null) {
      _showMessage('আগে একটি খাবার নির্বাচন করো');
      return;
    }
    setState(() {
      _bets[_selectedFood!] = (_bets[_selectedFood!] ?? 0) + _selectedAmount;
    });
    _showMessage('${_formatAmount(_selectedAmount)} বেট যোগ হয়েছে');
    // TODO: Call your Supabase place-bet RPC here.
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(milliseconds: 1300),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _formatAmount(int value) {
    if (value >= 1000) return '${value ~/ 1000}K';
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 620,
                    minHeight: constraints.maxHeight,
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: width < 380 ? 8 : 13,
                      vertical: 8,
                    ),
                    child: Column(
                      children: [
                        _buildTopBar(),
                        const SizedBox(height: 7),
                        _buildGameStage(width),
                        const SizedBox(height: 7),
                        _buildBetPanel(),
                        const SizedBox(height: 7),
                        _buildRewardBar(),
                        const SizedBox(height: 6),
                        _buildResultHistory(),
                        const SizedBox(height: 6),
                        _buildRankingPanel(),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        _topCircle(
          icon: Icons.power_settings_new,
          color: const Color(0xFFE85A73),
          onTap: () => Navigator.maybePop(context),
        ),
        const SizedBox(width: 8),
        _topCircle(
          icon: _soundOn ? Icons.music_note : Icons.music_off,
          color: const Color(0xFFF3A34A),
          onTap: () => setState(() => _soundOn = !_soundOn),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 43,
            decoration: BoxDecoration(
              color: const Color(0xFFF8F8F8),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: const Color(0xFFFFA34A), width: 3),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('🪙', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 7),
                Text(
                  _coins.toString(),
                  style: const TextStyle(
                    color: Color(0xFF171717),
                    fontWeight: FontWeight.w900,
                    fontSize: 19,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        _topCircle(
          icon: Icons.person,
          color: const Color(0xFFE6B94A),
          onTap: () => _showMessage('Player profile'),
        ),
        const SizedBox(width: 8),
        _topCircle(
          icon: Icons.help,
          color: const Color(0xFFE6B94A),
          onTap: _showHelp,
        ),
      ],
    );
  }

  Widget _topCircle({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        width: 39,
        height: 39,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF7C3548), width: 3),
          boxShadow: const [
            BoxShadow(color: Colors.black54, blurRadius: 5, offset: Offset(1, 2))
          ],
        ),
        child: Icon(icon, color: const Color(0xFF17140C), size: 23),
      ),
    );
  }

  Widget _buildGameStage(double screenWidth) {
    final stageHeight = (screenWidth * 1.02).clamp(360.0, 540.0).toDouble();
    return SizedBox(
      height: stageHeight,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final h = box.maxHeight;
          final center = Offset(w / 2, h * .51);
          final radiusX = w * .365;
          final radiusY = h * .325;
          final positions = <Offset>[
            Offset(center.dx - radiusX * .67, center.dy - radiusY * .78),
            Offset(center.dx, center.dy - radiusY * 1.22),
            Offset(center.dx + radiusX * .67, center.dy - radiusY * .78),
            Offset(center.dx + radiusX, center.dy),
            Offset(center.dx + radiusX * .67, center.dy + radiusY * .78),
            Offset(center.dx, center.dy + radiusY * 1.20),
            Offset(center.dx - radiusX * .67, center.dy + radiusY * .78),
            Offset(center.dx - radiusX, center.dy),
          ];
          final slotSize = (w * .205).clamp(70.0, 116.0).toDouble();
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _StagePainter()),
              ),
              // Lines from the central wheel to the eight food circles.
              for (int i = 0; i < positions.length; i++)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _SpokePainter(
                        start: center,
                        end: positions[i],
                      ),
                    ),
                  ),
                ),
              for (int i = 0; i < _foods.length; i++)
                Positioned(
                  left: positions[i].dx - slotSize / 2,
                  top: positions[i].dy - slotSize / 2,
                  width: slotSize,
                  height: slotSize,
                  child: _buildFoodSlot(_foods[i], slotSize),
                ),
              Positioned(
                left: center.dx - slotSize * .93 / 2,
                top: center.dy - slotSize * .93 / 2,
                width: slotSize * .93,
                height: slotSize * .93,
                child: _buildCenterWheel(),
              ),
              Positioned(
                left: 8,
                bottom: 1,
                child: _sideFoodLabel('🥗', 'Salad'),
              ),
              Positioned(
                right: 8,
                bottom: 1,
                child: _sideFoodLabel('🍕', 'Pizza'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFoodSlot(_FoodOption food, double size) {
    final selected = _selectedFood == food.id;
    final isRed = food.id == 'leaf';
    return GestureDetector(
      onTap: () => _selectFood(food),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFE8B8) : _mint,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected
                ? const Color(0xFFFF9B21)
                : (isRed ? const Color(0xFFE46B63) : _mintBorder),
            width: selected ? 5 : 3,
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? const Color(0xFFFFB32E).withOpacity(.7)
                  : Colors.black54,
              blurRadius: selected ? 13 : 5,
              spreadRadius: selected ? 2 : 0,
            ),
          ],
        ),
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: Center(
                child: Text(
                  food.emoji,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: size * .39),
                ),
              ),
            ),
            Container(height: 2, color: const Color(0xFFB8C9B2)),
            Expanded(
              flex: 2,
              child: Center(
                child: Text(
                  '${food.multiplier}x',
                  style: TextStyle(
                    color: _darkText,
                    fontSize: size * .25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterWheel() {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFFFFC34E), Color(0xFFEF6A2B), Color(0xFFB83D39)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: const Color(0xFFFFD36C), width: 5),
        boxShadow: const [
          BoxShadow(color: Colors.black87, blurRadius: 12, spreadRadius: 2)
        ],
      ),
      child: Container(
        margin: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFD65C3B),
          border: Border.all(color: const Color(0xFFFFD36C), width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🥬🥕🌽', style: TextStyle(fontSize: 23)),
            Text(
              'Round: $_round',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 17,
                shadows: [Shadow(color: Colors.black, blurRadius: 3)],
              ),
            ),
            const Text(
              'Select Time',
              style: TextStyle(
                color: Color(0xFFFFE56B),
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
            Text(
              _roundFinished ? 'WAIT' : '${_seconds}s',
              style: const TextStyle(
                color: Color(0xFFFFEB32),
                fontWeight: FontWeight.w900,
                fontSize: 29,
                shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sideFoodLabel(String emoji, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 54,
          height: 49,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFFFE9B5),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFB97736), width: 2),
          ),
          child: Text(emoji, style: const TextStyle(fontSize: 27)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFFF3A47C),
            border: Border.all(color: const Color(0xFF9E4939), width: 1),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBetPanel() {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 9),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFE89B), Color(0xFFB5F0D8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF6B5740), width: 2),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              _StepLabel(number: '1', text: 'Select Amount'),
              SizedBox(width: 16),
              _StepLabel(number: '2', text: 'Select Food'),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (int i = 0; i < _betAmounts.length; i++) ...[
                Expanded(
                  child: _betButton(_betAmounts[i], i),
                ),
                if (i != _betAmounts.length - 1) const SizedBox(width: 7),
              ],
            ],
          ),
          const SizedBox(height: 7),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _placeBet,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3D9D54),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 9),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: Color(0xFF226A38), width: 2),
                ),
              ),
              child: Text(
                _selectedFood == null
                    ? 'SELECT FOOD TO BET'
                    : 'BET ${_formatAmount(_selectedAmount)} ON ${_selectedFood!.toUpperCase()}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _betButton(int amount, int index) {
    final selected = _selectedAmount == amount;
    final colors = [
      const [Color(0xFF27B6F4), Color(0xFF0874C4)],
      const [Color(0xFFFFF3E9), Color(0xFFF0D6C7)],
      const [Color(0xFFFFF3E9), Color(0xFFF0D6C7)],
      const [Color(0xFFFFF3E9), Color(0xFFF0D6C7)],
    ][index];
    return InkWell(
      onTap: () => setState(() => _selectedAmount = amount),
      borderRadius: BorderRadius.circular(9),
      child: Container(
        height: 78,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: selected
                ? [const Color(0xFF37C7FF), const Color(0xFF0879C8)]
                : colors,
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? const Color(0xFF174B8D) : const Color(0xFF6E5142),
            width: 2,
          ),
          boxShadow: const [
            BoxShadow(color: Colors.black26, blurRadius: 3, offset: Offset(1, 2))
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🪙', style: TextStyle(fontSize: 27)),
            Text(
              _formatAmount(amount),
              style: TextStyle(
                color: selected ? const Color(0xFFFFD34C) : const Color(0xFFB47A16),
                fontWeight: FontWeight.w900,
                fontSize: 18,
                shadows: const [Shadow(color: Colors.black26, blurRadius: 2)],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRewardBar() {
    return Container(
      height: 53,
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFB77E), Color(0xFF8B5DBB)],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFF49305C), width: 2),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              "Today's Reward",
              style: TextStyle(
                color: Color(0xFF241B1C),
                fontWeight: FontWeight.w900,
                fontSize: 17,
              ),
            ),
          ),
          const Text('🪙', style: TextStyle(fontSize: 26)),
          const SizedBox(width: 8),
          Text(
            _todayReward.toString(),
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(width: 18),
        ],
      ),
    );
  }

  Widget _buildResultHistory() {
    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF39343B),
        border: Border.all(color: const Color(0xFF514653)),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 54,
            child: Text(
              'Result',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final item in _history.take(8))
                  Container(
                    width: 39,
                    height: 39,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3D8),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF211C1A), width: 2),
                    ),
                    child: Text(
                      item.emoji,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 23),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRankingPanel() {
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: const Color(0xFF39343B),
        border: Border.all(color: const Color(0xFF514653)),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 120,
            child: Text(
              "Today's Reward\nRank",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 14,
              ),
            ),
          ),
          const Text('🏅', style: TextStyle(fontSize: 43)),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Fresh Live Player',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
          const Text('🪙', style: TextStyle(fontSize: 21)),
          Text(
            _todayReward == 0 ? '9,750,000' : _todayReward.toString(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  void _showHelp() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Greedy Game'),
        content: const Text(
          'একটি খাবার নির্বাচন করো, বেটের পরিমাণ নির্বাচন করো, তারপর BET চাপো। '
          'রাউন্ড শেষ হলে ফলাফল দেখানো হবে।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ঠিক আছে'),
          ),
        ],
      ),
    );
  }
}

class _FoodOption {
  final String id;
  final String emoji;
  final int multiplier;

  const _FoodOption({
    required this.id,
    required this.emoji,
    required this.multiplier,
  });
}

class _ResultItem {
  final String id;
  final String emoji;

  const _ResultItem(this.id, this.emoji);
}

class _StepLabel extends StatelessWidget {
  final String number;
  final String text;

  const _StepLabel({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 23,
          height: 23,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFFFD44F),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF9E7621), width: 2),
          ),
          child: Text(
            number,
            style: const TextStyle(
              color: Color(0xFF49300D),
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            color: Color(0xFF352719),
            fontWeight: FontWeight.w900,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}
