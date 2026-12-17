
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

class _GreedyMultiplayerScreenState
    extends State<GreedyMultiplayerScreen> {
  final SupabaseClient supabase = Supabase.instance.client;

  static const Color background = Color(0xFFFFE7A0);
  static const Color darkBrown = Color(0xFF653A16);
  static const Color orange = Color(0xFFFF9D22);
  static const Color gold = Color(0xFFFFD45C);
  static const Color green = Color(0xFF008B45);

  static const List<Map<String, String>> fruits = [
    {'key': 'apple', 'name': 'Apple', 'emoji': '🍎'},
    {'key': 'banana', 'name': 'Banana', 'emoji': '🍌'},
    {'key': 'grapes', 'name': 'Grapes', 'emoji': '🍇'},
    {'key': 'orange', 'name': 'Orange', 'emoji': '🍊'},
    {'key': 'watermelon', 'name': 'Melon', 'emoji': '🍉'},
    {'key': 'strawberry', 'name': 'Berry', 'emoji': '🍓'},
    {'key': 'cherry', 'name': 'Cherry', 'emoji': '🍒'},
    {'key': 'lemon', 'name': 'Lemon', 'emoji': '🍋'},
  ];

  static const List<int> betAmounts = [100, 500, 1000, 5000];

  String? sessionId;
  String? hostId;
  String status = 'loading';
  String? resultKey;

  int roundNumber = 0;
  int selectedAmount = 100;
  int coinBalance = 0;
  int secondsLeft = 0;

  bool loading = true;
  bool actionBusy = false;
  bool spinRequested = false;
  bool spinning = false;

  List<Map<String, dynamic>> players = [];
  List<Map<String, dynamic>> bets = [];
  final List<String> resultHistory = [];
  final Set<String> selectedFruits = {};

  RealtimeChannel? realtimeChannel;
  Timer? countdownTimer;

  String get userId => supabase.auth.currentUser?.id ?? '';

  bool get isHost => hostId == userId;

  bool get isBetting => status == 'betting' && secondsLeft > 0;

  @override
  void initState() {
    super.initState();
    _joinGame();
  }

  @override
  void dispose() {
    countdownTimer?.cancel();
    if (realtimeChannel != null) {
      supabase.removeChannel(realtimeChannel!);
    }
    super.dispose();
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return {};
  }

  void _message(String value) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value),
        backgroundColor: darkBrown,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _joinGame() async {
    if (userId.isEmpty) {
      _message('Please login first.');
      if (mounted) setState(() => loading = false);
      return;
    }

    try {
      final response = await supabase.rpc(
        'fresh_greedy_join',
        params: {'p_room_id': widget.roomId},
      );

      final data = _asMap(response);
      final id = data['session_id']?.toString() ?? '';

      if (id.isEmpty) {
        throw Exception('Greedy session ID was not returned.');
      }

      sessionId = id;

      await _loadGame();
      _subscribeRealtime();
      _startCountdown();
    } catch (e) {
      _message('Greedy could not open: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _loadGame() async {
    final id = sessionId;
    if (id == null) return;

    try {
      final row = await supabase
          .from('fresh_greedy_sessions')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (row == null) return;

      final playerRows = await supabase
          .from('fresh_greedy_players')
          .select()
          .eq('session_id', id);

      final betRows = await supabase
          .from('fresh_greedy_bets')
          .select()
          .eq('session_id', id)
          .eq('round_no', row['round_no'] ?? 0);

      final profile = await supabase
          .from('profiles')
          .select('coin_balance')
          .eq('user_id', userId)
          .maybeSingle();

      if (!mounted) return;

      final newResult = row['result_key']?.toString();
      final newStatus = (row['status'] ?? 'waiting').toString();

      if (newStatus == 'result' &&
          newResult != null &&
          newResult.isNotEmpty &&
          (resultHistory.isEmpty || resultHistory.first != newResult)) {
        resultHistory.insert(0, newResult);
        if (resultHistory.length > 8) {
          resultHistory.removeLast();
        }
      }

      setState(() {
        hostId = row['host_id']?.toString();
        status = newStatus;
        roundNumber = (row['round_no'] as num?)?.toInt() ?? 0;
        resultKey = newResult;

        players = List<Map<String, dynamic>>.from(
          (playerRows as List).map((e) => _asMap(e)),
        );

        bets = List<Map<String, dynamic>>.from(
          (betRows as List).map((e) => _asMap(e)),
        );

        coinBalance =
            (profile?['coin_balance'] as num?)?.toInt() ?? 0;

        selectedFruits
          ..clear()
          ..addAll(
            bets
                .where((b) => b['user_id']?.toString() == userId)
                .map((b) => b['fruit_key'].toString()),
          );
      });

      _updateCountdown();
    } catch (e) {
      debugPrint('Greedy load error: $e');
    }
  }

  void _subscribeRealtime() {
    final id = sessionId;
    if (id == null) return;

    realtimeChannel = supabase.channel('greedy-$id');

    realtimeChannel!
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'fresh_greedy_sessions',
          callback: (_) => _loadGame(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'fresh_greedy_players',
          callback: (_) => _loadGame(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'fresh_greedy_bets',
          callback: (_) => _loadGame(),
        )
        .subscribe();
  }

  void _updateCountdown() {
    if (status != 'betting') {
      secondsLeft = 0;
    }
  }

  void _startCountdown() {
    countdownTimer?.cancel();

    countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) async {
        if (!mounted || sessionId == null) return;

        if (status == 'betting') {
          try {
            final row = await supabase
                .from('fresh_greedy_sessions')
                .select('betting_ends_at')
                .eq('id', sessionId!)
                .maybeSingle();

            final endValue = row?['betting_ends_at'];

            if (endValue != null) {
              final endTime = DateTime.tryParse(endValue.toString());

              if (endTime != null) {
                final remaining = endTime
                    .toUtc()
                    .difference(DateTime.now().toUtc())
                    .inSeconds
                    .clamp(0, 999999);

                if (mounted) {
                  setState(() => secondsLeft = remaining);
                }
              }
            }

            if (secondsLeft <= 0 && !spinRequested) {
              await _spinRound();
            }
          } catch (e) {
            debugPrint('Greedy countdown error: $e');
          }
        }
      },
    );
  }

  Future<void> _startRound() async {
    if (!isHost || actionBusy || sessionId == null) return;

    setState(() => actionBusy = true);

    try {
      await supabase.rpc(
        'fresh_greedy_start',
        params: {'p_room_id': widget.roomId},
      );

      spinRequested = false;
      await _loadGame();
      _message('New Greedy round started!');
    } catch (e) {
      _message('Could not start round: $e');
    } finally {
      if (mounted) setState(() => actionBusy = false);
    }
  }

  Future<void> _placeBet(String fruitKey) async {
    if (!isBetting || actionBusy) return;

    if (selectedFruits.contains(fruitKey)) {
      _message('You already selected this item.');
      return;
    }

    if (selectedFruits.length >= 6) {
      _message('You can select up to 6 items only.');
      return;
    }

    if (coinBalance < selectedAmount) {
      _message('Not enough coins.');
      return;
    }

    setState(() => actionBusy = true);

    try {
      await supabase.rpc(
        'fresh_greedy_place_bet',
        params: {
          'p_room_id': widget.roomId,
          'p_fruit_key': fruitKey,
          'p_amount': selectedAmount,
        },
      );

      await _loadGame();
      _message('Your bet has been placed!');
    } catch (e) {
      _message('Bet failed: $e');
    } finally {
      if (mounted) setState(() => actionBusy = false);
    }
  }

  Future<void> _spinRound() async {
    if (spinRequested || status != 'betting') return;

    spinRequested = true;

    if (mounted) {
      setState(() => spinning = true);
    }

    try {
      await supabase.rpc(
        'fresh_greedy_spin',
        params: {'p_room_id': widget.roomId},
      );

      await _loadGame();
    } catch (e) {
      debugPrint('Greedy result error: $e');
      spinRequested = false;
      await _loadGame();
    } finally {
      if (mounted) {
        setState(() => spinning = false);
      }
    }
  }

  int _totalBet(String key) {
    return bets
        .where((b) => b['fruit_key']?.toString() == key)
        .fold<int>(
          0,
          (sum, b) => sum + ((b['amount'] as num?)?.toInt() ?? 0),
        );
  }

  int _myBet(String key) {
    return bets
        .where(
          (b) =>
              b['fruit_key']?.toString() == key &&
              b['user_id']?.toString() == userId,
        )
        .fold<int>(
          0,
          (sum, b) => sum + ((b['amount'] as num?)?.toInt() ?? 0),
        );
  }

  String _fruitName(String? key) {
    for (final fruit in fruits) {
      if (fruit['key'] == key) return fruit['name']!;
    }
    return key ?? '';
  }

  String _fruitEmoji(String? key) {
    for (final fruit in fruits) {
      if (fruit['key'] == key) return fruit['emoji']!;
    }
    return '🎁';
  }

  Widget _roundedPanel({
    required Widget child,
    Color color = const Color(0xFFFFF4D2),
    EdgeInsets padding = const EdgeInsets.all(12),
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE5A63D),
          width: 1.3,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x332D1700),
            blurRadius: 5,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _topBar() {
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back, color: darkBrown),
        ),
        const Expanded(
          child: Center(
            child: Text(
              'GREEDY',
              style: TextStyle(
                color: darkBrown,
                fontSize: 23,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
          ),
        ),
        IconButton(
          onPressed: _loadGame,
          icon: const Icon(Icons.refresh, color: darkBrown),
        ),
      ],
    );
  }

  Widget _coinPanel() {
    return Row(
      children: [
        Expanded(
          child: _roundedPanel(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            child: Row(
              children: [
                const Text('🪙', style: TextStyle(fontSize: 23)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'COINS LEFT',
                        style: TextStyle(
                          color: darkBrown,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '$coinBalance',
                        style: const TextStyle(
                          color: Color(0xFF9C5B08),
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _roundedPanel(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            child: Row(
              children: [
                const Text('🎯', style: TextStyle(fontSize: 23)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ROUND',
                        style: TextStyle(
                          color: darkBrown,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '$roundNumber',
                        style: const TextStyle(
                          color: green,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _itemBubble(Map<String, String> fruit) {
    final key = fruit['key']!;
    final chosen = selectedFruits.contains(key);
    final winner = status == 'result' && resultKey == key;
    final enabled = isBetting && !actionBusy && !chosen;

    return InkWell(
      onTap: enabled ? () => _placeBet(key) : null,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 76,
        height: 83,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: winner
              ? const Color(0xFFFFD34F)
              : chosen
                  ? const Color(0xFFB7E8A3)
                  : const Color(0xFFFFF9E9),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: winner
                ? const Color(0xFFE78A00)
                : chosen
                    ? green
                    : const Color(0xFFE6B75C),
            width: winner || chosen ? 3 : 1.2,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              fruit['emoji']!,
              style: const TextStyle(fontSize: 28),
            ),
            const SizedBox(height: 1),
            Text(
              fruit['name']!,
              style: const TextStyle(
                color: darkBrown,
                fontSize: 9,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              '8x',
              style: TextStyle(
                color: winner ? Colors.red.shade900 : green,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
            if (chosen)
              const Text(
                'BET ✓',
                style: TextStyle(
                  color: green,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _gameWheel() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(constraints.maxWidth, 390.0);
        final size = width;
        const itemSize = 76.0;
        final center = size / 2;
        final radius = size * 0.355;

        return Center(
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: size * 0.91,
                  height: size * 0.91,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFFD66B),
                    border: Border.all(
                      color: const Color(0xFFE7A02B),
                      width: 5,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x443B2100),
                        blurRadius: 9,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: size * 0.62,
                  height: size * 0.62,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFFF0C6),
                    border: Border.all(
                      color: const Color(0xFFE9B54D),
                      width: 3,
                    ),
                  ),
                ),
                ...List.generate(fruits.length, (index) {
                  final angle =
                      (-math.pi / 2) + (2 * math.pi * index / fruits.length);

                  final left =
                      center + radius * math.cos(angle) - itemSize / 2;
                  final top =
                      center + radius * math.sin(angle) - itemSize / 2;

                  return Positioned(
                    left: left,
                    top: top,
                    child: _itemBubble(fruits[index]),
                  );
                }),
                Container(
                  width: size * 0.34,
                  height: size * 0.34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFFD45C),
                    border: Border.all(
                      color: const Color(0xFFE6A12A),
                      width: 4,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x443B2100),
                        blurRadius: 7,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        '🦆',
                        style: TextStyle(fontSize: 57),
                      ),
                      const Text(
                        'GREEDY',
                        style: TextStyle(
                          color: darkBrown,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                if (spinning)
                  Container(
                    width: size * 0.39,
                    height: size * 0.39,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: orange,
                        width: 4,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _timerPanel() {
    final title = status == 'waiting'
        ? (isHost ? 'READY TO START?' : 'WAITING FOR HOST')
        : status == 'betting'
            ? 'SELECT YOUR ITEMS'
            : status == 'result'
                ? 'ROUND RESULT'
                : 'GREEDY GAME';

    return _roundedPanel(
      color: const Color(0xFFFFD66B),
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(
              color: darkBrown,
              fontWeight: FontWeight.w900,
              fontSize: 15,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 4),
          if (status == 'betting') ...[
            Text(
              '00:${secondsLeft.toString().padLeft(2, '0')}',
              style: const TextStyle(
                color: Color(0xFFB64B12),
                fontSize: 32,
                fontWeight: FontWeight.w900,
              ),
            ),
            const Text(
              'BETTING TIME LEFT',
              style: TextStyle(
                color: darkBrown,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
          ] else if (status == 'result') ...[
            Text(
              '${_fruitEmoji(resultKey)}  ${_fruitName(resultKey).toUpperCase()}',
              style: const TextStyle(
                color: green,
                fontSize: 23,
                fontWeight: FontWeight.w900,
              ),
            ),
            const Text(
              'WINNING ITEM • 8x PAYOUT',
              style: TextStyle(
                color: darkBrown,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ] else if (status == 'waiting') ...[
            const Text(
              '🦆',
              style: TextStyle(fontSize: 28),
            ),
            Text(
              isHost
                  ? 'You are the host. Start the round.'
                  : 'Waiting for the host to start.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: darkBrown,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
          if ((status == 'waiting' || status == 'result') && isHost) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: actionBusy ? null : _startRound,
                style: ElevatedButton.styleFrom(
                  backgroundColor: green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  status == 'result' ? 'PLAY NEXT ROUND' : 'START GREEDY',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _betAmountPanel() {
    return _roundedPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SELECT BET AMOUNT',
            style: TextStyle(
              color: darkBrown,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: betAmounts.map((amount) {
              final selected = selectedAmount == amount;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: InkWell(
                    onTap: isBetting && !actionBusy
                        ? () => setState(() => selectedAmount = amount)
                        : null,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: selected ? green : const Color(0xFFFFE3A0),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected ? green : const Color(0xFFE5B75E),
                          width: 1.3,
                        ),
                      ),
                      child: Text(
                        '$amount',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: selected ? Colors.white : darkBrown,
                          fontWeight: FontWeight.w900,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Selected: ${selectedFruits.length}/6',
                style: const TextStyle(
                  color: green,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                'Bet amount: $selectedAmount',
                style: const TextStyle(
                  color: darkBrown,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _playersPanel() {
    return _roundedPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.people, color: darkBrown),
              const SizedBox(width: 7),
              Text(
                'PLAYERS (${players.length})',
                style: const TextStyle(
                  color: darkBrown,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (players.isEmpty)
            const Text(
              'Waiting for players...',
              style: TextStyle(color: darkBrown, fontSize: 11),
            )
          else
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: players.map((player) {
                final mine = player['user_id']?.toString() == userId;

                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: mine ? green : const Color(0xFFFFE1A0),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: mine ? green : const Color(0xFFE5B75E),
                    ),
                  ),
                  child: Text(
                    mine ? '👤 You' : '👤 Player',
                    style: TextStyle(
                      color: mine ? Colors.white : darkBrown,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _historyPanel() {
    return _roundedPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.history, color: darkBrown),
              SizedBox(width: 7),
              Text(
                'RESULT HISTORY',
                style: TextStyle(
                  color: darkBrown,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          if (resultHistory.isEmpty)
            const Text(
              'No results yet',
              style: TextStyle(
                color: darkBrown,
                fontSize: 11,
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: resultHistory.map((key) {
                return Container(
                  width: 43,
                  height: 43,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE2A0),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5B75E)),
                  ),
                  child: Center(
                    child: Text(
                      _fruitEmoji(key),
                      style: const TextStyle(fontSize: 23),
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _rulesButton() {
    return TextButton.icon(
      onPressed: () {
        showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFFFFF1CC),
            title: const Text(
              'GREEDY RULES',
              style: TextStyle(
                color: darkBrown,
                fontWeight: FontWeight.w900,
              ),
            ),
            content: const Text(
              '1. There are 8 selectable items.\n\n'
              '2. You can select up to 6 items in one round.\n\n'
              '3. Select a bet amount before choosing an item.\n\n'
              '4. The betting timer is controlled by the game server.\n\n'
              '5. The winning item pays 8x according to the current game rules.\n\n'
              '6. The host starts each round.',
              style: TextStyle(
                color: darkBrown,
                height: 1.5,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'CLOSE',
                  style: TextStyle(
                    color: green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      },
      icon: const Icon(Icons.menu_book, color: darkBrown, size: 18),
      label: const Text(
        'RULES',
        style: TextStyle(
          color: darkBrown,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: loading
            ? const Center(
                child: CircularProgressIndicator(color: green),
              )
            : sessionId == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Greedy session not available.',
                        style: TextStyle(
                          color: darkBrown,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    color: green,
                    onRefresh: _loadGame,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                      children: [
                        _topBar(),
                        const SizedBox(height: 5),
                        _coinPanel(),
                        const SizedBox(height: 10),
                        _timerPanel(),
                        const SizedBox(height: 5),
                        _gameWheel(),
                        const SizedBox(height: 8),
                        _betAmountPanel(),
                        const SizedBox(height: 10),
                        _playersPanel(),
                        const SizedBox(height: 10),
                        _historyPanel(),
                        Center(child: _rulesButton()),
                        const SizedBox(height: 5),
                        const Text(
                          'Bets are deducted when placed. Winning bets receive 8x payout under the current game rules.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF805A2B),
                            fontSize: 10,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}
