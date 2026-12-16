
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const Color gameDark = Color(0xFF001B12);
const Color gameGreen = Color(0xFF063323);
const Color gameBright = Color(0xFF20D99A);
const Color gameGold = Color(0xFFFFD45C);

class GameCenterScreen extends StatelessWidget {
  const GameCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final games = [
      _GameInfo(
        name: 'Greedy King',
        subtitle: 'Choose your lucky number',
        icon: Icons.workspace_premium,
        color: gameGold,
        type: 'greedy',
      ),
      _GameInfo(
        name: 'Fruit Slot',
        subtitle: 'Spin fruits and win coins',
        icon: Icons.local_florist,
        color: Colors.pinkAccent,
        type: 'fruit',
      ),
      _GameInfo(
        name: '777 Game',
        subtitle: 'Try your luck for jackpot',
        icon: Icons.casino,
        color: gameBright,
        type: '777',
      ),
    ];

    return Scaffold(
      backgroundColor: gameDark,
      appBar: AppBar(
        backgroundColor: gameDark,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Game Center',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'PLAY & WIN',
            style: TextStyle(
              color: gameGold,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Choose your favorite game',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 22),
          ...games.map(
            (game) => Padding(
              padding: const EdgeInsets.only(bottom: 15),
              child: _GameCard(game: game),
            ),
          ),
        ],
      ),
    );
  }
}

class _GameInfo {
  final String name;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String type;

  const _GameInfo({
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.type,
  });
}

class _GameCard extends StatelessWidget {
  final _GameInfo game;

  const _GameCard({required this.game});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => _GamePlayScreen(game: game),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: gameGreen,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: game.color.withOpacity(0.6),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: game.color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                game.icon,
                color: game.color,
                size: 34,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    game.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    game.subtitle,
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.play_circle_fill,
              color: gameGold,
              size: 32,
            ),
          ],
        ),
      ),
    );
  }
}

class _GamePlayScreen extends StatefulWidget {
  final _GameInfo game;

  const _GamePlayScreen({required this.game});

  @override
  State<_GamePlayScreen> createState() => _GamePlayScreenState();
}

class _GamePlayScreenState extends State<_GamePlayScreen> {
  final SupabaseClient supabase = Supabase.instance.client;
  final Random random = Random();

  int coins = 0;
  int bet = 100;
  int selectedNumber = 7;

  bool loading = true;
  bool playing = false;

  String message = 'Choose your bet and play!';
  String resultDisplay = '';

  List<String> symbols = ['🍎', '🍋', '🍇'];

  final List<int> bets = [100, 500, 1000, 5000];

  final List<String> fruits = [
    '🍎',
    '🍋',
    '🍇',
    '🍉',
    '🍒',
    '🍊',
    '🥝',
  ];

  final List<String> numbers = [
    '7',
    '8',
    '9',
    '5',
    '3',
    '2',
    '1',
  ];

  @override
  void initState() {
    super.initState();
    _loadCoins();
  }

  Future<void> _loadCoins() async {
    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        throw Exception('Please login first');
      }

      final data = await supabase
          .from('profiles')
          .select('coin_balance')
          .eq('user_id', user.id)
          .single();

      if (!mounted) return;

