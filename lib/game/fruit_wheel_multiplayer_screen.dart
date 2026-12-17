
import 'dart:async';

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

  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color brightGreen = Color(0xFF20D99A);
  static const Color gold = Color(0xFFFFD45C);

  static const List<Map<String, String>> fruits = [
    {'key': 'apple', 'name': 'Apple', 'emoji': '🍎'},
    {'key': 'banana', 'name': 'Banana', 'emoji': '🍌'},
    {'key': 'grapes', 'name': 'Grapes', 'emoji': '🍇'},
    {'key': 'orange', 'name': 'Orange', 'emoji': '🍊'},
    {'key': 'watermelon', 'name': 'Watermelon', 'emoji': '🍉'},
    {'key': 'strawberry', 'name': 'Strawberry', 'emoji': '🍓'},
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

  List<Map<String, dynamic>> players = [];
  List<Map<String, dynamic>> bets = [];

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
        backgroundColor: darkGreen,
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

      setState(() {
        hostId = row['host_id']?.toString();
        status = (row['status'] ?? 'waiting').toString();
        roundNumber = (row['round_no'] as num?)?.toInt() ?? 0;
        resultKey = row['result_key']?.toString();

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
    final value = status;
    if (value != 'betting') {
      secondsLeft = 0;
      return;
    }

    // The server timestamp is used as the source of truth.
    // Countdown will be refreshed from the session row.
  }

  void _startCountdown() {
    countdownTimer?.cancel();

    countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) async {
        if (!mounted) return;

        if (status == 'betting') {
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
      _message('You already selected this fruit.');
      return;
    }

    if (selectedFruits.length >= 6) {
      _message('You can select up to 6 fruits only.');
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

  Widget _panel({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF06452F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: brightGreen.withValues(alpha: 0.25),
        ),
      ),
      child: child,
    );
  }

  Widget _fruitCard(Map<String, String> fruit) {
    final key = fruit['key']!;
    final chosen = selectedFruits.contains(key);
    final winner = status == 'result' && resultKey == key;

    return InkWell(
      onTap: isBetting && !actionBusy && !chosen
          ? () => _placeBet(key)
          : null,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 10,
          horizontal: 4,
        ),
        decoration: BoxDecoration(
          color: winner
              ? gold.withValues(alpha: 0.20)
              : chosen
                  ? mainGreen
                  : darkGreen,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: winner
                ? gold
                : chosen
                    ? brightGreen
                    : Colors.white12,
            width: winner || chosen ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              fruit['emoji']!,
              style: const TextStyle(fontSize: 30),
            ),
            const SizedBox(height: 5),
            Text(
              fruit['name']!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              '${_totalBet(key)}',
              style: const TextStyle(
                color: gold,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (chosen)
              const Text(
                'SELECTED',
                style: TextStyle(
                  color: brightGreen,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            if (_myBet(key) > 0)
              Text(
                'You: ${_myBet(key)}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 9,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatus() {
    String message;

    if (status == 'waiting') {
      message = isHost
          ? 'You are the host. Start the game!'
          : 'Waiting for the host to start...';
    } else if (status == 'betting') {
      message = 'Choose up to 6 fruits and place your bets';
    } else if (status == 'result') {
      message = 'Round completed!';
    } else {
      message = 'Loading game...';
    }

    return _panel(
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 10),
          if (status == 'betting')
            Text(
              '00:${secondsLeft.toString().padLeft(2, '0')}',
              style: const TextStyle(
                color: gold,
                fontSize: 34,
                fontWeight: FontWeight.w900,
              ),
            ),
          if (status == 'result')
            Column(
              children: [
                Text(
                  _fruitEmoji(resultKey),
                  style: const TextStyle(fontSize: 52),
                ),
                Text(
                  '${_fruitName(resultKey).toUpperCase()} WINS!',
                  style: const TextStyle(
                    color: gold,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Winning bets receive 8x payout',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          if (status == 'waiting' && isHost)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: actionBusy ? null : _startRound,
                style: ElevatedButton.styleFrom(
                  backgroundColor: gold,
                  foregroundColor: darkGreen,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                child: const Text(
                  'START GREEDY',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          if (status == 'result' && isHost)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: actionBusy ? null : _startRound,
                style: ElevatedButton.styleFrom(
                  backgroundColor: gold,
                  foregroundColor: darkGreen,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                child: const Text(
                  'PLAY NEXT ROUND',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBetAmounts() {
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SELECT BET AMOUNT',
            style: TextStyle(
              color: gold,
              fontWeight: FontWeight.bold,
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
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        color: selected ? gold : darkGreen,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: selected ? gold : Colors.white24,
                        ),
                      ),
                      child: Text(
                        '$amount',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: selected ? darkGreen : Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Text(
            'Selected fruits: ${selectedFruits.length}/6',
            style: const TextStyle(
              color: brightGreen,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayers() {
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.people, color: gold),
              const SizedBox(width: 7),
              Text(
                'PLAYERS (${players.length})',
                style: const TextStyle(
                  color: gold,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: players.map((player) {
              final mine = player['user_id']?.toString() == userId;

              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: mine ? mainGreen : darkGreen,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  mine ? 'You' : 'Player',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: darkGreen,
      appBar: AppBar(
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
        title: const Text(
          'GREEDY',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            onPressed: _loadGame,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(color: brightGreen),
            )
          : sessionId == null
              ? const Center(
                  child: Text(
                    'Greedy session not available.',
                    style: TextStyle(color: Colors.white),
                  ),
                )
              : RefreshIndicator(
                  color: brightGreen,
                  onRefresh: _loadGame,
                  child: ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _panel(
                              child: Column(
                                children: [
                                  const Text(
                                    'YOUR COINS',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$coinBalance',
                                    style: const TextStyle(
                                      color: gold,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: _panel(
                              child: Column(
                                children: [
                                  const Text(
                                    'ROUND',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$roundNumber',
                                    style: const TextStyle(
                                      color: brightGreen,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildStatus(),
                      const SizedBox(height: 12),
                      _panel(
                        child: Column(
                          children: [
                            const Text(
                              'CHOOSE YOUR FRUITS',
                              style: TextStyle(
                                color: gold,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 12),
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: fruits.length,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4,
                                crossAxisSpacing: 8,
                                mainAxisSpacing: 8,
                                childAspectRatio: 0.82,
                              ),
                              itemBuilder: (context, index) {
                                return _fruitCard(fruits[index]);
                              },
                            ),
                            const SizedBox(height: 9),
                            const Text(
                              'Select up to 6 fruits in each round',
                              style: TextStyle(
                                color: Colors.white60,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildBetAmounts(),
                      const SizedBox(height: 12),
                      _buildPlayers(),
                      const SizedBox(height: 18),
                      const Text(
                        'Bets are deducted when placed. Winning fruit bets receive 8x payout.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
