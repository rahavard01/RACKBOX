import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:serverbox/device_security.dart';
import 'package:serverbox/widget_cards.dart';
import 'package:serverbox/server.dart';

class TestGuard extends DeviceSecurity {
  bool allow = false;
  @override Future<bool> authenticate() async => allow;
  @override Future<void> detect() async {}
  @override Future<void> configurePreview() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>FlutterSecureStorage.setMockInitialValues({}));
  test('authentication names follow the enrolled hardware', () {
    expect(unlockMethod(TargetPlatform.iOS,[BiometricType.face]),'Face ID');
    expect(unlockMethod(TargetPlatform.iOS,[BiometricType.fingerprint]),'Touch ID');
    expect(unlockMethod(TargetPlatform.iOS,[]),'Device passcode');
    expect(unlockMethod(TargetPlatform.macOS,[]),'Mac password');
    expect(unlockMethod(TargetPlatform.macOS,[BiometricType.fingerprint]),'Touch ID');
    expect(unlockMethod(TargetPlatform.windows,[]),'Windows Hello');
  });
  test('cancel, authorize and relaunch locked without exposing profiles', () async {
    final g=TestGuard();
    await g.change(lock:true);
    expect(g.enabled,isFalse);
    g.allow=true;
    await g.change(lock:true,delay:5);
    final next=TestGuard();
    await next.initialize();
    expect(next.minutes,5);
    expect(next.started,isFalse);
    await next.unlock();
    expect(next.locked,isTrue);
    next.allow=true;
    await next.unlock();
    expect(next.started,isTrue);
    next.allow=false;
    await next.change(lock:false);
    expect(next.enabled,isTrue);
    g.dispose();next.dispose();
  });
  test('lock by elapsed time even with suspended timers',(){
    final g=TestGuard()..minutes=5..enabled=true;
    final t=DateTime.utc(2026);
    g.leave(t);
    g.resume(t.add(const Duration(minutes:4)));
    expect(g.locked,isFalse);
    g.leave(t);
    g.resume(t.add(const Duration(minutes:5)));
    expect(g.locked,isTrue);
    g.locked=false;
    g.minutes=0;
    g.leave(t);
    expect(g.locked,isTrue);
    g.dispose();
  });
  test('two selected servers out of ten, excluded hosts and deletion',(){
    final profiles=List.generate(10,(i)=>Server(id:'$i',name:'Server $i',host:'192.0.2.$i',port:22,user:'u',password:''));
    expect(selectedCards(profiles,[]),isEmpty);
    expect(selectedCards(profiles,['4','1','4']).map((s)=>s.id),['4','1']);
    profiles[1].name=profiles[1].host;
    expect(widgetName(profiles[1]),'Server');
    profiles[4].dispose();
    expect(selectedCards(profiles,['4','1']).single.id,'1');
  });
  testWidgets('private view stays hidden until device authorization succeeds',(tester) async {
    final guard=TestGuard()..enabled=true..locked=true..started=false..method='Face ID';
    await tester.pumpWidget(MaterialApp(builder:(_,child)=>SecurityGate(guard:guard,child:child!),home:const Scaffold(body:Text('private view'))));
    expect(find.text('private view',skipOffstage:false),findsNothing);
    expect(find.text('Unlock with Face ID'),findsOneWidget);
    guard.allow=true;
    await guard.unlock();
    await tester.pumpAndSettle();
    expect(find.text('private view'),findsOneWidget);
    guard.lockNow();
    await tester.pump();
    expect(find.text('private view'),findsNothing);
    await tester.pumpWidget(const SizedBox());
    guard.dispose();
  });
}
