S=/tmp/claude-0/s/106461917821/scratchpad; . $S/env.sh
cd $S/rm/packages/room_kit; flutter pub get >/dev/null 2>&1; echo "== room"; flutter test --no-pub -j 1 test/barrier_lines_test.dart test/road_bank_test.dart test/road_hill_test.dart test/road_slip_test.dart test/road_tunnel_test.dart test/road_viaduct_test.dart test/road_walls_joined_test.dart test/rails_test.dart test/sky_tracks_test.dart 2>&1
cd $S/rm/packages/engine3d; echo "== engine3d"; flutter test --no-pub -j 1 2>&1
echo "== gpu"; flutter test --no-pub --enable-impeller --enable-flutter-gpu -j 1 test/gpu_*_test.dart 2>&1
cd $S/rm/packages/car_kit; echo "== car"; flutter test --no-pub -j 1 test/lamp_halo_test.dart test/glb_export_test.dart 2>&1
echo done
