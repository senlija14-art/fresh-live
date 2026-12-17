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

class _GreedyMultiplayerScreenState extends State<GreedyMultiplayerScreen> {
  final SupabaseClient _db = Supabase.instance.client;

  static const Color _gold = Color(0xFFFFD45C);
  static const Color _dark = Color(0xFF30220A);
  static const List<int> _betAmounts = [100, 500, 1000, 5000];

  static const List<Map<String, dynamic>> _items = [
    {'key': 'apple', 'name': 'Apple', 'emoji': '🍎'},
    {'key': 'banana', 'name': 'Banana', 'emoji': '🍌'},
    {'key': 'grapes', 'name': 'Grapes', 'emoji': '🍇'},
    {'key': 'orange', 'name': 'Orange', 'emoji': '🍊'},
    {'key': 'watermelon', 'name': 'Watermelon', 'emoji': '🍉'},
    {'key': 'strawberry', 'name': 'Strawberry', 'emoji': '🍓'},
    {'key': 'cherry', 'name': 'Cherry', 'emoji': '🍒'},
    {'key': 'lemon', 'name': 'Lemon', 'emoji': '🍋'},
  ];

  String? _sessionId;
  String? _hostId;
  String? _status;
  String? _resultKey;
  int _round = 0;
  int _balance = 0;
  int _selectedAmount = 100;
  int _secondsLeft = 20;
  bool _loading = true;
  bool _busy = false;
  final Set<String> _selectedItems = {};
  final Map<String, int> _myBets = {};
  Timer? _timer;
  RealtimeChannel? _channel;

