import 'dart:io'; import 'dart:math' as m;
// reads masks: lines "W H" + rows
class R{int x0,y0,x1,y1;R(this.x0,this.y0,this.x1,this.y1);int a(int g)=>((x1-x0)*32+2*g)*((y1-y0)*32+2*g);}
void main(List<String> a){ final l=File(a[0]).readAsLinesSync();
 for(final g in [4,8]) for(final merge in [false,true]){ var tot=0,core=0,n=0; var at=0;
 while(at<l.length){ final h=int.parse(l[at++]); final g0=[for(var i=0;i<h;i++) l[at++].codeUnits.map((c)=>c==49).toList()]; final w=g0[0].length;
  final rs=<R>[]; for(var y=0;y<h;y++)for(var x=0;x<w;x++){ if(!g0[y][x])continue; core+=1024; bool all(int p,int q,int r,int s){for(var b=q;b<s;b++)for(var c=p;c<r;c++)if(!g0[b][c])return false;return true;}
   var a1=x+1,b1=y+1,a2=x+1,b2=y+1; while(a1<w&&all(a1,y,a1+1,y+1))a1++; while(b1<h&&all(x,b1,a1,b1+1))b1++; while(b2<h&&all(x,b2,x+1,b2+1))b2++; while(a2<w&&all(a2,y,a2+1,b2))a2++;
   if((a2-x)*(b2-y)>(a1-x)*(b1-y)){a1=a2;b1=b2;} for(var b=y;b<b1;b++)for(var c=x;c<a1;c++){g0[b][c]=false; if(!(b==y&&c==x))core+=1024;} rs.add(R(x,y,a1,b1)); }
  if(merge){ while(true){ var best=0; int bi=-1,bj=-1; for(var i=0;i<rs.length;i++)for(var j=i+1;j<rs.length;j++){ final p=rs[i],q=rs[j]; if(p.x0>q.x1+2||q.x0>p.x1+2||p.y0>q.y1+2||q.y0>p.y1+2)continue; final u=R(m.min(p.x0,q.x0),m.min(p.y0,q.y0),m.max(p.x1,q.x1),m.max(p.y1,q.y1)); final s=p.a(g)+q.a(g)-u.a(g); if(s>best){best=s;bi=i;bj=j;} } if(bi<0)break; final p=rs[bi],q=rs[bj]; rs.removeAt(bj); rs[bi]=R(m.min(p.x0,q.x0),m.min(p.y0,q.y0),m.max(p.x1,q.x1),m.max(p.y1,q.y1)); } }
  n+=rs.length; tot+=rs.fold(0,(s,r)=>s+r.a(g)); }
 print('g $g merge $merge: core ${core/1e6}M padded ${tot/1e6}M pieces $n'); } }
