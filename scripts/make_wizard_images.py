"""Create the installer's wizard artwork from the official logos in the installed ``atica`` package.

usage: python -I make_wizard_images.py <output folder>

Logos are only ever scaled down, with their proportions kept, onto a white background.  Several sizes
are written so that Inno Setup can pick a sharp one for the screen's display scaling.
"""

import pathlib
import sys

from PySide6.QtCore import QRect, Qt
from PySide6.QtGui import QColor, QFont, QGuiApplication, QImage, QPainter

SCALES = (100, 150, 200)
#: logical sizes: the banner at the top right of inner pages, and the panel on the first and last page
SMALL = (170, 52)
LARGE = (164, 314)


def canvas(width: int, height: int) -> QImage:
    image = QImage(width, height, QImage.Format.Format_RGB32)
    image.fill(QColor("white"))
    return image


def place(painter: QPainter, logo: QImage, box: QRect) -> None:
    """Draw ``logo`` centred in ``box``, as large as fits without changing its proportions."""
    scaled = logo.scaled(box.size(), Qt.AspectRatioMode.KeepAspectRatio, Qt.TransformationMode.SmoothTransformation)
    painter.drawImage(box.x() + (box.width() - scaled.width()) // 2, box.y() + (box.height() - scaled.height()) // 2, scaled)


def main() -> int:
    _app = QGuiApplication.instance() or QGuiApplication([])
    from atica.gui import branding
    from atica.gui.utils.fonts import FONT_FAMILY, register_fonts

    register_fonts()
    falcon = branding._trimmed(branding.FALCON_LOGO)
    atica_logo = branding._trimmed(branding.ATICA_LOGO)
    if falcon.isNull() or atica_logo.isNull():
        print("logo not found")
        return 1
    out = pathlib.Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for scale in SCALES:
        k = scale / 100

        def r(x: int, y: int, w: int, h: int) -> QRect:
            return QRect(round(x * k), round(y * k), round(w * k), round(h * k))

        small = canvas(round(SMALL[0] * k), round(SMALL[1] * k))
        painter = QPainter(small)
        place(painter, falcon, r(4, 4, SMALL[0] - 8, SMALL[1] - 8))
        painter.end()

        large = canvas(round(LARGE[0] * k), round(LARGE[1] * k))
        painter = QPainter(large)
        painter.setRenderHint(QPainter.RenderHint.TextAntialiasing)
        place(painter, atica_logo, r(32, 44, 100, 100))
        font = QFont(FONT_FAMILY)
        font.setPixelSize(round(26 * k))
        font.setWeight(QFont.Weight.DemiBold)
        painter.setFont(font)
        painter.setPen(QColor("#23262B"))
        painter.drawText(r(0, 152, LARGE[0], 36), Qt.AlignmentFlag.AlignCenter, branding.PRODUCT_NAME)
        painter.fillRect(r(32, 214, 100, 1), QColor("#C9CCD2"))
        place(painter, falcon, r(14, 232, 136, 52))
        painter.end()

        if not (small.save(str(out / ("small_%d.bmp" % scale))) and large.save(str(out / ("large_%d.bmp" % scale)))):
            print("could not write the images")
            return 1
    print("wizard artwork written to %s" % out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
