"""Cut the 5 Sultan tag designs out of the user's reference picture (2026-12-08).
Run with rembg (Python 3.12 via uv, Smart App Control blocks a plain venv):
  uv run --no-project --python 3.12 --with "rembg[cpu]" python tools/sultan_tag_cutout.py <ref.webp>
Output: art/sultan_tags/ref_cut/<style>_full.png (background removed, whole panel)
"""
import os, sys
from PIL import Image
from rembg import remove, new_session

ref = Image.open(sys.argv[1]).convert('RGB')
OUT = os.path.join(os.path.dirname(__file__), '..', 'art', 'sultan_tags', 'ref_cut')
os.makedirs(OUT, exist_ok=True)
# panel boxes in the 1536x1024 reference (2 on top, 3 below); only the part above the character
PANELS = {
    'gold': (0, 0, 768, 300),
    'cat': (768, 0, 1536, 300),
    'neon': (0, 512, 512, 800),
    'star': (512, 512, 1024, 800),
    'ink': (1024, 512, 1536, 800),
}
session = new_session('isnet-general-use')
for name, box in PANELS.items():
    img = ref.crop(box)
    cut = remove(img, session=session, alpha_matting=True, alpha_matting_foreground_threshold=240, alpha_matting_background_threshold=20)
    cut.save(os.path.join(OUT, name + '_full.png'))
    print('saved', name, cut.size)
