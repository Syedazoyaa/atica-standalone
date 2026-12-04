"""Create the Windows .ico (application, shortcuts, installer) from the ATICA logo in the installed package.

usage: python -I make_icon.py <output.ico>
"""

import pathlib
import struct
import sys

from PySide6.QtCore import QBuffer, QByteArray, QIODevice, Qt
from PySide6.QtGui import QGuiApplication, QImage, QPainter

SIZES = (16, 20, 24, 32, 40, 48, 64, 128, 256)


def png(image: QImage) -> bytes:
    data = QByteArray()
    buffer = QBuffer(data)
    buffer.open(QIODevice.OpenModeFlag.WriteOnly)
    if not image.save(buffer, "PNG"):
        raise RuntimeError("could not encode PNG")
    return bytes(data.data())


def square(logo: QImage, size: int) -> QImage:
    canvas = QImage(size, size, QImage.Format.Format_ARGB32)
    canvas.fill(Qt.GlobalColor.transparent)
    scaled = logo.scaled(
        size, size, Qt.AspectRatioMode.KeepAspectRatio, Qt.TransformationMode.SmoothTransformation
    )
    painter = QPainter(canvas)
    painter.drawImage((size - scaled.width()) // 2, (size - scaled.height()) // 2, scaled)
    painter.end()
    return canvas


def main() -> int:
    _app = QGuiApplication.instance() or QGuiApplication([])
    from atica.gui import branding

    logo = branding._trimmed(branding.ATICA_LOGO)  # the artwork without its transparent margins
    if logo.isNull():
        print("ATICA logo not found")
        return 1
    images = [png(square(logo, s)) for s in SIZES]
    offset = 6 + 16 * len(SIZES)
    header = struct.pack("<HHH", 0, 1, len(SIZES))
    for size, data in zip(SIZES, images):
        header += struct.pack("<BBBBHHII", size % 256, size % 256, 0, 0, 1, 32, len(data), offset)
        offset += len(data)
    pathlib.Path(sys.argv[1]).parent.mkdir(parents=True, exist_ok=True)
    with open(sys.argv[1], "wb") as handle:
        handle.write(header + b"".join(images))
    print("icon written: %s (%s px)" % (sys.argv[1], ", ".join(map(str, SIZES))))
    return 0


if __name__ == "__main__":
    sys.exit(main())
