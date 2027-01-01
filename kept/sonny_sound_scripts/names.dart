import 'package:sfx_kit/sfx_kit.dart';
void main(){final g=<String,List<String>>{};for(final s in allSfx){if(s.tags['set']!=null)continue;(g[s.group]??=[]).add(s.name.substring(s.group.length+1));}
g.forEach((k,v)=>print('[$k] ${v.join(' ')}'));
print(allSfx.length);print(kitEvents);print(designEvents);print(setEvents);}