      setState(() {
        coins = (data['coin_balance'] as num?)?.toInt() ?? 0;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        message = 'Could not load coin balance. Please refresh.';
      });
    }
  }

  Future<void> _playGame() async {
    if (playing || loading) return;

    if (supabase.auth.currentUser == null) {
      setState(() => message = 'Please login first');
      return;
    }

    if (coins < bet) {
      setState(() => message = 'Not enough coins!');
      return;
    }

    setState(() {
      playing = true;
      message = 'Game is spinning...';
      resultDisplay = '';
    });

    try {
      // Visual spinning animation.
      for (int i = 0; i < 12; i++) {
        if (!mounted) return;

        if (widget.game.type == 'fruit') {
          setState(() {
            symbols = List.generate(
              3,
              (_) => fruits[random.nextInt(fruits.length)],
            );
          });
        } else if (widget.game.type == '777') {
          setState(() {
            symbols = List.generate(
              3,
              (_) => numbers[random.nextInt(numbers.length)],
            );
          });
        }

        await Future.delayed(
          Duration(milliseconds: 100 + (i * 12)),
        );
      }

      // Server decides the actual result and updates the balance.
      final response = await supabase.rpc(
        'play_coin_game',
        params: {
          'p_game_type': widget.game.type,
          'p_bet': bet,
          'p_selected_number':
              widget.game.type == 'greedy' ? selectedNumber : null,
        },
      );

      if (response is! Map) {
        throw Exception('Invalid game response');
      }

      final data = Map<String, dynamic>.from(response);

      if (data['success'] == false) {
        throw Exception(
          data['message']?.toString() ?? 'Game could not be completed',
        );
      }

      final newBalance =
          (data['balance'] as num?)?.toInt() ?? coins;

      final reward =
          (data['reward'] as num?)?.toInt() ?? 0;

      final result =
          data['result']?.toString() ?? 'Game completed';

      final rawSymbols = data['symbols'];

      final newSymbols = rawSymbols is List
          ? rawSymbols.map((item) => item.toString()).toList()
          : <String>[];

      if (!mounted) return;

      setState(() {
        coins = newBalance;

        if (newSymbols.isNotEmpty) {
          symbols = newSymbols;
          resultDisplay = newSymbols.join('     ');
        }

        message = reward > 0
            ? '$result  (+$reward coins)'
            : result;

        playing = false;
      });
    } catch (e) {
      if (!mounted) return;

      final error = e.toString();

      setState(() {
        playing = false;

        if (error.contains('Not enough coins')) {
          message = 'Not enough coins!';
        } else if (error.contains('Please login')) {
          message = 'Please login first';
        } else {
          message = 'Game failed: $error';
        }
      });
    }
  }

  Widget _buildBalance() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: gameGreen,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: gameGold.withOpacity(0.6),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Row(
            children: [
              Icon(
                Icons.monetization_on,
                color: gameGold,
                size: 25,
              ),
              SizedBox(width: 8),
              Text(
                'My Coins',
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
          Text(
            '$coins',
            style: const TextStyle(
              color: gameGold,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBetOptions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Bet Amount',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: bets.map((amount) {
            final selected = bet == amount;

            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: ElevatedButton(
                  onPressed: playing
                      ? null
                      : () {
                          setState(() {
                            bet = amount;
                            message = 'Bet selected: $bet coins';
                          });
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        selected ? gameGold : gameGreen,
                    foregroundColor:
                        selected ? gameDark : Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: FittedBox(
                    child: Text('$amount'),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildGreedyGame() {
    return Column(
      children: [
        const Text(
          '👑 GREEDY KING 👑',
          style: TextStyle(
            color: gameGold,
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Choose Your Lucky Number',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: List.generate(10, (index) {
            final number = index + 1;
            final selected = selectedNumber == number;

            return GestureDetector(
              onTap: playing
                  ? null
                  : () {
                      setState(() {
                        selectedNumber = number;
                      });
                    },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 55,
                height: 55,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? gameGold : gameGreen,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected ? gameGold : gameBright,
                    width: 1.5,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: gameGold.withOpacity(0.35),
                            blurRadius: 12,
                          ),
                        ]
                      : [],
                ),
                child: Text(
                  '$number',
                  style: TextStyle(
                    color: selected ? gameDark : Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 18),
        const Text(
          'Correct number wins 5x your bet!',
          style: TextStyle(
            color: gameGold,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildSlotGame() {
    return Column(
      children: [
        const Text(
          '🍒 FRUIT SLOT 🍇',
          style: TextStyle(
            color: gameGold,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 24,
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF164B32),
                Color(0xFF052719),
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: gameGold,
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: gameGold.withOpacity(0.15),
                blurRadius: 18,
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: symbols.map((symbol) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 78,
                height: 85,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: gameGold,
                    width: 2,
                  ),
                ),
                child: Text(
                  symbol,
                  style: const TextStyle(fontSize: 43),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          '3 matching fruits = 5x payout\n'
          '2 matching fruits = 2x payout',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white70,
            height: 1.7,
          ),
        ),
      ],
    );
  }

  Widget _build777Game() {
    return Column(
      children: [
        const Text(
          '🎰 777 JACKPOT 🎰',
          style: TextStyle(
            color: gameGold,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF17452F),
                Color(0xFF08271B),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: gameGold,
              width: 2.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: symbols.map((number) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 75,
                height: 85,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: gameGold,
                    width: 2,
                  ),
                ),
                child: Text(
                  number,
                  style: const TextStyle(
                    color: gameGold,
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          '777 = 20x JACKPOT\n'
          'Three same numbers = 5x\n'
          'Two same numbers = 2x',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white70,
            height: 1.7,
          ),
        ),
      ],
    );
  }

  Widget _buildPlayButton() {
    return SizedBox(
      height: 56,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: playing || loading ? null : _playGame,
        style: ElevatedButton.styleFrom(
          backgroundColor: gameGold,
          foregroundColor: gameDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 5,
        ),
        child: playing
            ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 23,
                    height: 23,
                    child: CircularProgressIndicator(
                      color: gameDark,
                      strokeWidth: 3,
                    ),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'SPINNING...',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ],
              )
            : Text(
                widget.game.type == 'fruit'
                    ? 'SPIN NOW'
                    : widget.game.type == '777'
                        ? 'PLAY JACKPOT'
                        : 'PLAY NOW',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  Widget _buildResult() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: gameGreen,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: gameBright.withOpacity(0.35),
        ),
      ),
      child: Column(
        children: [
          const Text(
            'GAME RESULT',
            style: TextStyle(
              color: gameGold,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          if (resultDisplay.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              resultDisplay,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: gameBright,
                fontSize: 27,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: gameDark,
      appBar: AppBar(
        backgroundColor: gameDark,
        elevation: 0,
        title: Text(
          widget.game.name,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(
                color: gameBright,
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                _buildBalance(),
                const SizedBox(height: 28),
                if (widget.game.type == 'greedy')
                  _buildGreedyGame()
                else if (widget.game.type == 'fruit')
                  _buildSlotGame()
                else
                  _build777Game(),
                const SizedBox(height: 28),
                _buildBetOptions(),
                const SizedBox(height: 22),
                _buildPlayButton(),
                const SizedBox(height: 20),
                _buildResult(),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: playing ? null : _loadCoins,
                  icon: const Icon(
                    Icons.refresh,
                    color: gameBright,
                  ),
                  label: const Text(
                    'Refresh Coins',
                    style: TextStyle(color: gameBright),
                  ),
                ),
              ],
            ),
    );
  }
}
