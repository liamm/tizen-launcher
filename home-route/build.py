#!/usr/bin/env python3
"""Build a declarative Home routing package and a rule-free rollback package."""
from pathlib import Path
import struct
from zipfile import ZipFile, ZIP_DEFLATED

root = Path(__file__).resolve().parent
out = root / 'Debug'
out.mkdir(exist_ok=True)
# ARM EABI executable with only exit(0). Never used by the key rule.
code = bytes.fromhex('0000a0e30170a0e3000000ef')
size = 52 + 32 + len(code)
ident = b'\x7fELF\x01\x01\x01' + bytes(9)
elf = struct.pack('<16sHHIIIIIHHHHHH', ident, 2, 40, 1, 0x10054, 52, 0,
                  0x05000000, 52, 32, 1, 0, 0, 0)
elf += struct.pack('<IIIIIIII', 1, 0, 0x10000, 0x10000, size, size, 5, 4096) + code
rule = '''
  <app-context appid="DockRoute1.Rule">
    <app-context-rule>
      <source selector="key" override="true">XF86Home</source>
      <condition selector="app" state="alive">org.tizen.hbbtv</condition>
      <target selector="app" request="force-launch" args="__K_EX_FORCE_BOOST:enable">DockHomeKy.Go</target>
    </app-context-rule>
  </app-context>'''
for name, version, rules in [('apply', '1.0.36', rule), ('restore', '1.0.37', '')]:
    manifest = f'''<?xml version="1.0" encoding="UTF-8"?>
<manifest xmlns="http://tizen.org/ns/packages" api-version="5.0" package="DockRoute1" version="{version}">
  <profile name="common"/>
  <ui-application appid="DockRoute1.Rule" exec="exit-only" type="capp" multiple="false" taskmanage="false" nodisplay="true">
    <label>Dock Home Routing</label><icon>icon.png</icon>
  </ui-application>{rules}
  <shortcut-list/>
  <privileges><privilege>http://tizen.org/privilege/appmanager.launch</privilege></privileges>
</manifest>
'''
    with ZipFile(out / f'{name}-unsigned.tpk', 'w', ZIP_DEFLATED) as z:
        z.writestr('tizen-manifest.xml', manifest)
        z.writestr('bin/exit-only', elf)
        z.write(root.parent / 'keyapp/icon.png', 'shared/res/icon.png')
    (out / f'{name}-manifest.xml').write_text(manifest)
print(out)
