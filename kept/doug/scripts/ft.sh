#!/bin/bash
# ft.sh [dir] tests... : run and show only what matters
. /tmp/claude-0/s/106461917821/scratchpad/env.sh; S=/tmp/claude-0/s/106461917821/scratchpad
flutter test --no-pub "$@" 2>&1 | grep -v "ALSA\|miniaudio" | grep -A3 "\[E\]\|All tests passed\|^ *Expected\|^ *Actual\|Error: \|Some tests failed\|EXCEPTION\|The following" | grep -v "^00:.*+[0-9]*\( -[0-9]*\)\?: .*[a-z]$" | cut -c1-260 | head -${LINES_MAX:-70}
