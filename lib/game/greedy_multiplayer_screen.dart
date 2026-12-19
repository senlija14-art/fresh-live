import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GreedyMultiplayerScreen extends StatefulWidget {
  final String roomId;
  const GreedyMultiplayerScreen({super.key, required this.roomId});
  @override
  State<GreedyMultiplayerScreen> createState() => _GreedyMultiplayerScreenState();
}

class _GreedyMultiplayerScreenState extends State<GreedyMultiplayerScreen> with SingleTickerProviderStateMixin {
  final db = Supabase.instance.client;
  static const deep = Color(0xFF004D24);
  static const green = Color(0xFF078B38);
  static const gold = Color(0xFFFFD52A);
  static const red = Color(0xFFE51D35);
  static const foods = <Map<String,dynamic>>[
    {'key':'coffee','name':'Hot Dog','emoji':'🌭','multiplier':10},
    {'key':'salad','name':'Kebab Skewers','emoji':'🍢','multiplier':15},
    {'key':'burger','name':'Chicken Drumstick','emoji':'🍗','multiplier':25},
    {'key':'sushi','name':'Steak','emoji':'🥩','multiplier':45},
    {'key':'chicken','name':'Carrot','emoji':'🥕','multiplier':5},
    {'key':'cake','name':'Corn','emoji':'🌽','multiplier':5},
    {'key':'donut','name':'Leafy Vegetable','emoji':'🥬','multiplier':5},
    {'key':'pizza','name':'Tomato','emoji':'🍅','multiplier':5},
  ];
  static const amounts = [1000,5000,10000,50000];
  Map<String,dynamic>? room;
  RealtimeChannel? channel;
  Timer? ticker;
  late final AnimationController spin;
  Animation<double>? spinAnimation;
  double rotation = 0;
  int spinRound = -1;
  int resultAnimatedRound = -1;
  int selectedAmount = 1000;
  int coins = 0;
  int seconds = 0;
  int rewardTotal = 0;
  bool loading = true;
  bool busy = false;
  bool finishing = false;
  bool soundOn = true;
  String? selectedFood;
  String? errorText;
  Map<String,int> betTotals = {};
  List<Map<String,dynamic>> winners = [];
  List<Map<String,dynamic>> winnerHistory = [];
  List<Map<String,dynamic>> ranking = [];
  String? get uid => db.auth.currentUser?.id;
  int get round => (room?['round_no'] as num?)?.toInt() ?? 0;
  String get status => room?['status']?.toString() ?? 'waiting';
  String? get result => room?['result_key']?.toString();

  @override
  void initState() {
    super.initState();
    spin = AnimationController(vsync:this,duration:const Duration(seconds:2));
    spin.addListener(() {
      final value = spinAnimation?.value;
      if (value != null) rotation = value;
    });
    initialize();
  }

  String cleanError(Object e) => e.toString().replaceFirst('Exception: ','').split(', code:').first;
  Map<String,dynamic> food(String key) => foods.firstWhere((f)=>f['key']==key,orElse:()=>foods.last);

  Future<void> initialize() async {
    if (uid == null) {
      if (mounted) setState(() { loading=false; errorText='Please log in to play.'; });
      return;
    }
    try {
      final r = await db.rpc('greedy_join',params:{'p_room_id':widget.roomId});
      room = Map<String,dynamic>.from(r as Map);
      await refreshData();
      subscribe();
      startTicker();
      await startRoundIfNeeded();
    } catch(e) { errorText=cleanError(e); }
    if (mounted) setState(()=>loading=false);
  }

