python3 -c "
from PIL import Image
import sys
im=Image.open('$1');im.resize((im.width//2,im.height//2),3).save('/tmp/claude-0/s/529021773904/scratchpad/h.png')"
