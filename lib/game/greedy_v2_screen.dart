
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Fresh Live Greedy Game V2
class GreedyV2Screen extends StatefulWidget {
  const GreedyV2Screen({super.key, required this.roomId});

  final String roomId;

  @override
  State<GreedyV2Screen> createState() => _GreedyV2ScreenState();
}

class _GreedyV2ScreenState extends State<GreedyV2Screen> {
  static const String _ownerId =
      'fb3d8359-75e7-4571-a3dd-27c47f87e8ed';

  static const List<int> _amounts = [1000, 5000, 10000, 50000];

  static const List<_Food> _foods = [
    _Food('hotdog', '🌭', 'Hotdog', 10),
    _Food('pizza', '🍢', 'Skewer', 15),
    _Food('sushi', '🍊', 'Orange', 25),
    _Food('meat', '🥩', 'Steak', 45),
    _Food('carrot', '🥕', 'Carrot', 5),
    _Food('corn', '🌽', 'Corn', 5),
    _Food('salad', '🥬', 'Salad', 5),
    _Food('tomato', '🍅', 'Tomato', 5),
  ];

  final SupabaseClient _db = Supabase.instance.client;

  Timer? _ticker;

  bool _busy = false;
  bool _finishing = false;
  bool _startingRound = false;

  bool _musicOn = true;
  bool _soundOn = true;

  String? _error;
  String? _selectedFood;
  String? _resultKey;

  int _selectedAmount = 1000;
  int _secondsLeft = 29;
  int _highlightIndex = 0;
  int _roundNo = 0;
  int _coins = 0;
  int _todayReward = 0;

  bool _selectingWinner = false;
  bool _isOwner = false;

  String _roundStatus = 'waiting';

  DateTime? _roundEndsAt;
  DateTime? _resultEndsAt;

  List<Map<String, dynamic>> _history = [];
  List<Map<String, dynamic>> _ranking = [];

  @override
  void initState() {
    super.initState();

    _isOwner = _db.auth.currentUser?.id == _ownerId;

    _loadInitial();

    _ticker = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => _tick(),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  // ----------------------------------------------------------
  // INITIAL LOAD
  // ----------------------------------------------------------

  Future<void> _loadInitial() async {
    try {
      await _db.rpc(
        'greedy_v2_join_room',
        params: {'p_room_id': widget.roomId},
      );

      await _loadBalance();
      await _refreshRound();
      await _loadPanels();

      if (!mounted) return;

      if (_roundStatus == 'waiting') {
        await _startRound();
      } else if (_roundStatus == 'result' &&
          _resultEndsAt != null &&
          DateTime.now().toUtc().isAfter(_resultEndsAt!)) {
        await _startRound();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = _friendly(e));
      }
    }
  }

  Future<void> _loadBalance() async {
    final uid = _db.auth.currentUser?.id;

    if (uid == null) {
      throw Exception('প্রথমে লগইন করুন।');
    }

    if (_isOwner) {
      if (mounted) {
        setState(() => _coins = 0);
      }
      return;
    }

    final row = await _db
        .from('profiles')
        .select('coin_balance')
        .eq('user_id', uid)
        .maybeSingle();

    if (!mounted) return;

    setState(() {
      _coins = (row?['coin_balance'] as num?)?.toInt() ?? 0;
    });
  }

  // ----------------------------------------------------------
  // ROUND REFRESH
  // ----------------------------------------------------------

