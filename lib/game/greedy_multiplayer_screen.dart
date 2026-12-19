import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GreedyMultiplayerScreen extends StatefulWidget {
  final String roomId;
  const GreedyMultiplayerScreen({super.key, required this.roomId});

  @override
  State<GreedyMultiplayerScreen> createState() => _GreedyMultiplayerScreenState();
}

class _GreedyMultiplayerScreenState extends State<GreedyMultiplayerScreen>
    with SingleTickerProviderStateMixin {
  final db = Supabase.instance.client;
  static const deep = Color(0xFF004D24);
  static const green = Color(0xFF078B38);
  static const gold = Color(0xFFFFD52A);
  static const foods = <Map<String, dynamic>>[
    {'key': 'coffee', 'name': 'Hot Dog', 'emoji': '🌭', 'multiplier': 10},
    {'key': 'salad', 'name': 'Kebab Skewers', 'emoji': '🍢', 'multiplier': 15},
    {'key': 'burger', 'name': 'Orange', 'emoji': '🍊', 'multiplier': 25},
    {'key': 'sushi', 'name': 'Steak', 'emoji': '🥩', 'multiplier': 45},
    {'key': 'chicken', 'name': 'Carrot', 'emoji': '🥕', 'multiplier': 5},
    {'key': 'cake', 'name': 'Corn', 'emoji': '🌽', 'multiplier': 5},
    {'key': 'donut', 'name': 'Leafy Vegetable', 'emoji': '🥬', 'multiplier': 5},
    {'key': 'pizza', 'name': 'Tomato', 'emoji': '🍅', 'multiplier': 5},
  ];
  static const amounts = [1000, 5000, 10000, 50000];

  Map<String, dynamic>? room;
  RealtimeChannel? channel;
  Timer? ticker;
  late final AnimationController spin;
  double rotation = 0;
  int spinRound = -1;
  int resultAnimatedRound = -1;
  int selectedAmount = 1000;
  int coins = 0;
  int seconds = 0;
  int rewardTotal = 0;
  bool loading = true;
  bool busy = false;
  bool finishing = false;
  bool soundOn = true;
  String? errorText;
  Map<String, int> betTotals = {};
  Map<String, List<Map<String, dynamic>>> betsByFood = {};
  List<Map<String, dynamic>> winners = [];
  List<Map<String, dynamic>> winnerHistory = [];
  List<Map<String, dynamic>> ranking = [];

  String? get uid => db.auth.currentUser?.id;
  int get round => (room?['round_no'] as num?)?.toInt() ?? 0;
  String get status => room?['status']?.toString() ?? 'waiting';
  String? get result => room?['result_key']?.toString();

  @override
  void initState() {
    super.initState();
    spin = AnimationController(vsync: this, duration: const Duration(seconds: 2))
      ..addListener(() {
        if (mounted) setState(() => rotation = spin.value * math.pi * 2);
      });
    initialize();
  }

  String cleanError(Object e) =>
      e.toString().replaceFirst('Exception: ', '').split(', code:').first;

  Map<String, dynamic> food(String key) =>
      foods.firstWhere((f) => f['key'] == key, orElse: () => foods.last);

  Future<void> initialize() async {
    if (uid == null) {
      if (mounted) setState(() {
        loading = false;
        errorText = 'Please log in to play.';
      });
      return;
    }
    try {
      final joined = await db.rpc('greedy_join', params: {'p_room_id': widget.roomId});
      room = Map<String, dynamic>.from(joined as Map);
      await refreshData();
      subscribe();
      startTicker();
      await startRoundIfNeeded();
    } catch (e) {
      errorText = cleanError(e);
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> refreshData() async {
    if (uid == null) return;
    final roomRow = await db
        .from('greedy_game_rooms')
        .select()
        .eq('room_id', widget.roomId)
        .single();
    room = Map<String, dynamic>.from(roomRow);
    final profile = await db
        .from('profiles')
        .select('coin_balance')
        .eq('user_id', uid!)
        .maybeSingle();
    coins = (profile?['coin_balance'] as num?)?.toInt() ?? 0;

    betTotals = {};
    betsByFood = {};
    winners = [];
    final raw = await db
        .from('greedy_game_bets')
        .select('user_id,option_key,coin_amount,payout')
        .eq('room_id', widget.roomId)
        .eq('round_no', round);
    final bets = (raw as List)
        .map((x) => Map<String, dynamic>.from(x as Map))
        .toList();

    final betByUser = <String, int>{};
    final payoutByUser = <String, int>{};
    final foodsByUser = <String, Set<String>>{};
    for (final b in bets) {
      final key = b['option_key'].toString();
      final id = b['user_id'].toString();
      final amount = (b['coin_amount'] as num).toInt();
      final payout = (b['payout'] as num?)?.toInt() ?? 0;
      betTotals[key] = (betTotals[key] ?? 0) + amount;
      betByUser[id] = (betByUser[id] ?? 0) + amount;
      payoutByUser[id] = (payoutByUser[id] ?? 0) + payout;
      (foodsByUser[id] ??= <String>{}).add(key);
    }

    final ids = betByUser.keys.toList();
    final profiles = <String, Map<String, dynamic>>{};
    final publicIds = <String, String>{};
    if (ids.isNotEmpty) {
      final profileRows = await db
          .from('profiles')
          .select('user_id,display_name,photo_url')
          .inFilter('user_id', ids);
      final idRows = await db
          .from('user_public_ids')
          .select('user_id,public_id')
          .inFilter('user_id', ids);
      for (final x in profileRows as List) {
        final m = Map<String, dynamic>.from(x as Map);
        profiles[m['user_id'].toString()] = m;
      }
      for (final x in idRows as List) {
        final m = Map<String, dynamic>.from(x as Map);
        publicIds[m['user_id'].toString()] = m['public_id'].toString();
      }
      for (final b in bets) {
        final id = b['user_id'].toString();
        final key = b['option_key'].toString();
        final p = profiles[id] ?? {};
        betsByFood.putIfAbsent(key, () => []);
        final amount = (b['coin_amount'] as num).toInt();
        final existingIndex = betsByFood[key]!
            .indexWhere((entry) => entry['user_id'] == id);
        if (existingIndex >= 0) {
          betsByFood[key]![existingIndex]['amount'] =
              (betsByFood[key]![existingIndex]['amount'] as int) + amount;
        } else {
          betsByFood[key]!.add({
            'user_id': id,
            'name': p['display_name'] ?? 'Fresh Live User',
            'id': publicIds[id] ?? 'N/A',
            'photo': p['photo_url'] ?? '',
            'amount': amount,
          });
        }
      }
      if (status == 'result') {
        for (final id in ids) {
          final paid = payoutByUser[id] ?? 0;
          if (paid <= 0) continue;
          final p = profiles[id] ?? {};
          final winningKey = result ?? foods.last['key'].toString();
          final winningFood = food(winningKey);
          final winningBet = bets
              .where((b) => b['user_id'].toString() == id &&
                  b['option_key'].toString() == winningKey)
              .fold<int>(0, (sum, b) =>
                  sum + (b['coin_amount'] as num).toInt());
          winners.add({
            'name': p['display_name'] ?? 'Fresh Live User',
            'photo': p['photo_url'] ?? '',
            'id': publicIds[id] ?? 'N/A',
            'food': winningFood['name'],
            'emoji': winningFood['emoji'],
            'multiplier': winningFood['multiplier'],
            'bet': winningBet,
            'payout': paid,
          });
        }
        winners.sort((a, b) =>
            (b['payout'] as int).compareTo(a['payout'] as int));
      }
    }

    final now = DateTime.now();
    final midnight =
        DateTime(now.year, now.month, now.day).toUtc().toIso8601String();
    final dailyRaw = await db
        .from('greedy_game_bets')
        .select('user_id,coin_amount,payout')
        .gte('created_at', midnight);
    final daily = <String, Map<String, int>>{};
    for (final x in dailyRaw as List) {
      final b = Map<String, dynamic>.from(x as Map);
      final id = b['user_id'].toString();
      final v = daily.putIfAbsent(id, () => {'bet': 0, 'payout': 0});
      v['bet'] = v['bet']! + (b['coin_amount'] as num).toInt();
      v['payout'] = v['payout']! + (b['payout'] as num).toInt();
    }
    rewardTotal = daily.values.fold(0, (sum, v) => sum + v['payout']!);
    ranking = [];
    final rankIds = daily.keys.toList();
    if (rankIds.isNotEmpty) {
      final profileRows = await db
          .from('profiles')
          .select('user_id,display_name,photo_url')
          .inFilter('user_id', rankIds);
      final idRows = await db
          .from('user_public_ids')
          .select('user_id,public_id')
          .inFilter('user_id', rankIds);
      final profileMap = <String, Map<String, dynamic>>{};
      final idMap = <String, String>{};
      for (final x in profileRows as List) {
        final m = Map<String, dynamic>.from(x as Map);
        profileMap[m['user_id'].toString()] = m;
      }
      for (final x in idRows as List) {
        final m = Map<String, dynamic>.from(x as Map);
        idMap[m['user_id'].toString()] = m['public_id'].toString();
      }
      ranking = rankIds.map((id) {
        final p = profileMap[id] ?? {};
        return {
          'name': p['display_name'] ?? 'Fresh Live User',
          'photo': p['photo_url'] ?? '',
          'id': idMap[id] ?? 'N/A',
          'profit': daily[id]!['payout']! - daily[id]!['bet']!,
        };
      }).toList()
        ..sort((a, b) =>
            (b['profit'] as int).compareTo(a['profit'] as int));
      if (ranking.length > 10) ranking = ranking.take(10).toList();
    }

    final historyRaw = await db
        .from('greedy_game_bets')
        .select('user_id,round_no,option_key,coin_amount,payout,created_at')
        .eq('room_id', widget.roomId)
        .gt('payout', 0)
        .order('created_at', ascending: false)
        .limit(40);
    winnerHistory = [];
    final historyIds = (historyRaw as List)
        .map((x) => (x as Map)['user_id'].toString())
        .toSet()
        .toList();
    if (historyIds.isNotEmpty) {
      final profileRows = await db
          .from('profiles')
          .select('user_id,display_name,photo_url')
          .inFilter('user_id', historyIds);
      final idRows = await db
          .from('user_public_ids')
          .select('user_id,public_id')
          .inFilter('user_id', historyIds);
      final profileMap = <String, Map<String, dynamic>>{};
      final idMap = <String, String>{};
      for (final x in profileRows as List) {
        final m = Map<String, dynamic>.from(x as Map);
        profileMap[m['user_id'].toString()] = m;
      }
      for (final x in idRows as List) {
        final m = Map<String, dynamic>.from(x as Map);
        idMap[m['user_id'].toString()] = m['public_id'].toString();
      }
      for (final x in historyRaw) {
        final b = Map<String, dynamic>.from(x as Map);
        final id = b['user_id'].toString();
        final p = profileMap[id] ?? {};
        final f = food(b['option_key'].toString());
        winnerHistory.add({
          'name': p['display_name'] ?? 'Fresh Live User',
          'photo': p['photo_url'] ?? '',
          'id': idMap[id] ?? 'N/A',
          'emoji': f['emoji'],
          'food': f['name'],
          'round': b['round_no'],
          'bet': b['coin_amount'],
          'payout': b['payout'],
        });
      }
    }

    updateSeconds();
    if (status == 'betting') startSpin();
    if (status == 'result' && result != null) stopOnWinner(result!);
  }

  void subscribe() {
    channel = db.channel('greedy-${widget.roomId}')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'greedy_game_rooms',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'room_id',
          value: widget.roomId,
        ),
        callback: (_) => refreshRealtime(),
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
        callback: (_) => refreshRealtime(),
      )
      ..subscribe();
  }

  Future<void> refreshRealtime() async {
    try {
      await refreshData();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  void startTicker() {
    ticker?.cancel();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!mounted) return;
      updateSeconds();
      setState(() {});
      if (status == 'betting' && seconds <= 0 && !finishing) {
        await finishRound();
      }
      if (status != 'betting') await startRoundIfNeeded();
    });
  }

  void updateSeconds() {
    final deadline = DateTime.tryParse(room?['bet_deadline']?.toString() ?? '');
    seconds = status == 'betting' && deadline != null
        ? deadline.difference(DateTime.now()).inSeconds.clamp(0, 20).toInt()
        : 0;
  }

  Future<void> startRoundIfNeeded() async {
    if (uid == null || status == 'betting') return;
    try {
      await db.rpc('greedy_start_round', params: {'p_room_id': widget.roomId});
      await refreshData();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> finishRound() async {
    if (finishing || status != 'betting') return;
    finishing = true;
    try {
      await db.rpc('greedy_finish_round', params: {'p_room_id': widget.roomId});
      await refreshData();
      if (mounted) setState(() {});
    } catch (_) {
    } finally {
      finishing = false;
    }
  }

  Future<void> placeBet(String key) async {
    if (busy || status != 'betting' || seconds <= 0) return;
    if (selectedAmount > coins) {
      setState(() => errorText = 'Not enough coins.');
      return;
    }
    setState(() {
      busy = true;
      errorText = null;
    });
    if (soundOn) unawaited(SystemSound.play(SystemSoundType.click));
    try {
      await db.rpc('greedy_place_bet', params: {
        'p_room_id': widget.roomId,
        'p_option_key': key,
        'p_coin_amount': selectedAmount,
      });
      await refreshData();
    } catch (e) {
      errorText = cleanError(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void startSpin() {
    if (spinRound == round && spin.isAnimating) return;
    spinRound = round;
    spin.repeat();
  }

  void stopOnWinner(String key) {
    if (resultAnimatedRound == round) return;
    final index = foods.indexWhere((f) => f['key'] == key);
    if (index < 0) return;
    resultAnimatedRound = round;
    spin.stop();
    spin.duration = const Duration(milliseconds: 2800);
    spin.animateTo((index / foods.length) + 3,
        curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    ticker?.cancel();
    spin.dispose();
    if (channel != null) db.removeChannel(channel!);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: deep,
      body: loading
          ? const Center(child: CircularProgressIndicator(color: gold))
          : errorText != null && room == null
              ? Center(
                  child: Text(errorText!,
                      style: const TextStyle(color: Colors.white)))
              : SafeArea(
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              center: Alignment(0, -0.15),
                              radius: 1.15,
                              colors: [
                                Color(0xFF45FF16),
                                Color(0xFF009A38),
                                Color(0xFF004A22)
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(painter: LeafPainter()),
                        ),
                      ),
                      Column(
                        children: [
                          topBar(),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final compact = constraints.maxHeight < 760;
                                return FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.topCenter,
                                  child: SizedBox(
                                    width: constraints.maxWidth,
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(12, 3, 12, 8),
                                      child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Greedy',
                                        style: TextStyle(
                                          color: gold,
                                          fontSize: compact ? 31 : 36,
                                          fontWeight: FontWeight.w900,
                                          shadows: const [
                                            Shadow(
                                              color: Colors.black87,
                                              blurRadius: 8,
                                              offset: Offset(2, 3),
                                            )
                                          ],
                                        ),
                                      ),
                                      const Text('GAME',
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 20,
                                              height: 0.85,
                                              fontWeight: FontWeight.w900)),
                                      Text('ROUND $round  •  ${widget.roomId}',
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800)),
                                      Text(
                                        status == 'betting'
                                            ? '$seconds seconds'
                                            : status == 'result'
                                                ? 'WINNER: ${food(result ?? '')['name']}'
                                                : 'NEXT ROUND',
                                        style: const TextStyle(
                                            color: Color(0xFFFF3049),
                                            fontSize: 16,
                                            fontWeight: FontWeight.w900),
                                      ),
                                      wheel(constraints.maxWidth, compact),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          foodLabel('🥗', 'Salad'),
                                          foodLabel('🍕', 'Pizza')
                                        ],
                                      ),
                                      const SizedBox(height: 7),
                                      wagerPanel(),
                                      const SizedBox(height: 7),
                                      rewardBar(),
                                      const SizedBox(height: 5),
                                      resultStrip(),
                                      const SizedBox(height: 5),
                                      rankBar(),
                                      const SizedBox(height: 6),
                                      winnersPanel(),
                                      if (errorText != null)
                                        Padding(
                                          padding: const EdgeInsets.all(8),
                                          child: Text(errorText!,
                                              style: const TextStyle(
                                                  color: Colors.yellow,
                                                  fontWeight: FontWeight.bold)),
                                        ),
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

  Widget topBar() => Container(
        color: const Color(0xFF087C38),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        child: Row(
          children: [
            topIcon(Icons.power_settings_new, () => Navigator.maybePop(context)),
            topIcon(soundOn ? Icons.music_note : Icons.music_off,
                () => setState(() => soundOn = !soundOn)),
            Expanded(
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: gold, width: 2),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.monetization_on, color: gold),
                    const SizedBox(width: 5),
                    Text('$coins',
                        style: const TextStyle(
                            color: Colors.black,
                            fontSize: 20,
                            fontWeight: FontWeight.w900))
                  ],
                ),
              ),
            ),
            topIcon(Icons.person, showProfile),
            topIcon(Icons.emoji_events, showRank),
            topIcon(Icons.help_outline, showHelp),
          ],
        ),
      );

  Widget topIcon(IconData icon, VoidCallback tap) => IconButton(
        onPressed: tap,
        color: Colors.white,
        icon: Icon(icon, size: 24),
        visualDensity: VisualDensity.compact,
      );

  Widget wheel(double width, bool compact) {
    final size = math.min(width - 8, compact ? 300.0 : 326.0);
    final node = size * 0.215;
    final hub = size * 0.315;
    final radius = size * 0.365;
    final center = size / 2;
    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(child: CustomPaint(painter: WheelPainter())),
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
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => tapFood(foods[i]),
                  child: foodNode(foods[i], result == foods[i]['key'], node),
                ),
              ),
            Positioned(
              left: center - hub / 2,
              top: center - hub / 2,
              width: hub,
              height: hub,
              child: centerHub(),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: spin,
                  builder: (context, child) => Transform.rotate(
                    angle: rotation,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: child,
                    ),
                  ),
                  child: const Icon(Icons.navigation,
                      color: Color(0xFFFF173F), size: 24),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget foodNode(Map<String, dynamic> f, bool won, double nodeSize) {
    final key = f['key'].toString();
    final total = betTotals[key] ?? 0;
    final entries = betsByFood[key] ?? const <Map<String, dynamic>>[];
    final visible = entries.take(2).toList();
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.all(nodeSize * 0.025),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFEF7),
        shape: BoxShape.circle,
        border: Border.all(
          color: won ? const Color(0xFFFF243E) : const Color(0xFFFFD65A),
          width: won ? 3.5 : 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: won ? Colors.redAccent : Colors.black38,
            blurRadius: won ? 10 : 3,
            spreadRadius: won ? 1 : 0,
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            flex: 4,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(f['emoji'].toString(),
                    style: TextStyle(fontSize: nodeSize * 0.30)),
              ),
            ),
          ),
          Text(
            '${f['multiplier']}x',
            maxLines: 1,
            style: TextStyle(
              color: Colors.black,
              fontSize: nodeSize * 0.17,
              height: 1,
              fontWeight: FontWeight.w900,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '🪙 ${compactCoins(total)}',
              maxLines: 1,
              style: TextStyle(
                color: const Color(0xFF07522B),
                fontSize: nodeSize * 0.115,
                height: 1.1,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          SizedBox(
            height: nodeSize * 0.19,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final b in visible)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: CircleAvatar(
                      radius: nodeSize * 0.055,
                      backgroundColor: const Color(0xFF07522B),
                      backgroundImage: (b['photo']?.toString().isNotEmpty ?? false)
                          ? NetworkImage(b['photo'].toString())
                          : null,
                      child: (b['photo']?.toString().isNotEmpty ?? false)
                          ? null
                          : Icon(Icons.person,
                              size: nodeSize * 0.075, color: Colors.white),
                    ),
                  ),
                Text(
                  entries.isEmpty
                      ? '0'
                      : entries.length > 2
                          ? '+${entries.length - 2}'
                          : '+${entries.length}',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: nodeSize * 0.10,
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

  String compactCoins(int value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(value % 1000000 == 0 ? 0 : 1)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 1)}K';
    }
    return '$value';
  }

  Future<void> tapFood(Map<String, dynamic> f) async {
    await placeBet(f['key'].toString());
    if (mounted) showFoodBets(f);
  }

  void showFoodBets(Map<String, dynamic> f) {
    final key = f['key'].toString();
    final entries = betsByFood[key] ?? [];
    final total = betTotals[key] ?? 0;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF064D28),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  '${f['emoji']}  ${f['name']} • ${f['multiplier']}x',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Text('Total bets: $total coins',
                  style: const TextStyle(
                      color: Color(0xFFFFE34D),
                      fontSize: 16,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              if (entries.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Text('No bets on this food yet.',
                      style: TextStyle(color: Colors.white)),
                ),
              if (entries.isNotEmpty)
                ConstrainedBox(
                  constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.48),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: entries.length,
                    separatorBuilder: (_, __) =>
                        const Divider(color: Colors.white24, height: 1),
                    itemBuilder: (context, index) {
                      final b = entries[index];
                      final photo = b['photo']?.toString() ?? '';
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundImage:
                              photo.isNotEmpty ? NetworkImage(photo) : null,
                          child: photo.isEmpty
                              ? const Icon(Icons.person)
                              : null,
                        ),
                        title: Text(b['name'].toString(),
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800)),
                        subtitle: Text('ID ${b['id']}',
                            style: const TextStyle(color: Colors.white70)),
                        trailing: Text('${b['amount']} 🪙',
                            style: const TextStyle(
                                color: Color(0xFF8BFF52),
                                fontWeight: FontWeight.w900)),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget centerHub() => Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
              colors: [Color(0xFFFF7541), Color(0xFFD91B26)]),
          border: Border.all(color: gold, width: 6),
          boxShadow: const [
            BoxShadow(color: Colors.black45, blurRadius: 8)
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Round:$round',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900)),
            const Text('Select Time',
                style: TextStyle(
                    color: gold, fontSize: 11, fontWeight: FontWeight.w900)),
            Text(
                status == 'betting'
                    ? '${seconds}s'
                    : status == 'result'
                        ? 'WIN'
                        : 'NEXT',
                style: const TextStyle(
                    color: gold, fontSize: 23, fontWeight: FontWeight.w900)),
          ],
        ),
      );

  Widget foodLabel(String emoji, String label) => Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 25)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEBA5),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF8A3D20), width: 2),
            ),
            child: Text(label,
                style: const TextStyle(
                    color: Colors.black, fontWeight: FontWeight.w900)),
          ),
        ],
      );

  Widget wagerPanel() => Container(
        padding: const EdgeInsets.fromLTRB(9, 9, 9, 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFFFFF4B0), Color(0xFFB7FFF1)]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF73421B), width: 3),
        ),
        child: Column(
          children: [
            const Text('①  Select Amount                 ②  Select Food',
                style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.w900,
                    fontSize: 13)),
            const SizedBox(height: 7),
            Row(
              children: amounts.map((amount) {
                final active = selectedAmount == amount;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: GestureDetector(
                      onTap: status == 'betting' && seconds > 0
                          ? () => setState(() => selectedAmount = amount)
                          : null,
                      child: Container(
                        height: 68,
                        decoration: BoxDecoration(
                          color: active
                              ? const Color(0xFF08BDEB)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: active
                                  ? const Color(0xFF50FF38)
                                  : const Color(0xFF5B341E),
                              width: active ? 4 : 2),
                          boxShadow: active
                              ? [
                                  const BoxShadow(
                                      color: Color(0xFF50FF38), blurRadius: 8)
                                ]
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.monetization_on,
                                color: gold, size: 27),
                            Text('${amount ~/ 1000}K',
                                style: const TextStyle(
                                    color: Colors.black,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 18)),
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
              status == 'betting'
                  ? 'Tap any food circle to place your bet'
                  : 'Waiting for the next round',
              style: const TextStyle(
                  color: Color(0xFF07522B),
                  fontSize: 11,
                  fontWeight: FontWeight.w800),
            ),
          ],
        ),
      );

  Widget rewardBar() => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [
            Color(0xFFFFB76E),
            Color(0xFFE45CA9),
            Color(0xFF8A70FF)
          ]),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.black, width: 3),
        ),
        child: Row(
          children: [
            const Expanded(
                child: Text("Today's Reward",
                    style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w900,
                        fontSize: 16))),
            const Icon(Icons.monetization_on, color: gold, size: 29),
            const SizedBox(width: 7),
            Text('$rewardTotal',
                style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.w900,
                    fontSize: 18)),
          ],
        ),
      );

  Widget resultStrip() => Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: const Color(0xFF00602C),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black, width: 2),
        ),
        child: Row(
          children: [
            const Text('Result',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 14)),
            const SizedBox(width: 5),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: winnerHistory.take(8).toList().reversed.map((h) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.white,
                        child: Text(h['emoji'].toString(),
                            style: const TextStyle(fontSize: 20)),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      );

  Widget rankBar() => Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: const Color(0xFF00602C),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black, width: 2),
        ),
        child: Row(
          children: [
            const Expanded(
                child: Text("Today's Reward Rank",
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 14))),
            if (ranking.isNotEmpty)
              CircleAvatar(
                radius: 19,
                backgroundImage: (ranking.first['photo'] as String).isNotEmpty
                    ? NetworkImage(ranking.first['photo'])
                    : null,
                child: (ranking.first['photo'] as String).isEmpty
                    ? const Icon(Icons.person)
                    : null,
              ),
            const SizedBox(width: 7),
            Text(ranking.isEmpty ? '0' : '${ranking.first['profit']}',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w900)),
          ],
        ),
      );

  Widget winnersPanel() => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF004A24),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF79FF24), width: 2.5),
          boxShadow: const [
            BoxShadow(color: Color(0xFF37FF16), blurRadius: 10),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF087D25),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                '🏆 Round Winners',
                style: TextStyle(
                  color: gold,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 7),
            if (winners.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Winners will appear here after the round ends.',
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
              )
            else
              SizedBox(
                height: 130,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: winners.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (context, index) {
                    final w = winners[index];
                    final photo = w['photo']?.toString() ?? '';
                    return Container(
                      width: 116,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF075A25),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF8CFF35), width: 1.2),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: Colors.white,
                            backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
                            child: photo.isEmpty
                                ? const Icon(Icons.person, color: Colors.black54)
                                : null,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            w['name'].toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: gold,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            'ID: ${w['id']}',
                            maxLines: 1,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${w['emoji']} × ${w['multiplier']}x',
                            maxLines: 1,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Won: ${compactCoins((w['payout'] as num).toInt())}',
                            maxLines: 1,
                            style: const TextStyle(
                              color: Color(0xFF8CFF35),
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

  void showProfile() => showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('My Profile'),
          content: Text('Coins: $coins'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('CLOSE'))
          ],
        ),
      );

  void showRank() => showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text("Today's Reward Rank"),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: ranking.asMap().entries.map((e) {
                return ListTile(
                  leading: CircleAvatar(child: Text('${e.key + 1}')),
                  title: Text(e.value['name']),
                  subtitle: Text('ID ${e.value['id']}'),
                  trailing: Text('${e.value['profit']}'),
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('CLOSE'))
          ],
        ),
      );

  void showHelp() => showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Greedy Game Rules'),
          content: const Text(
              'Select a wager amount, then tap any food before the timer ends. You can place multiple bets. Tap a food circle to see the players and coins bet on it. The server selects the winning food and pays winning bets.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('OK'))
          ],
        ),
      );
}

class WheelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final line = Paint()
      ..color = const Color(0xFFFFC928)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final radius = size.width * .34;
    for (int i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      canvas.drawLine(
          center,
          Offset(center.dx + math.cos(angle) * radius,
              center.dy + math.sin(angle) * radius),
          line);
    }
    final ring = Paint()
      ..color = const Color(0xFFFFE23D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawCircle(center, size.width * .205, ring);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class LeafPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final leaf = Paint()..color = const Color(0xFF78FF30).withOpacity(.24);
    for (int i = 0; i < 10; i++) {
      final y = size.height * (.13 + i * .08);
      final x = i.isEven ? 12.0 : size.width - 12.0;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(i.isEven ? -.55 : .55);
      canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 22, height: 56), leaf);
      canvas.drawLine(
          const Offset(0, -24),
          const Offset(0, 24),
          Paint()
            ..color = const Color(0xFFB7FF72).withOpacity(.4)
            ..strokeWidth = 2);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
