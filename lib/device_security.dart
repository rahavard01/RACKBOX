import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'settings_section.dart';
import 'widget_cards.dart';
import 'server.dart';
import 'anchored_select.dart';

const deviceBridge = MethodChannel('rackbox/device');
final deviceSecurity = DeviceSecurity();
bool get hasOverviewWidget => [TargetPlatform.iOS,TargetPlatform.macOS,TargetPlatform.android].contains(defaultTargetPlatform);

String unlockMethod(TargetPlatform platform,List<BiometricType> types) {
  if (platform == TargetPlatform.windows) return 'Windows Hello';
  if (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS) {
    if (types.contains(BiometricType.face)) return 'Face ID';
    if (types.contains(BiometricType.fingerprint)) return 'Touch ID';
    return platform == TargetPlatform.macOS ? 'Mac password' : 'Device passcode';
  }
  if (types.length == 1 && types.contains(BiometricType.fingerprint)) return 'Fingerprint';
  return types.isEmpty ? 'Device screen lock' : 'Biometrics';
}

class DeviceSecurity extends ChangeNotifier {
  static const _key = 'rackbox.security.v1';
  static const _store = FlutterSecureStorage();
  final _auth = LocalAuthentication();
  bool enabled=false, locked=false, privacy=false, available=false;
  bool busy=false, unavailable=false, started=true;
  int minutes=0;
  String method='Device authentication';
  String? message;
  DateTime? away;
  DateTime? _pendingLeave;
  void _finish(){
    busy=false;
    final pending=_pendingLeave;
    _pendingLeave=null;
    if(pending!=null)leave(pending);
    notifyListeners();
  }
  Timer? timer;
  List<Server> profiles=[];
  Set<String> selected={};
  int _generation=0;
  DateTime? _sent;
  String? _values;

  Future<void> initialize() async {
    unavailable=false;
    try {
      final raw=await _store.read(key:_key);
      if(raw!=null){
        final obj=jsonDecode(raw) as Map<String,dynamic>;
        enabled=obj['lock'] as bool;
        privacy=obj['preview'] as bool;
        selected=(obj['cards'] as List? ?? []).cast<String>().toSet();
        minutes=obj['minutes'] as int;
      }
      locked=enabled;
      started=!locked;
      if(privacy)await configurePreview();
      if(selected.isEmpty&&raw!=null) await publish(force:true);
    } catch(_){
      unavailable=locked=true;
      started=false;
    }
    notifyListeners();
    unawaited(detect());
  }

  Future<void> detect() async {
    try{
      available=await _auth.isDeviceSupported();
      final types=await _auth.getAvailableBiometrics();
      method=unlockMethod(defaultTargetPlatform,types);
    } catch(_){}
    notifyListeners();
  }

  Future<void> configurePreview() async {
    if(Platform.isIOS||Platform.isAndroid) {
      await deviceBridge.invokeMethod<void>('shield',privacy);
    }
  }

  Future<bool> authenticate() async {
    try{
      return await _auth.authenticate(localizedReason:'Verify your identity to access RACKBOX',
        options:const AuthenticationOptions(stickyAuth:false,biometricOnly:false));
    } catch(_){return false;}
  }

  Future<void> unlock() async {
    if(busy)return;
    busy=true;message=null;notifyListeners();
    if(unavailable){
      await initialize();
    } else if(await authenticate()){
      locked=false;started=true;away=null;timer?.cancel();
    } else {message='Authentication cancelled or unavailable.';}
    _finish();
  }

  Future<void> change({bool? lock,bool? preview,Set<String>? cards,int? delay}) async {
    if(busy||locked)return;
    busy=true;message=null;notifyListeners();
    try{
      if((lock!=null || (enabled && (delay!=null||cards!=null||preview==false))) && !await authenticate()){
        message='Authentication was not completed.';
        return;
      }
      if(locked)return;
      final next={'lock':lock??enabled,'preview':preview??privacy,'cards':(cards??selected).toList(),'minutes':delay??minutes};
      await _store.write(key:_key,value:jsonEncode(next));
      enabled=lock??enabled;
      privacy=preview??privacy;
      selected=cards??selected;
      minutes=delay??minutes;
      if(preview!=null)await configurePreview();
      if(cards!=null)await publish(force:true);
    } catch(_){message='Could not apply the setting. Please try again.';}
    finally{_finish();}
  }

