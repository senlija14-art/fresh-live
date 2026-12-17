
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FruitWheelMultiplayerScreen extends StatefulWidget {
  final String roomId;

  const FruitWheelMultiplayerScreen({
    super.key,
    required this.roomId,
  });

  @override
  State<FruitWheelMultiplayerScreen> createState() =>
      _FruitWheelMultiplayerScreenState();
}

class _FruitWheelMultiplayerScreenState
    extends State<FruitWheelMultiplayerScreen> {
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

  String? gameId;
  String? hostUserId;
  String status = 'loading';
  String? resultFruit;

  int roundNumber = 0;
  int selectedAmount = 100;
  int coinBalance = 0;
  int secondsLeft = 0;

  bool loading = true;
  bool actionBusy = false;
  bool spinRequested = false;

  Map<String, dynamic>? session;
  List<Map<String, dynamic>> players = [];
  List<Map<String, dynamic>> bets = [];

  RealtimeChannel? realtimeChannel;
  Timer? countdownTimer;

  String get userId => supabase.auth.currentUser?.id ?? '';

  bool get isHost => hostUserId == userId;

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

  String _readId(dynamic value) {
    if (value is String) return value;
    final map = _asMap(value);
    return (map['id'] ?? map['game_id'] ?? map['session_id'] ?? '')
        .toString();
  }

  Future<void> _joinGame() async {
    if (userId.isEmpty) {
      _showMessage('Please login first.');
      if (mounted) setState(() => loading = false);
      return;
    }

    try {
      final response = await supabase.rpc(
        'fresh_fruit_wheel_join',
        params: {'p_room_id': widget.roomId},
      );

      String id = _readId(response);

      if (id.isEmpty && response is List && response.isNotEmpty) {
        id = _readId(response.first);
      }

      if (id.isEmpty) {
        final row = await supabase
            .from('fresh_fruit_wheel_sessions')
            .select()
            .eq('room_id', widget.roomId)
            .inFilter('status', ['waiting', 'betting'])
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();

        id = _readId(row);
      }

      if (id.isEmpty) {
        throw Exception('Game session was not found.');
      }

      gameId = id;

      await _loadGame();
      _subscribeRealtime();
      _startCountdown();
    } catch (e) {
      _showMessage('Game could not be opened: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _loadGame() async {
    final id = gameId;
    if (id == null) return;

    try {
      final row = await supabase
          .from('fresh_fruit_wheel_sessions')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (row == null) return;

      final playerRows = await supabase
          .from('fresh_fruit_wheel_players')
          .select()
          .eq('game_id', id);

      final betRows = await supabase
          .from('fresh_fruit_wheel_bets')
          .select()
          .eq('game_id', id)
          .eq('round_number', row['round_number'] ?? 0);

      final profile = await supabase
          .from('profiles')
          .select('coin_balance')
          .eq('user_id', userId)
          .maybeSingle();

      if (!mounted) return;

      setState(() {
        session = Map<String, dynamic>.from(row);
        status = (row['status'] ?? 'waiting').toString();
        hostUserId = row['host_user_id']?.toString();
        roundNumber = (row['round_number'] as num?)?.toInt() ?? 0;
        resultFruit = row['result_fruit']?.toString();

        players = List<Map<String, dynamic>>.from(
          (playerRows as List).map((e) => _asMap(e)),
        );

        bets = List<Map<String, dynamic>>.from(
          (betRows as List).map((e) => _asMap(e)),
        );

        coinBalance =
            (profile?['coin_balance'] as num?)?.toInt() ?? 0;
      });

      _updateCountdownFromSession();
    } catch (e) {
      debugPrint('Fruit Wheel load error: $e');
    }
  }

  void _subscribeRealtime() {
    final id = gameId;
    if (id == null) return;

    realtimeChannel = supabase.channel('fruit-wheel-$id');

    realtimeChannel!
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'fresh_fruit_wheel_sessions',
          callback: (_) => _loadGame(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'fresh_fruit_wheel_players',
          callback: (_) => _loadGame(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'fresh_fruit_wheel_bets',
          callback: (_) => _loadGame(),
        )
        .subscribe();
  }

  void _updateCountdownFromSession() {
    final value = session?['betting_ends_at'];
    if (value == null) {
      secondsLeft = 0;
      return;
    }

    final endTime = DateTime.tryParse(value.toString());
    if (endTime == null) return;

    final difference = endTime.toUtc().difference(DateTime.now().toUtc());
    secondsLeft = difference.inSeconds.clamp(0, 999999);
  }

  void _startCountdown() {
    countdownTimer?.cancel();

    countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (!mounted) return;

        if (status == 'betting' && secondsLeft > 0) {
          setState(() => secondsLeft--);
        }

        if (status == 'betting' &&
            secondsLeft <= 0 &&
            !spinRequested) {
          _spinRound();
        }
      },
    );
  }

  Future<void> _startRound() async {
    if (!isHost || gameId == null || actionBusy) return;

    setState(() => actionBusy = true);

    try {
      await supabase.rpc(
        'fresh_fruit_wheel_start',
        params: {'p_game_id': gameId},
      );

      spinRequested = false;
      await _loadGame();
      _showMessage('Round started!');
    } catch (e) {
      _showMessage('Could not start round: $e');
    } finally {
      if (mounted) setState(() => actionBusy = false);
    }
  }

  Future<void> _placeBet(String fruitKey) async {
    if (!isBetting || actionBusy || gameId == null) return;

    if (coinBalance < selectedAmount) {
      _showMessage('Not enough coins.');
      return;
    }

    setState(() => actionBusy = true);

    try {
      await supabase.rpc(
        'fresh_fruit_wheel_place_bet',
        params: {
          'p_game_id': gameId,
          'p_fruit_key': fruitKey,
          'p_amount': selectedAmount,
        },
      );

      await _loadGame();
      _showMessage('Bet placed successfully!');
    } catch (e) {
      _showMessage('Bet failed: $e');
    } finally {
      if (mounted) setState(() => actionBusy = false);
    }
  }

  Future<void> _spinRound() async {
    if (gameId == null || spinRequested || status != 'betting') return;

    spinRequested = true;

    try {
      await supabase.rpc(
        'fresh_fruit_wheel_spin',
        params: {'p_game_id': gameId},
      );
      await _loadGame();
    } catch (e) {
      debugPrint('Fruit Wheel spin: $e');
      spinRequested = false;
      await _loadGame();
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: darkGreen,
      ),
    );
  }

  int _totalBetForFruit(String key) {
    return bets
        .where((bet) => bet['fruit_key']?.toString() == key)
        .fold<int>(
          0,
          (sum, bet) => sum + ((bet['amount'] as num?)?.toInt() ?? 0),
        );
  }

  int _myBetForFruit(String key) {
    return bets
        .where(
          (bet) =>
              bet['fruit_key']?.toString() == key &&
              bet['user_id']?.toString() == userId,
        )
        .fold<int>(
          0,
          (sum, bet) => sum + ((bet['amount'] as num?)?.toInt() ?? 0),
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
        border: Border.all(color: brightGreen.withValues(alpha: 0.25)),
      ),
      child: child,
    );
  }

  Widget _fruitCard(Map<String, String> fruit) {
    final key = fruit['key']!;
    final isWinner = resultFruit == key && status == 'finished';

    return InkWell(
      onTap: isBetting ? () => _placeBet(key) : null,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 5),
        decoration: BoxDecoration(
          color: isWinner
              ? gold.withValues(alpha: 0.20)
              : const Color(0xFF003D25),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isWinner ? gold : Colors.white12,
            width: isWinner ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(fruit['emoji']!, style: const TextStyle(fontSize: 30)),
            const SizedBox(height: 5),
            Text(
              fruit['name']!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              '${_totalBetForFruit(key)}',
              style: const TextStyle(
                color: gold,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (_myBetForFruit(key) > 0)
              Text(
                'You: ${_myBetForFruit(key)}',
                style: const TextStyle(
                  color: brightGreen,
                  fontSize: 10,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameStatus() {
    String message;

    if (status == 'waiting') {
      message = isHost
          ? 'You are the host. Start the round!'
          : 'Waiting for the host to start...';
    } else if (status == 'betting') {
      message = 'Place your bets before time runs out!';
    } else if (status == 'finished') {
      message = 'Round finished';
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
                fontSize: 32,
                fontWeight: FontWeight.w900,
              ),
            ),
          if (status == 'finished')
            Column(
              children: [
                Text(
                  _fruitEmoji(resultFruit),
                  style: const TextStyle(fontSize: 48),
                ),
                Text(
                  '${_fruitName(resultFruit)} WINS!',
                  style: const TextStyle(
                    color: gold,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'Winning bets receive 8x payout',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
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
                ),
                child: const Text(
                  'START ROUND',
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
                    onTap: isBetting
                        ? () => setState(() => selectedAmount = amount)
                        : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: selected ? gold : darkGreen,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: selected ? gold : Colors.white24,
                        ),
                      ),
                      child: Text(
                        amount.toString(),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: selected ? darkGreen : Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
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
          if (players.isEmpty)
            const Text(
              'Waiting for players...',
              style: TextStyle(color: Colors.white70),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: players.map((player) {
              final playerId = player['user_id']?.toString() ?? '';
              final isMe = playerId == userId;

              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: isMe ? mainGreen : darkGreen,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isMe ? 'You' : 'Player',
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
          'Fruit Wheel',
          style: TextStyle(fontWeight: FontWeight.bold),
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
          : gameId == null
              ? const Center(
                  child: Text(
                    'Game session not available.',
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
                                      fontSize: 19,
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
                                      fontSize: 19,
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
                      _buildGameStatus(),
                      const SizedBox(height: 12),
                      _panel(
                        child: Column(
                          children: [
                            const Text(
                              'CHOOSE YOUR FRUIT',
                              style: TextStyle(
                                color: gold,
                                fontWeight: FontWeight.bold,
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
                                childAspectRatio: 0.85,
                              ),
                              itemBuilder: (context, index) {
                                return _fruitCard(fruits[index]);
                              },
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Tap a fruit to place your bet',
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
                      const SizedBox(height: 20),
                      const Text(
                        'Winning fruit pays 8x. Bets are deducted when placed.',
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
