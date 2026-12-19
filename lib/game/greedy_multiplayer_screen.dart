import 'dart:async';
import 'dart:math' as math;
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
  static const Color _gold = Color(0xFFFFD85A);
  static const Color _mint = Color(0xFFDDF8E7);
  static const Color _dark = Color(0xFF100D19);
  static const Color _pink = Color(0xFFFF777F);

  // Keep the existing RPC option keys so current Supabase bets remain addressable.
  // The visible food art/order follows the user's reference image.
  static const List<Map<String, dynamic>> _foods = [
    {'key':'coffee','name':'Hot Dog','emoji':'🌭','multiplier':10},
    {'key':'salad','name':'Kebab','emoji':'🍢','multiplier':15},
    {'key':'burger','name':'Orange','emoji':'🍊','multiplier':25},
    {'key':'sushi','name':'Steak','emoji':'🥩','multiplier':45},
    {'key':'chicken','name':'Carrot','emoji':'🥕','multiplier':5},
    {'key':'cake','name':'Corn','emoji':'🌽','multiplier':5},
    {'key':'donut','name':'Leafy Veg','emoji':'🥬','multiplier':5},
    {'key':'pizza','name':'Tomato','emoji':'🍅','multiplier':5},
  ];
  static const List<int> _amounts = [1000, 5000, 10000, 50000];

  Map<String,dynamic>? _room;
  RealtimeChannel? _channel;
  Timer? _ticker;
  final Map<String,int> _roundBetTotals = {};
  final List<Map<String,dynamic>> _winnerHistory = [];
  List<Map<String,dynamic>> _topPlayers = [];
  List<Map<String,dynamic>> _roundWinners = [];
  bool _loading=true, _busy=false, _startingRound=false, _finishingRound=false;
  DateTime? _lastAutoStartAttempt;
  String? _selectedFood, _error;
  int _betAmount=10000, _secondsLeft=0, _coins=0, _todayProfit=0;
  int _myBetCount=0, _myTotalBet=0, _myTotalPayout=0, _lastHistoryRound=-1;

  String? get _uid => _db.auth.currentUser?.id;
  String get _status => _room?['status']?.toString() ?? 'waiting';
  int get _round => (_room?['round_no'] as num?)?.toInt() ?? 0;
  String? get _result => _room?['result_key']?.toString();

  @override
  void initState(){ super.initState(); _initialize(); }

  String _cleanError(Object e)=>e.toString().replaceFirst('Exception: ','');
  Future<void> _initialize() async {
    if(_uid==null){ if(mounted)setState(()=>_error='প্রথমে Fresh Live অ্যাকাউন্টে লগইন করুন।'); _loading=false; return; }
    try{
      final r=await _db.rpc('greedy_join',params:{'p_room_id':widget.roomId});
      _room=Map<String,dynamic>.from(r as Map);
      await _refreshData(); _subscribe(); _startTicker(); await _tryAutoStartRound();
    }catch(e){_error=_cleanError(e);}
    if(mounted)setState(()=>_loading=false);
  }

  Future<void> _refreshData() async {
    final uid=_uid; if(uid==null)return;
    final rr=await _db.from('greedy_game_rooms').select().eq('room_id',widget.roomId).single();
    _room=Map<String,dynamic>.from(rr);
    final p=await _db.from('profiles').select('coin_balance').eq('user_id',uid).maybeSingle();
    _coins=(p?['coin_balance'] as num?)?.toInt()??0;
    _myBetCount=0;_myTotalBet=0;_myTotalPayout=0;_roundBetTotals.clear();_topPlayers=[];_roundWinners=[];
    if(_round>0){
      final data=await _db.from('greedy_game_bets').select('user_id,option_key,coin_amount,payout').eq('room_id',widget.roomId).eq('round_no',_round);
      final counts=<String,int>{};final payouts=<String,int>{};
      for(final raw in data as List){
        final row=Map<String,dynamic>.from(raw as Map);final id=row['user_id']?.toString();final key=row['option_key']?.toString();
        final amount=(row['coin_amount'] as num?)?.toInt()??0;final payout=(row['payout'] as num?)?.toInt()??0;
        if(key!=null&&amount>0)_roundBetTotals[key]=(_roundBetTotals[key]??0)+amount;
        if(id==null||id.isEmpty)continue;
        counts[id]=(counts[id]??0)+1;payouts[id]=(payouts[id]??0)+payout;
        if(id==uid){_myBetCount++;_myTotalBet+=amount;_myTotalPayout+=payout;}
      }
      if(counts.isNotEmpty){
        final ids=counts.keys.toList();
        final pr=await _db.from('profiles').select('user_id,display_name').inFilter('user_id',ids);
        final ir=await _db.from('user_public_ids').select('user_id,public_id').inFilter('user_id',ids);
        final names=<String,String>{};for(final x in pr as List){final m=Map<String,dynamic>.from(x as Map);final id=m['user_id']?.toString();if(id!=null){final n=m['display_name']?.toString().trim()??'';names[id]=n.isEmpty?'Fresh Live User':n;}}
        final publicIds=<String,String>{};for(final x in ir as List){final m=Map<String,dynamic>.from(x as Map);final id=m['user_id']?.toString();if(id!=null)publicIds[id]=m['public_id']?.toString()??'N/A';}
        final ranked=counts.keys.map((id)=> <String,dynamic>{'user_id':id,'name':names[id]??'Fresh Live User','public_id':publicIds[id]??'N/A','bet_count':counts[id]??0,'payout':payouts[id]??0}).toList()
          ..sort((a,b)=>(b['bet_count'] as int).compareTo(a['bet_count'] as int));
        _topPlayers=ranked.take(3).toList();
        if(_status=='result'&&_result!=null&&_result!='no_win'){
          _roundWinners=ranked.where((x)=>(x['payout'] as int)>0).toList()..sort((a,b)=>(b['payout'] as int).compareTo(a['payout'] as int));
        }
      }
    }
    final now=DateTime.now();final midnight=DateTime(now.year,now.month,now.day);
    final profits=await _db.from('greedy_game_bets').select('payout,coin_amount').eq('user_id',uid).gte('created_at',midnight.toUtc().toIso8601String());
    _todayProfit=(profits as List).fold<int>(0,(s,r)=>s+((r['payout'] as num?)?.toInt()??0)-((r['coin_amount'] as num?)?.toInt()??0));
    _updateSeconds();_recordWinnerHistory();
  }

  void _recordWinnerHistory(){
    if(_status!='result'||_result==null||_result=='no_win'||_lastHistoryRound==_round)return;
    final f=_foodByKey(_result);if(f==null)return;_lastHistoryRound=_round;
    _winnerHistory.insert(0,{'round':_round,'name':f['name'],'emoji':f['emoji']});
    if(_winnerHistory.length>8)_winnerHistory.removeLast();
  }
  void _subscribe(){
    _channel=_db.channel('greedy-wheel-${widget.roomId}')
      ..onPostgresChanges(event:PostgresChangeEvent.all,schema:'public',table:'greedy_game_rooms',filter:PostgresChangeFilter(type:PostgresChangeFilterType.eq,column:'room_id',value:widget.roomId),callback:(_)=>_refreshFromRealtime())
      ..onPostgresChanges(event:PostgresChangeEvent.all,schema:'public',table:'greedy_game_bets',filter:PostgresChangeFilter(type:PostgresChangeFilterType.eq,column:'room_id',value:widget.roomId),callback:(_)=>_refreshFromRealtime())
      ..subscribe();
  }
  Future<void> _refreshFromRealtime()async{try{await _refreshData();if(mounted)setState((){});}catch(_){}}
  void _startTicker(){
    _ticker?.cancel();_ticker=Timer.periodic(const Duration(seconds:1),(_)async{
      if(!mounted)return;_updateSeconds();setState((){});
      if(_status=='betting'&&_secondsLeft<=0&&!_finishingRound){await _finishRound();}
      else if(_status!='betting'){await _tryAutoStartRound();}
    });
  }
  void _updateSeconds(){
    final d=DateTime.tryParse(_room?['bet_deadline']?.toString()??'');
    _secondsLeft=(d==null||_status!='betting')?0:d.difference(DateTime.now()).inSeconds.clamp(0,20).toInt();
  }
  Future<void> _tryAutoStartRound()async{
    if(!mounted||_uid==null||_status=='betting'||_startingRound)return;
    final n=DateTime.now();if(_lastAutoStartAttempt!=null&&n.difference(_lastAutoStartAttempt!)<const Duration(seconds:2))return;
    _lastAutoStartAttempt=n;_startingRound=true;
    try{await _db.rpc('greedy_start_round',params:{'p_room_id':widget.roomId});await _refreshData();if(mounted)setState((){});}
    catch(e){if(mounted&&_room==null)setState(()=>_error=_cleanError(e));}
    finally{_startingRound=false;}
  }
  Future<void> _placeBet(String key)async{
    if(_status!='betting'||_secondsLeft<=0||_busy)return;
    if(_betAmount>_coins){setState(()=>_error='আপনার কাছে পর্যাপ্ত কয়েন নেই।');return;}
    setState(() { _busy = true; _selectedFood = key; _error = null; });
    try{await _db.rpc('greedy_place_bet',params:{'p_room_id':widget.roomId,'p_option_key':key,'p_coin_amount':_betAmount});await _refreshData();}
    catch(e){_error=_cleanError(e);}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  Future<void> _finishRound()async{
    if(_status!='betting'||_finishingRound)return;_finishingRound=true;
    try{await _db.rpc('greedy_finish_round',params:{'p_room_id':widget.roomId});await _refreshData();if(mounted)setState((){});}
    catch(_){}
    finally{_finishingRound=false;}
  }
  Map<String,dynamic>? _foodByKey(String? key){for(final f in _foods){if(f['key']==key)return f;}return null;}
  @override
  void dispose(){_ticker?.cancel();if(_channel!=null)_db.removeChannel(_channel!);super.dispose();}

  @override
  Widget build(BuildContext context){
    return Scaffold(
      backgroundColor:_dark,
      body:_loading?const Center(child:CircularProgressIndicator(color:_gold)):
      _error!=null&&_room==null?Center(child:Text(_error!,style:const TextStyle(color:Colors.white),textAlign:TextAlign.center)):
      SafeArea(child:LayoutBuilder(builder:(context,c){
        final w=c.maxWidth;
        return ListView(padding:EdgeInsets.symmetric(horizontal:w*.035,vertical:8),children:[
          _topBar(),const SizedBox(height:5),_ping(),
          const SizedBox(height:3),_wheel(),
          _saladPizza(),_amountPanel(),_todayReward(),
          _resultStrip(),_rewardRank(),
          if(_roundWinners.isNotEmpty)_roundWinnersPanel(),
          if(_myBetCount>0)_myBetPanel(),
          if(_error!=null)Padding(padding:const EdgeInsets.all(8),child:Text(_error!,style:const TextStyle(color:Colors.redAccent),textAlign:TextAlign.center)),
        ]);
      })),
    );
  }

  Widget _topBar()=>Row(children:[
    _roundIcon(Icons.power_settings_new,Colors.pinkAccent,()=>Navigator.maybePop(context)),
    const Spacer(),_roundIcon(Icons.music_note,Colors.orange,()=>_showInfo()),
    const Spacer(),Container(width:150,height:40,decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(30),border:Border.all(color:_gold,width:2)),child:Row(children:[
      Container(width:42,height:38,decoration:const BoxDecoration(color:Colors.orange,shape:BoxShape.circle),child:const Icon(Icons.monetization_on,color:_gold)),
      Expanded(child:Center(child:Text('$_coins',style:const TextStyle(color:_dark,fontWeight:FontWeight.w900,fontSize:19))))
    ])),
    const Spacer(),_roundIcon(Icons.person,Colors.orange,()=>_showInfo()),
    const Spacer(),_roundIcon(Icons.help_outline,Colors.orange,_showInfo),
    const SizedBox(width:3),
    const Icon(Icons.emoji_events, color: Color(0xFFFFD65A), size:35),
  ]);
  Widget _roundIcon(IconData icon,Color color,VoidCallback action)=>InkWell(onTap:action,child:Container(width:43,height:43,decoration:BoxDecoration(color:color,shape:BoxShape.circle,border:Border.all(color:_gold,width:3),boxShadow:const [BoxShadow(color:Colors.black54,blurRadius:5)]),child:Icon(icon,color:const Color(0xFF272016),size:25)));
  Widget _ping()=>const Align(alignment:Alignment.centerLeft,child:Padding(padding:EdgeInsets.only(left:4,bottom:2),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.wifi,color:Color(0xFFE4E33C),size:31),Text('217ms',style:TextStyle(color:Color(0xFFE4E33C),fontSize:13,fontWeight:FontWeight.w900))])));

  Widget _wheel(){
    return LayoutBuilder(builder:(context,c){
      final size=math.min(c.maxWidth,440.0);
      final node=size*.225, centerSize=size*.30, radius=size*.355, center=size/2;
      return Center(child:SizedBox(width:size,height:size*1.02,child:Stack(clipBehavior:Clip.none,children:[
        Positioned.fill(child:CustomPaint(painter:_ReferenceWheelPainter())),
        for(var i=0;i<_foods.length;i++)_foodNode(i,center,radius,node),
        Positioned(left:center-centerSize/2,top:center-centerSize/2,width:centerSize,height:centerSize,child:_centerBadge()),
      ])));
    });
  }
  Widget _foodNode(int i,double center,double radius,double node){
    final a=-math.pi/2+2*math.pi*i/8, x=center+math.cos(a)*radius-node/2, y=center+math.sin(a)*radius-node/2;
    final f=_foods[i],key=f['key'] as String,chosen=_selectedFood==key,result=_result==key;
    return Positioned(left:x,top:y,width:node,height:node,child:GestureDetector(onTap:_status=='betting'&&_secondsLeft>0&&!_busy?()=>_placeBet(key):null,
      child:Container(padding:const EdgeInsets.all(3),decoration:BoxDecoration(color:const Color(0xFFFDFEFC),shape:BoxShape.circle,border:Border.all(color:chosen||result?_pink:const Color(0xFFB5D8C8),width:chosen||result?4:3),boxShadow:const [BoxShadow(color:Colors.black54,blurRadius:5)]),
        child:Column(children:[
          Expanded(child:Center(child:FittedBox(child:Text(f['emoji'],style:const TextStyle(fontSize:43))))),
          Container(width:double.infinity,height:node*.31,decoration:const BoxDecoration(color:_mint,border:Border(top:BorderSide(color:Color(0xFF789C8B),width:1))),child:Center(child:FittedBox(child:Text('${f['multiplier']}x',style:const TextStyle(color:Color(0xFF32271D),fontWeight:FontWeight.w900,fontSize:17))))),
        ]),
      )));
  }
  Widget _centerBadge()=>Container(decoration:BoxDecoration(shape:BoxShape.circle,gradient:const LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0xFFFFB62E),Color(0xFFE84B45)]),border:Border.all(color:_gold,width:5),boxShadow:const [BoxShadow(color:Colors.black87,blurRadius:9)]),
    child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
      const Text('🥬🥕🌽',style:TextStyle(fontSize:25)),
      Text('Round: $_round',textAlign:TextAlign.center,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:16)),
      const Text('Select Time',style:TextStyle(color:_gold,fontWeight:FontWeight.w900,fontSize:12)),
      Text('${_status=='betting'?_secondsLeft:0}s',style:const TextStyle(color:_gold,fontWeight:FontWeight.w900,fontSize:27)),
    ]));
  Widget _saladPizza()=>Padding(padding:const EdgeInsets.fromLTRB(4,0,4,7),child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
    _foodBadge('🥗','Salad'),_foodBadge('🍕','Pizza')
  ]));
  Widget _foodBadge(String emoji,String label)=>Column(children:[
    Container(width:56,height:48,decoration:BoxDecoration(color:const Color(0xFFFFF3D6),shape:BoxShape.circle,border:Border.all(color:_gold,width:2)),child:Center(child:Text(emoji,style:const TextStyle(fontSize:30)))),
    Container(width:74,padding:const EdgeInsets.symmetric(vertical:3),decoration:BoxDecoration(color:_pink,borderRadius:BorderRadius.circular(5)),child:Text(label,textAlign:TextAlign.center,style:const TextStyle(color:_dark,fontWeight:FontWeight.w900,fontSize:13)))
  ]);
  Widget _amountPanel()=>Container(padding:const EdgeInsets.fromLTRB(10,9,10,10),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFFFFD77B),Color(0xFFB9F4E5)]),borderRadius:BorderRadius.circular(17),border:Border.all(color:_gold,width:2)),
    child:Column(children:[
      const Row(mainAxisAlignment:MainAxisAlignment.center,children:[_StepDot('1'),SizedBox(width:5),Text('Select Amount',style:TextStyle(color:_dark,fontWeight:FontWeight.w900,fontSize:16)),SizedBox(width:18),_StepDot('2'),SizedBox(width:5),Text('Select Food',style:TextStyle(color:_dark,fontWeight:FontWeight.w900,fontSize:16))]),
      const SizedBox(height:8),Row(children:_amounts.map((v){
        final active=_betAmount==v;final label=v==10000?'10K':v==50000?'50K':v==100000?'100K':'500K';
        return Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:GestureDetector(onTap:_status=='betting'&&_secondsLeft>0&&!_busy?()=>setState(()=>_betAmount=v):null,
          child:Container(height:76,decoration:BoxDecoration(color:active?const Color(0xFF36B8F2):const Color(0xFFFFF8F0),borderRadius:BorderRadius.circular(9),border:Border.all(color:active?const Color(0xFF0879D8):const Color(0xFF514337),width:2),boxShadow:active?[const BoxShadow(color:Colors.black26,blurRadius:4)]:null),
            child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(Icons.monetization_on,color:_gold,size:31),Text(label,style:const TextStyle(color:Color(0xFFB47700),fontWeight:FontWeight.w900,fontSize:16))])))));
      }).toList()),
    ]));
  Widget _todayReward()=>Container(margin:const EdgeInsets.only(top:8),padding:const EdgeInsets.symmetric(horizontal:14,vertical:10),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFFFFB078),Color(0xFF9670C8)]),borderRadius:BorderRadius.circular(30),border:Border.all(color:Colors.white24)),
    child:Row(children:[const Expanded(child:Text("Today's Reward",style:TextStyle(color:_dark,fontWeight:FontWeight.w900,fontSize:17))),const Icon(Icons.monetization_on,color:_gold,size:30),const SizedBox(width:8),Text('$_todayProfit',style:const TextStyle(color:_dark,fontWeight:FontWeight.w900,fontSize:18)),const SizedBox(width:25)]));
  Widget _resultStrip()=>Container(margin:const EdgeInsets.only(top:7),padding:const EdgeInsets.symmetric(horizontal:8,vertical:8),color:const Color(0xFF34343B),child:Row(children:[
    const Text('Result',style:TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:15)),const SizedBox(width:7),
    Expanded(child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:List.generate(8,(i){
      final item=i<_winnerHistory.length?_winnerHistory[i]:null;
      return Container(width:34,height:34,decoration:BoxDecoration(color:Colors.white,shape:BoxShape.circle,border:Border.all(color:_gold,width:2)),child:Center(child:Text(item?['emoji']??'?',style:const TextStyle(fontSize:20))));
    })))
  ]));
  Widget _rewardRank()=>Container(padding:const EdgeInsets.all(9),color:const Color(0xFF34343B),child:Column(children:[
    const Text("Today's Reward Rank",style:TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:16)),
    if(_topPlayers.isEmpty)const Padding(padding:EdgeInsets.all(8),child:Text('Waiting for players',style:TextStyle(color:Colors.white70)))
    else ..._topPlayers.map((p)=>Padding(padding:const EdgeInsets.symmetric(vertical:3),child:Row(children:[
      const CircleAvatar(radius:17,backgroundColor:_gold,child:Icon(Icons.person,color:_dark)),
      const SizedBox(width:8),Expanded(child:Text('${p['name']}  ID ${p['public_id']}',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold))),
      const Icon(Icons.monetization_on,color:_gold,size:19),Text('${p['payout']}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900))
    ])))
  ]));
  Widget _roundWinnersPanel()=>Container(margin:const EdgeInsets.only(top:8),padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:_mint,borderRadius:BorderRadius.circular(12)),child:Column(children:[
    const Text('THIS ROUND WINNERS & PAYOUTS',style:TextStyle(fontWeight:FontWeight.w900)),
    ..._roundWinners.map((p)=>Text('${p['name']} • ID ${p['public_id']}  +${p['payout']}'))
  ]));
  Widget _myBetPanel()=>Padding(padding:const EdgeInsets.all(8),child:Text('YOUR BETS: $_myBetCount • Total: $_myTotalBet • Payout: $_myTotalPayout',textAlign:TextAlign.center,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold)));
  void _showInfo()=>showDialog<void>(context:context,builder:(c)=>AlertDialog(title:const Text('Greedy Game'),content:const Text('Choose an amount and tap any food circle. Multiple bets are allowed during the shared round. Supabase handles the shared round and payouts.'),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('OK'))]));
}

