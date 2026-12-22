import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/greedy_game_service.dart';

/// Fresh Live - Greedy Game
///
/// Uses the existing Supabase objects from the supplied project:
/// greedy_game_rooms, greedy_game_bets, profiles, user_public_ids
/// RPCs: greedy_join, greedy_start_round, greedy_finish_round,
/// greedy_place_bet.
///
/// IMPORTANT: Keep the option_key values below in sync with the payout rules
/// inside your Supabase greedy_place_bet / greedy_finish_round functions.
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
  final SupabaseClient db = Supabase.instance.client;
  final GreedyGameService gameService = GreedyGameService();

  static const Color gold = Color(0xFFFFD43B);
  static const Color mint = Color(0xFFDDF9E8);
  static const Color panel = Color(0xFF211426);
  static const Color pink = Color(0xFFE94BB5);
  static const Color purple = Color(0xFF7655F5);

  // Only this authenticated Supabase user receives unlimited game coins.
  static const String appOwnerId =
      'fb3d8359-75e7-4571-a3dd-27c47f87e8ed';

  // The 25x slot is a roasted chicken drumstick, as approved.
  // Keep these option keys aligned with the Supabase payout configuration.
  static const List<Map<String, dynamic>> foods = [
    // Clockwise from the top, matching the approved reference image.
    {'key': 'coffee', 'name': 'Hot Dog', 'emoji': '🌭', 'multiplier': 10},
    {'key': 'salad', 'name': 'Kebab', 'emoji': '🍖🍖', 'multiplier': 15},
    {'key': 'burger', 'name': 'Chicken Drumstick', 'emoji': '🍗', 'multiplier': 25},
    {'key': 'sushi', 'name': 'Steak', 'emoji': '🥩', 'multiplier': 45},
    {'key': 'chicken', 'name': 'Carrot', 'emoji': '🥕', 'multiplier': 5},
    {'key': 'cake', 'name': 'Corn', 'emoji': '🌽', 'multiplier': 5},
    {'key': 'donut', 'name': 'Leafy Vegetable', 'emoji': '🥬', 'multiplier': 5},
    {'key': 'pizza', 'name': 'Tomato', 'emoji': '🍅', 'multiplier': 5},
  ];

  static const List<int> betAmounts = [1000, 5000, 10000, 50000];

  Map<String, dynamic>? room;
  RealtimeChannel? channel;
  Timer? ticker;
  late final AnimationController pointerController;

  int coins = 0;
  int selectedAmount = 1000;
  int secondsLeft = 0;
  int todayReward = 0;
  bool loading = true;
  bool placingBet = false;
  bool finishingRound = false;
  bool soundOn = true;
  String? message;

  Map<String, int> totals = {};
  List<Map<String, dynamic>> resultHistory = [];
  List<Map<String, dynamic>> winners = [];
  List<Map<String, dynamic>> rankings = [];

  String? get userId => db.auth.currentUser?.id;
  bool get isAppOwner => userId == appOwnerId;
  int get roundNo => (room?['round_no'] as num?)?.toInt() ?? 0;
  String get gameStatus => room?['status']?.toString() ?? 'waiting';
  String? get resultKey => room?['result_key']?.toString();

  Map<String, dynamic> foodFor(String? key) => foods.firstWhere(
        (item) => item['key'] == key,
        orElse: () => foods.first,
      );

  @override
  void initState() {
    super.initState();
    pointerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _initialize();
  }

  @override
  void dispose() {
    ticker?.cancel();
    pointerController.dispose();
    if (channel != null) {
      db.removeChannel(channel!);
    }
    super.dispose();
  }

  String _error(Object error) =>
      error.toString().replaceFirst('Exception: ', '').split(', code:').first;

  Future<void> _initialize() async {
    if (userId == null) {
      if (mounted) {
        setState(() {
          loading = false;
          message = 'Please log in to play Fresh Live.';
        });
      }
      return;
    }

    try {
      final joined = await gameService.joinRoom(widget.roomId);
      if (joined is Map) {
        room = Map<String, dynamic>.from(joined);
      }
      await _refresh();
      _subscribe();
      _startTicker();
      await _startRoundIfNeeded();
    } catch (error) {
      message = _error(error);
    }

    if (mounted) setState(() => loading = false);
  }

  Future<void> _refresh() async {
    if (userId == null) return;

    final roomData = await db
        .from('greedy_game_rooms')
        .select()
        .eq('room_id', widget.roomId)
        .single();
    room = Map<String, dynamic>.from(roomData);

    final profile = await db
        .from('profiles')
        .select('coin_balance')
        .eq('user_id', userId!)
        .maybeSingle();
    coins = (profile?['coin_balance'] as num?)?.toInt() ?? 0;

    final rawBets = await db
        .from('greedy_game_bets')
        .select('user_id,option_key,coin_amount,payout')
        .eq('room_id', widget.roomId)
        .eq('round_no', roundNo);

    totals = {};
    final userIds = <String>{};
    for (final row in rawBets as List) {
      final bet = Map<String, dynamic>.from(row as Map);
      final key = bet['option_key'].toString();
      final amount = (bet['coin_amount'] as num?)?.toInt() ?? 0;
      totals[key] = (totals[key] ?? 0) + amount;
      userIds.add(bet['user_id'].toString());
    }

    winners = [];
    if (gameStatus == 'result' && resultKey != null) {
      final winnerRows = (rawBets as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .where((bet) =>
              bet['option_key'].toString() == resultKey &&
              ((bet['payout'] as num?)?.toInt() ?? 0) > 0)
          .toList();

      if (winnerRows.isNotEmpty) {
        final ids = winnerRows.map((e) => e['user_id'].toString()).toSet().toList();
        final profileRows = await db
            .from('profiles')
            .select('user_id,display_name,photo_url')
            .inFilter('user_id', ids);
        final publicRows = await db
            .from('user_public_ids')
            .select('user_id,public_id')
            .inFilter('user_id', ids);

        final profileMap = <String, Map<String, dynamic>>{};
        final publicMap = <String, String>{};
        for (final row in profileRows as List) {
          final p = Map<String, dynamic>.from(row as Map);
          profileMap[p['user_id'].toString()] = p;
        }
        for (final row in publicRows as List) {
          final p = Map<String, dynamic>.from(row as Map);
          publicMap[p['user_id'].toString()] = p['public_id'].toString();
        }

        for (final bet in winnerRows) {
          final id = bet['user_id'].toString();
          final p = profileMap[id] ?? {};
          final f = foodFor(resultKey);
          winners.add({
            'name': p['display_name'] ?? 'Fresh Live User',
            'photo': p['photo_url'] ?? '',
            'id': publicMap[id] ?? 'N/A',
            'emoji': f['emoji'],
            'multiplier': f['multiplier'],
            'payout': (bet['payout'] as num?)?.toInt() ?? 0,
          });
        }
        winners.sort((a, b) =>
            (b['payout'] as int).compareTo(a['payout'] as int));
      }
    }

    await _loadDailyRanking();
    await _loadHistory();

    _updateSeconds();
    if (gameStatus == 'betting') {
      if (!pointerController.isAnimating) pointerController.repeat();
    } else {
      pointerController.stop();
    }
  }

  Future<void> _loadDailyRanking() async {
    // Daily totals are calculated from today's bets. If your project uses a
    // separate reward ledger, replace this query with that ledger.
    final now = DateTime.now();
    final startUtc =
        DateTime(now.year, now.month, now.day).toUtc().toIso8601String();
    final rows = await db
        .from('greedy_game_bets')
        .select('user_id,coin_amount,payout')
        .gte('created_at', startUtc);

    final stats = <String, Map<String, int>>{};
    todayReward = 0;
    for (final row in rows as List) {
      final b = Map<String, dynamic>.from(row as Map);
      final id = b['user_id'].toString();
      final item = stats.putIfAbsent(id, () => {'bet': 0, 'payout': 0});
      item['bet'] = item['bet']! + ((b['coin_amount'] as num?)?.toInt() ?? 0);
      item['payout'] = item['payout']! + ((b['payout'] as num?)?.toInt() ?? 0);
      todayReward += (b['payout'] as num?)?.toInt() ?? 0;
    }

    rankings = [];
    if (stats.isEmpty) return;

    final ids = stats.keys.toList();
    final profiles = await db
        .from('profiles')
        .select('user_id,display_name,photo_url')
        .inFilter('user_id', ids);
    final publicIds = await db
        .from('user_public_ids')
        .select('user_id,public_id')
        .inFilter('user_id', ids);

    final pMap = <String, Map<String, dynamic>>{};
    final idMap = <String, String>{};
    for (final row in profiles as List) {
      final p = Map<String, dynamic>.from(row as Map);
      pMap[p['user_id'].toString()] = p;
    }
    for (final row in publicIds as List) {
      final p = Map<String, dynamic>.from(row as Map);
      idMap[p['user_id'].toString()] = p['public_id'].toString();
    }

    rankings = ids.map((id) {
      final p = pMap[id] ?? {};
      return {
        'name': p['display_name'] ?? 'Fresh Live User',
        'photo': p['photo_url'] ?? '',
        'id': idMap[id] ?? 'N/A',
        'profit': stats[id]!['payout']! - stats[id]!['bet']!,
      };
    }).toList()
      ..sort((a, b) =>
          (b['profit'] as int).compareTo(a['profit'] as int));
    if (rankings.length > 10) rankings = rankings.take(10).toList();
  }

  Future<void> _loadHistory() async {
    final rows = await db
        .from('greedy_game_bets')
        .select('option_key,round_no,payout,created_at')
        .eq('room_id', widget.roomId)
        .gt('payout', 0)
        .order('created_at', ascending: false)
        .limit(30);

    resultHistory = (rows as List).map((row) {
      final b = Map<String, dynamic>.from(row as Map);
      final f = foodFor(b['option_key']?.toString());
      return {
        'emoji': f['emoji'],
        'round': b['round_no'],
      };
    }).toList();
  }

  void _subscribe() {
    channel = db.channel('fresh-greedy-${widget.roomId}')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'greedy_game_rooms',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'room_id',
          value: widget.roomId,
        ),
        callback: (_) => _refreshRealtime(),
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
        callback: (_) => _refreshRealtime(),
      )
      ..subscribe();
  }

  Future<void> _refreshRealtime() async {
    try {
      await _refresh();
      if (mounted) setState(() {});
    } catch (_) {
      // A realtime event may arrive while a round is being updated.
    }
  }

  void _startTicker() {
    ticker?.cancel();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!mounted) return;
      _updateSeconds();
      setState(() {});
      if (gameStatus == 'betting' && secondsLeft <= 0 && !finishingRound) {
        await _finishRound();
      } else if (gameStatus != 'betting') {
        await _startRoundIfNeeded();
      }
    });
  }

  void _updateSeconds() {
    final deadline =
        DateTime.tryParse(room?['bet_deadline']?.toString() ?? '');
    secondsLeft = gameStatus == 'betting' && deadline != null
        ? deadline.difference(DateTime.now()).inSeconds.clamp(0, 20).toInt()
        : 0;
  }

  Future<void> _startRoundIfNeeded() async {
    if (userId == null || gameStatus == 'betting') return;
    try {
      await gameService.startRound(widget.roomId);
      await _refresh();
      if (mounted) setState(() {});
    } catch (_) {
      // Another player/server process may already have started the round.
    }
  }

  Future<void> _finishRound() async {
    if (finishingRound || gameStatus != 'betting') return;
    finishingRound = true;
    try {
      await gameService.finishRound(widget.roomId);
      await _refresh();
      if (mounted) setState(() {});
    } catch (error) {
      if (mounted) setState(() => message = _error(error));
    } finally {
      finishingRound = false;
    }
  }

  Future<void> _placeBet(String key) async {
    if (placingBet || gameStatus != 'betting' || secondsLeft <= 0) return;
    if (!isAppOwner && selectedAmount > coins) {
      setState(() => message = 'Not enough coins.');
      return;
    }

    setState(() {
      placingBet = true;
      message = null;
    });

    if (soundOn) {
      unawaited(SystemSound.play(SystemSoundType.click));
    }

    try {
      await gameService.placeBet(
        roomId: widget.roomId,
        optionKey: key,
        coinAmount: selectedAmount,
      );
      await _refresh();
    } catch (error) {
      message = _error(error);
    } finally {
      if (mounted) setState(() => placingBet = false);
    }
  }

  String _coinsText(int value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 1)}K';
    }
    return '$value';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF100B12),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: gold))
          : room == null
              ? Center(
                  child: Text(
                    message ?? 'Could not load game room.',
                    style: const TextStyle(color: Colors.white),
                    textAlign: TextAlign.center,
                  ),
                )
              : SafeArea(
                  child: Stack(
                    children: [
                      const Positioned.fill(child: _PurplePetalBackground()),
                      Column(
                        children: [
                          _topBar(),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                return SingleChildScrollView(
                                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 12),
                                  child: Center(
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxWidth: 520,
                                        minHeight: constraints.maxHeight,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _wheel(),
                                          const SizedBox(height: 3),
                                          _saladPizzaLabels(),
                                          const SizedBox(height: 7),
                                          _betPanel(),
                                          const SizedBox(height: 7),
                                          _rewardBar(),
                                          const SizedBox(height: 5),
                                          _resultBar(),
                                          const SizedBox(height: 5),
                                          _rankBar(),
                                          if (winners.isNotEmpty) ...[
                                            const SizedBox(height: 7),
                                            _winnerPanel(),
                                          ],
                                          if (message != null) ...[
                                            const SizedBox(height: 6),
                                            Text(
                                              message!,
                                              style: const TextStyle(
                                                color: Colors.yellow,
                                                fontWeight: FontWeight.bold,
                                              ),
                                              textAlign: TextAlign.center,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _topBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      child: Row(
        children: [
          _roundIcon(Icons.power_settings_new, () => Navigator.maybePop(context)),
          _roundIcon(
            soundOn ? Icons.music_note : Icons.music_off,
            () => setState(() => soundOn = !soundOn),
          ),
          Expanded(
            child: Container(
              height: 43,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: gold, width: 2),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.monetization_on, color: Color(0xFFE8A900), size: 29),
                  const SizedBox(width: 5),
                  Text(
                    isAppOwner ? '∞ Unlimited' : _coinsText(coins),
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
          _roundIcon(Icons.person, _showProfile),
          _roundIcon(Icons.help_outline, _showHelp),
        ],
      ),
    );
  }

  Widget _roundIcon(IconData icon, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFFFFE66A), Color(0xFFEF704B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: const Color(0xFF5A1728), width: 3),
            boxShadow: const [
              BoxShadow(color: Colors.black54, blurRadius: 4, offset: Offset(1, 2)),
            ],
          ),
          child: Icon(icon, color: const Color(0xFF25121B), size: 24),
        ),
      ),
    );
  }

  Widget _wheel() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(constraints.maxWidth, 390.0);
        final node = size * .235;
        final hub = size * .34;
        final radius = size * .365;
        final center = size / 2;

        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: CustomPaint(painter: _WheelFramePainter())),
              for (int i = 0; i < foods.length; i++)
                Positioned(
                  left: center +
                      math.cos(-math.pi / 2 + i * math.pi / 4) * radius -
                      node / 2,
                  top: center +
                      math.sin(-math.pi / 2 + i * math.pi / 4) * radius -
                      node / 2,
                  width: node,
                  height: node,
                  child: _foodCircle(foods[i], node),
                ),
              Positioned(
                left: center - hub / 2,
                top: center - hub / 2,
                width: hub,
                height: hub,
                child: _centerHub(),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: pointerController,
                    builder: (context, child) => Transform.rotate(
                      angle: pointerController.value * math.pi * 2,
                      child: Align(alignment: Alignment.topCenter, child: child),
                    ),
                    child: const Icon(
                      Icons.navigation,
                      color: Color(0xFFFF294A),
                      size: 22,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _foodCircle(Map<String, dynamic> food, double size) {
    final key = food['key'].toString();
    final isWinner = gameStatus == 'result' && resultKey == key;
    return GestureDetector(
      onTap: placingBet ? null : () => _placeBet(key),
      child: Container(
        padding: EdgeInsets.all(size * .035),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFFFFEF9),
          border: Border.all(
            color: isWinner ? const Color(0xFFFF294B) : const Color(0xFFB6E6C7),
            width: isWinner ? 4 : 3,
          ),
          boxShadow: [
            BoxShadow(
              color: isWinner ? Colors.redAccent : Colors.black87,
              blurRadius: isWinner ? 12 : 4,
              spreadRadius: isWinner ? 1 : 0,
            ),
          ],
        ),
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: Center(
                child: FittedBox(
                  child: Text(
                    food['emoji'].toString(),
                    style: TextStyle(fontSize: size * (key == 'salad' ? .27 : .35)),
                  ),
                ),
              ),
            ),
            Container(height: 1.7, color: const Color(0xFF665B51)),
            Expanded(
              flex: 2,
              child: Center(
                child: Text(
                  '${food['multiplier']}x',
                  style: TextStyle(
                    color: const Color(0xFF17120E),
                    fontSize: size * .20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            Text(
              '🪙 ${_coinsText(totals[key] ?? 0)}',
              style: TextStyle(
                color: const Color(0xFF07552D),
                fontSize: size * .095,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _centerHub() {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          colors: [Color(0xFFFFA53A), Color(0xFFD94A35)],
        ),
        border: Border.all(color: gold, width: 5),
        boxShadow: const [
          BoxShadow(color: Colors.black87, blurRadius: 8),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            '🥬 🥕 🌽',
            style: TextStyle(fontSize: 18),
          ),
          FittedBox(
            child: Text(
              'Round:$roundNo',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w900,
                shadows: [Shadow(color: Colors.black, blurRadius: 3)],
              ),
            ),
          ),
          const Text(
            'Select Time',
            style: TextStyle(
              color: gold,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            gameStatus == 'betting'
                ? '${secondsLeft}s'
                : gameStatus == 'result'
                    ? 'WIN'
                    : 'NEXT',
            style: const TextStyle(
              color: gold,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _saladPizzaLabels() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _foodStand('🥗', 'Salad'),
        _foodStand('🍕', 'Pizza'),
      ],
    );
  }

  Widget _foodStand(String emoji, String label) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 31)),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFFFFEBAA),
            border: Border.all(color: const Color(0xFF7C3C22), width: 2),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }

  Widget _betPanel() {
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 8, 9, 9),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF4B3), Color(0xFFB5FFF1)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF6C3B25), width: 3),
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Text(
                '① Select Amount',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                '② Select Food',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: betAmounts.map((amount) {
              final active = selectedAmount == amount;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: InkWell(
                    onTap: gameStatus == 'betting' && secondsLeft > 0
                        ? () => setState(() => selectedAmount = amount)
                        : null,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 77,
                      decoration: BoxDecoration(
                        color: active ? const Color(0xFF09B9E9) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: active
                              ? const Color(0xFF39E83C)
                              : const Color(0xFF5D3928),
                          width: active ? 3.5 : 2.2,
                        ),
                        boxShadow: active
                            ? const [
                                BoxShadow(color: Color(0xFF42FF3C), blurRadius: 7),
                              ]
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.monetization_on,
                            color: Color(0xFFE9A900),
                            size: 34,
                          ),
                          Text(
                            '${amount ~/ 1000}K',
                            style: const TextStyle(
                              color: Color(0xFFFFD52A),
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              shadows: [
                                Shadow(color: Colors.black, blurRadius: 2),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 5),
          Text(
            gameStatus == 'betting'
                ? 'Select Amount  •  Select Food'
                : 'Waiting for the next round',
            style: const TextStyle(
              color: Color(0xFF07552D),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _rewardBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFB77D), Color(0xFFE36A91), Color(0xFF765CF6)],
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.black, width: 3),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              "Today's Reward",
              style: TextStyle(
                color: Colors.black,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const Icon(Icons.monetization_on, color: Color(0xFFFFC928), size: 32),
          const SizedBox(width: 8),
          Text(
            _coinsText(todayReward),
            style: const TextStyle(
              color: Colors.black,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
    );
  }

  Widget _resultBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF302A30),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.black, width: 2),
      ),
      child: Row(
        children: [
          const Text(
            'Result',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: resultHistory.take(8).toList().reversed.map((item) {
                  return Container(
                    width: 48,
                    height: 48,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFB9D9C5), width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      item['emoji'].toString(),
                      style: const TextStyle(fontSize: 25),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rankBar() {
    final leader = rankings.isNotEmpty ? rankings.first : null;
    final photo = leader?['photo']?.toString() ?? '';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFF302A30),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.black, width: 2),
      ),
      child: Row(
        children: [
          const Expanded(
            flex: 2,
            child: Text(
              "Today's Reward\nRank",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          CircleAvatar(
            radius: 25,
            backgroundColor: const Color(0xFFFFD65A),
            backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
            child: photo.isEmpty
                ? const Icon(Icons.emoji_events, color: Colors.white, size: 30)
                : null,
          ),
          const SizedBox(width: 9),
          const Icon(Icons.monetization_on, color: Color(0xFFFFC928), size: 28),
          const SizedBox(width: 4),
          Expanded(
            flex: 2,
            child: Text(
              leader == null ? '0' : _coinsText((leader['profit'] as num).toInt()),
              style: const TextStyle(
                color: gold,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _winnerPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFF211426),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: gold, width: 1.5),
      ),
      child: Column(
        children: [
          const Text(
            '🏆 Round Winners',
            style: TextStyle(
              color: gold,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 7),
          SizedBox(
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: winners.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final winner = winners[index];
                final photo = winner['photo']?.toString() ?? '';
                return Container(
                  width: 110,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF38223D),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: gold),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundImage:
                            photo.isNotEmpty ? NetworkImage(photo) : null,
                        child: photo.isEmpty ? const Icon(Icons.person) : null,
                      ),
                      Text(
                        winner['name'].toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '${winner['emoji']}  ${_coinsText((winner['payout'] as num).toInt())}',
                        style: const TextStyle(
                          color: gold,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showProfile() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('My Profile'),
        content: Text(
          isAppOwner ? 'Coin balance: ∞ Unlimited' : 'Coin balance: ${_coinsText(coins)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('CLOSE'),
          ),
        ],
      ),
    );
  }

  void _showHelp() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Greedy Game Rules'),
        content: const Text(
          'Choose one coin amount, then tap a food circle before the 20-second timer ends. '
          'The server decides the winning food and calculates payouts. '
          'Only place bets with coins you can afford to lose.',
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

  void _showRank() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Today's Reward Rank"),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: rankings.length,
            itemBuilder: (context, index) {
              final item = rankings[index];
              return ListTile(
                leading: CircleAvatar(child: Text('${index + 1}')),
                title: Text(item['name'].toString()),
                subtitle: Text('ID ${item['id']}'),
                trailing: Text(_coinsText((item['profit'] as num).toInt())),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('CLOSE'),
          ),
        ],
      ),
    );
  }
}

class _PurplePetalBackground extends StatelessWidget {
  const _PurplePetalBackground();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 1.15,
          colors: [
            Color(0xFF25102D),
            Color(0xFF100817),
            Color(0xFF050308),
          ],
        ),
      ),
      child: CustomPaint(
        painter: _PetalPainter(),
        child: SizedBox.expand(),
      ),
    );
  }
}

class _PetalPainter extends CustomPainter {
  const _PetalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFE91BC1).withOpacity(.62);
    final points = <Offset>[
      Offset(size.width * .08, size.height * .15),
      Offset(size.width * .86, size.height * .09),
      Offset(size.width * .92, size.height * .38),
      Offset(size.width * .06, size.height * .48),
      Offset(size.width * .89, size.height * .72),
      Offset(size.width * .12, size.height * .86),
      Offset(size.width * .75, size.height * .94),
    ];
    for (final point in points) {
      canvas.save();
      canvas.translate(point.dx, point.dy);
      canvas.rotate(-.55);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 13, height: 27),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WheelFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * .365;

    final spoke = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFF16A), Color(0xFFFF8B13), Color(0xFFFFD52A)],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final end = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      canvas.drawLine(center, end, spoke);
    }

    final ring = Paint()
      ..color = const Color(0xFFFFD33D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7;
    canvas.drawCircle(center, size.width * .19, ring);

    final stand = Paint()
      ..color = const Color(0xFFFFA20B)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(center.dx - size.width * .10, center.dy + size.width * .16)
      ..lineTo(center.dx - size.width * .34, size.height * .98)
      ..lineTo(center.dx - size.width * .23, size.height * .98)
      ..lineTo(center.dx, center.dy + size.width * .25)
      ..lineTo(center.dx + size.width * .23, size.height * .98)
      ..lineTo(center.dx + size.width * .34, size.height * .98)
      ..lineTo(center.dx + size.width * .10, center.dy + size.width * .16)
      ..close();
    canvas.drawPath(path, stand);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
