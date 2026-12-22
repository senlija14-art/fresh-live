import 'package:flutter/material.dart';

import 'greedy_v2_screen.dart';

/// Fresh Live Game Center.
/// The old game cards have been removed. This center opens the new Greedy game.
class GameCenterScreen extends StatelessWidget {
  const GameCenterScreen({super.key});

  static const String _greedyRoomId = 'fresh_live_greedy';

  void _openGreedy(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const GreedyV2Screen(roomId: _greedyRoomId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF07130D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF063323),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'FRESH LIVE GAMES',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
      ),
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF063323),
              Color(0xFF07130D),
              Color(0xFF020805),
            ],
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'PLAY & WIN',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF20D99A),
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Choose Your Game',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 24),
                InkWell(
                  onTap: () => _openGreedy(context),
                  borderRadius: BorderRadius.circular(24),
                  child: Ink(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF39E51D),
                          Color(0xFF087A12),
                          Color(0xFF003B13),
                        ],
                      ),
                      border: Border.all(
                        color: const Color(0xFFFFD34D),
                        width: 3,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x6600FF55),
                          blurRadius: 22,
                          spreadRadius: 1,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.stars_rounded,
                                color: Color(0xFFFFE45C),
                                size: 28,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'NEW GAME',
                                  style: TextStyle(
                                    color: Color(0xFFFFF3A6),
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFB51E12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'LIVE',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            '🍖  🌭  🍕  🍣',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 42),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'GREEDY KING',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 27,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.3,
                              shadows: [
                                Shadow(
                                  color: Colors.black87,
                                  blurRadius: 7,
                                  offset: Offset(1, 3),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 7),
                          const Text(
                            'Pick a food • Choose your coins • Play',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFFE6FFE0),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFD34D),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFF8E3500),
                                width: 2,
                              ),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'PLAY NOW',
                                  style: TextStyle(
                                    color: Color(0xFF321500),
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Color(0xFF321500),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'More games will be added here later.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
