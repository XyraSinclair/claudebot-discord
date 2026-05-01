"""Stub: Windows Scheduled Task setup.

This file existed in the upstream Windows project to register a Scheduled Task
that auto-starts run.py at logon. On macOS, the equivalent is a launchd
LaunchAgent.

To install on macOS:
    bash scripts/install_launchd.sh

To uninstall on macOS:
    bash scripts/uninstall_launchd.sh

Kept as a stub so docs and historical references keep resolving.
"""

import sys


def main():
    print(__doc__)
    sys.exit(0)


if __name__ == "__main__":
    main()