  Future<void> _refreshRound() async {
    final rows = await _db
        .from('greedy_v2_rounds')
        .select()
        .eq('room_id', widget.roomId)
        .order('round_no', ascending: false)
        .limit(1);

    if (!mounted) return;

    if (rows.isEmpty) {
      setState(() {
        _roundStatus = 'waiting';
        _roundNo = 0;
        _roundEndsAt = null;
        _resultEndsAt = null;
        _resultKey = null;
        _secondsLeft = 29;
      });
      return;
    }

    final row = Map<String, dynamic>.from(rows.first);

    final endsAt = row['ends_at'] == null
        ? null
        : DateTime.tryParse(row['ends_at'].toString())?.toUtc();

    final finishedAt = row['finished_at'] == null
        ? null
        : DateTime.tryParse(row['finished_at'].toString())?.toUtc();

    final status = row['status']?.toString() ?? 'waiting';

    final remaining = endsAt == null
        ? 0
        : endsAt.difference(DateTime.now().toUtc()).inSeconds;

    setState(() {
      _roundNo = (row['round_no'] as num?)?.toInt() ?? 0;
      _roundStatus = status;
      _resultKey = row['result_key']?.toString();
      _roundEndsAt = endsAt;

      _secondsLeft = remaining.clamp(0, 29).toInt();

      if (status == 'result' && finishedAt != null) {
        _resultEndsAt = finishedAt.add(
          const Duration(seconds: 5),
        );
      } else {
        _resultEndsAt = null;
      }
    });
  }

  // ----------------------------------------------------------
  // START ROUND
  // ----------------------------------------------------------

