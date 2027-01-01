while pgrep -f "after.sh west_pass" >/dev/null; do sleep 5; done
bash /tmp/claude-0/s/529021773904/scratchpad/exp3.sh "$@"
