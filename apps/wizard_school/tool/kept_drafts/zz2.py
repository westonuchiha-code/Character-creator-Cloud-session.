s=open('/tmp/claude-0/s/295714559589/scratchpad/zz_test.dart').read()
i=s.index("    Camera(position"); j=s.index("  ].indexed) {")
c=lambda x,z,y,yaw,p: f"    Camera(position: Vector3({x} - 36, {y}, {z} - 13), yaw: {yaw}, pitch: {p}, fov: 60),\n"
s=s[:i]+c(70,-33,2.6,1.35,-0.2)+c(70,-29,2.6,1.75,-0.2)+c(60,12,2.6,1.4,-0.2)+c(46,-31,2.6,1.2,-0.2)+c(46,-31,2.6,1.95,-0.2)+c(30,50.5,2.6,-1.5,-0.2)+s[j:]
open('tool/zz_test.dart','w').write(s)