  Future<void> _startRound() async {
    if (_startingRound || _finishing || !mounted) return;

    _startingRound = true;

    try {
      final result = await _db.rpc(
        'greedy_v2_start_round',
        params: {'p_room_id': widget.roomId},
      );

      if (!mounted) return;

      if (result is! Map) {
        throw Exception('রাউন্ডের সার্ভার উত্তর সঠিক নয়।');
      }

      final row = Map<String, dynamic>.from(result);

      final status = row['status']?.toString() ?? 'waiting';

      // Server may tell us to wait for the previous result.
      if (status == 'waiting_for_result') {
        await _refreshRound();
        return;
      }

      final end = row['ends_at'] == null
          ? null
          : DateTime.tryParse(row['ends_at'].toString())?.toUtc();

      setState(() {
        _roundNo =
            (row['round_no'] as num?)?.toInt() ?? _roundNo;

        _roundStatus = status;
        _resultKey = row['result_key']?.toString();

        _roundEndsAt = end;

        _secondsLeft = end == null
            ? 0
            : end
                .difference(DateTime.now().toUtc())
                .inSeconds
                .clamp(0, 29)
                .toInt();

        _selectingWinner = false;
        _highlightIndex = 0;
        _selectedFood = null;

        if (status == 'result') {
          _resultEndsAt = DateTime.now().toUtc().add(
            const Duration(seconds: 5),
          );
        } else {
          _resultEndsAt = null;
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = _friendly(e));
      }
    } finally {
      _startingRound = false;
    }
  }

  // ----------------------------------------------------------
  // WINNER ANIMATION
  // ----------------------------------------------------------

  Future<void> _animateMarker() async {
    // The wheel stays still.
    // Only the red highlight moves between food slots.

    for (int i = 0; i < 12; i++) {
      final delay = 120 + (i * 35);

      await Future.delayed(
        Duration(milliseconds: delay),
      );

      if (!mounted) return;

      setState(() {
        _highlightIndex = (_highlightIndex + 1) % _foods.length;
      });
    }

    await Future.delayed(
      const Duration(milliseconds: 650),
    );
  }

  // ----------------------------------------------------------
  // FINISH ROUND
  // ----------------------------------------------------------

  Future<Map<String, dynamic>?> _requestFinish() async {
    // Retry if the server clock has not yet reached ends_at.
    for (int attempt = 0; attempt < 20; attempt++) {
      if (!mounted) return null;

      final result = await _db.rpc(
        'greedy_v2_finish_round',
        params: {'p_room_id': widget.roomId},
      );

      if (result is! Map) {
        throw Exception('ফলাফলের সার্ভার উত্তর সঠিক নয়।');
      }

      final row = Map<String, dynamic>.from(result);

      final status = row['status']?.toString();

      if (status == 'result' && row['result_key'] != null) {
        return row;
      }

      if (status == 'no_active_round') {
        await _refreshRound();
        return null;
      }

      if (status == 'betting') {
        await Future.delayed(
          const Duration(milliseconds: 350),
        );
        continue;
      }

      await Future.delayed(
        const Duration(milliseconds: 350),
      );
    }

    throw Exception(
      'সার্ভার থেকে ফলাফল পাওয়া যায়নি। আবার চেষ্টা করুন।',
    );
  }

  Future<void> _finishRound() async {
    if (_finishing ||
        _roundStatus != 'betting' ||
        !mounted) {
      return;
    }

    _finishing = true;

    setState(() {
      _selectingWinner = true;
      _secondsLeft = 0;
      _highlightIndex = 0;
      _error = null;
    });

    try {
      // Animation and server result request run together.
      final animationFuture = _animateMarker();
      final resultFuture = _requestFinish();

      final result = await resultFuture;

      await animationFuture;

      if (!mounted) return;

      if (result == null) {
        setState(() {
          _selectingWinner = false;
        });
        return;
      }

      final winnerKey = result['result_key']?.toString();

      final winnerIndex = _foods.indexWhere(
        (food) => food.key == winnerKey,
      );

      setState(() {
        _roundStatus = 'result';
        _resultKey = winnerKey;
        _selectingWinner = false;

        if (winnerIndex >= 0) {
          _highlightIndex = winnerIndex;
        }

        _resultEndsAt = DateTime.now().toUtc().add(
          const Duration(seconds: 5),
        );
      });

      await _loadBalance();
      await _loadPanels();
    } catch (e) {
      if (mounted) {
        setState(() {
          _selectingWinner = false;
          _error = _friendly(e);
        });
      }
    } finally {
      _finishing = false;
    }
  }

  // ----------------------------------------------------------
  // PLACE BET
  // ----------------------------------------------------------

  Future<void> _placeBet() async {
    if (_selectedFood == null) {
      _show('আগে একটি খাবার নির্বাচন করুন।');
      return;
    }

    if (_roundStatus != 'betting' ||
        _secondsLeft <= 0 ||
        _selectingWinner ||
        _finishing) {
      _show('বাজি ধরার সময় শেষ।');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await _db.rpc(
        'greedy_v2_place_bet',
        params: {
          'p_room_id': widget.roomId,
          'p_option_key': _selectedFood,
          'p_coin_amount': _selectedAmount,
        },
      );

      await _loadBalance();

      if (!mounted) return;

      _show('বাজি গ্রহণ করা হয়েছে।');
    } catch (e) {
      if (mounted) {
        _show(_friendly(e));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  // ----------------------------------------------------------
  // REWARD, HISTORY AND RANKING
  // ----------------------------------------------------------

  Future<void> _loadPanels() async {
    try {
      final values = await Future.wait([
        _db.rpc(
          'greedy_v2_get_result_history',
          params: {
            'p_room_id': widget.roomId,
            'p_limit': 8,
          },
        ),
        _db.rpc('greedy_v2_get_today_reward'),
        _db.rpc(
          'greedy_v2_get_daily_reward_ranking',
          params: {'p_limit': 10},
        ),
      ]);

      if (!mounted) return;

      setState(() {
        _history = (values[0] as List)
            .map((e) => Map<String, dynamic>.from(e))
            .toList();

        _todayReward =
            (values[1] as num?)?.toInt() ?? 0;

        _ranking = (values[2] as List)
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = _friendly(e));
      }
    }
  }

  // ----------------------------------------------------------
  // TIMER
  // ----------------------------------------------------------

  void _tick() {
    if (!mounted || _startingRound || _finishing) return;

    if (_roundStatus == 'betting') {
      final end = _roundEndsAt;

      if (end == null) {
        _refreshRound();
        return;
      }

      final remaining =
          end.difference(DateTime.now().toUtc()).inSeconds;

      final nextSeconds = remaining.clamp(0, 29).toInt();

      if (nextSeconds != _secondsLeft) {
        setState(() => _secondsLeft = nextSeconds);
      }

      if (remaining <= 0) {
        _finishRound();
      }
    } else if (_roundStatus == 'result') {
      final end = _resultEndsAt;

      if (end == null ||
          DateTime.now().toUtc().isAfter(end)) {
        _startRound();
      }
    } else if (_roundStatus == 'waiting') {
      _startRound();
    }
  }

  // ----------------------------------------------------------
  // HELPERS
  // ----------------------------------------------------------

  String _friendly(Object e) {
    return e
        .toString()
        .replaceFirst('Exception: ', '')
        .replaceFirst('PostgrestException(message: ', '');
  }

  void _show(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _number(int value) {
    final s = value.toString();

    return s.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
  }

  _Food? _food(String? key) {
    for (final f in _foods) {
      if (f.key == key) return f;
    }

    return null;
  }

  // ----------------------------------------------------------
  // MAIN SCREEN
  // ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF003B13),
      body: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.2),
              radius: 1.1,
              colors: [
                Color(0xFF39E51D),
                Color(0xFF087A12),
                Color(0xFF002B0B),
              ],
            ),
          ),
          child: Column(
            children: [
              _topBar(),

              if (_error != null)
                Container(
                  width: double.infinity,
                  color: Colors.red.shade900,
                  padding: const EdgeInsets.all(6),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                    ),
                  ),
                ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    8,
                    4,
                    8,
                    10,
                  ),
                  child: Column(
                    children: [
                      _wheel(),
                      const SizedBox(height: 8),
                      _betPanel(),
                      const SizedBox(height: 8),
                      _rewardBar(),
                      const SizedBox(height: 6),
                      _historyPanel(),
                      const SizedBox(height: 6),
                      _rankingPanel(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  // TOP BAR
  // ----------------------------------------------------------

  Widget _topBar() => Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 5,
        ),
        child: Row(
          children: [
            _roundIcon(
              Icons.power_settings_new,
              () => Navigator.maybePop(context),
            ),
            const SizedBox(width: 7),

            _roundIcon(
              _musicOn ? Icons.music_note : Icons.music_off,
              () => setState(() => _musicOn = !_musicOn),
            ),

            const Spacer(),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: Colors.orange,
                  width: 3,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.monetization_on,
                    color: Colors.orange,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _isOwner ? '∞ Unlimited' : _number(_coins),
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(),

            _roundIcon(
              Icons.person,
              () => _show('Player profile'),
            ),
            const SizedBox(width: 7),

            _roundIcon(
              Icons.help,
              () => _show(
                'একটি খাবার নির্বাচন করুন, '
                'বাজির পরিমাণ বাছুন, তারপর Bet চাপুন।',
              ),
            ),
            const SizedBox(width: 7),

            _roundIcon(
              Icons.emoji_events,
              () => _show('আজকের Reward Rank নিচে দেখুন।'),
            ),
          ],
        ),
      );

  Widget _roundIcon(
    IconData icon,
    VoidCallback onTap,
  ) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(40),
        child: Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: const Color(0xFFFFD72E),
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFF9B1800),
              width: 3,
            ),
            boxShadow: const [
              BoxShadow(
                color: Colors.black54,
                blurRadius: 4,
                offset: Offset(1, 3),
              ),
            ],
          ),
          child: Icon(
            icon,
            color: Colors.black,
            size: 24,
          ),
        ),
      );

  // ----------------------------------------------------------
  // WHEEL
  // ----------------------------------------------------------

  Widget _wheel() => LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final size = width.clamp(300.0, 430.0);

          return SizedBox(
            width: size,
            height: size * 1.02,
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (int i = 0; i < _foods.length; i++)
                  Positioned(
                    left: size / 2 -
                        53 +
                        (size * 0.32) * _cos(i * 45 - 90),
                    top: size / 2 -
                        53 +
                        (size * 0.32) * _sin(i * 45 - 90),
                    child: _foodCircle(_foods[i], size),
                  ),

                Container(
                  width: size * .43,
                  height: size * .43,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFFFE45C),
                        Color(0xFFFF6B00),
                        Color(0xFFDF1717),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.yellow,
                      width: 4,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black54,
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        '🥗🥕🌽',
                        style: TextStyle(fontSize: 28),
                      ),

                      Text(
                        'Round: $_roundNo',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          shadows: [
                            Shadow(
                              color: Colors.black,
                              blurRadius: 4,
                            ),
                          ],
                        ),
                      ),

                      const Text(
                        'Select Time',
                        style: TextStyle(
                          color: Colors.yellow,
                          fontWeight: FontWeight.w900,
                        ),
                      ),

                      Text(
                        _selectingWinner
                            ? '5s'
                            : _roundStatus == 'betting'
                                ? '${_secondsLeft}s'
                                : _roundStatus == 'result'
                                    ? 'RESULT'
                                    : 'READY',
                        style: const TextStyle(
                          color: Colors.yellow,
                          fontWeight: FontWeight.w900,
                          fontSize: 27,
                        ),
                      ),

                      if (_selectingWinner)
                        const Text(
                          'SELECTING WINNER...',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 10,
                          ),
                        ),

                      if (_resultKey != null &&
                          _roundStatus == 'result')
                        Text(
                          'Winner: ${_food(_resultKey)?.emoji ?? ''}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );

  double _cos(int degrees) =>
      math.cos(degrees * math.pi / 180);

  double _sin(int degrees) =>
      math.sin(degrees * math.pi / 180);

  // ----------------------------------------------------------
  // FOOD CIRCLES
  // ----------------------------------------------------------

  Widget _foodCircle(
    _Food food,
    double wheelSize,
  ) {
    final selected = _selectedFood == food.key;

    final winner = _resultKey == food.key &&
        _roundStatus == 'result';

    final movingMarker = _selectingWinner &&
        _foods.indexOf(food) == _highlightIndex;

    return GestureDetector(
      onTap: _roundStatus == 'betting' &&
              !_selectingWinner &&
              !_finishing
          ? () => setState(() => _selectedFood = food.key)
          : null,
      child: Container(
        width: wheelSize * .255,
        height: wheelSize * .255,
        decoration: BoxDecoration(
          color: const Color(0xFFF9FFF5),
          shape: BoxShape.circle,
          border: Border.all(
            color: movingMarker || winner || selected
                ? Colors.red
                : const Color(0xFF52321B),
            width: movingMarker || selected || winner ? 6 : 3,
          ),
          boxShadow: movingMarker
              ? const [
                  BoxShadow(
                    color: Colors.redAccent,
                    blurRadius: 18,
                    spreadRadius: 4,
                  ),
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 5,
                    offset: Offset(1, 3),
                  ),
                ]
              : const [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 5,
                    offset: Offset(1, 3),
                  ),
                ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              food.emoji,
              style: const TextStyle(fontSize: 31),
            ),

            const Divider(
              color: Colors.brown,
              height: 7,
              thickness: 1.5,
            ),

            Text(
              '${food.multiplier}x',
              style: const TextStyle(
                color: Color(0xFF271608),
                fontWeight: FontWeight.w900,
                fontSize: 23,
              ),
            ),

            if (movingMarker)
              const Text(
                '●',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),

            if (selected)
              const Text(
                'SELECTED',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  // BET PANEL
  // ----------------------------------------------------------

  Widget _betPanel() => Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF1A4),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.brown,
            width: 3,
          ),
        ),
        child: Column(
          children: [
            const Text(
              '① Select Amount          ② Select Food',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),

            const SizedBox(height: 8),

            Row(
              children: _amounts.map((amount) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3,
                    ),
                    child: GestureDetector(
                      onTap: _roundStatus == 'betting' &&
                              !_selectingWinner &&
                              !_finishing
                          ? () => setState(
                                () => _selectedAmount = amount,
                              )
                          : null,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: _selectedAmount == amount
                              ? const Color(0xFF00A9E8)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF4C2818),
                            width: 3,
                          ),
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.monetization_on,
                              color: Colors.orange,
                              size: 29,
                            ),
                            Text(
                              '${amount ~/ 1000}K',
                              style: const TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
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

            const SizedBox(height: 8),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _busy ||
                        _roundStatus != 'betting' ||
                        _selectingWinner ||
                        _finishing
                    ? null
                    : _placeBet,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDF2D12),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                  ),
                ),
                child: Text(
                  _busy
                      ? 'PLEASE WAIT...'
                      : _selectingWinner
                          ? 'SELECTING WINNER...'
                          : 'BET ${_selectedAmount ~/ 1000}K ON '
                              '${_food(_selectedFood)?.name.toUpperCase() ?? 'SELECT FOOD'}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  // ----------------------------------------------------------
  // TODAY REWARD
  // ----------------------------------------------------------

  Widget _rewardBar() => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFFFFB64C),
              Color(0xFFEF55B9),
              Color(0xFF7656E9),
            ],
          ),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: Colors.black,
            width: 3,
          ),
        ),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                "Today's Reward",
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),

            const Icon(
              Icons.monetization_on,
              color: Colors.yellow,
              size: 30,
            ),

            const SizedBox(width: 12),

            Text(
              _number(_todayReward),
              style: const TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w900,
                fontSize: 19,
              ),
            ),

            const SizedBox(width: 30),
          ],
        ),
      );

  // ----------------------------------------------------------
  // RESULT HISTORY
  // ----------------------------------------------------------

  Widget _historyPanel() => _panel(
        'RESULT',
        Row(
          children: _history.reversed.take(8).map((r) {
            final f = _food(r['result_key']?.toString());

            return Expanded(
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 2,
                    ),
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.brown,
                        width: 2,
                      ),
                    ),
                    child: Text(
                      f?.emoji ?? '❔',
                      style: const TextStyle(fontSize: 21),
                    ),
                  ),

                  Text(
                    '#${r['round_no']}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 8,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      );

  // ----------------------------------------------------------
  // RANKING
  // ----------------------------------------------------------

  Widget _rankingPanel() => _panel(
        "TODAY'S REWARD RANK",
        Column(
          children: _ranking.take(5).map((r) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  SizedBox(
                    width: 25,
                    child: Text(
                      '${r['rank_no']}.',
                      style: const TextStyle(
                        color: Colors.yellow,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),

                  CircleAvatar(
                    radius: 14,
                    backgroundImage: r['photo_url'] == null
                        ? null
                        : NetworkImage(
                            r['photo_url'].toString(),
                          ),
                    child: r['photo_url'] == null
                        ? const Icon(
                            Icons.person,
                            size: 16,
                          )
                        : null,
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      r['display_name']?.toString() ??
                          'Fresh Live User',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const Icon(
                    Icons.monetization_on,
                    color: Colors.yellow,
                    size: 18,
                  ),

                  Text(
                    _number(
                      (r['reward_coins'] as num?)?.toInt() ?? 0,
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      );

  // ----------------------------------------------------------
  // PANEL DESIGN
  // ----------------------------------------------------------

  Widget _panel(String title, Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: const Color(0xFF145B42),
          border: Border.all(
            color: const Color(0xFF062A1C),
            width: 3,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),

            const SizedBox(height: 5),

            child,
          ],
        ),
      );
}

class _Food {
  const _Food(
    this.key,
    this.emoji,
    this.name,
    this.multiplier,
  );

  final String key;
  final String emoji;
  final String name;
  final int multiplier;
}
