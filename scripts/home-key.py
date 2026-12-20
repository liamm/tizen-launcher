#!/usr/bin/env python3
"""Read, apply or restore the Home key on the tested QE55QEF1AUXXU."""
import argparse
import base64
import os
from pathlib import Path
import re
import socket
import subprocess

TV = "10.0.100.106"
BUILD = "T-RSLFDEUC-0090-REL-202608061939"
KEY = "db/appfw/home_appid"
DOCK = "DockHomeKy.Go"
ORIGINAL = "com.samsung.tv.csfs"
BACKUP = Path(__file__).resolve().parents[1] / "backup" / "home-key-original.txt"
TOOLS = Path(os.getenv("TIZEN_TOOLS", Path.home() / ".tizen-extension-platform/server/sdktools/data/tools"))


def run_tv(command, tv=TV):
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as route:
        route.connect((tv, 26101))
        local = route.getsockname()[0]
    with socket.socket() as server:
        server.bind((local, 0))
        server.listen(2)
        server.settimeout(8)
        payload = f"({command}) > /dev/tcp/{local}/{server.getsockname()[1]} 2>&1"
        encoded = base64.b64encode(payload.encode()).decode()
        request = "0 appinstall tpk probe.tpk`echo${IFS}" + encoded + "|base64${IFS}-d|bash`.tpk"
        # SDB returns "closed" even on success. Use the TV's callback for readback.
        subprocess.run([TOOLS / "sdb", "-s", tv + ":26101", "shell", request],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=12)
        with server.accept()[0] as client:
            if client.getpeername()[0] != tv:
                raise RuntimeError("Unexpected callback address")
            client.settimeout(5)
            return client.makefile().read()


MAIN = "http://tizen.org/appcontrol/operation/main"
NATIVE_BACKUP = BACKUP.with_name("native-home-original.txt")


def native_handler():
    report = run_tv(f"aul_test get_default_app {MAIN}")
    match = re.search(r"^result: ([\w.]+)$", report, re.M)
    if not match:
        raise SystemExit("Cannot identify native Home handler: " + report)
    return match[1]


def set_native(target):
    print(run_tv(f"aul_test set_default_app_by_operation {MAIN} {target}").strip())
    if native_handler() != target:
        raise SystemExit("Native Home assignment did not verify")
    print("Verified native Home:", target)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["status", "apply", "apply-native", "restore"])
    action = parser.parse_args().action
    subprocess.run([TOOLS / "sdb", "connect", TV + ":26101"], check=True, timeout=10)
    read = f"vconftool get {KEY}"
    report = run_tv(f"cat /etc/tizen-release; {read}; vconftool get db/appfw/startup_appid")
    print(report, end="")
    if f"BUILD_ID={BUILD}" not in report.splitlines():
        raise SystemExit("Unexpected firmware")
    match = re.search(rf"^{KEY}, value = ([\w.]+) \(String\)$", report, re.M)
    if not match:
        raise SystemExit("Could not read Home")
    if action == "status":
        print("Native Home:", native_handler())
        return
    if match[1] not in (ORIGINAL, DOCK):
        raise SystemExit("Unexpected current Home assignment")
    baseline = f"BUILD_ID={BUILD}\n{KEY}={ORIGINAL}\n"
    if action.startswith("apply") and not BACKUP.exists() and match[1] == ORIGINAL:
        with BACKUP.open("x") as file:
            file.write(baseline)
    if not BACKUP.exists() or BACKUP.read_text() != baseline:
        raise SystemExit("Missing or unexpected Home backup")
    target = ORIGINAL if action == "restore" else DOCK
    if action == "apply-native" or (action == "restore" and NATIVE_BACKUP.exists()):
        current = native_handler()
        native_baseline = f"BUILD_ID={BUILD}\n{MAIN}={ORIGINAL}\n"
        if action == "apply-native" and current == ORIGINAL and not NATIVE_BACKUP.exists():
            with NATIVE_BACKUP.open("x") as file:
                file.write(native_baseline)
        if (current not in (ORIGINAL, DOCK) or not NATIVE_BACKUP.exists()
                or NATIVE_BACKUP.read_text() != native_baseline):
            raise SystemExit("Unexpected native Home assignment or backup")
        if current != target:
            set_native(target)
    if f"{KEY}, value = {target} (String)" not in run_tv(read).splitlines():
        run_tv(f"vconftool set -t string -f {KEY} {target}")
    result = run_tv(read)
    if f"{KEY}, value = {target} (String)" not in result.splitlines():
        raise SystemExit("Home readback failed: " + result)
    print("Verified:", result.strip())


if __name__ == "__main__":
    main()
