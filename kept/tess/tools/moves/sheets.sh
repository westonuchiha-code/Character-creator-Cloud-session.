cd /tmp/scratch/moves; n=$1
ffmpeg -y -loglevel error -i c$n/s%03d.png -vf "scale=480:270,tile=4x5" clip${n}_sheet%d.png
ffmpeg -y -loglevel error -framerate 20 -i c$n/m%03d.png -vf "split[a][b];[a]palettegen=stats_mode=full[p];[b][p]paletteuse=dither=bayer:bayer_scale=4" clip$n.gif
ls -l clip$n* | awk '{print $5,$9}'
