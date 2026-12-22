import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GreedyV2Screen extends StatefulWidget {
  const GreedyV2Screen({super.key, required this.roomId});
  final String roomId;
  @override
  State<GreedyV2Screen> createState() => _GreedyV2ScreenState();
}

class _GreedyV2ScreenState extends State<GreedyV2Screen> {
  static const _ownerId = 'fb3d8359-75e7-4571-a3dd-27c47f87e8ed';
  static const _amounts = [1000, 5000, 10000, 50000];
  static const _foods = <_Food>[
    _Food('hotdog', '🌭', 'Hotdog', 10),
    _Food('pizza', '🍢', 'Kebab', 15, '25K'),
    _Food('sushi', '🍗', 'Chicken', 25, '10K'),
    _Food('meat', '🥩', 'Steak', 45),
    _Food('carrot', '🥕', 'Carrot', 5, '5K'),
    _Food('corn', '🌽', 'Corn', 5),
    _Food('salad', '🥬', 'Salad', 5),
    _Food('tomato', '🍅', 'Tomato', 5),
  ];

  final db = Supabase.instance.client;
  final scroll = ScrollController();
  Timer? ticker;
  bool busy = false, starting = false, finishing = false, musicOn = true;
  bool owner = false;
  String status = 'waiting';
  String? error, selected, resultKey;
  int amount = 1000, seconds = 20, round = 0, coins = 0, reward = 0, ping = 0;
  DateTime? resultShownAt;
  List<Map<String, dynamic>> history = [];
  List<Map<String, dynamic>> ranking = [];

  @override
  void initState() {
    super.initState();
    owner = db.auth.currentUser?.id == _ownerId;
    _init();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    ticker?.cancel();
    scroll.dispose();
    super.dispose();
  }

