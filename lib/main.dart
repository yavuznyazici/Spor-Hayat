import 'dart:async';
import 'dart:convert';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:vibration/vibration.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try { await initializeDateFormatting('tr_TR', null); } catch (_) {}
  runApp(const SporHayatApp());
}

const green = Color(0xFF168447);
const darkGreen = Color(0xFF0D5C32);

class SporHayatApp extends StatefulWidget {
  const SporHayatApp({super.key});
  @override
  State<SporHayatApp> createState() => _SporHayatAppState();
}

class _SporHayatAppState extends State<SporHayatApp> {
  bool dark = false;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Spor Hayat',
    debugShowCheckedModeBanner: false,
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: green), useMaterial3: true, scaffoldBackgroundColor: const Color(0xFFF5F8F5)),
    darkTheme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: green, brightness: Brightness.dark), useMaterial3: true),
    home: HomeShell(onTheme: (v) => setState(() => dark = v), dark: dark),
  );
}

class Workout {
  final DateTime date;
  final String type;
  final int minutes;
  final String effort;
  final String pain;
  final String energy;
  final String note;
  Workout(this.date, this.type, this.minutes, this.effort, this.pain, this.energy, this.note);
  Map<String, dynamic> toJson() => {'date': date.toIso8601String(), 'type': type, 'minutes': minutes, 'effort': effort, 'pain': pain, 'energy': energy, 'note': note};
  factory Workout.fromJson(Map<String, dynamic> j) => Workout(DateTime.parse(j['date']), j['type'], j['minutes'] ?? 0, j['effort'] ?? 'Normal', j['pain'] ?? 'Hayır', j['energy'] ?? 'Orta', j['note'] ?? '');
}

class LocalStore {
  static const _profile = 'profile_v1', _records = 'records_v1', _weights = 'weights_v1', _settings = 'settings_v1';
  static Future<Map<String, dynamic>> profile() async {
    final p = await SharedPreferences.getInstance();
    return jsonDecode(p.getString(_profile) ?? '{}') as Map<String, dynamic>;
  }
  static Future<void> saveProfile(Map<String, dynamic> v) async => (await SharedPreferences.getInstance()).setString(_profile, jsonEncode(v));
  static Future<List<Workout>> records() async {
    final p = await SharedPreferences.getInstance();
    return (jsonDecode(p.getString(_records) ?? '[]') as List).map((e) => Workout.fromJson(e)).toList();
  }
  static Future<void> saveRecords(List<Workout> v) async => (await SharedPreferences.getInstance()).setString(_records, jsonEncode(v.map((e) => e.toJson()).toList()));
  static Future<List<Map<String, dynamic>>> weights() async {
    final p = await SharedPreferences.getInstance();
    return (jsonDecode(p.getString(_weights) ?? '[]') as List).cast<Map<String, dynamic>>();
  }
  static Future<void> saveWeights(List<Map<String, dynamic>> v) async => (await SharedPreferences.getInstance()).setString(_weights, jsonEncode(v));
  static Future<Map<String, dynamic>> settings() async {
    final p = await SharedPreferences.getInstance();
    return jsonDecode(p.getString(_settings) ?? '{"reminders":true,"hour":19,"minute":0,"sound":true,"vibration":true}') as Map<String, dynamic>;
  }
  static Future<void> saveSettings(Map<String, dynamic> v) async => (await SharedPreferences.getInstance()).setString(_settings, jsonEncode(v));
}

class ReminderService {
  static final plugin = FlutterLocalNotificationsPlugin();
  static Future<void> init() async {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await plugin.initialize(const InitializationSettings(android: android));
  }
  static Future<void> schedule(int hour, int minute, String body) async {
    await plugin.zonedSchedule(1900, 'Spor Hayat', body,
      _next(hour, minute),
      const NotificationDetails(android: AndroidNotificationDetails('daily_sport', 'Günlük hatırlatma', channelDescription: 'Spor Hayat günlük plan hatırlatması', importance: Importance.high, priority: Priority.high)),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time);
  }
  static tz.TZDateTime _next(int h, int m) {
    final now = tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);
    if (next.isBefore(now)) next = next.add(const Duration(days: 1));
    return next;
  }
}

