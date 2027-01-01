# film.sh <out> <defines...>: films, then a GIF
O=$1; shift; mkdir -p $O; D=(); for a in "$@"; do D+=(--dart-define=$a); done
flutter test --enable-impeller --enable-flutter-gpu tool/film_test.dart --dart-define=OUT=$O "${D[@]}" 2>&1 | grep -vE "superuser|root|📎|^  /$" | tail -40
ffmpeg -loglevel error -y -f rawvideo -pix_fmt rgba -s ${SIZE:-620x540} -r 20 -i $O/film.rgba -vf "fps=${FPS:-14},split[a][b];[a]palettegen=max_colors=160[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" $O/film.gif; ls -la $O
