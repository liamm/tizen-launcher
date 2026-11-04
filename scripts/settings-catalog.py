"""Generate Dock's manageable app catalogue from this TV's vd_applist output."""
import json
import re
import sys
from pathlib import Path

# These built-ins also appear in vd_applist with is_removable=1 on this model.
BUILT_INS = {
    "com.samsung.tv.AICompanionUILauncher", "com.samsung.tv.SmartThingsApp",
    "com.samsung.tv.bixby-promotion", "25emanual2.emanual", "org.tizen.browser",
    "DockHomeKy.Go", "DockHome01.Launcher",
}


def catalogue(report):
    apps = []
    for block in re.split(r"(?=^-+app_id\s*=)", report, flags=re.M):
        fields = dict(re.findall(r"^-+(\w+)\s*=(.*?)-+\r?$", block, re.M))
        app_id = fields.get("app_tizen_id")
        if (app_id and app_id not in BUILT_INS and fields.get("is_removable") == "1"
                and fields.get("is_hidden") == "0" and fields.get("app_id")):
            apps.append({"id": fields["app_id"], "target": app_id, "name": fields["app_title"]})
    if not apps:
        raise ValueError("No user apps found in vd_applist")
    return apps


if __name__ == "__main__":
    apps = catalogue(Path(sys.argv[1]).read_text())
    Path(sys.argv[2]).write_text("const MANAGEABLE_APPS = " + json.dumps(apps, indent=2, ensure_ascii=False) + ";\n")
