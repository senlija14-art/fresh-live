
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const Color gameDark = Color(0xFF16052F);
const Color gamePurple = Color(0xFF39066B);
const Color gamePink = Color(0xFFE900B8);
const Color gameGold = Color(0xFFFFD34D);
const Color gameBlue = Color(0xFF087DDB);

class GameCenterScreen extends StatelessWidget {
  const GameCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: gameDark,
      appBar: AppBar(
        backgroundColor: const Color(0xFF063323),
        foregroundColor: Colors.white,
        title: const Text(
          'FRESH LIVE GAMES 👑',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF07513B), gameDark, Color(0xFF210044)],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            const Text(
              'CHOOSE YOUR GAME',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: gameGold,
                fontSize: 19,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 18),
            _GameCard(
              title: 'FRUIT WHEEL',
              subtitle: 'Spin the lucky fruit wheel',
              emoji: '🎡',
              colors: const [Color(0xFF087ED0), Color(0xFF5B0B9B)],
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const GamePlayScreen(type: 'fruit'),
                ),
              ),
            ),
            const SizedBox(height: 15),
            _GameCard(
              title: 'JACKPOT 777',
              subtitle: 'Spin the reels and win coins',
              emoji: '🎰',
              colors: const [Color(0xFF8D00BD), Color(0xFF30005D)],
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const GamePlayScreen(type: '777'),
                ),
              ),
            ),
            const SizedBox(height: 15),
            _GameCard(
              title: 'GREEDY KING',
              subtitle: 'Choose your lucky number',
              emoji: '👑',
              colors: const [Color(0xFF9A5A00), Color(0xFF4B176E)],
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const GamePlayScreen(type: 'greedy'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String emoji;
  final List<Color> colors;
  final VoidCallback onTap;

  const _GameCard({
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 125,
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: colors),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: gameGold, width: 2),
            boxShadow: [
              BoxShadow(
                color: gamePink.withOpacity(.25),
                blurRadius: 15,
              ),
            ],
          ),
          child: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 55)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: gameGold,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.play_circle_fill,
                color: Colors.white,
                size: 38,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class GamePlayScreen extends StatefulWidget {
  final String type;

  const GamePlayScreen({super.key, required this.type});

  @override
  State<GamePlayScreen> createState() => _GamePlayScreenState();
}

