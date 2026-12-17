import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GreedyMultiplayerScreen extends StatefulWidget {
  final String roomId;
  const GreedyMultiplayerScreen({super.key, required this.roomId});

  @override
  State<GreedyMultiplayerScreen> createState() => _GreedyMultiplayerScreenState();
}

class _GreedyMultiplayerScreenState extends State<GreedyMultiplayerScreen> {
  final SupabaseClient _db = Supabase.instance.client;
  static const Color _bg = Color(0xFF001B12);
  static const Color _panel = Color(0xFF063323);
  static const Color _green = Color(0xFF20D99A);
  static const Color _gold = Color(0xFFFFD45C);

  static const List<Map<String, String>> _foods = [
    {'key':'pizza','name':'Pizza','emoji':'🍕'},
    {'key':'salad','name':'Salad','emoji':'🥗'},
    {'key':'burger','name':'Burger','emoji':'🍔'},
    {'key':'sushi','name':'Sushi','emoji':'🍣'},
    {'key':'cake','name':'Cake','emoji':'🍰'},
    {'key':'apple','name':'Apple','emoji':'🍎'},
    {'key':'chicken','name':'Chicken','emoji':'🍗'},
    {'key':'donut','name':'Donut','emoji':'🍩'},
  ];

  Map<String, dynamic>? _room;
  Map<String, dynamic>? _myBet;
  RealtimeChannel? _channel;
  Timer? _ticker;
  bool _loading = true;
  bool _busy = false;
  String? _selected;
  int _betAmount = 100;
  int _secondsLeft = 0;
  int _coins = 0;
  String? _error;
  String? _notice;