  String fmt(int n) => n.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  String friendly(Object e) => e.toString().replaceFirst('Exception: ', '');
  void msg(String s) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }
  void setErr(Object e) { if (mounted) setState(() => error = friendly(e)); }
  _Food? food(String? key) {
    for (final f in _foods) { if (f.key == key) return f; }
    return null;
  }

  Future<void> _init() async {
    try {
      await db.rpc('greedy_v2_join_room', params: {'p_room_id': widget.roomId});
      await Future.wait([_balance(), _panels(), _refresh()]);
      if (status != 'betting') await _start();
      _ping();
    } catch (e) { setErr(e); }
  }

  Future<void> _balance() async {
    final uid = db.auth.currentUser?.id;
    if (uid == null) throw Exception('প্রথমে লগইন করুন।');
    if (owner) { if (mounted) setState(() => coins = 0); return; }
    final r = await db.from('profiles').select('coin_balance')
        .eq('user_id', uid).maybeSingle();
    if (mounted) setState(() => coins = (r?['coin_balance'] as num?)?.toInt() ?? 0);
  }

  Future<void> _refresh() async {
    final rows = await db.from('greedy_v2_rounds').select()
        .eq('room_id', widget.roomId).order('round_no', ascending: false).limit(1);
    if (rows.isEmpty || !mounted) return;
    final r = Map<String, dynamic>.from(rows.first);
    final end = DateTime.tryParse(r['ends_at']?.toString() ?? '');
    final left = end == null ? 0 : end.difference(DateTime.now().toUtc()).inSeconds;
    setState(() {
      round = (r['round_no'] as num?)?.toInt() ?? 0;
      status = r['status']?.toString() ?? 'waiting';
      resultKey = r['result_key']?.toString();
      seconds = left.clamp(0, 20).toInt();
    });
  }

  Future<void> _start() async {
    if (starting || finishing || busy) return;
    starting = true;
    try {
      final v = await db.rpc('greedy_v2_start_round', params: {'p_room_id': widget.roomId});
      if (v is Map) {
        final r = Map<String, dynamic>.from(v);
        final end = DateTime.tryParse(r['ends_at']?.toString() ?? '');
        if (mounted) setState(() {
          round = (r['round_no'] as num?)?.toInt() ?? round;
          status = r['status']?.toString() ?? 'betting';
          resultKey = r['result_key']?.toString();
          seconds = end == null ? 20 : end.difference(DateTime.now().toUtc()).inSeconds.clamp(0, 20).toInt();
          selected = null; resultShownAt = null; error = null;
        });
      } else { await _refresh(); }
    } catch (e) { setErr(e); }
    finally { starting = false; }
  }

  Future<void> _finish() async {
    if (finishing || status != 'betting') return;
    finishing = true;
    try {
      final v = await db.rpc('greedy_v2_finish_round', params: {'p_room_id': widget.roomId});
      if (v is Map && mounted) {
        final r = Map<String, dynamic>.from(v);
        setState(() {
          status = r['status']?.toString() ?? 'result';
          resultKey = r['result_key']?.toString();
          seconds = 0; resultShownAt = DateTime.now();
        });
      } else { await _refresh(); }
      await Future.wait([_balance(), _panels()]);
    } catch (e) { setErr(e); await _refresh(); }
    finally { finishing = false; }
  }

  Future<void> _bet(String key) async {
    if (busy) return;
    if (status != 'betting' || seconds <= 0) { msg('বাজির সময় শেষ।'); return; }
    setState(() { busy = true; selected = key; error = null; });
    try {
      await db.rpc('greedy_v2_place_bet', params: {
        'p_room_id': widget.roomId, 'p_option_key': key, 'p_coin_amount': amount,
      });
      await _balance();
      msg('${food(key)?.name ?? key} - ${fmt(amount)} কয়েনের বাজি গ্রহণ হয়েছে।');
    } catch (e) { msg(friendly(e)); }
    finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> _panels() async {
    final v = await Future.wait([
      db.rpc('greedy_v2_get_result_history', params: {'p_room_id': widget.roomId, 'p_limit': 8}),
      db.rpc('greedy_v2_get_today_reward'),
      db.rpc('greedy_v2_get_daily_reward_ranking', params: {'p_limit': 10}),
    ]);
    if (!mounted) return;
    setState(() {
      history = v[0] is List ? (v[0] as List).map((e) => Map<String,dynamic>.from(e)).toList() : [];
      reward = (v[1] as num?)?.toInt() ?? 0;
      ranking = v[2] is List ? (v[2] as List).map((e) => Map<String,dynamic>.from(e)).toList() : [];
    });
  }

  Future<void> _ping() async {
    final w = Stopwatch()..start();
    try {
      await db.from('greedy_v2_rounds').select('id').eq('room_id', widget.roomId).limit(1);
      w.stop(); if (mounted) setState(() => ping = w.elapsedMilliseconds);
    } catch (_) { w.stop(); if (mounted) setState(() => ping = -1); }
  }

  void _tick() {
    if (!mounted || busy || starting || finishing) return;
    if (status == 'betting') {
      if (seconds > 0) { setState(() => seconds--); } else { _finish(); }
    } else if (status == 'result') {
      if (resultShownAt == null || DateTime.now().difference(resultShownAt!).inSeconds >= 5) _start();
    } else { _start(); }
    if (DateTime.now().second % 10 == 0) _ping();
  }

  void _help() => showDialog<void>(context: context, builder: (_) => AlertDialog(
    title: const Text('How to play'),
    content: const Text('1. 1K / 5K / 10K / 50K থেকে বাজির পরিমাণ বেছে নিন।\n2. সময় শেষ হওয়ার আগে একটি খাবারের স্লটে চাপ দিন।\n3. খাবার নির্বাচন করলে বাজি জমা হবে।\n4. রাউন্ড শেষে ফলাফল দেখুন।'),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
  ));

  Future<void> _profile() async {
    final uid = db.auth.currentUser?.id;
    if (uid == null) return;
    String name = 'Fresh Live Player'; String? photo;
    try {
      final r = await db.from('profiles').select('display_name,photo_url').eq('user_id', uid).maybeSingle();
      name = r?['display_name']?.toString() ?? name; photo = r?['photo_url']?.toString();
    } catch (_) {}
    if (!mounted) return;
    showDialog<void>(context: context, builder: (_) => AlertDialog(
      title: const Text('Player Profile'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        CircleAvatar(radius: 32, backgroundImage: photo == null ? null : NetworkImage(photo),
          child: photo == null ? const Icon(Icons.person, size: 32) : null),
        const SizedBox(height: 8), Text(name),
        Text(owner ? 'Owner • Unlimited coins' : 'Coins: ${fmt(coins)}'),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF00350D),
    body: SafeArea(child: Container(
      decoration: const BoxDecoration(gradient: RadialGradient(
        center: Alignment(0,-.15), radius: 1.15,
        colors: [Color(0xFF39E51D), Color(0xFF087A12), Color(0xFF002B0B)],
      )),
      child: Column(children: [
        _top(),
        _networkStatus(),
        if (error != null) Container(width: double.infinity, color: Colors.red.shade900,
          padding: const EdgeInsets.all(6), child: Text(error!, style: const TextStyle(color: Colors.white, fontSize: 11))),
        Expanded(child: SingleChildScrollView(controller: scroll, padding: const EdgeInsets.fromLTRB(8,4,8,12),
          child: Column(children: [
            _wheel(), const SizedBox(height: 5), _labels(), const SizedBox(height: 7),
            _betPanel(), const SizedBox(height: 8), _rewardBar(), const SizedBox(height: 7),
            _historyPanel(), const SizedBox(height: 7), _rankPanel(),
          ]),
        )),
      ]),
    )),
  );

  Widget _top() => Padding(padding: const EdgeInsets.all(5), child: Row(children: [
    _roundBtn(Icons.power_settings_new, () => Navigator.maybePop(context)),
    const SizedBox(width: 5),
    _roundBtn(musicOn ? Icons.music_note : Icons.music_off, () => setState(() => musicOn = !musicOn)),
    const Spacer(),
    Container(padding: const EdgeInsets.symmetric(horizontal: 9,vertical: 6),
      decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.orange,width: 3)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.monetization_on,color: Colors.orange,size: 24), const SizedBox(width: 4),
        Text(owner ? '∞ Unlimited' : fmt(coins),style: const TextStyle(color: Colors.black,fontWeight: FontWeight.w900,fontSize: 15)),
      ])),
    const Spacer(),
    _roundBtn(Icons.person, _profile), const SizedBox(width: 5),
    _roundBtn(Icons.help, _help), const SizedBox(width: 5),
    _roundBtn(Icons.emoji_events, () {
      if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
    }),
  ]));

  Widget _networkStatus() => Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 2),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.wifi, color: Colors.white, size: 24),
        const SizedBox(width: 4),
        Text(ping < 0 ? 'Offline' : '${ping}ms',
          style: const TextStyle(color: Colors.yellow, fontWeight: FontWeight.w900, fontSize: 12)),
      ]),
    ),
  );

  Widget _roundBtn(IconData icon, VoidCallback tap) => InkWell(onTap: tap,borderRadius: BorderRadius.circular(30),
    child: Container(width: 39,height: 39,decoration: BoxDecoration(color: const Color(0xFFFFD72E),
      shape: BoxShape.circle,border: Border.all(color: const Color(0xFF9B1800),width: 3),
      boxShadow: const [BoxShadow(color: Colors.black54,blurRadius: 4,offset: Offset(1,3))]),
      child: Icon(icon,color: Colors.black,size: 22)));

  Widget _wheel() => LayoutBuilder(builder: (context,c) {
    final w = math.min(c.maxWidth, 520.0), h = w*.91, center = Offset(w/2,h/2);
    final radius = w*.315, slot = w*.255;
    return SizedBox(width:w,height:h,child:Stack(clipBehavior: Clip.none,children:[
      Positioned.fill(child:CustomPaint(painter:_WheelPainter(center,radius))),
      for (int i=0;i<_foods.length;i++)
        Positioned(left:center.dx-slot/2+radius*math.cos((i*45-90)*math.pi/180),
          top:center.dy-slot/2+radius*math.sin((i*45-90)*math.pi/180),
          child:_foodSlot(_foods[i],slot)),
      Positioned(left:center.dx-w*.205,top:center.dy-w*.205,child:_timer(w*.41)),
    ]));
  });

  Widget _foodSlot(_Food f,double s) {
    final chosen = selected == f.key, winner = status == 'result' && resultKey == f.key;
    return GestureDetector(onTap: status == 'betting' && !busy ? () => _bet(f.key) : null,
      child: Container(width:s,height:s,padding:const EdgeInsets.all(3),
        decoration:BoxDecoration(color:const Color(0xFFFFFEF8),shape:BoxShape.circle,
          border:Border.all(color:chosen||winner?Colors.red:const Color(0xFF56391D),width:chosen||winner?4:3),
          boxShadow:const [BoxShadow(color:Colors.black54,blurRadius:4,offset:Offset(1,3))]),
        child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
          Text(f.emoji,style:TextStyle(fontSize:s*.29)),
          if(f.bonus!=null) Container(padding:const EdgeInsets.symmetric(horizontal:6,vertical:1),
            decoration:BoxDecoration(color:Colors.black,borderRadius:BorderRadius.circular(14)),
            child:Row(mainAxisSize:MainAxisSize.min,children:[
              const Icon(Icons.monetization_on,color:Color(0xFFFFC928),size:13),
              Text(f.bonus!,style:const TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.w900)),
            ])),
          Container(height:1.5,width:s*.78,color:const Color(0xFF795C3B),margin:const EdgeInsets.symmetric(vertical:3)),
          Text('${f.multiplier}x',style:TextStyle(color:const Color(0xFF271608),fontSize:s*.19,fontWeight:FontWeight.w900)),
        ])));
  }

  Widget _timer(double s) => Container(width:s,height:s,
    decoration:BoxDecoration(shape:BoxShape.circle,
      gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,
        colors:[Color(0xFFFFE34D),Color(0xFFFF9D00),Color(0xFFE51B16)]),
      border:Border.all(color:const Color(0xFFFFE77A),width:5),
      boxShadow:const [BoxShadow(color:Colors.black54,blurRadius:8,offset:Offset(1,4))]),
    child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
      const Text('🥬🥕🌽',style:TextStyle(fontSize:23)),
      Text('Round: $round',style:const TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.w900,shadows:[Shadow(color:Colors.black,blurRadius:4)])),
      const Text('Select Time',style:TextStyle(color:Color(0xFFFFF36B),fontSize:13,fontWeight:FontWeight.w900)),
      Text(status=='betting'?'${seconds}s':status=='result'?'RESULT':'READY',
        style:const TextStyle(color:Color(0xFFFFFF00),fontSize:27,fontWeight:FontWeight.w900)),
      if(status=='result'&&resultKey!=null) Text('Winner: ${food(resultKey)?.emoji??''}',
        style:const TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.bold)),
    ]));

  Widget _labels() => Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
    _label('🥗','Salad'),_label('🍕','Pizza')]);
  Widget _label(String emoji,String name) => Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:4),
    decoration:BoxDecoration(color:const Color(0xFFFFF2B8),border:Border.all(color:const Color(0xFF613313),width:2),
      borderRadius:BorderRadius.circular(9),boxShadow:const [BoxShadow(color:Colors.black38,blurRadius:3)]),
    child:Text('$emoji  $name',style:const TextStyle(color:Colors.black,fontWeight:FontWeight.w900,fontSize:12)));

  Widget _betPanel() => Container(width:double.infinity,padding:const EdgeInsets.fromLTRB(8,9,8,10),
    decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFFFFF2A8),Color(0xFFB8F5DE)]),
      borderRadius:BorderRadius.circular(20),border:Border.all(color:const Color(0xFF58351C),width:3)),
    child:Column(children:[
      const Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
        Text('① Select Amount',style:TextStyle(color:Colors.black,fontSize:15,fontWeight:FontWeight.w900)),
        Text('② Select Food',style:TextStyle(color:Colors.black,fontSize:15,fontWeight:FontWeight.w900)),
      ]),
      const SizedBox(height:8),
      Row(children:_amounts.map((n)=>Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:3),
        child:GestureDetector(onTap:status=='betting'?()=>setState(()=>amount=n):null,
          child:Container(padding:const EdgeInsets.symmetric(vertical:9),
            decoration:BoxDecoration(color:amount==n?const Color(0xFF00A9E8):Colors.white,
              borderRadius:BorderRadius.circular(13),border:Border.all(color:const Color(0xFF4C2818),width:3)),
            child:Column(children:[
              const Icon(Icons.monetization_on,color:Colors.orange,size:30),
              Text('${n~/1000}K',style:const TextStyle(color:Colors.black,fontSize:17,fontWeight:FontWeight.w900)),
            ])))))).toList()),
      if(busy) const Padding(padding:EdgeInsets.only(top:8),child:LinearProgressIndicator(minHeight:3))
      else if(selected!=null) Padding(padding:const EdgeInsets.only(top:5),
        child:Text('Selected: ${food(selected)?.name??''} • ${fmt(amount)}',
          style:const TextStyle(color:Color(0xFF174D2A),fontWeight:FontWeight.w900,fontSize:12))),
    ]));

  Widget _rewardBar() => Container(width:double.infinity,padding:const EdgeInsets.symmetric(horizontal:15,vertical:11),
    decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFFFFB64C),Color(0xFFEF55B9),Color(0xFF7656E9)]),
      borderRadius:BorderRadius.circular(30),border:Border.all(color:Colors.black,width:3)),
    child:Row(children:[
      const Expanded(child:Text("Today's Reward",style:TextStyle(color:Colors.black,fontSize:18,fontWeight:FontWeight.w900))),
      const Icon(Icons.monetization_on,color:Colors.yellow,size:30),const SizedBox(width:10),
      Text(fmt(reward),style:const TextStyle(color:Colors.black,fontWeight:FontWeight.w900,fontSize:19)),
      const SizedBox(width:22),
    ]));

  Widget _historyPanel() {
    final list=history.reversed.take(8).toList();
    return _panel('RESULT',Row(children:List.generate(8,(i){
      final row=i<list.length?list[i]:null; final f=food(row?['result_key']?.toString());
      return Expanded(child:Column(children:[
        Container(margin:const EdgeInsets.symmetric(horizontal:2),padding:const EdgeInsets.all(5),
          decoration:BoxDecoration(color:Colors.white,shape:BoxShape.circle,border:Border.all(color:Colors.brown,width:2)),
          child:Text(f?.emoji??'❔',style:const TextStyle(fontSize:20))),
        if(row!=null) Text('#${row['round_no']??''}',style:const TextStyle(color:Colors.white,fontSize:8)),
      ]));
    })));
  }

  Widget _rankPanel() => _panel("TODAY'S REWARD RANK",Column(children:ranking.take(5).map((r){
    final p=r['photo_url']?.toString();
    return Padding(padding:const EdgeInsets.symmetric(vertical:3),child:Row(children:[
      SizedBox(width:25,child:Text('${r['rank_no']??''}.',style:const TextStyle(color:Colors.yellow,fontWeight:FontWeight.w900))),
      CircleAvatar(radius:14,backgroundImage:p==null||p.isEmpty?null:NetworkImage(p),
        child:p==null||p.isEmpty?const Icon(Icons.person,size:16):null),
      const SizedBox(width:8),
      Expanded(child:Text(r['display_name']?.toString()??'Fresh Live User',maxLines:1,overflow:TextOverflow.ellipsis,
        style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold))),
      const Icon(Icons.monetization_on,color:Colors.yellow,size:18),
      Text(fmt((r['reward_coins'] as num?)?.toInt()??0),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900)),
    ]));
  }).toList()));

  Widget _panel(String title,Widget child)=>Container(width:double.infinity,padding:const EdgeInsets.all(9),
    decoration:BoxDecoration(color:const Color(0xFF174D3A),border:Border.all(color:const Color(0xFF062A1C),width:3),
      borderRadius:BorderRadius.circular(8)),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:16)),
      const SizedBox(height:5),child,
    ]));
}

class _Food {
  const _Food(this.key,this.emoji,this.name,this.multiplier,[this.bonus]);
  final String key,emoji,name; final int multiplier; final String? bonus;
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter(this.center,this.radius);
  final Offset center; final double radius;
  @override
  void paint(Canvas canvas,Size size) {
    final line=Paint()..color=const Color(0xFFFFB52E)..strokeWidth=8..strokeCap=StrokeCap.round;
    final shine=Paint()..color=const Color(0xFFFFE47A)..strokeWidth=3..strokeCap=StrokeCap.round;
    for(var i=0;i<8;i++){
      final a=(i*45-90)*math.pi/180;
      final end=Offset(center.dx+radius*math.cos(a),center.dy+radius*math.sin(a));
      canvas.drawLine(center,end,line);canvas.drawLine(center,end,shine);
    }
    canvas.drawCircle(center,13,Paint()..color=const Color(0xFFFFD34A));
  }
  @override
  bool shouldRepaint(covariant _WheelPainter old)=>old.center!=center||old.radius!=radius;
}
