import 'dart:convert';import 'dart:io';import 'dart:math' as math;
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
void main()=>test('o',(){
 for(final sex in ['man','woman']){ final cols=<String,List<String>>{}; List<String>? ys;
  for(final k in ['0mid','1skinny','2average','3athletic']){
   final j=jsonDecode(File('/tmp/claude-0/s/458543304456/scratchpad/body4/${sex}_${k=='0mid'?'1skinny':k}_bare.json').readAsStringSync()) as Map<String,dynamic>;
   if(k=='0mid'){j['proportions']={};j['tweaks']={};j['shape']={};}
   final d=RealisticDesign.fromJson(j);final b=RealisticBody.build(d),m=b.ps2!;
   final (at,_)=m.place(b.spec,shape:d.shape,tweaks:d.tweaks);
   final o=<String>[],y0=<String>[];
   for(final s in m.sheets.where((s)=>(s.name=='trunk'||s.name=='leg')&&!s.twin)){for(var i=0;i<s.rows;i++){
    final f=[for(var c=0;c<s.cols;c++)m.corners[s.ids[i*s.cols+c]].at],p=[for(var c=0;c<s.cols;c++)at[s.ids[i*s.cols+c]]];
    final fy=f[s.cols~/2].$2; if(fy>m.f.spineY+.02||fy<m.f.kneeY-.05)continue;
    y0.add('${s.name[0]}${fy.toStringAsFixed(3)}');
    final x=p.map((e)=>e.$1).reduce(math.max),n=p.map((e)=>e.$1).reduce(math.min),z=p.map((e)=>e.$3).reduce(math.max);
    o.add('${(p[s.cols~/2].$2*100).toStringAsFixed(1)}:${(x*100).toStringAsFixed(1)}${s.name=='leg'?'/${(n*100).toStringAsFixed(1)}':''} z${(z*100).toStringAsFixed(1)}');}}
   cols[k]=o;ys??=y0;}
  print('$sex row | ${cols.keys.join(' | ')}');for(var i=0;i<ys!.length;i++)print('${ys[i]}  ${cols.values.map((c)=>(i<c.length?c[i]:'').padRight(22)).join()}');}
});