  String get _uid => _db.auth.currentUser!.id;
  bool get _isHost => _room?['host_id']?.toString() == _uid;
  bool get _canBet => _room?['status'] == 'betting' && _secondsLeft > 0 && _myBet == null;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    if (_db.auth.currentUser == null) {
      setState(() { _loading = false; _error = 'প্রথমে অ্যাপে লগইন করুন।'; });
      return;
    }
    try {
      final result = await _db.rpc('greedy_join', params: {'p_room_id': widget.roomId});
      _room = Map<String, dynamic>.from(result as Map);
      await _loadMyBet();
      await _loadCoins();
      _listen();
      _startTicker();
    } catch (e) {
      _error = _cleanError(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  String _cleanError(Object e) => e.toString().replaceFirst('Exception: ', '').replaceFirst('PostgrestException(message: ', '');

  Future<void> _loadCoins() async {
    final row = await _db.from('profiles').select('coin_balance').eq('user_id', _uid).maybeSingle();
    if (row != null) _coins = (row['coin_balance'] as num?)?.toInt() ?? 0;
  }

  Future<void> _loadMyBet() async {
    final round = (_room?['round_no'] as num?)?.toInt() ?? 0;
    if (round == 0) { _myBet = null; return; }
    _myBet = await _db.from('greedy_game_bets').select('option_key,coin_amount,payout')
      .eq('room_id', widget.roomId).eq('round_no', round).eq('user_id', _uid).maybeSingle();
  }

  void _listen() {
    _channel = _db.channel('greedy-${widget.roomId}')
      ..onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'greedy_game_rooms',
        filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'room_id', value: widget.roomId),
        callback: (_) => _refresh())
      ..onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'greedy_game_bets',
        filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'room_id', value: widget.roomId),
        callback: (_) => _refresh())
      ..subscribe();
  }

  Future<void> _refresh() async {
    try {
      final row = await _db.from('greedy_game_rooms').select().eq('room_id', widget.roomId).single();
      _room = Map<String, dynamic>.from(row);
      await _loadMyBet();
      await _loadCoins();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!mounted) return;
      final deadline = DateTime.tryParse(_room?['bet_deadline']?.toString() ?? '');
      final left = deadline == null ? 0 : deadline.difference(DateTime.now()).inSeconds;
      if (left != _secondsLeft) setState(() => _secondsLeft = left.clamp(0, 20).toInt());
      if (left <= 0 && _room?['status'] == 'betting' && !_busy) {
        await _finishRound();
      }
    });
  }

  Future<void> _startRound() async {
    await _run(() async {
      await _db.rpc('greedy_start_round', params: {'p_room_id': widget.roomId});
      _myBet = null;
      _selected = null;
      _notice = 'নতুন রাউন্ড শুরু হয়েছে! ২০ সেকেন্ডের মধ্যে Bet করুন।';
      await _refresh();
    });
  }

  Future<void> _placeBet() async {
    if (_selected == null) { _show('আগে একটি খাবার নির্বাচন করুন।'); return; }
    await _run(() async {
      await _db.rpc('greedy_place_bet', params: {
        'p_room_id': widget.roomId,
        'p_option_key': _selected,
        'p_coin_amount': _betAmount,
      });
      _notice = 'আপনার Bet গ্রহণ করা হয়েছে।';
      await _refresh();
    });
  }

  Future<void> _finishRound() async {
    if (_room?['status'] != 'betting' || _busy) return;
    try {
      await _db.rpc('greedy_finish_round', params: {'p_room_id': widget.roomId});
      await _refresh();
    } catch (_) {}
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; _notice = null; });
    try { await action(); }
    catch (e) { _error = _cleanError(e); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  void _show(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _foodName(String? key) {
    for (final f in _foods) { if (f['key'] == key) return '${f['emoji']} ${f['name']}'; }
    return 'No result yet';
  }

  @override
  void dispose() {
    _ticker?.cancel();
    if (_channel != null) _db.removeChannel(_channel!);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = _room?['status']?.toString() ?? 'waiting';
    final round = (_room?['round_no'] as num?)?.toInt() ?? 0;
    final result = _room?['result_key']?.toString();
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _panel,
        foregroundColor: Colors.white,
        title: const Text('GREEDY GAME', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2)),
        actions: [IconButton(onPressed: () => _show('Room ID: ${widget.roomId}'), icon: const Icon(Icons.info_outline))],
      ),
      body: _loading
        ? const Center(child: CircularProgressIndicator(color: _green))
        : _error != null && _room == null
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, style: const TextStyle(color: Colors.redAccent), textAlign: TextAlign.center)))
          : SafeArea(child: ListView(padding: const EdgeInsets.all(14), children: [
              _topPanel(round, status),
              const SizedBox(height: 14),
              _timerPanel(status),
              const SizedBox(height: 14),
              const Text('CHOOSE YOUR FOOD', style: TextStyle(color: _gold, fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1)),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                itemCount: _foods.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: .88),
                itemBuilder: (context, i) {
                  final food = _foods[i];
                  final active = _selected == food['key'];
                  final enabled = _canBet && !_busy;
                  return InkWell(
                    onTap: enabled ? () => setState(() => _selected = food['key']) : null,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      decoration: BoxDecoration(color: active ? const Color(0xFF145C40) : _panel,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: active ? _gold : Colors.white12, width: active ? 2 : 1)),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(food['emoji']!, style: const TextStyle(fontSize: 30)),
                        const SizedBox(height: 5),
                        Text(food['name']!, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                        if (active) const Icon(Icons.check_circle, color: _gold, size: 16),
                      ]),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              _betPanel(),
              const SizedBox(height: 14),
              _resultPanel(result),
              if (_myBet != null) ...[
                const SizedBox(height: 12),
                _infoCard('YOUR BET', '${_foodName(_myBet?['option_key']?.toString())}  •  ${_myBet?['coin_amount'] ?? 0} coins'),
              ],
              if (_notice != null) ...[
                const SizedBox(height: 10),
                Text(_notice!, style: const TextStyle(color: _green), textAlign: TextAlign.center),
              ],
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: const TextStyle(color: Colors.redAccent), textAlign: TextAlign.center),
              ],
              const SizedBox(height: 16),
              if (_isHost && status != 'betting')
                SizedBox(height: 52, child: ElevatedButton(
                  onPressed: _busy ? null : _startRound,
                  style: ElevatedButton.styleFrom(backgroundColor: _green, foregroundColor: _bg, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  child: Text(_busy ? 'PLEASE WAIT...' : 'START NEXT ROUND', style: const TextStyle(fontWeight: FontWeight.w900)),
                )),
              if (!_isHost && status != 'betting')
                const Text('গেম Host পরবর্তী রাউন্ড শুরু করলে এখানে Bet করতে পারবেন।', style: TextStyle(color: Colors.white60), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              const Text('Correct result pays 8× your bet. One bet per player per round.', style: TextStyle(color: Colors.white38, fontSize: 11), textAlign: TextAlign.center),
            ])),
    );
  }

  Widget _topPanel(int round, String status) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF145C40), _panel]), borderRadius: BorderRadius.circular(18), border: Border.all(color: _green.withOpacity(.35))),
    child: Row(children: [
      const Icon(Icons.casino, color: _gold, size: 34),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('ROUND $round', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
        Text('Room: ${widget.roomId}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 11)),
      ])),
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        const Text('YOUR COINS', style: TextStyle(color: Colors.white60, fontSize: 9)),
        Text('$_coins', style: const TextStyle(color: _gold, fontSize: 18, fontWeight: FontWeight.w900)),
      ]),
    ]),
  );

  Widget _timerPanel(String status) {
    final label = status == 'betting' ? 'BETTING OPEN' : status == 'result' ? 'ROUND FINISHED' : 'WAITING FOR HOST';
    return Container(padding: const EdgeInsets.symmetric(vertical: 15), decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(16)),
      child: Column(children: [
        Text(label, style: const TextStyle(color: _green, fontWeight: FontWeight.w900, letterSpacing: 1)),
        const SizedBox(height: 5),
        Text(status == 'betting' ? '$_secondsLeft' : status == 'result' ? '✓' : '—', style: const TextStyle(color: _gold, fontSize: 38, fontWeight: FontWeight.w900)),
        const Text('SECONDS', style: TextStyle(color: Colors.white54, fontSize: 10)),
      ]));
  }

  Widget _betPanel() => Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white10)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('BET AMOUNT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
      const SizedBox(height: 10),
      Row(children: [
        _amountButton(Icons.remove, () => setState(() => _betAmount = (_betAmount - 100).clamp(100, 100000).toInt())),
        Expanded(child: Center(child: Text('$_betAmount COINS', style: const TextStyle(color: _gold, fontSize: 20, fontWeight: FontWeight.w900)))),
        _amountButton(Icons.add, () => setState(() => _betAmount = (_betAmount + 100).clamp(100, 100000).toInt())),
      ]),
      const SizedBox(height: 12),
      SizedBox(width: double.infinity, height: 48, child: ElevatedButton(
        onPressed: _canBet && !_busy ? _placeBet : null,
        style: ElevatedButton.styleFrom(backgroundColor: _gold, foregroundColor: _bg, disabledBackgroundColor: Colors.white12, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        child: Text(_myBet != null ? 'BET PLACED' : _busy ? 'PLEASE WAIT...' : 'PLACE BET', style: const TextStyle(fontWeight: FontWeight.w900)),
      )),
    ]));

  Widget _amountButton(IconData icon, VoidCallback onTap) => InkWell(onTap: _canBet ? onTap : null, borderRadius: BorderRadius.circular(10), child: Container(width: 42, height: 40, decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: _gold)));

  Widget _resultPanel(String? result) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(16)), child: Column(children: [
    const Text('LAST RESULT', style: TextStyle(color: Colors.white60, fontWeight: FontWeight.bold, letterSpacing: 1)),
    const SizedBox(height: 8),
    Text(_foodName(result), style: const TextStyle(color: _gold, fontSize: 23, fontWeight: FontWeight.w900)),
  ]));

  Widget _infoCard(String title, String value) => Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(14)), child: Column(children: [Text(title, style: const TextStyle(color: Colors.white54, fontSize: 10)), const SizedBox(height: 5), Text(value, style: const TextStyle(color: _green, fontWeight: FontWeight.bold))]));
}