  Future<void> refreshData() async {
    if (uid == null) return;
    final rr = await db.from('greedy_game_rooms').select().eq('room_id',widget.roomId).single();
    room = Map<String,dynamic>.from(rr);
    final profile = await db.from('profiles').select('coin_balance').eq('user_id',uid!).maybeSingle();
    coins = (profile?['coin_balance'] as num?)?.toInt() ?? 0;
    betTotals = {};
    winners = [];
    final raw = await db.from('greedy_game_bets').select('user_id,option_key,coin_amount,payout').eq('room_id',widget.roomId).eq('round_no',round);
    final bets = (raw as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
    final betByUser=<String,int>{};
    final payoutByUser=<String,int>{};
    final foodsByUser=<String,Set<String>>{};
    for(final b in bets) {
      final key=b['option_key'].toString();
      final id=b['user_id'].toString();
      final amount=(b['coin_amount'] as num).toInt();
      final payout=(b['payout'] as num?)?.toInt() ?? 0;
      betTotals[key]=(betTotals[key] ?? 0)+amount;
      betByUser[id]=(betByUser[id] ?? 0)+amount;
      payoutByUser[id]=(payoutByUser[id] ?? 0)+payout;
      (foodsByUser[id] ??= <String>{}).add(key);
    }
    final ids=betByUser.keys.toList();
    final profiles=<String,Map<String,dynamic>>{};
    final publicIds=<String,String>{};
    if(ids.isNotEmpty) {
      final ps=await db.from('profiles').select('user_id,display_name,photo_url').inFilter('user_id',ids);
      final us=await db.from('user_public_ids').select('user_id,public_id').inFilter('user_id',ids);
      for(final x in ps as List){final m=Map<String,dynamic>.from(x as Map);profiles[m['user_id'].toString()]=m;}
      for(final x in us as List){final m=Map<String,dynamic>.from(x as Map);publicIds[m['user_id'].toString()]=m['public_id'].toString();}
      if(status=='result') {
        for(final id in ids) {
          final paid=payoutByUser[id] ?? 0;
          if(paid<=0) continue;
          final p=profiles[id] ?? {};
          winners.add({'name':p['display_name'] ?? 'Fresh Live User','photo':p['photo_url'] ?? '', 'id':publicIds[id] ?? 'N/A','food':(foodsByUser[id] ?? {}).map((k)=>food(k)['name']).join(', '),'bet':betByUser[id] ?? 0,'payout':paid});
        }
        winners.sort((a,b)=>(b['payout'] as int).compareTo(a['payout'] as int));
      }
    }
    final now=DateTime.now();
    final midnight=DateTime(now.year,now.month,now.day).toUtc().toIso8601String();
    final dailyRaw=await db.from('greedy_game_bets').select('user_id,coin_amount,payout').gte('created_at',midnight);
    final daily=<String,Map<String,int>>{};
    for(final x in dailyRaw as List){final b=Map<String,dynamic>.from(x as Map);final id=b['user_id'].toString();final v=daily.putIfAbsent(id,()=>{'bet':0,'payout':0});v['bet']=v['bet']!+(b['coin_amount'] as num).toInt();v['payout']=v['payout']!+(b['payout'] as num).toInt();}
    rewardTotal=daily.values.fold(0,(s,v)=>s+v['payout']!);
    ranking=[];
    final rankIds=daily.keys.toList();
    if(rankIds.isNotEmpty){
      final ps=await db.from('profiles').select('user_id,display_name,photo_url').inFilter('user_id',rankIds);
      final us=await db.from('user_public_ids').select('user_id,public_id').inFilter('user_id',rankIds);
      final pm=<String,Map<String,dynamic>>{};final im=<String,String>{};
      for(final x in ps as List){final m=Map<String,dynamic>.from(x as Map);pm[m['user_id'].toString()]=m;}
      for(final x in us as List){final m=Map<String,dynamic>.from(x as Map);im[m['user_id'].toString()]=m['public_id'].toString();}
      ranking=rankIds.map((id){final p=pm[id] ?? {};return {'name':p['display_name'] ?? 'Fresh Live User','photo':p['photo_url'] ?? '','id':im[id] ?? 'N/A','profit':daily[id]!['payout']!-daily[id]!['bet']!};}).toList()..sort((a,b)=>(b['profit'] as int).compareTo(a['profit'] as int));
      if(ranking.length>10) ranking=ranking.take(10).toList();
    }
    final historyRaw=await db.from('greedy_game_bets').select('user_id,round_no,option_key,coin_amount,payout,created_at').eq('room_id',widget.roomId).gt('payout',0).order('created_at',ascending:false).limit(40);
    winnerHistory=[];
    final hids=(historyRaw as List).map((x)=>(x as Map)['user_id'].toString()).toSet().toList();
    if(hids.isNotEmpty){
      final ps=await db.from('profiles').select('user_id,display_name,photo_url').inFilter('user_id',hids);
      final us=await db.from('user_public_ids').select('user_id,public_id').inFilter('user_id',hids);
      final pm=<String,Map<String,dynamic>>{};final im=<String,String>{};
      for(final x in ps as List){final m=Map<String,dynamic>.from(x as Map);pm[m['user_id'].toString()]=m;}
      for(final x in us as List){final m=Map<String,dynamic>.from(x as Map);im[m['user_id'].toString()]=m['public_id'].toString();}
      for(final x in historyRaw){final b=Map<String,dynamic>.from(x as Map);final id=b['user_id'].toString();final p=pm[id] ?? {};final f=food(b['option_key'].toString());winnerHistory.add({'name':p['display_name'] ?? 'Fresh Live User','photo':p['photo_url'] ?? '','id':im[id] ?? 'N/A','emoji':f['emoji'],'food':f['name'],'round':b['round_no'],'bet':b['coin_amount'],'payout':b['payout']});}
    }
    updateSeconds();
    if(status=='betting') startSpin();
    if(status=='result' && result!=null) stopOnWinner(result!);
  }

  void subscribe(){
    channel=db.channel('greedy-${widget.roomId}')
      ..onPostgresChanges(event:PostgresChangeEvent.all,schema:'public',table:'greedy_game_rooms',filter:PostgresChangeFilter(type:PostgresChangeFilterType.eq,column:'room_id',value:widget.roomId),callback:(_)=>refreshRealtime())
      ..onPostgresChanges(event:PostgresChangeEvent.all,schema:'public',table:'greedy_game_bets',filter:PostgresChangeFilter(type:PostgresChangeFilterType.eq,column:'room_id',value:widget.roomId),callback:(_)=>refreshRealtime())
      ..subscribe();
  }
  Future<void> refreshRealtime() async {try{await refreshData();if(mounted)setState((){});}catch(_){}}
  void startTicker(){ticker?.cancel();ticker=Timer.periodic(const Duration(seconds:1),(_)async{if(!mounted)return;updateSeconds();setState((){});if(status=='betting'&&seconds<=0&&!finishing)await finishRound();if(status!='betting')await startRoundIfNeeded();});}
  void updateSeconds(){final d=DateTime.tryParse(room?['bet_deadline']?.toString() ?? '');seconds=status=='betting'&&d!=null?d.difference(DateTime.now()).inSeconds.clamp(0,20).toInt():0;}
  Future<void> startRoundIfNeeded() async {if(uid==null||status=='betting')return;try{await db.rpc('greedy_start_round',params:{'p_room_id':widget.roomId});await refreshData();if(mounted)setState((){});}catch(_){}}
  Future<void> finishRound() async {if(finishing||status!='betting')return;finishing=true;try{await db.rpc('greedy_finish_round',params:{'p_room_id':widget.roomId});await refreshData();if(mounted)setState((){});}catch(_){}finally{finishing=false;}}
  Future<void> placeBet(String key) async {if(busy||status!='betting'||seconds<=0)return;if(selectedAmount>coins){setState(()=>errorText='Not enough coins.');return;}setState(()=>busy=true);if(soundOn)unawaited(SystemSound.play(SystemSoundType.click));try{await db.rpc('greedy_place_bet',params:{'p_room_id':widget.roomId,'p_option_key':key,'p_coin_amount':selectedAmount});selectedFood=key;await refreshData();}catch(e){errorText=cleanError(e);}finally{if(mounted)setState(()=>busy=false);}}

  void startSpin(){if(spinRound==round&&spin.isAnimating)return;spinRound=round;spin.stop();spinAnimation=Tween<double>(begin:rotation,end:rotation+math.pi*2).animate(CurvedAnimation(parent:spin,curve:Curves.linear));spin.repeat();}
  void stopOnWinner(String key){if(resultAnimatedRound==round)return;final i=foods.indexWhere((f)=>f['key']==key);if(i<0)return;resultAnimatedRound=round;final start=rotation;spin.stop();spin.duration=const Duration(milliseconds:3200);spinAnimation=Tween<double>(begin:start,end:start+math.pi*12+i*math.pi/4).animate(CurvedAnimation(parent:spin,curve:Curves.easeOutCubic));spin.forward(from:0);}
  @override
  void dispose(){ticker?.cancel();spin.dispose();if(channel!=null)db.removeChannel(channel!);super.dispose();}

  @override
  Widget build(BuildContext context){
    return Scaffold(backgroundColor:deep,body:loading?const Center(child:CircularProgressIndicator(color:gold)):errorText!=null&&room==null?Center(child:Text(errorText!,style:const TextStyle(color:Colors.white))):SafeArea(child:Stack(children:[
      const Positioned.fill(child:DecoratedBox(decoration:BoxDecoration(gradient:RadialGradient(center:Alignment(0,-0.15),radius:1.15,colors:[Color(0xFF45FF16),Color(0xFF009A38),Color(0xFF004A22)])))),
      Positioned.fill(child:IgnorePointer(child:CustomPaint(painter:LeafPainter()))),
      Column(children:[topBar(),Expanded(child:LayoutBuilder(builder:(context,c){final compact=c.maxHeight<760;return SingleChildScrollView(padding:const EdgeInsets.fromLTRB(12,2,12,18),child:Column(children:[
        Text('Greedy',style:TextStyle(color:gold,fontSize:compact?34:40,fontWeight:FontWeight.w900,shadows:const [Shadow(color:Colors.black87,blurRadius:8,offset:Offset(2,3))])),
        const Text('GAME',style:TextStyle(color:Colors.white,fontSize:22,height:0.8,fontWeight:FontWeight.w900)),
        Text('ROUND $round  •  ${widget.roomId}',style:const TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.w800)),
        Text(status=='betting'?'$seconds seconds':status=='result'?'WINNER: ${food(result??'')['name']}':'NEXT ROUND',style:const TextStyle(color:Color(0xFFFF3049),fontSize:17,fontWeight:FontWeight.w900)),
        wheel(c.maxWidth,compact),
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[foodLabel('🥗','Salad'),foodLabel('🍕','Pizza')]),
        const SizedBox(height:7),wagerPanel(),const SizedBox(height:7),rewardBar(),const SizedBox(height:5),resultStrip(),const SizedBox(height:5),rankBar(),const SizedBox(height:7),winnersPanel(),
        if(errorText!=null)Padding(padding:const EdgeInsets.all(8),child:Text(errorText!,style:const TextStyle(color:Colors.yellow,fontWeight:FontWeight.bold)))
      ]));}))])
    ])));
  }

  Widget topBar()=>Container(color:const Color(0xFF087C38),padding:const EdgeInsets.symmetric(horizontal:5,vertical:2),child:Row(children:[
    topIcon(Icons.power_settings_new,()=>Navigator.maybePop(context)),topIcon(soundOn?Icons.music_note:Icons.music_off,()=>setState(()=>soundOn=!soundOn)),
    Expanded(child:Container(height:42,decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(24),border:Border.all(color:gold,width:2)),child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[const Icon(Icons.monetization_on,color:gold),const SizedBox(width:5),Text('$coins',style:const TextStyle(color:Colors.black,fontSize:21,fontWeight:FontWeight.w900))]))),
    topIcon(Icons.person,showProfile),topIcon(Icons.emoji_events,showRank),topIcon(Icons.help_outline,showHelp)
  ]));
  Widget topIcon(IconData icon,VoidCallback tap)=>IconButton(onPressed:tap,color:Colors.white,icon:Icon(icon,size:26));

  Widget wheel(double width,bool compact){
    final size=math.min(width,compact?360.0:390.0);
    final node=size*0.25;
    final hub=size*0.35;
    final radius=size*0.36;
    final c=size/2;
    return Center(
      child:SizedBox(
        width:size,
        height:size,
        child:Stack(
          clipBehavior:Clip.none,
          children:[
            Positioned.fill(child:CustomPaint(painter:WheelPainter())),
            for(int i=0;i<foods.length;i++)
              Positioned(
                left:c+math.cos(-math.pi/2+i*math.pi/4)*radius-node/2,
                top:c+math.sin(-math.pi/2+i*math.pi/4)*radius-node/2,
                width:node,
                height:node,
                child:GestureDetector(
                  behavior:HitTestBehavior.opaque,
                  onTap:()=>placeBet(foods[i]['key']),
                  child:foodNode(foods[i],result==foods[i]['key'],node),
                ),
              ),
            Positioned(
              left:c-hub/2,
              top:c-hub/2,
              width:hub,
              height:hub,
              child:centerHub(),
            ),
            Positioned.fill(
              child:AnimatedBuilder(
                animation:spin,
                builder:(context,child)=>Transform.rotate(
                  angle:spinAnimation?.value??rotation,
                  child:Align(alignment:Alignment.topCenter,child:child),
                ),
                child:const Icon(Icons.navigation,color:Color(0xFFFF173F),size:29),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget foodNode(Map<String,dynamic> f,bool won,double nodeSize){
    return Container(
      clipBehavior:Clip.antiAlias,
      padding:const EdgeInsets.all(3),
      decoration:BoxDecoration(
        color:Colors.white,
        shape:BoxShape.circle,
        border:Border.all(
          color:won?const Color(0xFFFF243E):const Color(0xFFB6A36B),
          width:won?4:3,
        ),
        boxShadow:[
          BoxShadow(
            color:won?Colors.redAccent:Colors.black38,
            blurRadius:won?12:4,
            spreadRadius:won?1:0,
          ),
        ],
      ),
      child:Column(
        children:[
          Expanded(
            flex:7,
            child:Center(
              child:FittedBox(
                fit:BoxFit.scaleDown,
                child:Text(
                  f['emoji'].toString(),
                  style:TextStyle(fontSize:nodeSize*0.43),
                ),
              ),
            ),
          ),
          SizedBox(
            width:double.infinity,
            height:nodeSize*0.30,
            child:DecoratedBox(
              decoration:const BoxDecoration(color:Color(0xFFDDF8E5)),
              child:Center(
                child:FittedBox(
                  fit:BoxFit.scaleDown,
                  child:Text(
                    '${f['multiplier']}x',
                    style:TextStyle(
                      color:Colors.black,
                      fontSize:nodeSize*0.235,
                      fontWeight:FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  Widget centerHub()=>Container(decoration:BoxDecoration(shape:BoxShape.circle,gradient:const RadialGradient(colors:[Color(0xFFFF7541),Color(0xFFD91B26)]),border:Border.all(color:gold,width:7),boxShadow:const [BoxShadow(color:Colors.black45,blurRadius:9)]),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text('Round:$round',style:const TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.w900)),const Text('Select Time',style:TextStyle(color:gold,fontSize:13,fontWeight:FontWeight.w900)),Text(status=='betting'?'${seconds}s':status=='result'?'WIN':'NEXT',style:const TextStyle(color:gold,fontSize:27,fontWeight:FontWeight.w900))]));
  Widget foodLabel(String e,String t)=>Column(children:[Text(e,style:const TextStyle(fontSize:28)),Container(padding:const EdgeInsets.symmetric(horizontal:18,vertical:3),decoration:BoxDecoration(color:const Color(0xFFFFEBA5),borderRadius:BorderRadius.circular(8),border:Border.all(color:const Color(0xFF8A3D20),width:2)),child:Text(t,style:const TextStyle(color:Colors.black,fontWeight:FontWeight.w900)))]);
  Widget wagerPanel() {
    return Container(
      padding: const EdgeInsets.fromLTRB(9,9,9,10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors:[Color(0xFFFFF4B0),Color(0xFFB7FFF1)]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color:const Color(0xFF73421B),width:3),
      ),
      child: Column(children:[
        const Text('①  Select Amount                 ②  Select Food',style:TextStyle(color:Colors.black,fontWeight:FontWeight.w900,fontSize:14)),
        const SizedBox(height:7),
        Row(children: amounts.map((a) {
          final active = selectedAmount == a;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal:3),
              child: GestureDetector(
                onTap: status == 'betting' && seconds > 0 ? () => setState(() => selectedAmount = a) : null,
                child: Container(
                  height:76,
                  decoration: BoxDecoration(
                    color: active ? const Color(0xFF08BDEB) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color:active ? const Color(0xFF50FF38) : const Color(0xFF5B341E),width:active ? 4 : 2),
                    boxShadow: active ? [const BoxShadow(color:Color(0xFF50FF38),blurRadius:8)] : null,
                  ),
                  child: Column(mainAxisAlignment:MainAxisAlignment.center,children:[
                    const Icon(Icons.monetization_on,color:gold,size:31),
                    Text('${a~/1000}K',style:const TextStyle(color:Colors.black,fontWeight:FontWeight.w900,fontSize:20)),
                  ]),
                ),
              ),
            ),
          );
        }).toList()),
      ]),
    );
  }

  Widget rewardBar()=>Container(width:double.infinity,padding:const EdgeInsets.symmetric(horizontal:14,vertical:10),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFFFFB76E),Color(0xFFE45CA9),Color(0xFF8A70FF)]),borderRadius:BorderRadius.circular(28),border:Border.all(color:Colors.black,width:3)),child:Row(children:[const Expanded(child:Text("Today's Reward",style:TextStyle(color:Colors.black,fontWeight:FontWeight.w900,fontSize:17))),const Icon(Icons.monetization_on,color:gold,size:31),const SizedBox(width:7),Text('$rewardTotal',style:const TextStyle(color:Colors.black,fontWeight:FontWeight.w900,fontSize:20))]));
  Widget resultStrip() {
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(color:const Color(0xFF00602C),borderRadius:BorderRadius.circular(12),border:Border.all(color:Colors.black,width:2)),
      child: Row(children:[
        const Text('Result',style:TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:14)),
        const SizedBox(width:5),
        Expanded(child:SingleChildScrollView(
          scrollDirection:Axis.horizontal,
          child:Row(children:winnerHistory.take(8).toList().reversed.map((h) => Padding(
            padding:const EdgeInsets.symmetric(horizontal:3),
            child:CircleAvatar(radius:22,backgroundColor:Colors.white,child:Text(h['emoji'],style:const TextStyle(fontSize:22))),
          )).toList()),
        )),
      ]),
    );
  }

  Widget rankBar() {
    return Container(
      padding:const EdgeInsets.all(9),
      decoration:BoxDecoration(color:const Color(0xFF00602C),borderRadius:BorderRadius.circular(12),border:Border.all(color:Colors.black,width:2)),
      child:Row(children:[
        const Expanded(child:Text("Today's Reward Rank",style:TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:14))),
        if(ranking.isNotEmpty) CircleAvatar(radius:20,backgroundImage:(ranking.first['photo'] as String).isNotEmpty?NetworkImage(ranking.first['photo']):null,child:(ranking.first['photo'] as String).isEmpty?const Icon(Icons.person):null),
        const SizedBox(width:7),
        Text(ranking.isEmpty?'0':'${ranking.first['profit']}',style:const TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.w900)),
      ]),
    );
  }

  Widget winnersPanel() {
    return Container(
      width:double.infinity,
      padding:const EdgeInsets.all(10),
      decoration:BoxDecoration(color:const Color(0xFF004A24),borderRadius:BorderRadius.circular(12),border:Border.all(color:gold,width:2)),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('WINNERS',style:TextStyle(color:gold,fontWeight:FontWeight.w900,fontSize:16)),
        if(winners.isEmpty) const Text('Winner details appear after a winning round.',style:TextStyle(color:Colors.white)),
        ...winners.map((w) => Padding(
          padding:const EdgeInsets.symmetric(vertical:4),
          child:Row(children:[
            CircleAvatar(radius:18,backgroundImage:(w['photo'] as String).isNotEmpty?NetworkImage(w['photo']):null,child:(w['photo'] as String).isEmpty?const Icon(Icons.person):null),
            const SizedBox(width:8),
            Expanded(child:Text('${w['name']} • ID ${w['id']} • ${w['food']} • Bet ${w['bet']}',style:const TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.w700))),
            Text('+${w['payout']}',style:const TextStyle(color:Color(0xFF7DFF25),fontWeight:FontWeight.w900)),
          ]),
        )),
      ]),
    );
  }

  void showProfile()=>showDialog(context:context,builder:(c)=>AlertDialog(title:const Text('My Profile'),content:Text('Coins: $coins'),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('CLOSE'))]));
  void showRank()=>showDialog(context:context,builder:(c)=>AlertDialog(title:const Text("Today's Reward Rank"),content:SizedBox(width:double.maxFinite,child:ListView(shrinkWrap:true,children:ranking.asMap().entries.map((e)=>ListTile(leading:CircleAvatar(child:Text('${e.key+1}')),title:Text(e.value['name']),subtitle:Text('ID ${e.value['id']}'),trailing:Text('${e.value['profit']}'))).toList())),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('CLOSE'))]));
  void showHelp()=>showDialog(context:context,builder:(c)=>AlertDialog(title:const Text('Greedy Game Rules'),content:const Text('Select a wager amount, then tap any food before the timer ends. Multiple bets are allowed. The server selects the winning food and pays every player who bet on it.'),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('OK'))]));
}

class WheelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas,Size size){final c=Offset(size.width/2,size.height/2);final p=Paint()..color=const Color(0xFFFFC928)..strokeWidth=8..strokeCap=StrokeCap.round;final r=size.width*.34;for(int i=0;i<8;i++){final a=-math.pi/2+i*math.pi/4;canvas.drawLine(c,Offset(c.dx+math.cos(a)*r,c.dy+math.sin(a)*r),p);}final ring=Paint()..color=const Color(0xFFFFE23D)..style=PaintingStyle.stroke..strokeWidth=7;canvas.drawCircle(c,size.width*.205,ring);}
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate)=>false;
}

class LeafPainter extends CustomPainter {
  @override
  void paint(Canvas canvas,Size size){final leaf=Paint()..color=const Color(0xFF78FF30).withOpacity(.24);for(int i=0;i<10;i++){final y=size.height*(.13+i*.08);final x=i.isEven?12.0:size.width-12.0;canvas.save();canvas.translate(x,y);canvas.rotate(i.isEven?-.55:.55);canvas.drawOval(Rect.fromCenter(center:Offset.zero,width:22,height:56),leaf);canvas.drawLine(const Offset(0,-24),const Offset(0,24),Paint()..color=const Color(0xFFB7FF72).withOpacity(.4)..strokeWidth=2);canvas.restore();}}
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate)=>false;
}
