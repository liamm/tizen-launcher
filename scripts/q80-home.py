#!/usr/bin/env python3
"""Start, stop or check the short-Home listener on the 49-inch Samsung Q80."""
import argparse
import runpy
import subprocess
import time
from pathlib import Path

TV = '10.0.100.222'
MODEL = 'QE49Q80TATXXU'
UNIT_DIR = '/opt/usr/home/owner/.config/systemd/user'
UNIT = 'dock-q80-home.service'
TV_SCRIPT = '/home/owner/share/tmp/sdk_tools/dock-q80-home.sh'
STATE = '/tmp/dock-home-q80'
helper = runpy.run_path(str(Path(__file__).with_name('home-key.py')))
def run(command):
    return helper['run_tv'](command, tv=TV)

sdb = str(helper['TOOLS'] / 'sdb')
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('action', choices=['start', 'stop', 'status', 'enable-boot', 'disable-boot'])
action = parser.parse_args().action
target = TV + ':26101'
subprocess.run([sdb, 'connect', target], check=True, timeout=10)
devices = subprocess.check_output([sdb, 'devices'], text=True)
if [target, 'device', MODEL] not in [line.split() for line in devices.splitlines()]:
    raise SystemExit('49-inch Q80 not connected')

def checked(command):
    result = run(command + ' && echo DONE')
    if 'DONE' not in result.splitlines():
        raise SystemExit(result or 'TV command failed')


link = f'{UNIT_DIR}/delayed.target.wants/{UNIT}'
if action == 'enable-boot':
    checked(f'umask 022; mkdir -p {UNIT_DIR}/delayed.target.wants')
    for local, name in [('q80-youtube.sh', 'dock-q80-youtube.sh'), ('q80-apps.sh', 'dock-q80-apps.sh'), ('q80-wake.sh', 'dock-q80-wake.sh'), ('q80-home-listener.sh', 'dock-q80-listener.sh'), ('q80-home.service', UNIT)]:
        staged = '/home/owner/share/tmp/sdk_tools/' + name
        subprocess.run([sdb, '-s', target, 'push', str(Path(__file__).with_name(local)), staged], check=True)
        # Update only our names, atomically, and preserve the old file if copying fails.
        checked(f'cd {UNIT_DIR} && install -m 644 {staged} {name}.new && mv {name}.new {name}')
    checked(f'(test "$(readlink {link})" = ../{UNIT} || ln -s ../{UNIT} {link})')
    print('Dock startup enabled for the next Q80 boot.')
    raise SystemExit
if action == 'disable-boot':
    checked(f'(test ! -L {link} || (test "$(readlink {link})" = ../{UNIT} && unlink {link}))')
    print('Dock startup disabled for the next Q80 boot.')
    raise SystemExit

# The boot service runs as the TV owner, separately from the temporary SDK listener.
boot_group = '/sys/fs/cgroup/systemd/user.slice/user-5001.slice/systemd-user-sessions.service/' + UNIT
if 'active' in run(f'test -r {boot_group}/cgroup.procs && grep -q "[0-9]" {boot_group}/cgroup.procs && echo active'):
    if action == 'stop':
        raise SystemExit('Boot service is active. Use disable-boot, then cold-restart the Q80 to stop it.')
    print('Q80 Home listener is active (TV boot service)')
    raise SystemExit

# The transient directory and its PID file belong only to the TV SDK account.
status = f'test -s {STATE}/pid && ! flock -n {STATE}/lock true && kill -0 "$(cat {STATE}/pid)"'
if action == 'start' and 'active' not in run(f'{status} && echo active'):
    subprocess.run([sdb, '-s', target, 'push', str(Path(__file__).with_name('q80-home-listener.sh')),
                    TV_SCRIPT], check=True)
    run(f'umask 077; mkdir -p {STATE} || exit 1; nohup setsid bash -c "$(cat {TV_SCRIPT})" dock-home {STATE} </dev/null >/dev/null 2>&1 &')
    time.sleep(0.5)
elif action == 'stop':
    # Bash defers traps while waiting for a key. Signal the listener's whole session.
    run(f'if {status}; then kill -TERM -- "-$(cat {STATE}/pid)"; fi')
    time.sleep(0.5)
active = 'active' in run(f'{status} && echo active')
print('Q80 Home listener is ' + ('active' if active else 'stopped'))
if action != 'status' and active != (action == 'start'):
    raise SystemExit(1)