class HomeShell extends StatefulWidget {
  final ValueChanged<bool> onTheme;
  final bool dark;
  const HomeShell({super.key, required this.onTheme, required this.dark});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;
  bool loading = true;
  Map<String, dynamic> profile = {'age': 34, 'height': 181.0, 'weight': 77.0, 'steps': 6000, 'goal': '30 dakika rahat koşu', 'start': '2026-12-15'};
  Map<String, dynamic> settings = {};
  List<Workout> records = [];
  List<Map<String, dynamic>> weights = [];
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      await ReminderService.init();
      profile = {...profile, ...await LocalStore.profile()};
      settings = await LocalStore.settings();
      records = await LocalStore.records();
      weights = await LocalStore.weights();
      if (settings['reminders'] == true) await ReminderService.schedule(settings['hour'] ?? 19, settings['minute'] ?? 0, 'Bugünkü planını görmek için Spor Hayat’ı aç.');
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }
  Future<void> save() async {
    await LocalStore.saveProfile(profile);
    await LocalStore.saveSettings(settings);
    await LocalStore.saveRecords(records);
    await LocalStore.saveWeights(weights);
    if (mounted) setState(() {});
  }
  DateTime get start => DateTime.tryParse(profile['start']?.toString() ?? '') ?? DateTime(2026, 12, 15);
  int get elapsed => DateTime.now().difference(DateTime(start.year, start.month, start.day)).inDays + 1;
  int get week => ((elapsed.clamp(1, 100000) - 1) ~/ 7) + 1;
  String get todayPlan {
    final last = records.isEmpty ? null : (records..sort((a,b)=>b.date.compareTo(a.date))).first;
    final gap = last == null ? 999 : DateTime.now().difference(last.date).inDays;
    if (records.any((r) => DateUtils.isSameDay(r.date, DateTime.now()))) return 'Antrenman tamamlandı';
    if (gap >= 7) return 'Hafif dönüş: 15–20 dk yürüyüş';
    if (last != null && (last.pain == 'Belirgin' || last.effort == 'Zor' || last.energy == 'Düşük')) return 'Toparlanma: dinlenme veya rahat yürüyüş';
    final day = DateTime.now().weekday;
    if (day == DateTime.tuesday || day == DateTime.thursday || day == DateTime.saturday) return _runPlan();
    if (day == DateTime.monday || day == DateTime.friday) return '20–30 dk rahat yürüyüş veya isteğe bağlı yüzme';
    return 'Dinlenme ve toparlanma';
  }
  String _runPlan() {
    final level = ((records.where((r)=>r.type=='Koşu').length) ~/ 3).clamp(0, 12);
    const plans = ['1 dk koşu + 2 dk yürüyüş × 8', '1,5 dk koşu + 2 dk yürüyüş × 8', '2 dk koşu + 2 dk yürüyüş × 7', '3 dk koşu + 2 dk yürüyüş × 6', '4 dk koşu + 2 dk yürüyüş × 5', '5 dk koşu + 2 dk yürüyüş × 4', '8 dk koşu + 2 dk yürüyüş × 3', '10 dk koşu + 2 dk yürüyüş × 3', '12 dk koşu + 2 dk yürüyüş × 2 + 6 dk koşu', '15 dk koşu + 2 dk yürüyüş × 2', '20 dk koşu + 3 dk yürüyüş + 10 dk koşu', '25 dk rahat koşu', '30 dk rahat koşu'];
    return plans[level];
  }
  String get reason {
    if (records.isEmpty) return 'Başlangıç seviyene uygun, kontrollü bir plan.';
    final last = records.reduce((a,b)=>a.date.isAfter(b.date)?a:b);
    final gap = DateTime.now().difference(last.date).inDays;
    if (gap >= 5) return 'Son antrenmanından bu yana $gap gün geçti. Güvenli dönüş için yoğunluğu artırmadım.';
    if (last.pain != 'Hayır') return 'Rahatsızlık bildirdiğin için yoğunluk artışını durdurdum.';
    if (last.effort == 'Zor' || last.energy == 'Düşük') return 'Son antrenmanın zor geçtiği için toparlanmaya öncelik verdim.';
    return 'Son kayıtlarını dikkate alarak kontrollü ilerleme öneriyorum.';
  }
  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final pages = [
      _dashboard(),
      CalendarPage(records: records, planFor: (_) => todayPlan),
      StatsPage(records: records, weights: weights),
      ProfilePage(profile: profile, weights: weights, onSave: save),
      SettingsPage(settings: settings, onSave: save, onTheme: widget.onTheme, dark: widget.dark, onExport: _export),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Spor Hayat', style: TextStyle(fontWeight: FontWeight.w800)), actions: [Padding(padding: const EdgeInsets.only(right: 14), child: Icon(Icons.eco, color: green))]),
      body: pages[tab],
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (v)=>setState(()=>tab=v), destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Bugün'),
        NavigationDestination(icon: Icon(Icons.calendar_month_outlined), label: 'Takvim'),
        NavigationDestination(icon: Icon(Icons.insights_outlined), label: 'İstatistik'),
        NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profil'),
        NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Ayarlar'),
      ]),
    );
  }
  Widget _dashboard() {
    final done = records.where((r)=>DateUtils.isSameDay(r.date, DateTime.now())).isNotEmpty;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text(DateFormat('EEEE, d MMMM y', 'tr_TR').format(DateTime.now()), style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 12),
      Card(color: darkGreen, child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('BUGÜNÜN PLANI', style: TextStyle(color: Colors.white70, letterSpacing: 1.2)),
        const SizedBox(height: 10),
        Text(todayPlan, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(reason, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 14),
        Row(children: [const Icon(Icons.flag, color: Colors.white70), const SizedBox(width: 8), Text('İlk yolculuk: ${elapsed.clamp(1,90)}/90 gün', style: const TextStyle(color: Colors.white))]),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: (elapsed.clamp(0,90))/90, minHeight: 8, backgroundColor: Colors.white24, color: Colors.lightGreenAccent),
      ]))),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: _metric('Kilo', '${profile['weight']} kg', Icons.monitor_weight_outlined)),
        const SizedBox(width: 10),
        Expanded(child: _metric('Adım', '${profile['steps']}', Icons.directions_walk)),
      ]),
      const SizedBox(height: 16),
      if (!done && !todayPlan.toLowerCase().contains('dinlenme')) ...[
        FilledButton.icon(onPressed: ()=>_startWorkout(alarm: false), icon: const Icon(Icons.play_arrow), label: const Text('Normal Başla'), style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54))),
        const SizedBox(height: 10),
        FilledButton.icon(onPressed: ()=>_startWorkout(alarm: true), icon: const Icon(Icons.alarm), label: const Text('Alarmla Başla'), style: FilledButton.styleFrom(backgroundColor: darkGreen, minimumSize: const Size.fromHeight(54))),
      ] else OutlinedButton.icon(onPressed: ()=>_showReview(), icon: const Icon(Icons.check_circle_outline), label: Text(done ? 'Antrenman kaydını görüntüle' : 'Bugün dinlenmeyi kaydet')),
      const SizedBox(height: 10),
      OutlinedButton.icon(onPressed: _showReadiness, icon: const Icon(Icons.favorite_border), label: const Text('Bugünkü hazırlık durumum')),
      const SizedBox(height: 12),
      Card(child: ListTile(leading: const Icon(Icons.lightbulb_outline, color: green), title: const Text('Yarın için önerim'), subtitle: Text('Toparlanma durumuna göre yeni plan oluşturulacak. ${reason}'))),
    ]);
  }
  Widget _metric(String label, String value, IconData icon) => Card(child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [Icon(icon, color: green), const SizedBox(width: 10), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(color: Colors.grey)), Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18))])])));
  void _startWorkout({required bool alarm}) {
    final p = todayPlan;
    final match = RegExp(r'(\d+(?:,\d+)?) dk koşu.*?(\d+) dk yürüyüş.*?× (\d+)').firstMatch(p);
    final run = match == null ? 60 : ((double.tryParse(match.group(1)!.replaceAll(',', '.')) ?? 1)*60).round();
    final walk = match == null ? 120 : int.parse(match.group(2)!)*60;
    final reps = match == null ? 8 : int.parse(match.group(3)!);
    Navigator.push(context, MaterialPageRoute(builder: (_) => IntervalPage(runSeconds: run, walkSeconds: walk, reps: reps, alarmMode: alarm, onComplete: (mins) async {
      if (!mounted) return;
      final record = Workout(DateTime.now(), 'Koşu', mins, 'Normal', 'Hayır', 'Orta', 'Zamanlayıcı ile tamamlandı');
      setState(()=>records.add(record));
      await save();
      if (mounted) _showReview();
    })));
  }
  Future<void> _showReview() async {
    String effort = 'Normal', pain = 'Hayır', energy = 'İyi', note = '';
    await showDialog(context: context, builder: (ctx)=>AlertDialog(title: const Text('Antrenman değerlendirmesi'), content: StatefulBuilder(builder: (ctx, setD)=>Column(mainAxisSize: MainAxisSize.min, children: [
      _choice('Antrenman nasıldı?', effort, ['Kolay','Normal','Zor'], (v)=>setD(()=>effort=v)),
      _choice('Ağrı / rahatsızlık?', pain, ['Hayır','Hafif','Belirgin'], (v)=>setD(()=>pain=v)),
      _choice('Enerji durumun?', energy, ['İyi','Orta','Düşük'], (v)=>setD(()=>energy=v)),
      TextField(decoration: const InputDecoration(labelText: 'Not (isteğe bağlı)'), onChanged: (v)=>note=v),
    ])), actions: [TextButton(onPressed: ()=>Navigator.pop(ctx), child: const Text('Daha sonra')), FilledButton(onPressed: () async {
      if (records.isNotEmpty) { final i=records.length-1; final r=records[i]; records[i]=Workout(r.date,r.type,r.minutes,effort,pain,energy,note); await save(); }
      if (ctx.mounted) Navigator.pop(ctx);
    }, child: const Text('Kaydet'))]));
  }
  Widget _choice(String title, String value, List<String> values, ValueChanged<String> onChanged) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Align(alignment: Alignment.centerLeft, child: Text(title)), DropdownButton<String>(isExpanded: true, value: value, items: values.map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(), onChanged:(v){if(v!=null)onChanged(v);})]);
  Future<void> _showReadiness() async {
    String energy='İyi', soreness='Yok', sleep='İyi';
    await showDialog(context: context, builder: (ctx)=>AlertDialog(title: const Text('Bugünkü hazırlık kontrolü'), content: StatefulBuilder(builder:(ctx,setD)=>Column(mainAxisSize:MainAxisSize.min,children:[
      _choice('Enerji',energy,['İyi','Orta','Düşük'],(v)=>setD(()=>energy=v)),
      _choice('Kas yorgunluğu',soreness,['Yok','Hafif','Belirgin'],(v)=>setD(()=>soreness=v)),
      _choice('Uyku',sleep,['İyi','Orta','Kötü'],(v)=>setD(()=>sleep=v)),
    ])), actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Kapat')),FilledButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Kaydet'))]));
  }
  Future<void> _export() async {
    final data = {'profile':profile,'settings':settings,'records':records.map((e)=>e.toJson()).toList(),'weights':weights};
    final s = const JsonEncoder.withIndent('  ').convert(data);
    await showDialog(context: context, builder:(ctx)=>AlertDialog(title:const Text('JSON yedeği'),content:SingleChildScrollView(child:SelectableText(s)),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Kapat'))]));
  }
}

class IntervalPage extends StatefulWidget {
  final int runSeconds, walkSeconds, reps;
  final bool alarmMode;
  final ValueChanged<int> onComplete;
  const IntervalPage({super.key, required this.runSeconds, required this.walkSeconds, required this.reps, required this.alarmMode, required this.onComplete});
  @override
  State<IntervalPage> createState()=>_IntervalPageState();
}
class _IntervalPageState extends State<IntervalPage> {
  Timer? timer;
  int remaining=0, rep=1, total=0, runDone=0, walkDone=0;
  bool running=false, waiting=false, isRun=true, finished=false;
  @override
  void initState(){super.initState();remaining=widget.runSeconds;}
  @override
  void dispose(){timer?.cancel();_stopAlarm();super.dispose();}
  void _tickStart(){
    timer?.cancel(); running=true; waiting=false;
    timer=Timer.periodic(const Duration(seconds:1),(t){
      if(!mounted)return;
      if(remaining<=1){t.cancel();setState(()=>remaining=0);_phaseDone();}
      else setState(()=>remaining--);
    });
    setState((){});
  }
  Future<void> _phaseDone() async {
    running=false; waiting=true;
    if(isRun) runDone+=isRun?widget.runSeconds:0; else walkDone+=widget.walkSeconds;
    if(widget.alarmMode){await _alarmLoop();}
    if(mounted)setState((){});
  }
  Future<void> _alarmLoop() async {
    await _stopAlarm();
    if(!widget.alarmMode)return;
    try {
      await FlutterRingtonePlayer().playAlarm(looping:true, volume:1.0, asAlarm:true);
      if(await Vibration.hasVibrator()??false) Vibration.vibrate(pattern:[0,700,300,700], repeat:0);
    } catch (_) {}
  }
  Future<void> _stopAlarm() async {
    try { FlutterRingtonePlayer().stop(); Vibration.cancel(); } catch (_) {}
  }
  void _next(){
    if(finished)return;
    _stopAlarm();
    if(isRun){isRun=false;remaining=widget.walkSeconds;}
    else if(rep<widget.reps){rep++;isRun=true;remaining=widget.runSeconds;}
    else {finished=true;total=runDone+walkDone;setState((){});widget.onComplete((total/60).ceil());return;}
    _tickStart();
  }
  @override
  Widget build(BuildContext context){
    final color=isRun?green:Colors.blue;
    return Scaffold(appBar:AppBar(title:Text(widget.alarmMode?'Alarmlı antrenman':'Antrenman zamanlayıcısı'),actions:[IconButton(onPressed:()=>_confirmEnd(),icon:const Icon(Icons.close))]),
      body:Padding(padding:const EdgeInsets.all(20),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
        Text('SET $rep / ${widget.reps}',style:const TextStyle(letterSpacing:2,fontWeight:FontWeight.bold)),
        const SizedBox(height:22),
        Container(width:210,height:210,decoration:BoxDecoration(shape:BoxShape.circle,color:color.withOpacity(.12),border:Border.all(color:color,width:5)),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
          Icon(isRun?Icons.directions_run:Icons.directions_walk,size:42,color:color),
          Text(isRun?'KOŞU':'YÜRÜYÜŞ',style:TextStyle(color:color,fontWeight:FontWeight.w900,fontSize:22)),
          Text('${(remaining~/60).toString().padLeft(2,'0')}:${(remaining%60).toString().padLeft(2,'0')}',style:const TextStyle(fontSize:42,fontWeight:FontWeight.bold)),
        ])),
        const SizedBox(height:24),
        if(waiting) Text(isRun?'Koşu seti bitti.':'Yürüyüş seti bitti.',style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
        if(waiting) const Text('Devam etmek için OK düğmesine bas.'),
        if(!running&&!waiting&&!finished) FilledButton(onPressed:_tickStart,child:const Text('Başlat')),
        if(running) OutlinedButton(onPressed:(){timer?.cancel();running=false;setState((){});},child:const Text('Duraklat')),
        if(!running&&waiting) SizedBox(width:double.infinity,height:64,child:FilledButton(onPressed:_next,child:const Text('OK / DEVAM ET',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)))),
        if(!running&&!waiting&&remaining>0) FilledButton(onPressed:_tickStart,child:const Text('Devam et')),
        const SizedBox(height:12),
        OutlinedButton(onPressed:_confirmEnd,child:const Text('Antrenmanı bitir')),
      ])));
  }
  Future<void> _confirmEnd() async {
    final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Antrenmanı bitir?'),content:const Text('Mevcut antrenman sonlandırılacak.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Devam et')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Bitir'))]));
    if(yes==true&&mounted){timer?.cancel();await _stopAlarm();Navigator.pop(context);}
  }
}

