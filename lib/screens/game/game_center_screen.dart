
import 'package:flutter/material.dart';

class GameCenterScreen extends StatelessWidget {
  const GameCenterScreen({super.key});

  static const Color darkGreen = Color(0xFF001B12);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color brightGreen = Color(0xFF19D66B);
  static const Color gold = Color(0xFFFFD45C);

  static const List<Map<String, dynamic>> games = [
    {
      'name': 'Greedy King',
      'subtitle': 'King Treasure Game',
      'emoji': '👑',
      'colors': [Color(0xFFFFD700), Color(0xFF9B5900)],
      'description': 'Enter the Royal Kingdom',
    },
    {
      'name': 'Fruit Slot',
      'subtitle': 'Fruit Matching Game',
      'emoji': '🍇',
      'colors': [Color(0xFFB92BBD), Color(0xFF5A189A)],
      'description': 'Enjoy the Fruit World',
    },
    {
      'name': '777 Game',
      'subtitle': 'Lucky Number Game',
      'emoji': '🎰',
      'colors': [Color(0xFFFF512F), Color(0xFF9D0208)],
      'description': 'Explore the Lucky World',
    },
  ];

  void _openGame(BuildContext context, Map<String, dynamic> game) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameIntroScreen(game: game),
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
        elevation: 0,
        title: const Text(
          'Fresh Live Games',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 21,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: gold, width: 1.5),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF087D43),
                      Color(0xFF003D25),
                      Color(0xFF001B12),
                    ],
                  ),
                ),
                child: const Column(
                  children: [
                    Text(
                      '🎮',
                      style: TextStyle(fontSize: 45),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'GAME CENTER',
                      style: TextStyle(
                        color: gold,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Welcome to Fresh Live Games',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              const Text(
                'Choose Your Game',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: games.length,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 13,
                  mainAxisSpacing: 15,
                  childAspectRatio: 0.88,
                ),
                itemBuilder: (context, index) {
                  final game = games[index];
                  final colors = game['colors'] as List<Color>;

                  return GestureDetector(
                    onTap: () => _openGame(context, game),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: gold,
                          width: 2,
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: colors,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: gold.withOpacity(0.15),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 91,
                            height: 91,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.black.withOpacity(0.18),
                              border: Border.all(
                                color: gold,
                                width: 2,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                game['emoji'] as String,
                                style: const TextStyle(fontSize: 49),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            game['name'] as String,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            game['subtitle'] as String,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 17,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: gold,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'PLAY NOW',
                              style: TextStyle(
                                color: darkGreen,
                                fontWeight: FontWeight.w900,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
              const Center(
                child: Text(
                  'FRESH LIVE • GAME CENTER',
                  style: TextStyle(
                    color: Colors.white38,
                    fontSize: 11,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class GameIntroScreen extends StatelessWidget {
  final Map<String, dynamic> game;

  const GameIntroScreen({
    super.key,
    required this.game,
  });

  @override
  Widget build(BuildContext context) {
    final colors = game['colors'] as List<Color>;

    return Scaffold(
      backgroundColor: const Color(0xFF001B12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF001B12),
        foregroundColor: Colors.white,
        title: Text(game['name'] as String),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: colors),
                  border: Border.all(
                    color: const Color(0xFFFFD45C),
                    width: 4,
                  ),
                ),
                child: Center(
                  child: Text(
                    game['emoji'] as String,
                    style: const TextStyle(fontSize: 85),
                  ),
                ),
              ),
              const SizedBox(height: 25),
              Text(
                game['name'] as String,
                style: const TextStyle(
                  color: Color(0xFFFFD45C),
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'এই গেমের আসল খেলার ব্যবস্থা পরবর্তী ধাপে যুক্ত করা হবে।',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 25),
              const Text(
                'Virtual Coin Game',
                style: TextStyle(
                  color: Color(0xFF19D66B),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
