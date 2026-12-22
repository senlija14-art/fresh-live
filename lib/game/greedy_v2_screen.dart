import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// New Greedy Game V2 screen.
/// Open with: GreedyV2Screen(roomId: yourRoomId)
class GreedyV2Screen extends StatefulWidget {
  const GreedyV2Screen({super.key, required this.roomId});

  final String roomId;

  @override
  State<GreedyV2Screen> createState() => _GreedyV2ScreenState();
}

class _GreedyV2ScreenState extends State<GreedyV2Screen> {
  static const String _ownerId = 'fb3d8359-75e7-4571-a3dd-27c47f87e8ed';
  static const Color _green = Color(0xFF063D16);
  static const List<int> _amounts = [1000, 5000, 10000, 50000];
  static const List<_Food> _foods = [
    // Clockwise from the top, matching the supplied wheel image.
    _Food('hotdog', '🌭', 'Hotdog', 10),
    _Food('pizza', '🍢', 'Kebab', 15, '25K'),
    _Food('sushi', '🍗', 'Roasted Chicken', 25, '10K'),
    _Food('meat', '🥩', 'Steak', 45),
    _Food('carrot', '🥕', 'Carrot', 5, '5K'),
    _Food('corn', '🌽', 'Corn', 5),
    _Food('salad', '🥬', 'Salad', 5),
    _Food('tomato', '🍅', 'Tomato', 5),
  ];

  final SupabaseClient _db = Supabase.instance.client;
  Timer? _ticker;
  bool _busy = false;
  bool _startingRound = false;
  bool _musicOn = true;
  bool _soundOn = true;
  String? _error;
  String? _selectedFood;
  int _selectedAmount = 1000;
  int _secondsLeft = 20;
  int _roundNo = 0;
  int _coins = 0;
  bool _isOwner = false;
  String _roundStatus = 'waiting';
  String? _resultKey;
  int _todayReward = 0;
  List<Map<String, dynamic>> _history = [];
  List<Map<String, dynamic>> _ranking = [];

  @override
  void initState() {
    super.initState();
    _isOwner = _db.auth.currentUser?.id == _ownerId;
    _loadInitial();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    try {
      await _db.rpc('greedy_v2_join_room', params: {'p_room_id': widget.roomId});
      await _loadBalance();
      await _refreshRound();
      await _loadPanels();
      if (mounted && _roundStatus != 'betting') await _startRound();
    } catch (e) {
      if (mounted) setState(() => _error = _friendly(e));
    }
  }