  String? get _userId => _db.auth.currentUser?.id;
  bool get _isHost => _userId != null && _userId == _hostId;
  bool get _canBet => _status == 'betting' && _secondsLeft > 0;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_channel != null) {
      _db.removeChannel(_channel!);
    }
    super.dispose();
  }

  Future<void> _initialize() async {
    try {
      await _db.rpc(
        'fresh_greedy_join',
        params: {'p_room_id': widget.roomId},
      );
      await _loadAll();
      _subscribe();
    } catch (e) {
      _showMessage('Greedy চালু করা যায়নি: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadAll() async {
    final uid = _userId;
    if (uid == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    final profile = await _db
        .from('profiles')
        .select('coin_balance')
        .eq('user_id', uid)
        .maybeSingle();

    final session = await _db
        .from('fresh_greedy_sessions')
        .select('id, host_id, status, round_no, result_key, betting_ends_at')
        .eq('room_id', widget.roomId)
        .maybeSingle();

    if (session != null) {
      _sessionId = session['id']?.toString();
      _hostId = session['host_id']?.toString();
      _status = session['status']?.toString();
      _round = (session['round_no'] as num?)?.toInt() ?? 0;
      _resultKey = session['result_key']?.toString();
      _updateTimer(session['betting_ends_at']?.toString());
      await _loadMyBets();
    }

    if (!mounted) return;
    setState(() {
      _balance = (profile?['coin_balance'] as num?)?.toInt() ?? 0;
      _loading = false;
    });
  }

  Future<void> _loadMyBets() async {
    final uid = _userId;
    final sid = _sessionId;
    if (uid == null || sid == null) return;

    final rows = await _db
        .from('fresh_greedy_bets')
        .select('fruit_key, amount')
        .eq('session_id', sid)
        .eq('round_no', _round)
        .eq('user_id', uid);

    _myBets.clear();
    for (final row in rows) {
      final key = row['fruit_key']?.toString();
      final amount = (row['amount'] as num?)?.toInt() ?? 0;
      if (key != null) {
        _myBets[key] = (_myBets[key] ?? 0) + amount;
      }
    }
    _selectedItems
      ..clear()
      ..addAll(_myBets.keys);
    if (mounted) setState(() {});
  }

  void _subscribe() {
    _channel = _db
        .channel('greedy-${widget.roomId}-${DateTime.now().microsecondsSinceEpoch}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'fresh_greedy_sessions',
          callback: (_) => _loadAll(),
        )
        .subscribe();
  }

  void _updateTimer(String? raw) {
    _timer?.cancel();
    if (raw == null || raw.isEmpty) {
      _secondsLeft = 0;
      return;
    }
    final end = DateTime.tryParse(raw)?.toLocal();
    if (end == null) {
      _secondsLeft = 0;
      return;
    }
    void tick() {
      final left = end.difference(DateTime.now()).inSeconds;
      if (mounted) {
        setState(() => _secondsLeft = left.clamp(0, 20));
      }
      if (left <= 0) _timer?.cancel();
    }

    tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  Future<void> _startRound() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _db.rpc(
        'fresh_greedy_start',
        params: {'p_room_id': widget.roomId},
      );
      await _loadAll();
    } catch (e) {
      _showMessage('রাউন্ড শুরু হয়নি: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _placeBet(String key) async {
    if (_busy || !_canBet) return;
    if (_selectedItems.length >= 6 && !_selectedItems.contains(key)) {
      _showMessage('এক রাউন্ডে সর্বোচ্চ ৬টি আইটেম বেছে নিতে পারবেন।');
      return;
    }
    if (_balance < _selectedAmount) {
      _showMessage('আপনার পর্যাপ্ত কয়েন নেই।');
      return;
    }

    setState(() => _busy = true);
    try {
      await _db.rpc(
        'fresh_greedy_place_bet',
        params: {
          'p_room_id': widget.roomId,
          'p_fruit_key': key,
          'p_amount': _selectedAmount,
        },
      );
      await _loadAll();
      _showMessage('${_itemName(key)}-এ $_selectedAmount কয়েন দেওয়া হয়েছে।');
    } catch (e) {
      _showMessage('বেট দেওয়া যায়নি: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _spin() async {
    if (_busy || !_isHost) return;
    setState(() => _busy = true);
    try {
      await _db.rpc(
        'fresh_greedy_spin',
        params: {'p_room_id': widget.roomId},
      );
      await _loadAll();
    } catch (e) {
      _showMessage('রেজাল্ট করা যায়নি: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _itemName(String key) {
    return _items.firstWhere(
      (item) => item['key'] == key,
      orElse: () => {'name': key},
    )['name'] as String;
  }

  String _itemEmoji(String key) {
    return _items.firstWhere(
      (item) => item['key'] == key,
      orElse: () => {'emoji': '❔'},
    )['emoji'] as String;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFE58A),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFC928),
        foregroundColor: _dark,
        elevation: 0,
        title: const Text(
          'GREEDY',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2),
        ),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _dark))
          : _userId == null
              ? const Center(child: Text('গেম খেলতে আগে লগইন করুন।'))
              : RefreshIndicator(
                  onRefresh: _loadAll,
                  child: ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      _topInfo(),
                      const SizedBox(height: 14),
                      _gameBoard(),
                      const SizedBox(height: 14),
                      _betControls(),
                      const SizedBox(height: 14),
                      _bottomActions(),
                      const SizedBox(height: 14),
                      _rules(),
                    ],
                  ),
                ),
    );
  }

  Widget _topInfo() {
    return Row(
      children: [
        Expanded(child: _infoCard('MY COINS', '$_balance', '🪙')),
        const SizedBox(width: 8),
        Expanded(child: _infoCard('ROUND', '$_round', '🎯')),
        const SizedBox(width: 8),
        Expanded(
          child: _infoCard(
            'TIME LEFT',
            _canBet ? '$_secondsLeft s' : '--',
            '⏱️',
          ),
        ),
      ],
    );
  }

  Widget _infoCard(String title, String value, String emoji) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4B32B), width: 1.5),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(fontSize: 9, color: Colors.brown)),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _dark,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _gameBoard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFD84D), Color(0xFFFFF0B0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD99A00), width: 3),
        boxShadow: const [
          BoxShadow(color: Color(0x553D2A00), blurRadius: 10, offset: Offset(0, 5)),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'CHOOSE YOUR LUCKY ITEM',
            style: TextStyle(
              color: _dark,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _items.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 9,
              crossAxisSpacing: 9,
              childAspectRatio: 0.9,
            ),
            itemBuilder: (context, index) {
              final item = _items[index];
              final key = item['key'] as String;
              final selected = _selectedItems.contains(key);
              final amount = _myBets[key] ?? 0;
              return InkWell(
                onTap: () => _placeBet(key),
                borderRadius: BorderRadius.circular(15),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFFFFF3C4) : Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: selected ? Colors.deepOrange : const Color(0xFFE6B52C),
                      width: selected ? 3 : 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(item['emoji'] as String, style: const TextStyle(fontSize: 29)),
                      const SizedBox(height: 3),
                      Text(
                        item['name'] as String,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: _dark,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (amount > 0)
                        Text(
                          '$amount 🪙',
                          style: const TextStyle(
                            color: Colors.deepOrange,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF4A3210),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              _resultKey == null
                  ? (_canBet ? 'SELECT TIME  •  $_secondsLeft' : 'WAITING FOR NEXT ROUND')
                  : 'LAST RESULT: ${_itemEmoji(_resultKey!)} ${_itemName(_resultKey!)}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _betControls() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE4B32B), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SELECT BET AMOUNT',
            style: TextStyle(color: _dark, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          Row(
            children: _betAmounts.map((amount) {
              final selected = amount == _selectedAmount;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: InkWell(
                    onTap: () => setState(() => _selectedAmount = amount),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        color: selected ? const Color(0xFFFFC928) : const Color(0xFFFFF5D5),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected ? Colors.deepOrange : Colors.orange.shade200,
                        ),
                      ),
                      child: Text(
                        '$amount',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: _dark,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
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
            'Selected items: ${_selectedItems.length}/6',
            style: const TextStyle(color: Colors.brown, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _bottomActions() {
    return Column(
      children: [
        if (_isHost && (_status == null || _status == 'waiting' || _status == 'finished'))
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _busy ? null : _startRound,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF168B4B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              child: const Text('START GAME', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ),
        if (_isHost && _status == 'betting' && _secondsLeft <= 0)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _busy ? null : _spin,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepOrange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              child: const Text('SHOW RESULT', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ),
        if (_busy) const Padding(
          padding: EdgeInsets.only(top: 10),
          child: CircularProgressIndicator(color: _dark),
        ),
      ],
    );
  }

  Widget _rules() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('GAME RULES', style: TextStyle(color: _dark, fontWeight: FontWeight.w900)),
          SizedBox(height: 6),
          Text('• প্রতি রাউন্ডে সর্বোচ্চ ৬টি আইটেম নির্বাচন করা যাবে।'),
          Text('• বেটের পরিমাণ ১০০, ৫০০, ১০০০ অথবা ৫০০০ কয়েন।'),
          Text('• বেটিং সময় শেষ হলে রুম হোস্ট রেজাল্ট প্রকাশ করবেন।'),
          Text('• বর্তমান SQL নিয়ম অনুযায়ী বিজয়ী আইটেমে ৮ গুণ পেআউট প্রযোজ্য।'),
        ],
      ),
    );
  }
}
