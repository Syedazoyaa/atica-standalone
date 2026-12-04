"""Copy the licence texts that must accompany the frozen application into dist/ATICA/licenses.

usage: python -I collect_licenses.py <atica repository> <standalone project> <output folder>

Only texts that exist on disk are copied; nothing is generated.  Extra official texts placed in the
project's ``licenses/`` folder (see its README) are copied too.
"""

import importlib.metadata
import pathlib
import shutil
import sys

#: distributions whose code ends up inside the application
BUNDLED = ("PySide6", "PySide6_Essentials", "PySide6_Addons", "shiboken6", "openpyxl", "et_xmlfile", "pyinstaller")


def main() -> int:
    repo, project, out = (pathlib.Path(a) for a in sys.argv[1:4])
    out.mkdir(parents=True, exist_ok=True)
    required = {
        "ATICA-LICENSE-GPL-3.0.txt": repo / "LICENSE",
        "ATICA-THIRD_PARTY_NOTICES.md": repo / "THIRD_PARTY_NOTICES.md",
        "Font-License-OFL-1.1.txt": repo / "src" / "atica" / "gui" / "resources" / "fonts" / "OFL.txt",
        "STANDALONE_NOTICES.txt": project / "STANDALONE_NOTICES.txt",
        "Python-LICENSE.txt": pathlib.Path(sys.base_prefix) / "LICENSE.txt",
    }
    for name, source in required.items():
        shutil.copyfile(source, out / name)  # a missing required text stops the build

    versions = ["Components in this build", "", "Python %s" % sys.version.split()[0]]
    for dist_name in BUNDLED:
        dist = importlib.metadata.distribution(dist_name)
        meta = dist.metadata
        licence = meta.get("License-Expression") or (meta.get("License") or "see the licence files").splitlines()[0]
        versions.append("%s %s - %s" % (dist_name, dist.version, licence))
        for entry in dist.files or []:
            text = str(entry).replace("\\", "/")
            lower = pathlib.PurePosixPath(text).name.lower()
            if ".dist-info/" in text and lower.startswith(("licen", "copying", "notice")):
                source = pathlib.Path(dist.locate_file(entry))
                if source.is_file():
                    shutil.copyfile(source, out / ("%s-%s" % (dist_name, source.name)))
    (out / "COMPONENTS.txt").write_text("\n".join(versions) + "\n", encoding="utf-8")

    extra = project / "licenses"
    for source in extra.glob("*.txt") if extra.is_dir() else []:
        shutil.copyfile(source, out / source.name)
    print("licence files: %d" % len(list(out.iterdir())))
    return 0


if __name__ == "__main__":
    sys.exit(main())
