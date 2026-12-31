import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LevelScreen extends StatefulWidget {
  const LevelScreen({super.key});

  @override
  State<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends State<LevelScreen> {
  static const Color _background = Color(0xFF100D2B);
  static const Color _panel = Color(0xFF211B4A);
  static const Color _gold = Color(0xFFFFD45A);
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
    _loadLevelData();
  }

  static int thresholdForLevel(int level) {
    if (level <= 0) return 0;
    if (level == 1) return 100000;
    if (level == 2) return 200000;
    if (level == 3) return 400000;
    if (level == 4) return 800000;
    if (level >= 100) return _maxCoins;

    // Levels 5–100 grow geometrically from 800,000 to 10 billion.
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

      final sent = _sumCoins(sentRows);
      final received = _sumCoins(receivedRows);

      if (!mounted) return;
      setState(() {
        _displayName = (profile?['display_name'] as String?)?.trim().isNotEmpty == true
            ? profile!['display_name'] as String
            : 'Fresh Live User';
        _photoUrl = profile?['photo_url'] as String?;
        _sentCoins = sent;
        _receivedCoins = received;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Level তথ্য লোড করা যায়নি। Database permission বা gift_transactions table পরীক্ষা করুন।';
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

  Color _levelColor(int level) {
    if (level >= 91) return const Color(0xFFFF4D5E);
    if (level >= 81) return const Color(0xFFFF8A45);
    if (level >= 71) return const Color(0xFFFFC247);
    if (level >= 61) return const Color(0xFFB8E64C);
    if (level >= 51) return const Color(0xFF38D6A2);
    if (level >= 41) return const Color(0xFF39C8E8);
    if (level >= 31) return const Color(0xFF528BFF);
    if (level >= 21) return const Color(0xFF9A70FF);
    if (level >= 11) return const Color(0xFFE56BFF);
    if (level >= 1) return const Color(0xFFFFD45A);
    return Colors.white70;
  }

  String _formatCoins(int value) {
    if (value >= 1000000000) {
      final crore = value / 10000000;
      return '${crore.toStringAsFixed(crore == crore.roundToDouble() ? 0 : 1)} কোটি';
    }
    if (value >= 10000000) {
      final crore = value / 10000000;
      return '${crore.toStringAsFixed(2)} কোটি';
    }
    return value.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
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
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Level',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _gold))
          : _error != null
              ? _errorView()
              : RefreshIndicator(
                  color: _gold,
                  onRefresh: _loadLevelData,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    children: [
                      _tabs(),
                      const SizedBox(height: 18),
                      _profileCard(),
                      const SizedBox(height: 16),
                      _progressCard(),
                      const SizedBox(height: 18),
                      _levelTable(),
                      const SizedBox(height: 14),
                      const Text(
                        'LV.100 অর্জনের জন্য মোট ১,০০০ কোটি Coins প্রয়োজন।',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _gold,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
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
            Text(_error!, textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _loading = true;
                  _error = null;
                });
                _loadLevelData();
              },
              child: const Text('আবার চেষ্টা করুন'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabs() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: ['Wealth', 'Charm', 'Game'].map((tab) {
          final selected = _activeTab == tab;
          return Expanded(
            child: GestureDetector(
              onTap: () => _selectTab(tab),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFF6D4BCE) : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  tab,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: selected ? Colors.white : Colors.white60,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _profileCard() {
    final color = _levelColor(_level);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF29205A), Color(0xFF17143B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _gold.withOpacity(.35)),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 38,
            backgroundColor: Colors.white12,
            backgroundImage: (_photoUrl != null && _photoUrl!.isNotEmpty)
                ? NetworkImage(_photoUrl!)
                : null,
            child: (_photoUrl == null || _photoUrl!.isEmpty)
                ? const Icon(Icons.person, color: Colors.white70, size: 38)
                : null,
          ),
          const SizedBox(height: 10),
          Text(_displayName,
              style: const TextStyle(
                  color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
            decoration: BoxDecoration(
              color: color.withOpacity(.16),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: color, width: 1.5),
              boxShadow: [BoxShadow(color: color.withOpacity(.22), blurRadius: 12)],
            ),
            child: Text(
              'LV.$_level',
              style: TextStyle(
                  color: color, fontSize: 22, fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _activeTab == 'Game'
                ? 'Game Level'
                : _receiving
                    ? 'Receiving Level'
                    : 'Sending Level',
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _progressCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Level Progress',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              Text('LV.$_level${_level < 100 ? ' → LV.${_level + 1}' : ''}',
                  style: const TextStyle(color: _gold, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 13),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: _progress,
              minHeight: 10,
              backgroundColor: Colors.white12,
              valueColor: const AlwaysStoppedAnimation<Color>(_gold),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'মোট Coins: ${_formatCoins(_totalCoins)}',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 5),
          Text(
            _level >= 100
                ? 'আপনি সর্বোচ্চ Level অর্জন করেছেন।'
                : 'পরবর্তী Level-এর জন্য বাকি: ${_formatCoins(_remaining)} Coins',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _levelTable() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Level Requirements',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          _tableHeader(),
          for (int start = 0; start <= 90; start += 10)
            _levelRow(start, math.min(start + 10, 100)),
          _levelRow(100, 100, maximum: true),
        ],
      ),
    );
  }

  Widget _tableHeader() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 9, horizontal: 4),
      child: Row(
        children: [
          Expanded(flex: 2, child: Text('Level', style: TextStyle(color: _gold, fontWeight: FontWeight.bold))),
          Expanded(flex: 3, child: Text('Coins Required', textAlign: TextAlign.end, style: TextStyle(color: _gold, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  Widget _levelRow(int start, int end, {bool maximum = false}) {
    final color = _levelColor(start == 0 ? 1 : start);
    final requirement = thresholdForLevel(end);
    final active = _level >= start && _level <= end;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
      decoration: BoxDecoration(
        color: active ? color.withOpacity(.13) : Colors.white.withOpacity(.035),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: active ? color.withOpacity(.65) : Colors.white10),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Icon(Icons.military_tech, color: color, size: 17),
                const SizedBox(width: 6),
                Text(
                  maximum ? 'LV.100' : 'LV.$start - $end',
                  style: TextStyle(color: active ? color : Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              '${_formatCoins(requirement)} Coins',
              textAlign: TextAlign.end,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