  void updateProfiles(List<Server> list,{bool force=false}){
    profiles=list;
    final remaining=selectedCards(list,selected).map((s)=>s.id).toSet();
    if(remaining.length!=selected.length && !busy){
      unawaited(changeSelectionAfterRemoval(remaining));
      return;
    }
    if(selected.isNotEmpty)unawaited(publish(force:force));
  }
  Future<void> changeSelectionAfterRemoval(Set<String> remaining)async{
    if(busy)return;
    busy=true;
    selected=remaining;
    try{
      await publish(force:true);
      await _store.write(key:_key,value:jsonEncode({'lock':enabled,'preview':privacy,'cards':remaining.toList(),'minutes':minutes}));
    }catch(_){message='Could not refresh server widgets.';}
    finally{_finish();}
  }
  Future<void> publish({bool force=false}) async {
    if(!hasOverviewWidget)return;
    final cards=selectedCards(profiles,selected);
    final values=cards.map((s)=>[s.id,s.name,s.sample!=null,s.error!=null].join(':')).join('|');
    final now=DateTime.now();
    if(!force&&_values==values&&_sent!=null&&now.difference(_sent!)<const Duration(minutes:2))return;
    final generation=++_generation;
    try{
      final payload=cards.isEmpty?null:await widgetPayload(cards);
      if(generation!=_generation)return;
      await deviceBridge.invokeMethod<void>('overview',payload);
      _sent=now;_values=values;
    } catch(_){
      _sent=null;
      if(force){message='Could not update the widget. Check widget permissions and try again.';notifyListeners();}
    }
  }

  void leave(DateTime now){
    if(busy){_pendingLeave??=now;return;}
    if(!enabled||locked||away!=null)return;
    away=now;
    if(minutes==0){lockNow();return;}
    timer=Timer(Duration(minutes:minutes),lockNow);
  }
  void resume(DateTime now){
    _pendingLeave=null;
    final at=away;away=null;timer?.cancel();
    if(at!=null && (now.isBefore(at)||now.difference(at)>=Duration(minutes:minutes)))lockNow();
  }
  void lockNow(){
    if(!enabled)return;
    locked=true;message=null;
    FocusManager.instance.primaryFocus?.unfocus();
    notifyListeners();
  }
  @override void dispose(){timer?.cancel();super.dispose();}
}

class SecurityGate extends StatefulWidget{
  const SecurityGate({super.key,required this.child,required this.guard});
  final Widget child;
  final DeviceSecurity guard;
  @override State<SecurityGate> createState()=>_SecurityGateState();
}
class _SecurityGateState extends State<SecurityGate> with WidgetsBindingObserver {
  bool hidden=false;
  @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);}
  @override void dispose(){WidgetsBinding.instance.removeObserver(this);super.dispose();}
  @override void didChangeAppLifecycleState(AppLifecycleState state){
    final g=widget.guard;
    if(state==AppLifecycleState.resumed){
      g.resume(DateTime.now());
      if(!g.busy)unawaited(g.detect());
      if(hidden)setState(()=>hidden=false);
    }else if(state!=AppLifecycleState.detached){
      if(!hidden)setState(()=>hidden=true);
      if(state!=AppLifecycleState.inactive||Platform.isWindows||Platform.isMacOS)g.leave(DateTime.now());
    }
  }
  @override Future<bool> didPopRoute() async =>widget.guard.locked;
  @override Widget build(BuildContext context)=>ListenableBuilder(listenable:widget.guard,builder:(context,_){
    final g=widget.guard;
    final cover=g.locked||(hidden&&g.privacy);
    return Stack(fit:StackFit.expand,children:[
      if(g.started)Offstage(offstage:cover,child:ExcludeFocus(excluding:cover,child:TickerMode(enabled:!cover,child:widget.child))),
      if(cover)Material(color:Theme.of(context).scaffoldBackgroundColor,child:SafeArea(child:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[
        Icon(Icons.lock_outline_rounded,color:Theme.of(context).colorScheme.primary,size:48),
        const SizedBox(height:16),
        const Text('RACKBOX',style:TextStyle(fontSize:23,fontWeight:FontWeight.bold,letterSpacing:1.3)),
        if(!hidden&&g.locked)...[
          const SizedBox(height:24),
          if(g.unavailable)const Text('Secure storage is unavailable. Unlock your device and retry.'),
          FilledButton.icon(onPressed:g.busy?null:g.unlock,icon:const Icon(Icons.lock_open),label:Text(g.unavailable?'Retry':'Unlock with ${g.method}')),
          if(g.message!=null)Padding(padding:const EdgeInsets.all(12),child:Text(g.message!)),
        ]
      ]))))),
    ]);
  });
}

