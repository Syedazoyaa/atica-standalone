"""PyInstaller entry script. It calls ATICA's own entry point, ``atica.gui.app:main``."""

import os
import sys

from atica.gui.app import main


def leave_program_folder() -> None:
    """File dialogs (import, export) open in the working directory.

    A double-click on ATICA.exe starts it inside the program folder, where users' files must not go,
    so move to Documents in that case.  Any other working directory is left alone.
    """
    if not getattr(sys, "frozen", False):
        return
    program = os.path.normcase(os.path.dirname(os.path.abspath(sys.executable)))
    current = os.path.normcase(os.getcwd())
    if current != program and not current.startswith(program + os.sep):
        return
    from PySide6.QtCore import QStandardPaths

    documents = QStandardPaths.writableLocation(QStandardPaths.StandardLocation.DocumentsLocation)
    for folder in (documents, os.path.expanduser("~")):
        if folder and os.path.isdir(folder):
            os.chdir(folder)
            return


if __name__ == "__main__":
    leave_program_folder()
    sys.exit(main())
