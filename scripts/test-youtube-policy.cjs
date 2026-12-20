const assert = require('node:assert/strict');
const policy = require('../launcher/youtube-policy.js');
for (let minute = 0; minute < 1440; minute++) {
  const date = new Date(2026, 11, 18, Math.floor(minute / 60), minute % 60);
  assert.equal(policy.restricted(date), minute < 510 || minute >= 1140);
}
const blocked = new Date(2026, 11, 18, 20);
const p = policy.create();
p.down(10000, false); p.down(10100, true); p.down(10200, false);
assert.equal(p.blocked(blocked), true, 'holding Down cannot unlock');
p.release(); p.down(10300, false); p.release(); p.down(10400, false);
assert.equal(p.blocked(blocked), false);
assert.equal(p.launch(), true);
p.returned(); assert.equal(p.blocked(blocked), true, 'returning revokes the override');
p.down(20000, false); p.release(); p.down(22000, false); p.release(); p.down(22100, false);
assert.equal(p.blocked(blocked), true, 'expired sequence cannot unlock');
p.resetSequence(); p.release(); p.down(22200, false);
assert.equal(p.blocked(blocked), true, 'moving away resets the sequence');
console.log('PASS: all schedule minutes, separate presses, sequence expiry and session reset');
