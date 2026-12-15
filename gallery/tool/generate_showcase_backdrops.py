"""Regenerate the Android showcase backdrops with Pillow, NumPy and OpenCV."""

import re
from pathlib import Path

import cv2
import numpy as np
from PIL import Image


def blur_backdrop(image):
    # Expo Image uses quarter-size bitmap sampling and caps stack blur at 25.
    sampling = 4
    radius = 25
    height, width = image.shape[:2]
    y, x = np.mgrid[:height // sampling, :width // sampling].astype(np.float32)
    bitmap = cv2.remap(
        image,
        (x + .5) * sampling - .5,
        (y + .5) * sampling - .5,
        cv2.INTER_LINEAR,
        borderMode=cv2.BORDER_REPLICATE,
    )

    weights = np.arange(1, radius + 2, dtype=np.float64)
    kernel = np.concatenate((weights, weights[-2::-1])) / (radius + 1) ** 2
    for axis in (kernel[None, :], kernel[:, None]):
        colors = cv2.filter2D(
            bitmap, cv2.CV_64F, axis, borderType=cv2.BORDER_REPLICATE,
        )
        bitmap = np.floor(colors + 1e-8).astype(np.uint8)
    return bitmap


def main():
    project = Path(__file__).resolve().parents[1]
    assets = project / "assets/native"
    gallery = (project / "lib/preview/showcase_gallery.dart").read_text()
    names = dict.fromkeys(re.findall(r"\b(?:light|dark): '([^']+\.png)'", gallery))

    for name in names:
        with Image.open(assets / name) as source:
            backdrop = blur_backdrop(np.asarray(source.convert("RGB")))
        Image.fromarray(backdrop).save(assets / f"showcase-backdrop-{name}", optimize=True)


if __name__ == "__main__":
    main()