class CalendarPage extends StatelessWidget {
  final List<Workout> records; final String Function(DateTime) planFor;
  const CalendarPage({super.key,required this.records,required this.planFor});
  @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(16),children:[
    Text('Antrenman geçmişi',style:Theme.of(context).textTheme.headlineSmall),
    const SizedBox(height:8),
    ...records.reversed.map((r)=>Card(child:ListTile(leading:const Icon(Icons.check_circle,color:green),title:Text('${DateFormat('d MMM yyyy','tr_TR').format(r.date)} • ${r.type}'),subtitle:Text('${r.minutes} dk • ${r.effort} • Ağrı: ${r.pain}')))),
    if(records.isEmpty) const Card(child:Padding(padding:EdgeInsets.all(20),child:Text('Henüz antrenman kaydı yok. İlk antrenmanını tamamladığında burada görünecek.'))),
  ]);
}

class StatsPage extends StatelessWidget {
  final List<Workout> records; final List<Map<String,dynamic>> weights;
  const StatsPage({super.key,required this.records,required this.weights});
  @override Widget build(BuildContext context){
    final total=records.fold<int>(0,(s,r)=>s+r.minutes);
    final run=records.where((r)=>r.type=='Koşu').fold<int>(0,(s,r)=>s+r.minutes);
    return ListView(padding:const EdgeInsets.all(16),children:[
      Text('İlerleme özeti',style:Theme.of(context).textTheme.headlineSmall),
      Row(children:[Expanded(child:statCard('Antrenman', '${records.length}',Icons.fitness_center)),Expanded(child:statCard('Toplam süre','$total dk',Icons.timer)),Expanded(child:statCard('Koşu','$run dk',Icons.directions_run))]),
      const SizedBox(height:18),
      const Text('Son kayıtlar',style:TextStyle(fontWeight:FontWeight.bold,fontSize:18)),
      SizedBox(height:220,child:LineChart(LineChartData(gridData:const FlGridData(show:true),titlesData:const FlTitlesData(show:false),borderData:FlBorderData(show:false),lineBarsData:[LineChartBarData(isCurved:true,spots:records.asMap().entries.map((e)=>FlSpot(e.key.toDouble(),e.value.minutes.toDouble())).toList(),dotData:const FlDotData(show:true))]))),
      Card(child:ListTile(title:const Text('Sürdürülebilirlik'),subtitle:Text('${records.length} antrenman kaydı. Dinlenme ve toparlanma da gelişimin bir parçasıdır.'))),
    ]);
  }
  Widget statCard(String title,String value,IconData icon)=>Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[Icon(icon,color:green),Text(value,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:19)),Text(title,style:const TextStyle(fontSize:12))])));
}