  Future<void> _loadBalance() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) throw Exception('প্রথমে লগইন করুন।');
    if (_isOwner) {
      if (mounted) setState(() => _coins = 0);
      return;
    }
    final row = await _db.from('profiles')
        .select('coin_balance').eq('user_id', uid).maybeSingle();
    if (mounted) setState(() => _coins = (row?['coin_balance'] as num?)?.toInt() ?? 0);
  }

  Future<void> _refreshRound() async {
    final rows = await _db.from('greedy_v2_rounds')
        .select().eq('room_id', widget.roomId)
        .order('round_no', ascending: false).limit(1);
    if (rows.isEmpty) return;
    final row = Map<String, dynamic>.from(rows.first);
    final endsAt = row['ends_at'] == null ? null : DateTime.tryParse(row['ends_at'].toString());
    final remaining = endsAt == null ? 0 : endsAt.difference(DateTime.now().toUtc()).inSeconds;
    if (!mounted) return;
    setState(() {
      _roundNo = (row['round_no'] as num).toInt();
      _roundStatus = row['status'].toString();
      _resultKey = row['result_key']?.toString();
      _secondsLeft = remaining.clamp(0, 20).toInt();
    });
  }

  Future<void> _startRound() async {
    // Prevent the one-second ticker from starting the same round repeatedly.
    if (_busy || _startingRound) return;
    _startingRound = true;
    try {
      final result = await _db.rpc('greedy_v2_start_round', params: {'p_room_id': widget.roomId});
      if (result is! Map) throw Exception('Round response is invalid.');
      final row = Map<String, dynamic>.from(result);
      final end = DateTime.tryParse(row['ends_at']?.toString() ?? '');
      if (!mounted) return;
      setState(() {
        _roundNo = (row['round_no'] as num?)?.toInt() ?? _roundNo;
        _roundStatus = row['status']?.toString() ?? 'betting';
        _resultKey = row['result_key']?.toString();
        _secondsLeft = end == null ? 20 : end.difference(DateTime.now().toUtc()).inSeconds.clamp(0, 20).toInt();
        _selectedFood = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = _friendly(e));
    } finally {
      _startingRound = false;
    }
  }

  Future<void> _finishRound() async {
    if (_busy || _roundStatus != 'betting') return;
    setState(() => _busy = true);
    try {
      final result = await _db.rpc('greedy_v2_finish_round', params: {'p_room_id': widget.roomId});
      final row = Map<String, dynamic>.from(result as Map);
      if (!mounted) return;
      setState(() {
        _roundStatus = row['status'].toString();
        _resultKey = row['result_key']?.toString();
        _secondsLeft = 0;
      });
      await _loadBalance();
      await _loadPanels();
    } catch (e) {
      if (mounted) setState(() => _error = _friendly(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _placeBet() async {
    if (_selectedFood == null) {
      _show('আগে একটি খাবার নির্বাচন করুন।');
      return;
    }
    if (_roundStatus != 'betting' || _secondsLeft <= 0) {
      _show('বাজি ধরার সময় শেষ।');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      await _db.rpc('greedy_v2_place_bet', params: {
        'p_room_id': widget.roomId,
        'p_option_key': _selectedFood,
        'p_coin_amount': _selectedAmount,
      });
      await _loadBalance();
      _show('বাজি গ্রহণ করা হয়েছে।');
    } catch (e) {
      _show(_friendly(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loadPanels() async {
    try {
      final values = await Future.wait([
        _db.rpc('greedy_v2_get_result_history', params: {'p_room_id': widget.roomId, 'p_limit': 8}),
        _db.rpc('greedy_v2_get_today_reward'),
        _db.rpc('greedy_v2_get_daily_reward_ranking', params: {'p_limit': 10}),
      ]);
      if (!mounted) return;
      setState(() {
        _history = (values[0] as List).map((e) => Map<String, dynamic>.from(e)).toList();
        _todayReward = (values[1] as num?)?.toInt() ?? 0;
        _ranking = (values[2] as List).map((e) => Map<String, dynamic>.from(e)).toList();
      });
    } catch (e) {
      if (mounted) setState(() => _error = _friendly(e));
    }
  }

  void _tick() {
    if (!mounted || _busy) return;
    if (_roundStatus == 'betting') {
      if (_secondsLeft > 0) {
        setState(() => _secondsLeft--);
      } else {
        _finishRound();
      }
    } else if (_roundStatus == 'result') {
      _startRound();
    }
  }

  String _friendly(Object e) => e.toString().replaceFirst('Exception: ', '').replaceFirst('PostgrestException(message: ', '');

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _number(int value) {
    final s = value.toString();
    return s.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  }

  _Food? _food(String? key) {
    for (final f in _foods) {
      if (f.key == key) return f;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF003B13),
      body: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.2), radius: 1.1,
              colors: [Color(0xFF39E51D), Color(0xFF087A12), Color(0xFF002B0B)],
            ),
          ),
          child: Column(
            children: [
              _topBar(),
              if (_error != null)
                Container(
                  width: double.infinity, color: Colors.red.shade900,
                  padding: const EdgeInsets.all(6),
                  child: Text(_error!, style: const TextStyle(color: Colors.white, fontSize: 11)),
                ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
                  child: Column(
                    children: [
                      _wheel(),
                      const SizedBox(height: 8),
                      _betPanel(),
                      const SizedBox(height: 8),
                      _rewardBar(),
                      const SizedBox(height: 6),
                      _historyPanel(),
                      const SizedBox(height: 6),
                      _rankingPanel(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
    child: Row(
      children: [
        _roundIcon(Icons.power_settings_new, () => Navigator.maybePop(context)),
        const SizedBox(width: 4),
        _roundIcon(_musicOn ? Icons.music_note : Icons.music_off, () => setState(() => _musicOn = !_musicOn)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.orange, width: 3)),
          child: Row(children: [
            const Icon(Icons.monetization_on, color: Colors.orange),
            const SizedBox(width: 6),
            Text(_isOwner ? '∞ Unlimited' : _number(_coins), style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900)),
          ]),
        ),
        const Spacer(),
        _roundIcon(Icons.person, () => _show('Player profile')),
        const SizedBox(width: 4),
        _roundIcon(Icons.help, () => _show('একটি খাবার নির্বাচন করুন, বাজির পরিমাণ বাছুন, তারপর Bet চাপুন।')),
        const SizedBox(width: 4),
        _roundIcon(Icons.emoji_events, () => _show('আজকের Reward Rank নিচে দেখুন।')),
      ],
    ),
  );

  Widget _roundIcon(IconData icon, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(40),
    child: Container(
      width: 37, height: 37,
      decoration: BoxDecoration(color: const Color(0xFFFFD72E), shape: BoxShape.circle, border: Border.all(color: const Color(0xFF9B1800), width: 3), boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 4, offset: Offset(1, 3))]),
      child: Icon(icon, color: Colors.black, size: 21),
    ),
  );

  Widget _wheel() => LayoutBuilder(builder: (context, constraints) {
    final size = constraints.maxWidth.clamp(300.0, 430.0).toDouble();
    final slot = size * .255;
    final radius = size * .315;
    final center = size / 2;
    return SizedBox(
      width: size,
      height: size * 1.10,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Golden spokes are painted behind all eight food circles.
          Positioned.fill(
            child: CustomPaint(
              painter: _WheelSpokesPainter(center: Offset(center, center * .92), radius: radius),
            ),
          ),
          for (int i = 0; i < _foods.length; i++)
            Positioned(
              left: center - slot / 2 + radius * _cos(i * 45 - 90),
              top: center * .92 - slot / 2 + radius * _sin(i * 45 - 90),
              child: _foodCircle(_foods[i], size),
            ),
          // Central round timer sits above the spokes, just like the reference.
          Positioned(
            left: center - size * .215,
            top: center * .92 - size * .215,
            child: Container(
              width: size * .43,
              height: size * .43,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFE45C), Color(0xFFFF8A00), Color(0xFFE31B16)],
                ),
                border: Border.all(color: const Color(0xFFFFE66B), width: 5),
                boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 10, offset: Offset(1, 4))],
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('🥬🥕🌽', style: TextStyle(fontSize: 27)),
                Text('Round: $_roundNo', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17, shadows: [Shadow(color: Colors.black, blurRadius: 4)])),
                const Text('Select Time', style: TextStyle(color: Color(0xFFFFF36B), fontWeight: FontWeight.w900, fontSize: 13)),
                Text(_roundStatus == 'betting' ? '${_secondsLeft}s' : (_roundStatus == 'result' ? 'RESULT' : 'READY'), style: const TextStyle(color: Color(0xFFFFFF00), fontWeight: FontWeight.w900, fontSize: 27, shadows: [Shadow(color: Colors.red, blurRadius: 5)])),
                if (_resultKey != null && _roundStatus == 'result')
                  Text('Winner: ${_food(_resultKey)?.emoji ?? ''}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
              ]),
            ),
          ),
          Positioned(
            left: 10,
            bottom: 0,
            child: _sideFoodLabel('🥗', 'Salad'),
          ),
          Positioned(
            right: 10,
            bottom: 0,
            child: _sideFoodLabel('🍕', 'Pizza'),
          ),
        ],
      ),
    );
  });

  Widget _sideFoodLabel(String emoji, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF2B8),
      border: Border.all(color: const Color(0xFF613313), width: 2),
      borderRadius: BorderRadius.circular(8),
      boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 3)],
    ),
    child: Text('$emoji  $label', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 12)),
  );

  double _cos(int degrees) => math.cos(degrees * math.pi / 180);
  double _sin(int degrees) => math.sin(degrees * math.pi / 180);

  Widget _foodCircle(_Food food, double wheelSize) {
    final selected = _selectedFood == food.key;
    final winner = _resultKey == food.key && _roundStatus == 'result';
    return GestureDetector(
      onTap: _roundStatus == 'betting' ? () => setState(() => _selectedFood = food.key) : null,
      child: Container(
        width: wheelSize * .255,
        height: wheelSize * .255,
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFFAFFF8),
          shape: BoxShape.circle,
          border: Border.all(
            color: winner || selected ? const Color(0xFFE51D25) : const Color(0xFF56391D),
            width: selected || winner ? 5 : 3,
          ),
          boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 5, offset: Offset(1, 3))],
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(food.emoji, style: const TextStyle(fontSize: 29)),
          if (food.bonus != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(12)),
              child: Text('🟡 ${food.bonus}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 10)),
            ),
          const Divider(color: Color(0xFF6D4A2C), height: 6, thickness: 1.4),
          Text('${food.multiplier}x', style: const TextStyle(color: Color(0xFF271608), fontWeight: FontWeight.w900, fontSize: 22)),
          if (selected) const Text('SELECTED', style: TextStyle(color: Colors.red, fontSize: 7, fontWeight: FontWeight.w900)),
        ]),
      ),
    );
  }

  Widget _betPanel() => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFFFF2A8), Color(0xFFB8F5DE)]), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF58351C), width: 3)),
    child: Column(children: [
      const Text('① Select Amount          ② Select Food', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 16)),
      const SizedBox(height: 8),
      Row(children: _amounts.map((amount) => Expanded(child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: GestureDetector(
          onTap: _roundStatus == 'betting' ? () => setState(() => _selectedAmount = amount) : null,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(color: _selectedAmount == amount ? const Color(0xFF00A9E8) : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF4C2818), width: 3)),
            child: Column(children: [
              const Icon(Icons.monetization_on, color: Colors.orange, size: 29),
              Text('${amount ~/ 1000}K', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 17)),
            ]),
          ),
        ),
      ))).toList()),
      const SizedBox(height: 8),
      SizedBox(width: double.infinity, child: ElevatedButton(
        onPressed: _busy || _roundStatus != 'betting' ? null : _placeBet,
        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF078D2A), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), side: const BorderSide(color: Color(0xFFFFD84A), width: 2)),
        child: Text(_busy ? 'PLEASE WAIT...' : 'BET ${_selectedAmount ~/ 1000}K ON ${_food(_selectedFood)?.name.toUpperCase() ?? 'SELECT FOOD'}', style: const TextStyle(fontWeight: FontWeight.w900)),
      )),
    ]),
  );

  Widget _rewardBar() => Container(
    width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFFFB64C), Color(0xFFEF55B9), Color(0xFF7656E9)]), borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.black, width: 3)),
    child: Row(children: [
      const Expanded(child: Text("Today's Reward", style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.w900))),
      const Icon(Icons.monetization_on, color: Colors.yellow, size: 30),
      const SizedBox(width: 12),
      Text(_number(_todayReward), style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 19)),
      const SizedBox(width: 30),
    ]),
  );

  Widget _historyPanel() => _panel('RESULT', Row(
    children: _history.reversed.take(8).map((r) {
      final f = _food(r['result_key']?.toString());
      return Expanded(child: Column(children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Colors.brown, width: 2)),
          child: Text(f?.emoji ?? '❔', style: const TextStyle(fontSize: 21)),
        ),
        Text('#${r['round_no']}', style: const TextStyle(color: Colors.white, fontSize: 8)),
      ]));
    }).toList(),
  ));

  Widget _rankingPanel() => _panel("TODAY'S REWARD RANK", Column(
    children: _ranking.take(5).map((r) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        SizedBox(width: 25, child: Text('${r['rank_no']}.', style: const TextStyle(color: Colors.yellow, fontWeight: FontWeight.w900))),
        CircleAvatar(radius: 14, backgroundImage: r['photo_url'] == null ? null : NetworkImage(r['photo_url'].toString()), child: r['photo_url'] == null ? const Icon(Icons.person, size: 16) : null),
        const SizedBox(width: 8),
        Expanded(child: Text(r['display_name']?.toString() ?? 'Fresh Live User', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
        const Icon(Icons.monetization_on, color: Colors.yellow, size: 18),
        Text(_number((r['reward_coins'] as num?)?.toInt() ?? 0), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
      ]),
    )).toList(),
  ));

  Widget _panel(String title, Widget child) => Container(
    width: double.infinity, padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(color: const Color(0xFF174D3A), border: Border.all(color: const Color(0xFF062A1C), width: 3), borderRadius: BorderRadius.circular(8)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
      const SizedBox(height: 5),
      child,
    ]),
  );
}

class _Food {
  const _Food(this.key, this.emoji, this.name, this.multiplier, [this.bonus]);
  final String key;
  final String emoji;
  final String name;
  final int multiplier;
  final String? bonus;
}

class _WheelSpokesPainter extends CustomPainter {
  const _WheelSpokesPainter({required this.center, required this.radius});

  final Offset center;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final spoke = Paint()
      ..color = const Color(0xFFFFB52E)
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    final highlight = Paint()
      ..color = const Color(0xFFFFE47A)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final angle = (i * 45 - 90) * math.pi / 180;
      final end = Offset(center.dx + radius * math.cos(angle), center.dy + radius * math.sin(angle));
      canvas.drawLine(center, end, spoke);
      canvas.drawLine(center, end, highlight);
    }
    final hub = Paint()..color = const Color(0xFFFFD34A);
    canvas.drawCircle(center, 13, hub);
  }

  @override
  bool shouldRepaint(covariant _WheelSpokesPainter oldDelegate) =>
      oldDelegate.center != center || oldDelegate.radius != radius;
}