class _StepDot extends StatelessWidget{
  final String text;const _StepDot(this.text);
  @override Widget build(BuildContext context)=>Container(width:23,height:23,decoration:const BoxDecoration(color:Color(0xFFFFC928),shape:BoxShape.circle),child:Center(child:Text(text,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900))));
}

class _ReferenceWheelPainter extends CustomPainter{
  @override void paint(Canvas canvas,Size size){
    final c=Offset(size.width/2,size.height/2);final r=size.width*.355;
    final line=Paint()..color=const Color(0xFFFFA52E)..strokeWidth=7..strokeCap=StrokeCap.round;
    for(var i=0;i<8;i++){final a=-math.pi/2+2*math.pi*i/8;canvas.drawLine(c,Offset(c.dx+math.cos(a)*r,c.dy+math.sin(a)*r),line);}
    final ring=Paint()..color=const Color(0xFFFFD85A)..style=PaintingStyle.stroke..strokeWidth=5;
    canvas.drawCircle(c,size.width*.19,ring);
    final dots=Paint()..color=const Color(0xFF51423A);
    for(var i=0;i<90;i++){final a=i*math.pi*2/90;final rr=size.width*.25;canvas.drawCircle(Offset(c.dx+math.cos(a)*rr,c.dy+math.sin(a)*rr),1.5,dots);}
  }
  @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false;
}