class ProfilePage extends StatelessWidget {
  final Map<String,dynamic> profile; final List<Map<String,dynamic>> weights; final VoidCallback onSave;
  const ProfilePage({super.key,required this.profile,required this.weights,required this.onSave});
  @override Widget build(BuildContext context){
    final h=(profile['height'] as num).toDouble()/100, w=(profile['weight'] as num).toDouble();
    final bmi=h>0?w/(h*h):0;
    return ListView(padding:const EdgeInsets.all(16),children:[
      Text('Profilim',style:Theme.of(context).textTheme.headlineSmall),
      _edit(context,'Yaş','age',profile,keyboard:TextInputType.number),
      _edit(context,'Boy (cm)','height',profile,keyboard:const TextInputType.numberWithOptions(decimal:true)),
      _edit(context,'Kilo (kg)','weight',profile,keyboard:const TextInputType.numberWithOptions(decimal:true)),
      _edit(context,'Günlük ortalama adım','steps',profile,keyboard:TextInputType.number),
      Card(child:ListTile(leading:const Icon(Icons.monitor_weight,color:green),title:Text('BMI: ${bmi.toStringAsFixed(1)}'),subtitle:const Text('Genel bilgilendirme amaçlıdır; antrenman yoğunluğunu belirlemez.'))),
      FilledButton(onPressed:onSave,child:const Text('Profili kaydet')),
    ]);
  }
  Widget _edit(BuildContext c,String label,String key,Map<String,dynamic> map,{TextInputType? keyboard})=>Card(child:TextFormField(initialValue:map[key].toString(),keyboardType:keyboard,decoration:InputDecoration(labelText:label,contentPadding:const EdgeInsets.all(14)),onChanged:(v){map[key]=num.tryParse(v.replaceAll(',','.'))??map[key];}));
}

