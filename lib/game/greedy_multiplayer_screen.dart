import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GreedyMultiplayerScreen extends StatefulWidget {
  final String roomId;

  const GreedyMultiplayerScreen({
    super.key,
    required this.roomId,
  });

  @override
  State<GreedyMultiplayerScreen> createState() =>
      _GreedyMultiplayerScreenState();
}

class _GreedyMultiplayerScreenState extends State<GreedyMultiplayerScreen>
    with SingleTickerProviderStateMixin {
  final SupabaseClient _db = Supabase.instance.client;

  static const Color _green = Color(0xFF087B36);
  static const Color _deepGreen = Color(0xFF005B2B);
  static const Color _yellow = Color(0xFFFFE52E);
  static const Color _blue = Color(0xFF0879E8);
  static const Color _red = Color(0xFFE7192D);

  static const List<Map<String, dynamic>> _foods = [
    {'key': 'coffee', 'name': 'Coffee', 'emoji': '☕', 'multiplier': 10},
    {'key': 'salad', 'name': 'Salad', 'emoji': '🥗', 'multiplier': 15},
    {'key': 'burger', 'name': 'Burger', 'emoji': '🍔', 'multiplier': 25},
    {'key': 'sushi', 'name': 'Sushi', 'emoji': '🍣', 'multiplier': 45},
    {'key': 'chicken', 'name': 'Chicken', 'emoji': '🍗', 'multiplier': 10},
    {'key': 'cake', 'name': 'Cake', 'emoji': '🍰', 'multiplier': 5},
    {'key': 'donut', 'name': 'Donut', 'emoji': '🍩', 'multiplier': 5},
    {'key': 'pizza', 'name': 'Pizza', 'emoji': '🍕', 'multiplier': 5},
  ];

  static const List<int> _amounts = [1, 10, 50, 100, 500];

  Map<String, dynamic>? _room;
  Map<String, dynamic>? _myBet;
  RealtimeChannel? _channel;
  Timer? _ticker;
  late final AnimationController _wheelController;
  Animation<double>? _wheelAnimation;

  final Map<String, int> _roundBetTotals = {};
  final List<Map<String, dynamic>> _winnerHistory = [];

  bool _loading = true;
  bool _busy = false;
  bool _startingRound = false;
  bool _finishingRound = false;
  DateTime? _lastAutoStartAttempt;
  String? _selectedFood;
  String? _error;
  int _betAmount = 50;
  int _secondsLeft = 0;
  int _coins = 0;
  int _todayProfit = 0;
  int _lastAnimatedRound = -1;
  double _wheelRotation = 0;

  String? get _uid => _db.auth.currentUser?.id;
  String get _status => _room?['status']?.toString() ?? 'waiting';
  int get _round => (_room?['round_no'] as num?)?.toInt() ?? 0;
  String? get _result => _room?['result_key']?.toString();

  @override
  void initState() {
    super.initState();
    _wheelController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..addListener(() {
        if (_wheelAnimation != null && mounted) {
          setState(() => _wheelRotation = _wheelAnimation!.value);
        }
      });
    _initialize();
  }

  String _cleanError(Object error) =>
      error.toString().replaceFirst('Exception: ', '');

  Future<void> _initialize() async {
    if (_uid == null) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'প্রথমে Fresh Live অ্যাকাউন্টে লগইন করুন।';
        });
      }
      return;
    }

    try {
      final response = await _db.rpc(
        'greedy_join',
        params: {'p_room_id': widget.roomId},
      );
      _room = Map<String, dynamic>.from(response as Map);
      await _refreshData();
      _subscribe();
      _startTicker();
      await _tryAutoStartRound();
    } catch (e) {
      _error = _cleanError(e);
    }

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _refreshData() async {
    final uid = _uid;
    if (uid == null) return;

    final oldRound = _round;
    final oldStatus = _status;
    final oldResult = _result;

    final roomRow = await _db
        .from('greedy_game_rooms')
        .select()
        .eq('room_id', widget.roomId)
        .single();
    _room = Map<String, dynamic>.from(roomRow);

    final profile = await _db
        .from('profiles')
        .select('coin_balance')
        .eq('user_id', uid)
        .maybeSingle();
    _coins = (profile?['coin_balance'] as num?)?.toInt() ?? 0;

    if (_round > 0) {
      final bet = await _db
          .from('greedy_game_bets')
          .select('option_key,coin_amount,payout')
          .eq('room_id', widget.roomId)
          .eq('round_no', _round)
          .eq('user_id', uid)
          .maybeSingle();
      _myBet = bet == null ? null : Map<String, dynamic>.from(bet);
    } else {
      _myBet = null;
    }

    _roundBetTotals.clear();
    if (_round > 0) {
      try {
        final allBets = await _db
            .from('greedy_game_bets')
            .select('option_key,coin_amount')
            .eq('room_id', widget.roomId)
            .eq('round_no', _round);

        for (final row in (allBets as List)) {
          final key = row['option_key']?.toString();
          final amount = (row['coin_amount'] as num?)?.toInt() ?? 0;
          if (key != null && key != 'no_win' && amount > 0) {
            _roundBetTotals[key] = (_roundBetTotals[key] ?? 0) + amount;
          }
        }
      } catch (_) {
        // Bet totals need a SELECT policy for authenticated room players.
      }
    }

    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day);
    final profits = await _db
        .from('greedy_game_bets')
        .select('payout,coin_amount')
        .eq('user_id', uid)
        .gte('created_at', midnight.toUtc().toIso8601String());

    _todayProfit = (profits as List).fold<int>(
      0,
      (sum, row) =>
          sum +
          ((row['payout'] as num?)?.toInt() ?? 0) -
          ((row['coin_amount'] as num?)?.toInt() ?? 0),
    );

    _updateSeconds();

    if (_status == 'result' &&
        _result != null &&
        _result != 'no_win' &&
        (_lastAnimatedRound != _round ||
            oldRound != _round ||
            oldStatus != 'result' ||
            oldResult != _result)) {
      _animateToWinner(_result!);
    }
  }

  void _animateToWinner(String key) {
    if (_lastAnimatedRound == _round) return;
    final index = _foods.indexWhere((food) => food['key'] == key);
    if (index < 0) return;

    _lastAnimatedRound = _round;
    final segment = 2 * math.pi / _foods.length;
    final target = -(index * segment);
    final current = _wheelRotation;
    final normalizedTarget = target - (current % (2 * math.pi));
    final end = current + (8 * 2 * math.pi) + normalizedTarget;

    _wheelAnimation = Tween<double>(
      begin: current,
      end: end,
    ).animate(
      CurvedAnimation(
        parent: _wheelController,
        curve: Curves.easeOutCubic,
      ),
    );
    _wheelController
      ..reset()
      ..forward();
  }

  void _subscribe() {
    _channel = _db
        .channel('greedy-wheel-${widget.roomId}')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'greedy_game_rooms',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'room_id',
          value: widget.roomId,
        ),
        callback: (_) => _refreshFromRealtime(),
      )
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'greedy_game_bets',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'room_id',
          value: widget.roomId,
        ),
        callback: (_) => _refreshFromRealtime(),
      )
      ..subscribe();
  }

  Future<void> _refreshFromRealtime() async {
    try {
      await _refreshData();
      if (mounted) setState(() {});
    } catch (_) {
      // A later realtime event or ticker refresh will retry.
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!mounted) return;
      _updateSeconds();
      if (mounted) setState(() {});
      if (_status == 'betting' && _secondsLeft <= 0 && !_finishingRound) {
        await _finishRound();
      } else if (_status != 'betting') {
        await _tryAutoStartRound();
      }
    });
  }

  void _updateSeconds() {
    final deadline = DateTime.tryParse(
      _room?['bet_deadline']?.toString() ?? '',
    );
    if (deadline == null || _status != 'betting') {
      _secondsLeft = 0;
      return;
    }
    _secondsLeft =
        deadline.difference(DateTime.now()).inSeconds.clamp(0, 20).toInt();
  }

  Future<void> _tryAutoStartRound() async {
    if (!mounted || _uid == null || _status == 'betting' || _startingRound) {
      return;
    }

    final now = DateTime.now();
    if (_lastAutoStartAttempt != null &&
        now.difference(_lastAutoStartAttempt!) < const Duration(seconds: 2)) {
      return;
    }

    _lastAutoStartAttempt = now;
    _startingRound = true;
    try {
      await _db.rpc(
        'greedy_start_round',
        params: {'p_room_id': widget.roomId},
      );
      await _refreshData();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted && _room == null) {
        setState(() => _error = _cleanError(e));
      }
    } finally {
      _startingRound = false;
    }
  }

  Future<void> _placeBet(String foodKey) async {
    if (_status != 'betting' ||
        _secondsLeft <= 0 ||
        _myBet != null ||
        _busy) {
      return;
    }

    setState(() {
      _busy = true;
      _selectedFood = foodKey;
      _error = null;
    });

    try {
      await _db.rpc(
        'greedy_place_bet',
        params: {
          'p_room_id': widget.roomId,
          'p_option_key': foodKey,
          'p_coin_amount': _betAmount,
        },
      );
      await _refreshData();
    } catch (e) {
      _error = _cleanError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finishRound() async {
    if (_status != 'betting' || _finishingRound) return;
    _finishingRound = true;
    try {
      await _db.rpc(
        'greedy_finish_round',
        params: {'p_room_id': widget.roomId},
      );
      await _refreshData();
      if (mounted) setState(() {});
    } catch (_) {
      // Other clients may finish the same round simultaneously.
    } finally {
      _finishingRound = false;
    }
  }

  String _foodLabel(String? key) {
    if (key == 'no_win') return 'No Win';
    final food = _foodByKey(key);
    if (food == null) return 'Waiting for result';
    return '${food['emoji']} ${food['name']}';
  }

  Map<String, dynamic>? _foodByKey(String? key) {
    for (final food in _foods) {
      if (food['key'] == key) return food;
    }
    return null;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _wheelController.dispose();
    final channel = _channel;
    if (channel != null) {
      _db.removeChannel(channel);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _yellow,
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        elevation: 4,
        title: const Text(
          'Greedy Game',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            onPressed: _showInfo,
            icon: const Icon(Icons.info_outline, size: 30),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _deepGreen))
          : _error != null && _room == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                )
              : SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 18),
                    children: [
                      _roundCard(),
                      const SizedBox(height: 12),
                      _wheelStatus(),
                      const SizedBox(height: 4),
                      _wheel(),
                      const SizedBox(height: 12),
                      _amountPanel(),
                      const SizedBox(height: 12),
                      _coinsPanel(),
                      const SizedBox(height: 12),
                      _winnersPanel(),
                      if (_myBet != null) ...[
                        const SizedBox(height: 10),
                        _myBetPanel(),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
    );
  }

  Widget _roundCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF16A34A), Color(0xFF00652D)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFB8FF75), width: 2),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.casino, color: _yellow, size: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ROUND $_round',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Room: ${widget.roomId}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          const Icon(Icons.monetization_on, color: _yellow, size: 32),
          const SizedBox(width: 5),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'YOUR COINS',
                style: TextStyle(color: Colors.white, fontSize: 11),
              ),
              Text(
                '$_coins',
                style: const TextStyle(
                  color: _yellow,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _wheelStatus() {
    final title = _status == 'betting'
        ? 'PLACE YOUR BET'
        : _status == 'result'
            ? 'ROUND RESULT'
            : 'WAITING FOR NEXT ROUND';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(
              color: _deepGreen,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          Text(
            _status == 'betting' ? '$_secondsLeft seconds' : 'Select time',
            style: const TextStyle(
              color: _red,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _wheel() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(constraints.maxWidth, 430.0);
        final nodeSize = size * 0.275;
        final centerSize = size * 0.34;
        final radius = size * 0.345;
        final center = size / 2;

        return Center(
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedBuilder(
                  animation: _wheelController,
                  builder: (context, child) {
                    return Transform.rotate(
                      angle: _wheelRotation,
                      child: child,
                    );
                  },
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(painter: _WheelLinesPainter()),
                      ),
                      for (var i = 0; i < _foods.length; i++)
                        _positionFood(
                          index: i,
                          center: center,
                          radius: radius,
                          nodeSize: nodeSize,
                        ),
                    ],
                  ),
                ),
                Positioned(
                  left: center - centerSize / 2,
                  top: center - centerSize / 2,
                  width: centerSize,
                  height: centerSize,
                  child: _centerTimer(),
                ),
                Positioned(
                  top: 0,
                  left: center - 15,
                  child: const Icon(
                    Icons.arrow_drop_down,
                    color: Color(0xFFFF1744),
                    size: 42,
                    shadows: [Shadow(color: Colors.black45, blurRadius: 4)],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _positionFood({
    required int index,
    required double center,
    required double radius,
    required double nodeSize,
  }) {
    final angle = (-math.pi / 2) + (2 * math.pi * index / _foods.length);
    final dx = center + math.cos(angle) * radius - nodeSize / 2;
    final dy = center + math.sin(angle) * radius - nodeSize / 2;
    final food = _foods[index];
    final key = food['key'] as String;
    final selected = _selectedFood == key;
    final result = _result == key;
    final total = _roundBetTotals[key] ?? 0;

    return Positioned(
      left: dx,
      top: dy,
      width: nodeSize,
      height: nodeSize,
      child: GestureDetector(
        onTap: _status == 'betting' &&
                _secondsLeft > 0 &&
                _myBet == null &&
                !_busy
            ? () => _placeBet(key)
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected || result ? const Color(0xFF22D34A) : _blue,
              width: selected || result ? 5 : 4,
            ),
            boxShadow: [
              BoxShadow(
                color: selected ? Colors.greenAccent : Colors.black26,
                blurRadius: selected ? 12 : 5,
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: Text(
                    food['emoji'] as String,
                    style: const TextStyle(fontSize: 52),
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 2),
                decoration: const BoxDecoration(
                  color: Color(0xFF13BDEB),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(50),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'WIN ${food['multiplier']} TIMES',
                    maxLines: 1,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '🪙 $total',
                  maxLines: 1,
                  style: const TextStyle(
                    color: _deepGreen,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _centerTimer() {
    final centerText = _status == 'betting'
        ? '${_secondsLeft}s'
        : _status == 'result'
            ? (_result == 'no_win' ? 'NO WIN' : 'RESULT')
            : 'NEXT';
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          colors: [Color(0xFFFF4A52), Color(0xFFC90020)],
        ),
        border: Border.all(color: const Color(0xFFFFD84A), width: 8),
        boxShadow: const [
          BoxShadow(color: Colors.black38, blurRadius: 9, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'SELECT TIME',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              centerText,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 27,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _amountPanel() {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0785E8),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 5, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Choose wager amount, then tap a food',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: _amounts.map((amount) {
              final active = _betAmount == amount;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: GestureDetector(
                    onTap: _status == 'betting' &&
                            _secondsLeft > 0 &&
                            _myBet == null &&
                            !_busy
                        ? () => setState(() => _betAmount = amount)
                        : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      height: 68,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: active ? const Color(0xFF49FF42) : _blue,
                          width: active ? 4 : 2,
                        ),
                        boxShadow: active
                            ? const [
                                BoxShadow(
                                  color: Colors.greenAccent,
                                  blurRadius: 9,
                                ),
                              ]
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$amount',
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const Icon(
                            Icons.monetization_on,
                            color: Color(0xFFFFB900),
                            size: 23,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Text(
            _myBet != null
                ? 'BET PLACED'
                : _busy
                    ? 'PLEASE WAIT...'
                    : 'Tap any food circle to place bet',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _coinsPanel() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      decoration: BoxDecoration(
        color: _red,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFA1A1), width: 3),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 5, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                const Text(
                  'Coins Left',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                Text(
                  '🪙 $_coins',
                  style: const TextStyle(
                    color: _yellow,
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          Container(width: 2, height: 55, color: Colors.white70),
          Expanded(
            child: Column(
              children: [
                const Text(
                  "Today's Profits",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                Text(
                  '📈 +$_todayProfit',
                  style: const TextStyle(
                    color: _yellow,
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _winnersPanel() {
    final food = _foodByKey(_result);
    final isResult = _status == 'result';

    if (isResult &&
        _winnerHistory.isEmpty ||
        (isResult &&
            _winnerHistory.isNotEmpty &&
            _winnerHistory.first['round'] != _round)) {
      if (food != null) {
        _winnerHistory.insert(0, {
          'round': _round,
          'key': food['key'],
          'name': food['name'],
          'emoji': food['emoji'],
        });
        if (_winnerHistory.length > 10) _winnerHistory.removeLast();
      }
    }

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7C9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _green, width: 3),
      ),
      child: Column(
        children: [
          const Text(
            'WINNERS THIS ROUND',
            style: TextStyle(
              color: _deepGreen,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          if (_winnerHistory.isEmpty)
            const Text(
              'Waiting for winners...',
              style: TextStyle(
                color: _deepGreen,
                fontWeight: FontWeight.bold,
              ),
            )
          else
            ..._winnerHistory.asMap().entries.map((entry) {
              final item = entry.value;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: _red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${entry.key + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${item['emoji']} ${item['name']}',
                        style: const TextStyle(
                          color: _deepGreen,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text(
                      'ROUND ${item['round']}',
                      style: const TextStyle(
                        color: _red,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _myBetPanel() {
    final key = _myBet?['option_key']?.toString();
    final amount = (_myBet?['coin_amount'] as num?)?.toInt() ?? 0;
    final payout = (_myBet?['payout'] as num?)?.toInt() ?? 0;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _green, width: 2),
      ),
      child: Text(
        'YOUR BET: ${_foodLabel(key)}  •  $amount coins  •  Payout: $payout',
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: _deepGreen,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  void _showInfo() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Greedy Game Rules'),
        content: const Text(
          'Choose a wager amount, then tap one food circle to place your bet. '
          'Rounds start automatically for everyone in the room. '
          'The shared result and coin payouts are processed by Supabase.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

class _WheelLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.345;
    final paint = Paint()
      ..color = const Color(0xFF0879E8)
      ..strokeWidth = 13
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 8; i++) {
      final angle = (-math.pi / 2) + (2 * math.pi * i / 8);
      final end = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      canvas.drawLine(center, end, paint);
    }

    final ringPaint = Paint()
      ..color = const Color(0xFFFFD84A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    canvas.drawCircle(center, size.width * 0.205, ringPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
