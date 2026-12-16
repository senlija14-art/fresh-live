
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GameCenterScreen extends StatelessWidget {
  const GameCenterScreen({super.key});

  static const Color dark = Color(0xFF001B12);
  static const Color green = Color(0xFF008B45);
  static const Color bright = Color(0xFF20D99A);
  static const Color gold = Color(0xFFFFD45C);

  @override
  Widget build(BuildContext context) {
    final games = [
      _GameInfo(
        name: 'Greedy King',
        subtitle: 'Choose a lucky number',
        icon: Icons.workspace_premium,
        color: gold,
        type: 'greedy',
      ),
      _GameInfo(
        name: 'Fruit Slot',
        subtitle: 'Match fruits and win coins',
        icon: Icons.local_florist,
        color: Colors.pinkAccent,
        type: 'fruit',
      ),
      _GameInfo(
        name: '777 Game',
        subtitle: 'Try your luck for jackpot',
        icon: Icons.casino,
        color: bright,
        type: '777',
      ),
    ];

    return Scaffold(
      backgroundColor: dark,
      appBar: AppBar(
        backgroundColor: dark,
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
              color: gold,
              fontSize: 13,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Choose your favorite game',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 20),
          ...games.map(
            (game) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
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
          color: const Color(0xFF063323),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: game.color.withOpacity(0.5),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: game.color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                game.icon,
                color: game.color,
                size: 32,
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
              color: Colors.white,
              size: 30,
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

  static const Color dark = Color(0xFF001B12);
  static const Color bright = Color(0xFF20D99A);
  static const Color gold = Color(0xFFFFD45C);

  int coins = 0;
  int bet = 100;
  int selectedNumber = 7;

  bool loading = true;
  bool playing = false;

  String message = 'Choose your bet and play!';
  String resultDisplay = '';

  List<String> symbols = ['🍎', '🍋', '🍇'];

  final List<int> bets = [100, 500, 1000, 5000];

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
        message = 'Could not load coin balance';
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
      message = 'Game is running...';
      resultDisplay = '';
    });

    try {
      final response = await supabase.rpc(
        'play_coin_game',
        params: {
          'p_game_type': widget.game.type,
          'p_bet': bet,
          'p_selected_number':
              widget.game.type == 'greedy' ? selectedNumber : null,
        },
      );

      final data = Map<String, dynamic>.from(response as Map);

      final newBalance =
          (data['balance'] as num?)?.toInt() ?? coins;

      final reward =
          (data['reward'] as num?)?.toInt() ?? 0;

      final result = data['result']?.toString() ?? 'Game completed';

      final rawSymbols = data['symbols'];

      final newSymbols = rawSymbols is List
          ? rawSymbols.map((item) => item.toString()).toList()
          : <String>[];

      if (!mounted) return;

      setState(() {
        coins = newBalance;
        symbols = newSymbols;
        resultDisplay = newSymbols.join('   |   ');
        message = reward > 0
            ? '$result (+$reward coins)'
            : result;
        playing = false;
      });
    } catch (e) {
      if (!mounted) return;

      String errorMessage = e.toString();

      if (errorMessage.contains('Not enough coins')) {
        message = 'Not enough coins!';
      } else if (errorMessage.contains('Please login')) {
        message = 'Please login first';
      } else {
        message = 'Game failed. Please try again.';
      }

      setState(() {
        playing = false;
      });
    }
  }

  Widget _buildBalance() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFF063323),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: gold.withOpacity(0.5),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Row(
            children: [
              Icon(Icons.monetization_on, color: gold),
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
              color: gold,
              fontSize: 21,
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
            fontWeight: FontWeight.bold,
            fontSize: 16,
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
                        selected ? gold : const Color(0xFF063323),
                    foregroundColor:
                        selected ? dark : Colors.white,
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
          'Choose Your Lucky Number',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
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
              child: Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? gold : const Color(0xFF063323),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: selected ? gold : bright,
                  ),
                ),
                child: Text(
                  '$number',
                  style: TextStyle(
                    color: selected ? dark : Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 15),
        const Text(
          'Correct number wins 5x your bet!',
          style: TextStyle(color: gold),
        ),
      ],
    );
  }

  Widget _buildSlotGame() {
    return Column(
      children: [
        const Text(
          'FRUIT SLOT',
          style: TextStyle(
            color: gold,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 25,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF063323),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: gold, width: 2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: symbols.map((symbol) {
              return Container(
                width: 75,
                height: 75,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  symbol,
                  style: const TextStyle(fontSize: 39),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          '3 matching fruits = 5x payout\n'
          '2 matching fruits = 2x payout',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white70,
            height: 1.6,
          ),
        ),
      ],
    );
  }

  Widget _build777Game() {
    return Column(
      children: [
        const Text(
          '777 JACKPOT',
          style: TextStyle(
            color: gold,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF063323),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: gold, width: 2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: symbols.map((number) {
              return Container(
                width: 70,
                height: 80,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: gold),
                ),
                child: Text(
                  number,
                  style: const TextStyle(
                    color: gold,
                    fontSize: 38,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 18),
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
      height: 54,
      child: ElevatedButton(
        onPressed: playing ? null : _playGame,
        style: ElevatedButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: dark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        child: playing
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: dark,
                  strokeWidth: 3,
                ),
              )
            : const Text(
                'PLAY NOW',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: dark,
      appBar: AppBar(
        backgroundColor: dark,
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
              child: CircularProgressIndicator(color: bright),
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
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF063323),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'GAME RESULT',
                        style: TextStyle(
                          color: gold,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (resultDisplay.isNotEmpty)
                        Text(
                          resultDisplay,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: bright,
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
                TextButton.icon(
                  onPressed: playing ? null : _loadCoins,
                  icon: const Icon(Icons.refresh, color: bright),
                  label: const Text(
                    'Refresh Coins',
                    style: TextStyle(color: bright),
                  ),
                ),
              ],
            ),
    );
  }
}
