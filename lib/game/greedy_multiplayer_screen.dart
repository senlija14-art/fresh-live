import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GreedyMultiplayerScreen extends StatefulWidget {
  final String roomId;
  const GreedyMultiplayerScreen({super.key, required this.roomId});

  @override
  State<GreedyMultiplayerScreen> createState() =>
      _GreedyMultiplayerScreenState();
}

class _GreedyMultiplayerScreenState extends State<GreedyMultiplayerScreen>
    with SingleTickerProviderStateMixin {
  final SupabaseClient _db = Supabase.instance.client;

  static const double _imageWidth = 1002;
  static const double _imageHeight = 1536;
  static const Color _gold = Color(0xFFFFD33D);
  static const Color _red = Color(0xFFFF263D);
  static const Color _dark = Color(0xFF100D19);

  // RPC keys are kept compatible with the existing Supabase game functions.
  // Order follows the eight positions in the user's original reference image.
  static const List<Map<String, dynamic>> _foods = [
    {'key': 'coffee', 'name': 'Hot Dog', 'emoji': '🌭', 'multiplier': 10},
    // 15x slot artwork is the exact skewer/meat/vegetable picture already embedded in the original background asset.
    // Do not replace it with an emoji or draw another picture over that slot.
    {'key': 'salad', 'name': 'Kebab Skewers', 'emoji': '🍢', 'multiplier': 15},
    {'key': 'burger', 'name': 'Chicken Drumstick', 'emoji': '🍗', 'multiplier': 25},
    {'key': 'sushi', 'name': 'Steak', 'emoji': '🥩', 'multiplier': 45},
    {'key': 'chicken', 'name': 'Carrot', 'emoji': '🥕', 'multiplier': 5},
    {'key': 'cake', 'name': 'Corn', 'emoji': '🌽', 'multiplier': 5},
    {'key': 'donut', 'name': 'Leafy Vegetable', 'emoji': '🥬', 'multiplier': 5},
    {'key': 'pizza', 'name': 'Tomato', 'emoji': '🍅', 'multiplier': 5},
  ];

  static const List<int> _amounts = [1000, 5000, 10000, 50000];

  // Centers of the eight circles in the supplied 1002 x 1536 reference image.
  static const List<Offset> _foodCenters = [
    Offset(500, 280),
    Offset(718, 370),
    Offset(803, 580),
    Offset(718, 800),
    Offset(500, 880),
    Offset(285, 800),
    Offset(200, 580),
    Offset(285, 370),
  ];

  Map<String, dynamic>? _room;
  RealtimeChannel? _channel;
  Timer? _ticker;
  late final AnimationController _selectorController;
  Animation<double>? _selectorAnimation;

  final Map<String, int> _roundBetTotals = {};
  final List<String> _winnerHistory = [];
  List<Map<String, dynamic>> _topPlayers = [];

  bool _loading = true;
  bool _busy = false;
  bool _startingRound = false;
  bool _finishingRound = false;
  DateTime? _lastAutoStartAttempt;
  String? _selectedFood;
  String? _error;
  int _betAmount = 1000;
  int _secondsLeft = 0;
  int _coins = 0;
  int _todayProfit = 0;
  int _roundBetCount = 0;
  int _myBetCount = 0;
  int _myTotalBet = 0;
  int _myTotalPayout = 0;
  int _lastAnimatedRound = -1;
  int _lastHistoryRound = -1;
  int _spinningRound = -1;
  double _selectorPosition = 6;

  String? get _uid => _db.auth.currentUser?.id;
  String get _status => _room?['status']?.toString() ?? 'waiting';
  int get _round => (_room?['round_no'] as num?)?.toInt() ?? 0;
  String? get _result => _room?['result_key']?.toString();

  @override
  void initState() {
    super.initState();
    _selectorController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _selectorController.addListener(() {
      final value = _selectorAnimation?.value;
      if (value != null) _selectorPosition = value;
    });
    _initialize();
  }

  String _cleanError(Object error) =>
      error.toString().replaceFirst('Exception: ', '');

  Future<void> _initialize() async {
    if (_uid == null) {
      _loading = false;
      _error = 'প্রথমে Fresh Live অ্যাকাউন্টে লগইন করুন।';
      if (mounted) setState(() {});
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

    final previousRound = _round;
    final previousStatus = _status;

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

    _roundBetTotals.clear();
    _topPlayers = [];
    _roundBetCount = 0;
    _myBetCount = 0;
    _myTotalBet = 0;
    _myTotalPayout = 0;

    if (_round > 0) {
      final rows = await _db
          .from('greedy_game_bets')
          .select('user_id,option_key,coin_amount,payout')
          .eq('room_id', widget.roomId)
          .eq('round_no', _round);

      final counts = <String, int>{};
      final payouts = <String, int>{};
      final totals = <String, int>{};

      for (final raw in rows as List) {
        final row = Map<String, dynamic>.from(raw as Map);
        final id = row['user_id']?.toString();
        final key = row['option_key']?.toString();
        final amount = (row['coin_amount'] as num?)?.toInt() ?? 0;
        final payout = (row['payout'] as num?)?.toInt() ?? 0;
        if (key != null && key != 'no_win' && amount > 0) {
          _roundBetTotals[key] = (_roundBetTotals[key] ?? 0) + amount;
          totals[key] = (totals[key] ?? 0) + amount;
        }
        if (amount > 0) _roundBetCount++;
        if (id == null || id.isEmpty) continue;
        counts[id] = (counts[id] ?? 0) + 1;
        payouts[id] = (payouts[id] ?? 0) + payout;
        if (id == uid) {
          _myBetCount++;
          _myTotalBet += amount;
          _myTotalPayout += payout;
        }
      }

      if (counts.isNotEmpty) {
        final ids = counts.keys.toList();
        final profileRows = await _db
            .from('profiles')
            .select('user_id,display_name')
            .inFilter('user_id', ids);
        final idRows = await _db
            .from('user_public_ids')
            .select('user_id,public_id')
            .inFilter('user_id', ids);

        final names = <String, String>{};
        for (final item in profileRows as List) {
          final row = Map<String, dynamic>.from(item as Map);
          final id = row['user_id']?.toString();
          if (id != null) {
            final name = row['display_name']?.toString().trim() ?? '';
            names[id] = name.isEmpty ? 'Fresh Live User' : name;
          }
        }

        final publicIds = <String, String>{};
        for (final item in idRows as List) {
          final row = Map<String, dynamic>.from(item as Map);
          final id = row['user_id']?.toString();
          if (id != null) publicIds[id] = row['public_id']?.toString() ?? 'N/A';
        }

        final ranked = counts.keys.map((id) => <String, dynamic>{
          'name': names[id] ?? 'Fresh Live User',
          'public_id': publicIds[id] ?? 'N/A',
          'bet_count': counts[id] ?? 0,
          'payout': payouts[id] ?? 0,
        }).toList()
          ..sort((a, b) =>
              (b['payout'] as int).compareTo(a['payout'] as int));
        _topPlayers = ranked.take(3).toList();
      }
    }

    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day);
    final profitRows = await _db
        .from('greedy_game_bets')
        .select('payout,coin_amount')
        .eq('user_id', uid)
        .gte('created_at', midnight.toUtc().toIso8601String());
    _todayProfit = (profitRows as List).fold<int>(
      0,
      (sum, row) => sum +
          ((row['payout'] as num?)?.toInt() ?? 0) -
          ((row['coin_amount'] as num?)?.toInt() ?? 0),
    );

    _updateSeconds();
    _recordWinnerHistory();

    if (_status == 'betting' &&
        (_spinningRound != _round || previousRound != _round || previousStatus != 'betting')) {
      _startSelectorSpin();
    }

    if (_status == 'result' && _result == 'no_win') {
      _selectorController.stop();
    } else if (_status == 'result' &&
        _result != null &&
        _lastAnimatedRound != _round) {
      _animateToWinner(_result!);
    }
  }

  void _recordWinnerHistory() {
    if (_status != 'result' ||
        _result == null ||
        _result == 'no_win' ||
        _lastHistoryRound == _round) return;
    final food = _foodByKey(_result);
    if (food == null) return;
    _lastHistoryRound = _round;
    _winnerHistory.insert(0, food['emoji'] as String);
    if (_winnerHistory.length > 8) _winnerHistory.removeLast();
  }

  void _startSelectorSpin() {
    _spinningRound = _round;
    _lastAnimatedRound = -1;
    _selectorController.stop();
    _selectorController.duration = const Duration(milliseconds: 2200);
    _selectorAnimation = Tween<double>(
      begin: _selectorPosition,
      end: _selectorPosition + 8,
    ).animate(CurvedAnimation(
      parent: _selectorController,
      curve: Curves.linear,
    ));
    _selectorController.repeat();
  }

  void _animateToWinner(String key) {
    if (_lastAnimatedRound == _round) return;
    final index = _foods.indexWhere((food) => food['key'] == key);
    if (index < 0) return;
    _lastAnimatedRound = _round;

    final current = _selectorAnimation?.value ?? _selectorPosition;
    var target = index.toDouble();
    while (target <= current) {
      target += 8;
    }
    target += 24;

    _selectorController.stop();
    _selectorController.duration = const Duration(milliseconds: 4300);
    _selectorAnimation = Tween<double>(begin: current, end: target).animate(
      CurvedAnimation(parent: _selectorController, curve: Curves.easeOutCubic),
    );
    _selectorController.forward(from: 0);
  }

  void _subscribe() {
    _channel = _db.channel('greedy-wheel-${widget.roomId}')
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
    _secondsLeft = deadline
        .difference(DateTime.now())
        .inSeconds
        .clamp(0, 20)
        .toInt();
  }

  Future<void> _tryAutoStartRound() async {
    if (!mounted || _uid == null || _status == 'betting' || _startingRound) return;
    final now = DateTime.now();
    if (_lastAutoStartAttempt != null &&
        now.difference(_lastAutoStartAttempt!) < const Duration(seconds: 2)) return;
    _lastAutoStartAttempt = now;
    _startingRound = true;
    try {
      await _db.rpc('greedy_start_round', params: {'p_room_id': widget.roomId});
      await _refreshData();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted && _room == null) setState(() => _error = _cleanError(e));
    } finally {
      _startingRound = false;
    }
  }

  Future<void> _placeBet(String foodKey) async {
    if (_status != 'betting' || _secondsLeft <= 0 || _busy) return;
    if (_betAmount > _coins) {
      setState(() => _error = 'আপনার কাছে পর্যাপ্ত কয়েন নেই।');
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
      await _db.rpc('greedy_finish_round', params: {'p_room_id': widget.roomId});
      await _refreshData();
      if (mounted) setState(() {});
    } catch (_) {
      // Another connected player may finish the same round first.
    } finally {
      _finishingRound = false;
    }
  }

  Map<String, dynamic>? _foodByKey(String? key) {
    for (final food in _foods) {
      if (food['key'] == key) return food;
    }
    return null;
  }

  String _shortCoins(int value) {
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 1)}K';
    return value.toString();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _selectorController.dispose();
    if (_channel != null) _db.removeChannel(_channel!);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _dark,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _gold))
          : _error != null && _room == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                    ),
                  ),
                )
              : SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = math.min(constraints.maxWidth, _imageWidth);
                      final height = width * _imageHeight / _imageWidth;
                      final sx = width / _imageWidth;
                      final sy = height / _imageHeight;
                      return Center(
                        child: SizedBox(
                          width: width,
                          height: height,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                // This must be the user's original 5256.jpg artwork.
                                // Its original 15x food picture is already inside this image.
                                'assets/images/greedy_game_background.jpg',
                                fit: BoxFit.fill,
                                errorBuilder: (_, __, ___) => const ColoredBox(
                                  color: _dark,
                                  child: Center(
                                    child: Text(
                                      'Greedy Game background image missing',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                ),
                              ),
                              _dynamicValuePatches(sx, sy),
                              _buildAmountButtons(sx, sy),
                              _buildFoodTapTargets(sx, sy),
                              _buildBetCoinBadges(sx, sy),
                              _buildMovingSelector(sx, sy),
                              _buildTopButtonActions(sx, sy),
                              if (_winnerHistory.isNotEmpty) _buildResultHistory(sx, sy),
                              if (_error != null)
                                Positioned(
                                  left: 8,
                                  right: 8,
                                  bottom: 4,
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    color: Colors.black87,
                                    child: Text(
                                      _error!,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.redAccent,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }


  Widget _dynamicValuePatches(double sx, double sy) {
    final seconds = _status == 'betting' ? _secondsLeft : 0;
    return Stack(children: [
      Positioned(
        left: 488 * sx,
        top: 91 * sy,
        width: 94 * sx,
        height: 34 * sy,
        child: Container(
          color: Colors.white,
          alignment: Alignment.center,
          child: FittedBox(
            child: Text('$_coins', style: const TextStyle(
              color: Colors.black87, fontSize: 30, fontWeight: FontWeight.w900,
            )),
          ),
        ),
      ),
      Positioned(
        left: 390 * sx,
        top: 559 * sy,
        width: 220 * sx,
        height: 38 * sy,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE96743), Color(0xFFD94C3E)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: FittedBox(
            child: Text('Round: $_round', style: const TextStyle(
              color: Colors.white, fontSize: 39, fontWeight: FontWeight.w900,
              shadows: [Shadow(color: Colors.black87, blurRadius: 3)],
            )),
          ),
        ),
      ),
      Positioned(
        left: 435 * sx,
        top: 632 * sy,
        width: 130 * sx,
        height: 49 * sy,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFC92F2F),
            borderRadius: BorderRadius.circular(22),
          ),
          child: FittedBox(
            child: Text('${seconds}s', style: const TextStyle(
              color: Color(0xFFFFE12D), fontSize: 57, fontWeight: FontWeight.w900,
              shadows: [Shadow(color: Colors.black54, blurRadius: 2)],
            )),
          ),
        ),
      ),
      Positioned(
        left: 635 * sx,
        top: 1250 * sy,
        width: 40 * sx,
        height: 36 * sy,
        child: Container(
          color: const Color(0xFFAA7EB9),
          alignment: Alignment.center,
          child: FittedBox(
            child: Text('$_todayProfit', style: const TextStyle(
              color: Colors.black87, fontSize: 28, fontWeight: FontWeight.w900,
            )),
          ),
        ),
      ),
    ]);
  }


  Widget _buildTopButtonActions(double sx, double sy) {
    return Stack(children: [
      _topAction(sx, sy, 115, 112, () => Navigator.maybePop(context)),
      _topAction(sx, sy, 240, 112, _showInfo),
      _topAction(sx, sy, 760, 112, _showProfileInfo),
      _topAction(sx, sy, 882, 112, _showInfo),
      _topAction(sx, sy, 945, 112, _showRankInfo),
    ]);
  }

  Widget _topAction(double sx, double sy, double x, double y, VoidCallback action) {
    return Positioned(
      left: (x - 38) * sx,
      top: (y - 38) * sy,
      width: 76 * sx,
      height: 76 * sy,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: action,
        child: const SizedBox.expand(),
      ),
    );
  }

  Widget _buildResultHistory(double sx, double sy) {
    const centers = [240.0, 330.0, 420.0, 510.0, 600.0, 690.0, 780.0, 870.0];
    return Stack(children: List.generate(8, (index) {
      final emoji = index < _winnerHistory.length ? _winnerHistory[index] : '';
      return Positioned(
        left: (centers[index] - 34) * sx,
        top: 1328 * sy,
        width: 68 * sx,
        height: 68 * sy,
        child: IgnorePointer(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF2A251F), width: 2),
            ),
            child: Center(
              child: FittedBox(
                child: Text(emoji, style: const TextStyle(fontSize: 42)),
              ),
            ),
          ),
        ),
      );
    }));
  }

  void _showInfo() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Greedy Game'),
        content: const Text(
          'Choose 1K, 5K, 10K or 50K, then tap any of the eight food circles. '
          'You can place more than one bet during the betting time. '
          'The server decides the winner and pays the winning bets.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showProfileInfo() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Your Game Profile'),
        content: Text('Coins: $_coins\nYour bets this round: $_myBetCount\nTotal bet: $_myTotalBet\nPayout: $_myTotalPayout'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showRankInfo() {
    final lines = _topPlayers.isEmpty
        ? 'এই রাউন্ডে এখনো কোনো র‍্যাঙ্ক তথ্য নেই।'
        : _topPlayers.map((p) => '${p['name']} • ${p['public_id'] ?? ''} • ${p['payout']} coins').join('\n');
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Today's Reward Rank"),
        content: Text(lines),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountButtons(double sx, double sy) {
    const centers = [260.0, 420.0, 580.0, 742.0];
    return Stack(
      children: List.generate(_amounts.length, (index) {
        final amount = _amounts[index];
        final selected = _betAmount == amount;
        final x = centers[index];
        return Positioned(
          left: (x - 60) * sx,
          top: 1080 * sy,
          width: 120 * sx,
          height: 128 * sy,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _status == 'betting' && _secondsLeft > 0 && !_busy
                ? () => setState(() => _betAmount = amount)
                : null,
            child: Stack(
              children: [
                if (selected)
                  Positioned.fill(
                    child: Container(
                      margin: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: const Color(0x5536B8F2),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: const Color(0xFF0879D8), width: 3),
                      ),
                    ),
                  ),
                Positioned(
                  left: 18 * sx,
                  right: 18 * sx,
                  bottom: 7 * sy,
                  height: 30 * sy,
                  child: Container(
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFF28B9EF)
                          : const Color(0xFFFAEDE4),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Center(
                      child: FittedBox(
                        child: Text(
                        '${amount ~/ 1000}K',
                        style: const TextStyle(
                          color: Color(0xFFFFC72C),
                          fontSize: 37,
                          fontWeight: FontWeight.w900,
                          shadows: [
                            Shadow(color: Colors.black54, blurRadius: 2),
                          ],
                        ),
                      ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildFoodTapTargets(double sx, double sy) {
    return Stack(
      children: List.generate(_foods.length, (index) {
        final center = _foodCenters[index];
        return Positioned(
          left: (center.dx - 100) * sx,
          top: (center.dy - 100) * sy,
          width: 200 * sx,
          height: 200 * sy,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _status == 'betting' && _secondsLeft > 0 && !_busy
                ? () => _placeBet(_foods[index]['key'] as String)
                : null,
            child: const SizedBox.expand(),
          ),
        );
      }),
    );
  }

  Widget _buildBetCoinBadges(double sx, double sy) {
    return Stack(
      children: List.generate(_foods.length, (index) {
        final food = _foods[index];
        final total = _roundBetTotals[food['key']] ?? 0;
        if (total <= 0) return const SizedBox.shrink();
        final center = _foodCenters[index];
        return Positioned(
          left: (center.dx - 48) * sx,
          top: (center.dy - 25) * sy,
          width: 96 * sx,
          height: 26 * sy,
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xD91B170D),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _gold, width: 1.5),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.monetization_on, color: _gold, size: 21),
                    const SizedBox(width: 3),
                    Text(
                      _shortCoins(total),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildMovingSelector(double sx, double sy) {
    return AnimatedBuilder(
      animation: _selectorController,
      builder: (context, child) {
        final value = _selectorAnimation?.value ?? _selectorPosition;
        final index = value.floor() % _foods.length;
        final center = _foodCenters[index];
        return Positioned(
          left: (center.dx - 101) * sx,
          top: (center.dy - 101) * sy,
          width: 202 * sx,
          height: 202 * sy,
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _red, width: 8),
                boxShadow: const [
                  BoxShadow(color: Color(0xFFFF152B), blurRadius: 15, spreadRadius: 3),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

}