class SecuritySettings extends StatelessWidget {
  const SecuritySettings({super.key,required this.guard});
  final DeviceSecurity guard;
  @override Widget build(BuildContext context)=>ListenableBuilder(listenable:guard,builder:(context,_){
    final g=guard;
    return SettingsSection(title:'Security',children:[
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('App lock'),
        subtitle:Text(g.available||g.enabled?'Unlock with ${g.method}':'Set up device authentication first'),
        value:g.enabled,onChanged:!g.busy&&(g.available||g.enabled)?(v)=>g.change(lock:v):null),
      if(g.enabled)ListTile(contentPadding:EdgeInsets.zero,title:const Text('Auto-lock'),
        trailing:AnchoredSelect<int>(width:145,label:g.minutes==0?'Immediately':'${g.minutes} min',
          options:[for(final v in [0,1,5,15])SelectOption(v,v==0?'Immediately':'$v min',icon:v==g.minutes?Icons.check:Icons.timer_outlined)],
          onSelected:(v)=>g.change(delay:v))),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Hide app preview'),
        subtitle:Text(defaultTargetPlatform==TargetPlatform.android?'Hide recent apps preview and block screenshots':defaultTargetPlatform==TargetPlatform.iOS?'Hide content in the app switcher':'Hide content when the window loses focus'),
        value:g.privacy,onChanged:g.busy?null:(v)=>g.change(preview:v)),
      if(hasOverviewWidget)ListTile(contentPadding:EdgeInsets.zero,title:const Text('Server widgets'),
        subtitle:Text(g.selected.isEmpty?'Choose server cards for your widgets':'${g.selected.length} selected · Visible when locked'),
        trailing:const Icon(Icons.chevron_right),onTap:g.busy?null:()=>chooseWidgetCards(context,g)),
      if(g.message!=null)Text(g.message!,style:TextStyle(color:Theme.of(context).colorScheme.error))
    ]);
  });
}

Future<void> chooseWidgetCards(BuildContext context,DeviceSecurity g)async{
  final picked=selectedCards(g.profiles,g.selected).map((s)=>s.id).toSet();
  final result=await showDialog<Set<String>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(
    title:const Text('Server widgets'),
    content:SizedBox(width:400,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('Selected names and metrics can appear even when locked. Add the widget from your device’s widget gallery.'),
      const SizedBox(height:14),
      if(g.profiles.isEmpty)const Text('Add servers in Overview first.'),
      for(final s in g.profiles)CheckboxListTile(
        contentPadding:EdgeInsets.zero,
        title:Text(s.name,maxLines:1,overflow:TextOverflow.ellipsis),
        subtitle:s.group.isEmpty?null:Text(s.group),
        value:picked.contains(s.id),onChanged:(v)=>refresh((){if(v==true){picked.add(s.id);}else{picked.remove(s.id);}})),
    ]))),
    actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
      FilledButton(onPressed:()=>Navigator.pop(ctx,picked),child:Text('Save (${picked.length})'))],
  )));
  if(result!=null&&!g.locked)await g.change(cards:selectedCards(g.profiles,result).map((s)=>s.id).toSet());
}
