typedef Pose = Map<String, (double, double, double)>;
class Move { const Move(this.id,this.label,this.duration,this.keys,{this.loop=true,this.grounded=false,this.floorSlack=0});
 final String id,label; final double duration; final bool loop,grounded; final double floorSlack; final List<(double,Pose)> keys; }
