# PyInstaller specification (one-folder build).  Run it through scripts\build_app.ps1.
# The ``atica`` package comes from the build environment, installed from the shared source repository.

import os
import sys

from PyInstaller.utils.hooks import collect_data_files
from PyInstaller.utils.win32.versioninfo import (
    FixedFileInfo,
    StringFileInfo,
    StringStruct,
    StringTable,
    VarFileInfo,
    VarStruct,
    VSVersionInfo,
)

import atica

VERSION = atica.__version__
NUMBERS = tuple(int(part) for part in VERSION.split(".")[:3]) + (0,)
NAME = "ATICA"
ROOT = SPECPATH
ICON = os.path.join(ROOT, "assets", "installer_icon.ico")

# Fonts and their licence, SVG icons and backdrops, PNG logos: kept at the same relative paths
# (atica/gui/resources/...), so the package finds them through __file__ exactly as in a pip install.
datas = collect_data_files("atica")

version_info = VSVersionInfo(
    ffi=FixedFileInfo(filevers=NUMBERS, prodvers=NUMBERS),
    kids=[
        StringFileInfo(
            [
                StringTable(
                    "040904B0",
                    [
                        StringStruct("CompanyName", "Falcon Informatics"),
                        StringStruct("FileDescription", NAME),
                        StringStruct("FileVersion", VERSION),
                        StringStruct("InternalName", "ATICA"),
                        StringStruct("LegalCopyright", "Falcon Informatics. Licensed under GPL-3.0."),
                        StringStruct("OriginalFilename", "ATICA.exe"),
                        StringStruct("ProductName", NAME),
                        StringStruct("ProductVersion", VERSION),
                    ],
                )
            ]
        ),
        VarFileInfo([VarStruct("Translation", [0x0409, 1200])]),
    ],
)

a = Analysis(
    [os.path.join(ROOT, "launcher.py")],
    datas=datas,
    # openpyxl is imported inside functions; the GUI offers Excel only when it can be found.
    hiddenimports=["openpyxl"],
    excludes=["tkinter", "pytest", "hypothesis"],
    noarchive=False,
)
# Every bundled binary must come from the build environment, the Python installation or Windows,
# never from some other program that happens to be on this machine.
_allowed = tuple(
    os.path.normcase(os.path.realpath(p)) + os.sep
    for p in (sys.prefix, sys.base_prefix, os.environ.get("SystemRoot", r"C:\Windows"))
)
_foreign = [src for _n, src, _t in a.binaries if not os.path.normcase(os.path.realpath(src)).startswith(_allowed)]
if _foreign:
    raise SystemExit("Binaries from outside the build environment: %s" % ", ".join(_foreign))

pyz = PYZ(a.pure)
exe = EXE(
    pyz,
    a.scripts,
    [],
    exclude_binaries=True,
    name="ATICA",
    console=False,
    icon=ICON,
    version=version_info,
    upx=False,
)
coll = COLLECT(exe, a.binaries, a.datas, name="ATICA", upx=False)
