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

class _GreedyMultiplayerScreenState extends State<GreedyMultiplayerScreen> {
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

  bool _loading = true;
  bool _busy = false;
  bool _finishingRound = false;
  DateTime? _lastFinishAttempt;
  String? _selectedFood;
  String? _error;
  int _betAmount = 50;
  int _secondsLeft = 0;
  int _coins = 0;
  int _todayProfit = 0;

  String? get _uid => _db.auth.currentUser?.id;
  bool get _isHost => _uid != null && _room?['host_id']?.toString() == _uid;
  String get _status => _room?['status']?.toString() ?? 'waiting';
  int get _round => (_room?['round_no'] as num?)?.toInt() ?? 0;
  String? get _result => _room?['result_key']?.toString();
  bool get _canBet =>
      _status == 'betting' &&
      _secondsLeft > 0 &&
      _myBet == null &&
      !_busy &&
      _selectedFood != null;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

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
    } catch (e) {
      _error = _cleanError(e);
    }

    if (mounted) setState(() => _loading = false);
  }

  String _cleanError(Object error) =>
      error.toString().replaceFirst('Exception: ', '');

  Future<void> _refreshData() async {
    final uid = _uid;
    if (uid == null) return;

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
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'ডেটা আপডেট হয়নি: ${_cleanError(e)}');
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!mounted) return;
      _updateSeconds();
      setState(() {});
      if (_status == 'betting' && _secondsLeft <= 0 && !_busy) {
        await _finishRound();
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
    _secondsLeft = deadline.difference(DateTime.now()).inSeconds.clamp(0, 20).toInt();
  }

  Future<void> _startRound() async {
    await _perform(() async {
      await _db.rpc(
        'greedy_start_round',
        params: {'p_room_id': widget.roomId},
      );
      _selectedFood = null;
      await _refreshData();
    });
  }

  Future<void> _placeBet() async {
    if (_selectedFood == null) return;
    await _perform(() async {
      await _db.rpc(
        'greedy_place_bet',
        params: {
          'p_room_id': widget.roomId,
          'p_option_key': _selectedFood,
          'p_coin_amount': _betAmount,
        },
      );
      await _refreshData();
    });
  }

  Future<void> _finishRound({bool force = false}) async {
    if (_status != 'betting' || _busy || _finishingRound || _secondsLeft > 0) {
      return;
    }

    final now = DateTime.now();
    if (!force &&
        _lastFinishAttempt != null &&
        now.difference(_lastFinishAttempt!) < const Duration(seconds: 5)) {
      return;
    }

    _finishingRound = true;
    _lastFinishAttempt = now;
    if (mounted) {
      setState(() {
        _error = null;
      });
    }

    try {
      await _db.rpc(
        'greedy_finish_round',
        params: {'p_room_id': widget.roomId},
      );
      await _refreshData();
      if (_status == 'betting') {
        throw StateError(
          'রাউন্ডের ফলাফল Supabase-এ সেভ হয়নি। SQL function ও room status পরীক্ষা করুন।',
        );
      }
      if (mounted) {
        setState(() {
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'রাউন্ড শেষ করা যায়নি: ${_cleanError(e)}';
        });
      }
    } finally {
      _finishingRound = false;
    }
  }

  Future<void> _perform(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (e) {
      _error = _cleanError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _foodLabel(String? key) {
    if (key == 'no_win') return 'No Win';
    for (final food in _foods) {
      if (food['key'] == key) {
        return '${food['emoji']} ${food['name']}';
      }
    }
    return 'Waiting for result';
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
            onPressed: () => _showInfo(),
            icon: const Icon(Icons.info_outline, size: 30),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: _deepGreen),
            )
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
                      _lastResultPanel(),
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
                      if (_status == 'betting' && _secondsLeft <= 0 && _error != null)
                        SizedBox(
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: _finishingRound || _busy
                                ? null
                                : () => _finishRound(force: true),
                            icon: const Icon(Icons.refresh),
                            label: Text(
                              _finishingRound ? 'PLEASE WAIT...' : 'RETRY ROUND RESULT',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _deepGreen,
                              side: const BorderSide(color: _deepGreen, width: 2),
                            ),
                          ),
                        ),
                      if (_isHost && _status != 'betting')
                        SizedBox(
                          height: 54,
                          child: ElevatedButton(
                            onPressed: _busy ? null : _startRound,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _red,
                              foregroundColor: Colors.white,
                              shape: const StadiumBorder(),
                              elevation: 5,
                            ),
                            child: Text(
                              _busy ? 'PLEASE WAIT...' : 'START NEXT ROUND',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        )
                      else if (!_isHost && _status != 'betting')
                        const Text(
                          'Host will start the next round.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _deepGreen,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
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
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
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
            : 'WAITING FOR HOST';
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
            _status == 'betting'
                ? (_secondsLeft > 0 ? '$_secondsLeft seconds' : 'Waiting for result...')
                : 'Select time',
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
                Positioned.fill(
                  child: CustomPaint(
                    painter: _WheelLinesPainter(),
                  ),
                ),
                for (var i = 0; i < _foods.length; i++)
                  _positionFood(
                    index: i,
                    center: center,
                    radius: radius,
                    nodeSize: nodeSize,
                  ),
                Positioned(
                  left: center - centerSize / 2,
                  top: center - centerSize / 2,
                  width: centerSize,
                  height: centerSize,
                  child: _centerTimer(),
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
    final selected = _selectedFood == food['key'];
    final result = _result == food['key'];

    return Positioned(
      left: dx,
      top: dy,
      width: nodeSize,
      height: nodeSize,
      child: GestureDetector(
        onTap: _status == 'betting' && _secondsLeft > 0 && _myBet == null
            ? () => setState(() => _selectedFood = food['key'] as String)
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
                padding: const EdgeInsets.symmetric(vertical: 3),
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
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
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
            : 'WAITING';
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
            'Choose the amount of wager > choose food',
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
                            _myBet == null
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
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _canBet ? _placeBet : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _red,
                disabledBackgroundColor: Colors.white38,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
              ),
              child: Text(
                _myBet != null
                    ? 'BET PLACED'
                    : _busy
                        ? 'PLEASE WAIT...'
                        : 'READY / PLACE BET',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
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

  Widget _lastResultPanel() {
    final food = _foodByKey(_result);
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7C9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _green, width: 2),
      ),
      child: Row(
        children: [
          const Icon(Icons.emoji_events, color: Color(0xFFFFB900), size: 45),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'LAST RESULT',
                  style: TextStyle(
                    color: _deepGreen,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  food == null ? _foodLabel(_result) : '${food['emoji']} ${food['name']}',
                  style: const TextStyle(
                    color: _red,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Round $_round',
                  style: const TextStyle(
                    color: _deepGreen,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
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
          'Choose a wager amount, select one food circle, then press READY / PLACE BET. '
          'Only the room game host can start the next round. '
          'The round result and coin payouts are processed by Supabase.',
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
