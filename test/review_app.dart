import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:serverbox/device_security.dart';
import 'package:serverbox/main.dart' hide main;
import 'package:serverbox/metrics.dart';
import 'package:serverbox/preferences.dart';
import 'package:serverbox/server.dart';
import 'package:serverbox/widget_cards.dart';

class DemoServer extends Server {
  DemoServer(int i):super(id:'demo$i',name:['Atlas','Orion','Vega','Polaris'][i],host:'192.0.2.${10+i}',port:22,user:'admin',password:'',group:i<2?'Production':'Testing'){
    final now=DateTime.now();
    history.addAll([9,17,21,12,15,8,14,33,24,36,15,22,18,30,31,18,12,15,22,31,25,20]);
    if(i==3){error='Connection timed out';return;}
    previous=Sample(100,60,8589934592,4194304000,120000000000,48000000000,0,0,320010,0.5,now.subtract(const Duration(seconds:8)),cpuCores:4);
    sample=Sample(200,138-i*12,8589934592,5194304000-i*950000000,120000000000,48000000000+i*9876543210,15667300,3211000,320018,0.5,now,cpuCores:4);
  }
  @override Future<void> poll(Future<bool> Function(String) verify,{bool manual=false})async{}
}

class Review {
  final boundary=GlobalKey();
  final dashboard=GlobalKey();
  final prefs=Preferences();
  final TargetPlatform platform;
  Review(this.platform);
  bool get mobile=>platform==TargetPlatform.iOS||platform==TargetPlatform.android;
  Widget app(){
    deviceSecurity.selected=platform==TargetPlatform.windows?{}:{'demo0','demo1'};
    deviceSecurity.available=true;
    deviceSecurity.enabled=true;
    deviceSecurity.privacy=false;
    deviceSecurity.minutes=5;
    deviceSecurity.method=switch(platform){
      TargetPlatform.iOS=>'Face ID',TargetPlatform.macOS=>'Touch ID',TargetPlatform.windows=>'Windows Hello',_=>'Biometrics',
    };
    return RepaintBoundary(key:boundary,child:MaterialApp(debugShowCheckedModeBanner:false,theme:rackTheme(Brightness.dark),
      builder:(_,child)=>SecurityGate(guard:deviceSecurity,child:child!),
      home:Dashboard(key:dashboard,preferences:prefs,mobile:mobile,loadProfiles:()async=>List.generate(4,DemoServer.new))));
  }
  List<String> get pages=>['overview','settings',if(platform!=TargetPlatform.windows)'picker','about','profile-transfer','terminals','files','groups','batch',if(mobile)...['more','docker'],'lock'];
  void show(String page){
    final dynamic state=dashboard.currentState;
    if(page=='picker'){chooseWidgetCards(dashboard.currentContext!,deviceSecurity);return;}
    if(page=='about'&&platform!=TargetPlatform.windows)Navigator.pop(dashboard.currentContext!);
    if(page=='lock'){deviceSecurity.lockNow();return;}
    state.navigate(page);
  }
  Future<void> capture(Directory dir,String page,double ratio)async{
    final render=boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image=await render.toImage(pixelRatio:ratio);
    final bytes=await image.toByteData(format:ui.ImageByteFormat.png);
    image.dispose();
    await File('${dir.path}/$page.png').writeAsBytes(bytes!.buffer.asUint8List(),flush:true);
  }
}
Future<void> main()async{
  WidgetsFlutterBinding.ensureInitialized();
  final review=Review(ThemeData().platform);
  final dir=await Directory('${Directory.systemTemp.path}/rackreview').create(recursive:true);
  debugPrint('Review directory: ${dir.path}');
  runApp(review.app());
  await Future<void>.delayed(const Duration(seconds:3));
  if(!Platform.isWindows){
    for(final server in selectedCards(deviceSecurity.profiles,deviceSecurity.selected)){
      await File('${dir.path}/card-${server.id}.png').writeAsBytes(await renderServerWidget(server));
    }
  }
  for(final page in review.pages){
    review.show(page);
    await Future<void>.delayed(const Duration(milliseconds:900));
    await WidgetsBinding.instance.endOfFrame;
    await review.capture(dir,page,review.mobile?2:1.25);
    debugPrint('Rendered $page');
  }
  await File('${dir.path}/done').writeAsString('ok');
}
