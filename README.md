# ATICA - standalone Windows application

Builds **`ATICA_Setup_0.5.1.exe`**, an installer for people who do not have (and do not need) Python.

This folder holds only packaging: the PyInstaller specification, the Inno Setup script, build
scripts and notices. It contains **no ATICA source code**. Each build installs the `atica` package
from the main repository (by default the sibling folder `..\atica`) into an isolated environment and
fails if the installed files differ from that repository.

## For users of the installer

Run `ATICA_Setup_0.5.1.exe` and approve the administrator prompt. Nothing else needs to be installed.
ATICA is installed for all users in `C:\Program Files\ATICA` (you can choose another folder), with a
Desktop and a Start Menu shortcut named *ATICA* and an *Installed apps* entry published by Falcon Informatics.

Earlier builds of this installer installed per user, under `AppData`. Windows treats that as a separate
installation, so the installer offers to remove it first (settings are kept).

* Windows 10 version 1809 or newer, 64-bit.
* Settings are kept in the registry (`HKCU\Software\ATICA\ATICA`) and the log in
  `%APPDATA%\ATICA\ATICA\atica-gui.log`. A copy installed with `pip` uses the same places.
* Uninstalling keeps settings and log unless you answer **Yes** when asked. A silent uninstall keeps them.
  Removal applies to the account that approved the administrator prompt; if someone else's administrator
  password was used, your own settings stay.
* Shortcuts belong to all users. A standard user cannot install ATICA without an administrator.
* The installer is **not code-signed**, so Windows SmartScreen may warn about an unknown publisher.

## For maintainers

### Prerequisites

* Windows 10/11 x64.
* Python 3.12 from python.org, reachable through the `py` launcher (or pass `-Python <python.exe>`).
* Inno Setup 6 (`winget install JRSoftware.InnoSetup`); set `$env:ISCC` if it is somewhere unusual.
* Internet access for the pinned packages in `requirements-build.txt`.
* A short project path. PySide6 contains very deep file paths; a long folder path makes `pip` fail
  with "No such file or directory" unless Windows long-path support is enabled.

### Build, verify

```powershell
.\scripts\build_app.ps1 -Fresh
```
```powershell
.\scripts\build_installer.ps1
```
```powershell
.\scripts\verify_build.ps1
```

If the ATICA repository is elsewhere, pass `-SourceRepo <folder>` to each script or set `ATICA_SOURCE`.

| Script | What it does |
|---|---|
| `build_app.ps1` | checks the version, creates `.venv-build`, installs the pinned tools and ATICA, proves the installed package equals the repository, creates the icon and the Falcon Informatics wizard artwork from the package's logos, runs PyInstaller with a minimal `PATH`, collects licence texts |
| `build_installer.ps1` | checks the application and its version, then compiles the installer |
| `verify_build.ps1` | checks version metadata, resources (byte for byte), Qt plugins and licence files, runs `ATICA.exe --check`, prints sizes and the installer's SHA-256 |

### Output

| Path | Content |
|---|---|
| `dist\ATICA\` | the application folder (PyInstaller one-folder mode); `ATICA.exe` plus `_internal\` and `licenses\` |
| `dist\installer\ATICA_Setup_0.5.1.exe` | the single file to distribute |
| `build\`, `.venv-build\` | intermediate files |

All of these are ignored by `.gitignore`.

### Testing a release

`verify_build.ps1` is not a substitute for installing. On a **clean** Windows 10 and Windows 11 machine
(or virtual machine) without Python, signed in as a standard (non-administrator) user:

1. Run the installer as a standard user, entering administrator credentials at the prompt. Check the wizard pages
   (Falcon Informatics logo, product information, full licence, destination under Program Files, Browse),
   both shortcuts and the *Installed apps* entry. Start ATICA and check that it opens maximized.
2. Start ATICA from each shortcut; visit all ten screens and run each calculator.
3. In Data Tools convert a CSV and an Excel file, import a BOM, export results (the save dialog must not open in the program folder).
4. Change a setting, restart, confirm it was kept; confirm the log file exists.
5. Drag a window edge and corner to resize; minimise and restore; resize again.
6. Uninstall and answer **No** (settings stay); reinstall, close ATICA, uninstall and answer **Yes** (settings and log are removed).

### Updating the version

1. Change `src\atica\version.py` in the ATICA repository. The executable and installer versions and the
   installer file name are generated from it.
2. Change `$ExpectedVersion` in `scripts\common.ps1`. It is a deliberate guard against building the wrong source.
3. Update the file name in this README and rebuild with `-Fresh`.

Never change `AppId` in `installer\installer.iss`: Windows uses it to upgrade and uninstall.
To update bundled libraries, change `requirements-build.txt`, rebuild and test again.

### How it differs from `pip install atica`

The application code is the same. The packaging adds only:

* The installer wizard adds a product information page before the licence. The licence page shows the
  repository's `LICENSE` unchanged.
* `launcher.py` calls `atica.gui.app:main`; if started inside the program folder it first switches to
  Documents, so exports are not saved among the program files.
* openpyxl is bundled, so Excel import and export always work.
* The executable has no console window, so `--version` prints nothing. The version is shown in the
  sidebar, the About screen and the file properties.

### Licensing

`licenses\` in the application is assembled by `scripts\collect_licenses.py`. **Open items before public
distribution** (see `licenses\README.md` and `STANDALONE_NOTICES.txt`):

* add the official LGPL-3.0 text (the PySide6 wheels do not include it) and review Qt's third-party attributions;
* decide how the corresponding source is offered for ATICA, Qt and PySide6 (GPL/LGPL), and publish the
  Git tag that `STANDALONE_NOTICES.txt` refers to;
* the build includes Qt Virtual Keyboard (GPL-3.0 only in open-source Qt) and other modules pulled in by Qt plugins;
* have someone qualified confirm the result. Nothing here has had a legal review.
