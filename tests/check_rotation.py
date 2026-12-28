"""Validate the UIKit probe log. UIInterfaceOrientation and UIDeviceOrientation
use opposite values for landscape left and right.
"""
import sys
from pathlib import Path

RIGHT, LEFT = 3, 4  # UIInterfaceOrientation
samples = [list(map(int, row.split())) for row in Path(sys.argv[1]).read_text().splitlines()]
assert len(samples) == 4, samples
for step, sample in enumerate(samples):
    index, orientation, w, h, left, top, right, bottom = sample
    assert index == step and orientation in (LEFT, RIGHT), sample
    assert w > h and w - left - right > h - top - bottom > 0, sample
    if step:
        assert orientation == (LEFT if step % 2 else RIGHT), sample
    print(index, "landscape left" if orientation == LEFT else "landscape right",
          w, h, "safe", w - left - right, h - top - bottom)
