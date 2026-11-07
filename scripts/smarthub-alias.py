#!/usr/bin/env python3
"""Manage the reversible SmartHub-ID redirect on the tested Samsung TVs."""
import argparse
import json
from pathlib import Path
import runpy

home = runpy.run_path(str(Path(__file__).with_name('home-key.py')))
run_tv, BUILD = home['run_tv'], home['BUILD']
DB = '/opt/dbspace/user/5001/.appsvc.db'
BACKUP = Path(__file__).resolve().parents[1] / 'backup/QE55QEF1AUXXU/smarthub-alias-before.json'
ORIGINAL = 'com.samsung.tv.csfs'
KEY = 'DockHomeKy.Go'
ESCAPE = 'DockAlias1.SmartHub'
Q80 = False


def read_aliases():
    report = run_tv(f'sqlite3 {DB} "select alias_appid,appid,enable from alias_info;"')
    rows = {}
    for line in report.splitlines():
        fields = line.split('|')
        if len(fields) != 3:
            raise RuntimeError('Unexpected alias database output: ' + line)
        rows[fields[0]] = fields[1:]
    return rows


def change(action, alias, target=None):
    if Q80:
        if action == 'set':
            sql = f"insert or replace into alias_info values('{alias}','{target}','true');"
        else:
            sql = f"delete from alias_info where alias_appid='{alias}';"
        result = run_tv(f'sqlite3 {DB} "{sql}"')
        if result.strip():
            raise RuntimeError(result)
        result = run_tv('aul_test reload')
        if 'ret = 0' not in result:
            raise RuntimeError(result)
        return
    command = f'aul_test {action}_alias_appid {alias}'
    if target:
        command += ' ' + target
    result = run_tv(command)
    if 'test successful ret = 0' not in result:
        raise RuntimeError(result)


def main():
    global run_tv, BUILD, BACKUP, Q80
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=['status', 'apply', 'restore'])
    parser.add_argument('--tv', choices=['55', 'q80'], default='55')
    args = parser.parse_args()
    action = args.action
    Q80 = args.tv == 'q80'
    if Q80:
        run_tv = lambda command: home['run_tv'](command, tv='10.0.100.222')
        BUILD = 'T-NKMDEUC-REL-202607031800'
        BACKUP = BACKUP.parents[1] / 'QE49Q80TATXXU/smarthub-alias-before.json'
    release = run_tv('cat /etc/tizen-release')
    if f'BUILD_ID={BUILD}' not in release.splitlines():
        raise SystemExit('Unexpected firmware; no aliases changed.')
    current = read_aliases()
    expected = {ESCAPE: [ORIGINAL, 'true'], ORIGINAL: [KEY, 'true']}
    if action == 'status':
        print(json.dumps({k: current.get(k) for k in expected}, indent=2))
        return
    for alias, value in expected.items():
        if alias in current and current[alias] != value:
            raise SystemExit('Unexpected existing alias: ' + alias)
    if action == 'apply':
        if not BACKUP.exists():
            if any(alias in current for alias in expected):
                raise SystemExit('Redirect already exists without the baseline record; inspect before proceeding.')
            BACKUP.parent.mkdir(parents=True, exist_ok=True)
            BACKUP.write_text(json.dumps({'build': BUILD, 'before': {k: None for k in expected}}, indent=2) + '\n')
        saved = json.loads(BACKUP.read_text())
        if saved['build'] != BUILD or saved['before'] != {k: None for k in expected}:
            raise SystemExit('Unexpected baseline record.')
        # Preserve access first, then redirect the usual name.
        change('set', ESCAPE, ORIGINAL)
        change('set', ORIGINAL, KEY)
        after = read_aliases()
        if any(after.get(k) != v for k, v in expected.items()):
            raise RuntimeError('Alias readback failed; use restore.')
    else:
        # Restore normal SmartHub before removing the alternate entry point.
        for alias in [ORIGINAL, ESCAPE]:
            if alias in current:
                change('unset', alias)
        after = read_aliases()
        if any(alias in after for alias in expected):
            raise RuntimeError('Restore readback failed.')
    print('Verified ' + action + '; unrelated aliases left unchanged.')


if __name__ == '__main__':
    main()
