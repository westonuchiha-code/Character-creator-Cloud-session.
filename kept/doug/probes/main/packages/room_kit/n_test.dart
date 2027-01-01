import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){TestWidgetsFlutterBinding.ensureInitialized();test('x',()async{final (d,_)=placeObject(const RoomDesign(name:'y',width:32,depth:32,floor:'phDirt',outdoor:true),'spHeap',12,12,0);
final f=(await loadGltfModel(exportRoomGlb(d!),name:'y')).node; void w(Node n,int i){print('N ${'  '*i}${n.name} ${n.mesh?.triangleCount}');for(final c in n.children)w(c,i+1);} w(f,0);});}