class SettingsPage extends StatelessWidget {
  final Map<String,dynamic> settings; final VoidCallback onSave; final ValueChanged<bool> onTheme; final bool dark; final VoidCallback onExport;
  const SettingsPage({super.key,required this.settings,required this.onSave,required this.onTheme,required this.dark,required this.onExport});
  @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(16),children:[
    Text('Ayarlar',style:Theme.of(context).textTheme.headlineSmall),
    SwitchListTile(title:const Text('Günlük hatırlatma'),value:settings['reminders']??true,onChanged:(v){settings['reminders']=v;onSave();}),
    ListTile(title:const Text('Hatırlatma saati'),subtitle:Text('${(settings['hour']??19).toString().padLeft(2,'0')}:${(settings['minute']??0).toString().padLeft(2,'0')}'),trailing:const Icon(Icons.access_time),onTap:()async{final t=await showTimePicker(context:context,initialTime:TimeOfDay(hour:settings['hour']??19,minute:settings['minute']??0));if(t!=null){settings['hour']=t.hour;settings['minute']=t.minute;onSave();}}),
    SwitchListTile(title:const Text('Koyu tema'),value:dark,onChanged:onTheme),
    ListTile(leading:const Icon(Icons.volume_up),title:const Text('Alarm sesini dene'),onTap:()=>FlutterRingtonePlayer().playAlarm(looping:false,asAlarm:true)),
    ListTile(leading:const Icon(Icons.backup_outlined),title:const Text('Verileri JSON olarak görüntüle'),onTap:onExport),
    const Padding(padding:EdgeInsets.all(12),child:Text('Alarm ve bildirim davranışı Android sürümü, izinler, pil optimizasyonu ve üretici kısıtlamalarından etkilenebilir.',style:TextStyle(color:Colors.grey))),
  ]);
}
