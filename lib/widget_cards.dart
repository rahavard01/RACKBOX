import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'main.dart' show Sparkline,resourceColor,OverviewTint,overviewGradient,compactUptime,capacityLabel,cpuCoreLabel;
import 'server.dart';

String widgetName(Server s) {
  final name=s.name.trim();
  if(name.isEmpty||name.toLowerCase().contains(s.host.toLowerCase())||name.contains('@')||RegExp(r'\b(?:\d{1,3}\.){3}\d{1,3}\b').hasMatch(name))return 'Server';
  return name;
}

List<Server> selectedCards(List<Server> servers,Iterable<String> selected) {
  final profiles={for(final s in servers)if(!s.removed)s.id:s};
  return selected.toSet().map((id)=>profiles[id]).whereType<Server>().toList();
}

Future<Uint8List> renderServerWidget(Server s) async {
  final m=s.sample;
  final recorder=ui.PictureRecorder();
  final c=Canvas(recorder)..scale(2.5);
  const size=Size(340,160),white=Color(0xfff1f6fe),blue=Color(0xff70c6ff),muted=Color(0xffb3c3d7);
  final frame=RRect.fromRectAndRadius(Offset.zero&size,const Radius.circular(20));
  c.drawRRect(frame,Paint()..color=const Color(0xff111a29));
  c.drawRRect(frame,Paint()..shader=overviewGradient(Brightness.dark,m==null?OverviewTint.orange:OverviewTint.blue).createShader(Offset.zero&size));
  c.drawRRect(frame.deflate(.5),Paint()..style=PaintingStyle.stroke..color=const Color(0xff426580)..strokeWidth=1);
  void label(String text,double x,double y,double width,double font,Color color,{FontWeight weight=FontWeight.w500,TextAlign align=TextAlign.center}){
    final painter=TextPainter(text:TextSpan(text:text,style:TextStyle(color:color,fontSize:font,fontWeight:weight,height:1.12)),textAlign:align,
      textDirection:RegExp(r'[\u0600-\u06ff]').hasMatch(text)?TextDirection.rtl:TextDirection.ltr,maxLines:1,ellipsis:'…')..layout(minWidth:width,maxWidth:width);
    painter.paint(c,Offset(x,y));painter.dispose();
  }
  for(final offset in [11.0,19.0]){
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(15,offset,16,6),const Radius.circular(1.5)),Paint()..color=blue);
    c.drawCircle(Offset(18,offset+3),1.2,Paint()..color=const Color(0xff142537));
  }
  label(widgetName(s),39,9,171,15,white,weight:FontWeight.w700,align:TextAlign.left);
  c.drawCircle(const Offset(321,17),4,Paint()..color=m!=null?const Color(0xff38d4a5):s.error!=null?const Color(0xffff8080):muted);
  label(m!=null?'Up · ${compactUptime(m.uptime)}':s.error!=null?'Unreachable':'Waiting',212,11,96,11,muted,align:TextAlign.right);
  c.drawLine(const Offset(14,32),const Offset(326,32),Paint()..color=const Color(0x404d7595));
  final metrics=[('CPU',s.cpu,cpuCoreLabel(m?.cpuCores)),('Memory',m?.ram,capacityLabel(m?.ramTotal)),('Disk',m?.disk,capacityLabel(m?.diskTotal))];
  for(var i=0;i<3;i++){
    final (name,v,caption)=metrics[i];
    final x=66.0+104*i,color=resourceColor(v,Brightness.dark);
    label(name,x-46,37,92,11,white);
    final stroke=Paint()..style=PaintingStyle.stroke..strokeWidth=4.4..strokeCap=StrokeCap.round..color=color.withAlpha(44);
    final center=Offset(x,76);
    c.drawCircle(center,21,stroke);
    if(v!=null)c.drawArc(Rect.fromCircle(center:center,radius:21),-math.pi/2,v.clamp(0,100)*math.pi/50,false,stroke..color=color);
    label(v==null?'—':'${v.toStringAsFixed(1)}%',x-21,70,42,10.5,color,weight:FontWeight.w700);
    label(caption,x-46,104,92,10,muted);
  }
  c.save();c.translate(16,117);Sparkline(s.history.toList(),color:blue).paint(c,const Size(308,15));c.restore();
  String rate(double? v)=>v==null?'—':v>=1048576?'${(v/1048576).toStringAsFixed(1)} MiB/s':'${(v/1024).toStringAsFixed(1)} KiB/s';
  label('↓ ${rate(m?.rate(s.previous,false))}',15,137,106,10.5,muted,align:TextAlign.left);
  label('↑ ${rate(m?.rate(s.previous,true))}',219,137,106,10.5,muted,align:TextAlign.right);
  final t=(m?.at??DateTime.now()).toLocal();
  String two(int n)=>n.toString().padLeft(2,'0');
  label('${two(t.day)}/${two(t.month)} · ${two(t.hour)}:${two(t.minute)}',112,137,116,10,muted);
  final picture=recorder.endRecording();
  final image=await picture.toImage(850,400);
  picture.dispose();
  final png=await image.toByteData(format:ui.ImageByteFormat.png);
  image.dispose();
  return png!.buffer.asUint8List();
}

Future<String> widgetPayload(List<Server> profiles) async =>jsonEncode([
  for(final s in profiles){'id':s.id,'name':widgetName(s),'image':base64Encode(await renderServerWidget(s))}
]);