class _GamePlayScreenState extends State<GamePlayScreen>
    with SingleTickerProviderStateMixin {
  final SupabaseClient supabase = Supabase.instance.client;
  final Random random = Random();

  late final AnimationController spinController;

  int coins = 0;
  int bet = 100;
  int selectedNumber = 7;
  int reward = 0;

  bool loading = true;
  bool playing = false;

  String message = 'Choose your bet and play!';
  String resultDisplay = '';

  List<String> symbols = ['🍉', '🍇', '🍒'];

  final List<int> bets = [100, 500, 1000, 5000];

  final List<String> fruits = [
    '🍉', '🍇', '🍒', '🍋', '🥝', '🍓', '🍑', '🍊'
  ];

  final List<String> numbers = ['7', '8', '9', '5', '3', '2', '1'];

  bool get isWheel => widget.type == 'fruit';
  bool get isJackpot => widget.type == '777';

  String get gameTitle {
    if (isWheel) return 'FRUIT WHEEL';
    if (isJackpot) return 'JACKPOT 777';
    return 'GREEDY KING';
  }

  @override
  void initState() {
    super.initState();
    spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    _loadCoins();
  }

  @override
  void dispose() {
    spinController.dispose();
    super.dispose();
  }

  Future<void> _loadCoins() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) throw Exception('Please login first');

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
        message = 'Could not load coins. Please refresh.';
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
      reward = 0;
      resultDisplay = '';
      message = 'Game is spinning...';
    });

    try {
      // Server decides the outcome and updates the real coin balance.
      final response = await supabase.rpc(
        'play_coin_game',
        params: {
          'p_game_type': widget.type,
          'p_bet': bet,
          'p_selected_number':
              widget.type == 'greedy' ? selectedNumber : null,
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
      final newReward =
          (data['reward'] as num?)?.toInt() ?? 0;
      final result = data['result']?.toString() ?? 'Game completed';

      final rawSymbols = data['symbols'];
      final finalSymbols = rawSymbols is List
          ? rawSymbols.map((item) => item.toString()).toList()
          : <String>[];

      // Animate the game while keeping the server result authoritative.
      for (int i = 0; i < 16; i++) {
        if (!mounted) return;

        setState(() {
          if (isWheel) {
            symbols = List.generate(
              3,
              (_) => fruits[random.nextInt(fruits.length)],
            );
          } else if (isJackpot) {
            symbols = List.generate(
              3,
              (_) => numbers[random.nextInt(numbers.length)],
            );
          }
        });

        await Future.delayed(
          Duration(milliseconds: 65 + (i * 10)),
        );
      }

      if (isWheel) {
        await spinController.forward(from: 0);
      }

      if (!mounted) return;

      setState(() {
        coins = newBalance;
        reward = newReward;

        if (finalSymbols.isNotEmpty) {
          symbols = finalSymbols;
          resultDisplay = finalSymbols.join('   ');
        }

        message = newReward > 0
            ? '$result  (+$newReward coins)'
            : result;

        playing = false;
      });
    } catch (e) {
      if (!mounted) return;

      final error = e.toString();
      setState(() {
        playing = false;
        message = error.contains('Not enough coins')
            ? 'Not enough coins!'
            : 'Game failed: $error';
      });
    }
  }

  Widget _balanceBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF064A34),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: gameGold, width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.monetization_on, color: gameGold, size: 25),
          const SizedBox(width: 8),
          const Text(
            'MY COINS',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          Text(
            '$coins',
            style: const TextStyle(
              color: gameGold,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _betChips() {
    return Column(
      children: [
        const Text(
          'SELECT YOUR BET',
          style: TextStyle(
            color: gameGold,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: bets.map((amount) {
            final selected = bet == amount;
            return Expanded(
              child: GestureDetector(
                onTap: playing
                    ? null
                    : () => setState(() {
                          bet = amount;
                          message = 'Bet selected: $bet coins';
                        }),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: selected
                          ? [const Color(0xFFFFE66D), gameGold]
                          : [const Color(0xFF087ED0), const Color(0xFF173A9B)],
                    ),
                    border: Border.all(
                      color: selected ? Colors.white : gameGold,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: selected
                            ? gameGold.withOpacity(.4)
                            : Colors.black26,
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: FittedBox(
                    child: Text(
                      amount >= 1000
                          ? '${amount ~/ 1000}K'
                          : '$amount',
                      style: TextStyle(
                        color: selected ? gameDark : Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _fruitWheel() {
    return Column(
      children: [
        const Text(
          '🍉 FRUIT WHEEL 🍇',
          style: TextStyle(
            color: gameGold,
            fontSize: 25,
            fontWeight: FontWeight.w900,
            shadows: [Shadow(color: gamePink, blurRadius: 12)],
          ),
        ),
        const SizedBox(height: 15),
        SizedBox(
          width: 310,
          height: 310,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 305,
                height: 305,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const SweepGradient(
                    colors: [
                      Color(0xFF007BE5),
                      Color(0xFF00B9FF),
                      Color(0xFF5D00B8),
                      Color(0xFF087DE0),
                      Color(0xFF00B9FF),
                      Color(0xFF5D00B8),
                      Color(0xFF007BE5),
                    ],
                  ),
                  border: Border.all(color: gameGold, width: 9),
                  boxShadow: [
                    BoxShadow(
                      color: gameGold.withOpacity(.5),
                      blurRadius: 18,
                    ),
                  ],
                ),
              ),
              AnimatedBuilder(
                animation: spinController,
                builder: (context, child) {
                  return Transform.rotate(
                    angle: spinController.value * pi * 12,
                    child: child,
                  );
                },
                child: SizedBox(
                  width: 260,
                  height: 260,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      ...List.generate(8, (index) {
                        final angle = index * pi / 4;
                        return Transform.translate(
                          offset: Offset(
                            sin(angle) * 94,
                            -cos(angle) * 94,
                          ),
                          child: Container(
                            width: 65,
                            height: 65,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: index.isEven
                                  ? const Color(0xFF087BCF)
                                  : const Color(0xFF4C159A),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: gameGold,
                                width: 2,
                              ),
                            ),
                            child: Text(
                              fruits[index],
                              style: const TextStyle(fontSize: 34),
                            ),
                          ),
                        );
                      }),
                      Container(
                        width: 75,
                        height: 75,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [gameGold, Color(0xFFB66A00)],
                          ),
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        child: const Icon(
                          Icons.star,
                          color: Colors.white,
                          size: 38,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Positioned(
                top: 0,
                child: Icon(
                  Icons.arrow_drop_down,
                  color: gameGold,
                  size: 55,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF300052),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: gameGold, width: 1.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: symbols.map((fruit) {
              return Text(fruit, style: const TextStyle(fontSize: 31));
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          '3 matching fruits = 5x payout  •  2 matching = 2x payout',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }

  Widget _jackpotGame() {
    const payoutIcons = [
      ['🍋', '5 times'],
      ['🍓', '5 times'],
      ['🥝', '5 times'],
      ['🍒', '40 times'],
      ['7️⃣', 'JACKPOT'],
      ['🍑', '5 times'],
      ['🍉', '20 times'],
      ['🍌', '10 times'],
      ['🍓', '10 times'],
    ];

    return Column(
      children: [
        const Text(
          'JACKPOT',
          style: TextStyle(
            color: gameGold,
            fontSize: 37,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(color: Colors.orange, blurRadius: 15),
              Shadow(color: gamePink, blurRadius: 20),
            ],
          ),
        ),
        Container(
          width: 220,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF7B00C8), Color(0xFF31005B)],
            ),
            border: Border.all(color: gameGold, width: 3),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            '8,888',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: gameGold,
              fontSize: 30,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF64129B), Color(0xFF190044)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: gameGold, width: 3),
          ),
          child: Row(
            children: symbols.map((symbol) {
              return Expanded(
                child: Container(
                  height: 88,
                  margin: const EdgeInsets.all(3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF17102F), Color(0xFF44006B)],
                    ),
                    border: Border.all(color: gameGold, width: 2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    symbol,
                    style: const TextStyle(
                      color: gameGold,
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 15),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: payoutIcons.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 7,
            mainAxisSpacing: 7,
            childAspectRatio: 1.05,
          ),
          itemBuilder: (context, index) {
            final item = payoutIcons[index];
            final jackpot = index == 4;
            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: jackpot
                      ? [const Color(0xFFB50030), const Color(0xFF43002D)]
                      : [const Color(0xFF510077), const Color(0xFF18002F)],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: jackpot ? Colors.redAccent : gameGold,
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(item[0], style: const TextStyle(fontSize: 34)),
                  const SizedBox(height: 4),
                  Text(
                    item[1],
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        const Text(
          '777 = 20x JACKPOT  •  Three same = 5x  •  Pair = 2x',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }

  Widget _greedyGame() {
    return Column(
      children: [
        const Text(
          '👑 GREEDY KING 👑',
          style: TextStyle(
            color: gameGold,
            fontSize: 25,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'CHOOSE YOUR LUCKY NUMBER',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 15),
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
                  : () => setState(() => selectedNumber = number),
              child: Container(
                width: 58,
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: selected
                        ? [gameGold, Colors.orange]
                        : [const Color(0xFF55128A), gameDark],
                  ),
                  border: Border.all(color: gameGold, width: 2),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  '$number',
                  style: TextStyle(
                    color: selected ? gameDark : Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 15),
        const Text(
          'Correct number wins 5x your bet!',
          style: TextStyle(color: gameGold, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _playButton() {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton(
        onPressed: playing || loading ? null : _playGame,
        style: ElevatedButton.styleFrom(
          backgroundColor: gamePink,
          foregroundColor: Colors.white,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
            side: const BorderSide(color: gameGold, width: 2),
          ),
        ),
        child: playing
            ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 3,
                    ),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'SPINNING...',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              )
            : Text(
                isWheel
                    ? '🎡  SPIN NOW'
                    : isJackpot
                        ? '🎰  PLAY JACKPOT'
                        : '👑  PLAY NOW',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
      ),
    );
  }

  Widget _resultPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF530077), Color(0xFF230044)],
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: gameGold, width: 1.5),
      ),
      child: Column(
        children: [
          const Text(
            'GAME RESULT',
            style: TextStyle(
              color: gameGold,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
          if (resultDisplay.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              resultDisplay,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, height: 1.4),
          ),
          if (reward > 0) ...[
            const SizedBox(height: 8),
            Text(
              '+$reward COINS',
              style: const TextStyle(
                color: gameGold,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: gameDark,
      appBar: AppBar(
        backgroundColor: const Color(0xFF063323),
        foregroundColor: Colors.white,
        title: Text(
          gameTitle,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(color: gameGold),
            )
          : Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF07513B),
                    Color(0xFF19002F),
                    Color(0xFF27004C),
                  ],
                ),
              ),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(13, 12, 13, 25),
                children: [
                  _balanceBar(),
                  const SizedBox(height: 20),
                  if (isWheel)
                    _fruitWheel()
                  else if (isJackpot)
                    _jackpotGame()
                  else
                    _greedyGame(),
                  const SizedBox(height: 22),
                  _betChips(),
                  const SizedBox(height: 20),
                  _playButton(),
                  const SizedBox(height: 15),
                  _resultPanel(),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: playing ? null : _loadCoins,
                    icon: const Icon(Icons.refresh, color: gameGold),
                    label: const Text(
                      'REFRESH COINS',
                      style: TextStyle(color: gameGold),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
