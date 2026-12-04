"""Fail the build unless the installed ``atica`` is exactly the code in the source repository.

usage: python -I check_source.py <repository> <expected version>
"""

import hashlib
import importlib.metadata
import pathlib
import sys


def tree(root: pathlib.Path) -> dict:
    return {
        p.relative_to(root).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest()
        for p in root.rglob("*")
        if p.is_file() and "__pycache__" not in p.parts
    }


def main() -> int:
    import atica

    repo, expected = pathlib.Path(sys.argv[1]), sys.argv[2]
    installed = pathlib.Path(atica.__file__).parent
    versions = {atica.__version__, importlib.metadata.version("atica")}
    if versions != {expected}:
        print("version mismatch: %s, expected %s" % (sorted(versions), expected))
        return 1
    source, copy = tree(repo / "src" / "atica"), tree(installed)
    if source != copy:
        changed = sorted(k for k in set(source) | set(copy) if source.get(k) != copy.get(k))
        print("installed atica differs from the repository:", changed[:20])
        return 1
    print("installed atica %s matches the repository (%d files)" % (expected, len(source)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
