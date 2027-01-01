import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LevelScreen extends StatefulWidget {
  const LevelScreen({super.key, this.initialTab = 'Wealth'});

  final String initialTab;

  @override
  State<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends State<LevelScreen> {
  static const Color _background = Color(0xFF071B08);
  static const Color _gold = Color(0xFFFFC83D);
  static const int _maxLevel = 100;
  static const int _maxCoins = 10000000000;

  bool _loading = true;
  bool _receiving = false;
  String _activeTab = 'Wealth';
  String _displayName = 'Fresh Live User';
  String? _photoUrl;
  int _sentCoins = 0;
  int _receivedCoins = 0;
  String? _error;

  int get _totalCoins => _receiving ? _receivedCoins : _sentCoins;
  int get _level => levelForCoins(_totalCoins);
  int get _nextLevelCoins =>
      _level >= _maxLevel ? _maxCoins : thresholdForLevel(_level + 1);
  int get _currentLevelCoins => thresholdForLevel(_level);
  int get _remaining => math.max(0, _nextLevelCoins - _totalCoins);

  double get _progress {
    if (_level >= _maxLevel) return 1;
    final span = _nextLevelCoins - _currentLevelCoins;
    if (span <= 0) return 1;
    return ((_totalCoins - _currentLevelCoins) / span).clamp(0.0, 1.0);
  }

  @override
  void initState() {
    super.initState();
    _activeTab = ['Wealth', 'Charm', 'Game'].contains(widget.initialTab)
        ? widget.initialTab
        : 'Wealth';
    _receiving = _activeTab == 'Charm';
    _loadLevelData();
  }

  static int thresholdForLevel(int level) {
    if (level <= 0) return 0;
    if (level == 1) return 100000;
    if (level == 2) return 200000;
    if (level == 3) return 400000;
    if (level == 4) return 800000;
    if (level >= 100) return _maxCoins;
    final ratio = _maxCoins / 800000;
    return (800000 * math.pow(ratio, (level - 4) / 96)).round();
  }

  static int levelForCoins(int coins) {
    final safeCoins = math.max(0, coins);
    var low = 0;
    var high = _maxLevel;
    while (low < high) {
      final mid = (low + high + 1) ~/ 2;
      if (safeCoins >= thresholdForLevel(mid)) {
        low = mid;
      } else {
        high = mid - 1;
      }
    }
    return low;
  }

  Future<void> _loadLevelData() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'লগইন করা নেই। আবার লগইন করে চেষ্টা করুন।';
        });
      }
      return;
    }

    try {
      final client = Supabase.instance.client;
      Map<String, dynamic>? profile;
      try {
        profile = await client
            .from('profiles')
            .select('display_name, photo_url')
            .eq('user_id', user.id)
            .maybeSingle();
      } catch (_) {
        profile = await client
            .from('profiles')
            .select('display_name, photo_url')
            .eq('id', user.id)
            .maybeSingle();
      }

      final sentRows = await client
          .from('gift_transactions')
          .select('total_coins')
          .eq('sender_id', user.id);
      final receivedRows = await client
          .from('gift_transactions')
          .select('total_coins')
          .eq('receiver_id', user.id);

      if (!mounted) return;
      setState(() {
        _displayName =
            (profile?['display_name'] as String?)?.trim().isNotEmpty == true
                ? profile!['display_name'] as String
                : 'Fresh Live User';
        _photoUrl = profile?['photo_url'] as String?;
        _sentCoins = _sumCoins(sentRows);
        _receivedCoins = _sumCoins(receivedRows);
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error =
            'Level তথ্য লোড করা যায়নি। Database permission বা gift_transactions table পরীক্ষা করুন।';
      });
    }
  }

  int _sumCoins(dynamic rows) {
    if (rows is! List) return 0;
    var total = 0;
    for (final row in rows) {
      if (row is Map) {
        final value = row['total_coins'];
        if (value is num) total += value.toInt();
        if (value is String) total += int.tryParse(value) ?? 0;
      }
    }
    return total;
  }

  String _formatCoins(int value) {
    if (value >= 1000000000) {
      final crore = value / 10000000;
      return '${crore.toStringAsFixed(crore == crore.roundToDouble() ? 0 : 1)}M';
    }
    if (value >= 10000000) {
      final crore = value / 10000000;
      return '${crore.toStringAsFixed(2)}M';
    }
    return value.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }

  Color _tierColor(int level) {
    if (level >= 81) return const Color(0xFFFFE06A);
    if (level >= 61) return const Color(0xFFBDEB65);
    if (level >= 41) return const Color(0xFF5BE2B0);
    if (level >= 21) return const Color(0xFF66C8FF);
    return const Color(0xFFFFD45A);
  }

  void _selectTab(String tab) {
    setState(() {
      _activeTab = tab;
      _receiving = tab == 'Charm';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: _gold))
            : _error != null
                ? _errorView()
                : RefreshIndicator(
                    color: _gold,
                    onRefresh: _loadLevelData,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(18, 5, 18, 28),
                      children: [
                        _topBar(),
                        const SizedBox(height: 14),
                        _stage(),
                        const SizedBox(height: 18),
                        _progressSection(),
                        const SizedBox(height: 145),
                        _tierGrid(),
                        const SizedBox(height: 42),
                        const Text(
                          'How to upgrade',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 22),
                        _upgradeLine('Sending Gifts'),
                        const SizedBox(height: 28),
                        _upgradeLine('Buy a Vehicle'),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _topBar() {
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
        ),
        Expanded(
          child: Row(
            children: ['Wealth', 'Charm', 'Game'].map((tab) {
              final selected = _activeTab == tab;
              return Expanded(
                child: InkWell(
                  onTap: () => _selectTab(tab),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    child: Text(
                      tab,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: selected ? Colors.white : Colors.white54,
                        fontSize: 15,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _stage() {
    final color = _tierColor(_level);
    return Container(
      height: 190,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF003817),
            Color(0xFF08732D),
            Color(0xFF0A3515),
          ],
        ),
        border: Border.all(color: const Color(0xFF16863A), width: 1.4),
        boxShadow: const [
          BoxShadow(color: Color(0x5500D45B), blurRadius: 20),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: Container(
              height: 28,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF001D0B),
                    Color(0xFF075627),
                    Color(0xFF001D0B),
                  ],
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(21)),
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: const [
                      BoxShadow(color: Color(0x9900FF67), blurRadius: 13),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 39,
                    backgroundColor: const Color(0xFF164B28),
                    backgroundImage:
                        (_photoUrl != null && _photoUrl!.isNotEmpty)
                            ? NetworkImage(_photoUrl!)
                            : null,
                    child: (_photoUrl == null || _photoUrl!.isEmpty)
                        ? const Icon(Icons.person,
                            color: Colors.white, size: 40)
                        : null,
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 19, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF58D83A), Color(0xFF087D2A)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _gold, width: 2),
                  ),
                  child: Text(
                    'LV$_level',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _displayName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _activeTab == 'Charm'
                      ? 'Receiving Level'
                      : _activeTab == 'Game'
                          ? 'Game Level'
                          : 'Wealth Level',
                  style: TextStyle(color: color, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _progressSection() {
    final next = _level >= 100 ? 'MAX' : 'LV. ${_level + 1}';
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: _progress,
            minHeight: 7,
            backgroundColor: const Color(0xFF29432A),
            valueColor:
                const AlwaysStoppedAnimation<Color>(Color(0xFF72E6C4)),
          ),
        ),
        const SizedBox(height: 11),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _formatCoins(_totalCoins),
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
            Text(
              _formatCoins(_nextLevelCoins),
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Text(next, style: const TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 5),
        Text(
          _level >= 100
              ? 'Maximum level reached'
              : 'Need ${_formatCoins(_remaining)} EXP to upgrade',
          style: const TextStyle(
            color: Color(0xFFB6C7B7),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _tierGrid() {
    const tiers = [
      (1, 20, 'LV1', 'LV1-20'),
      (21, 40, 'LV21', 'LV21-40'),
      (41, 60, 'LV41', 'LV41-60'),
      (61, 80, 'LV61', 'LV61-80'),
      (81, 100, 'LV81', 'LV81-100'),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: tiers.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: .82,
        crossAxisSpacing: 14,
        mainAxisSpacing: 17,
      ),
      itemBuilder: (context, index) {
        final tier = tiers[index];
        final start = tier.$1;
        final end = tier.$2;
        final active = _level >= start && _level <= end;
        final tierColor = _tierColor(start);

        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                active ? const Color(0xFFB20B22) : const Color(0xFF850817),
                const Color(0xFF4D0610),
              ],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: _gold, width: active ? 3 : 2),
            boxShadow: [
              BoxShadow(
                color: active ? _gold.withOpacity(.28) : Colors.black45,
                blurRadius: active ? 11 : 5,
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: 12,
                child: Icon(Icons.military_tech, color: tierColor, size: 29),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 22),
                  Text(
                    tier.$3,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tier.$4,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFFFE88A),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _upgradeLine(String text) {
    return Container(
      padding: const EdgeInsets.only(bottom: 15),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF1A321C))),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Color(0xFFB9C6B8), fontSize: 15),
      ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.info_outline, color: _gold, size: 42),
            const SizedBox(height: 12),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadLevelData,
              child: const Text('আবার চেষ্টা করুন'),
            ),
          ],
        ),
      ),
    );
  }
}
