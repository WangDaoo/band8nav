"""Draws the iOS app icon (1024x1024): an orange square with a band outline and a right-turn arrow.
Same design as the Android adaptive icon (android/app/src/main/res/drawable/ic_launcher_fg.xml)."""
import sys
from PIL import Image, ImageDraw

S = 1024
out = sys.argv[1]
img = Image.new("RGB", (S, S), (0xFF, 0x6D, 0x00))
d = ImageDraw.Draw(img)
white = (255, 255, 255)

# Band body (vertical pill) and strap stubs.
d.rounded_rectangle((352, 232, 672, 792), radius=160, outline=white, width=44)
d.rectangle((432, 96, 592, 232), fill=white)
d.rectangle((432, 792, 592, 928), fill=white)

# Right-turn arrow inside the band: up, then right.
d.line((470, 680, 470, 470), fill=white, width=48)
d.line((446, 470, 540, 470), fill=white, width=48)
d.ellipse((446, 446, 494, 494), fill=white)
d.polygon([(530, 405), (610, 470), (530, 535)], fill=white)

img.save(out)
print("wrote", out)
