import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {rad} from '../lift-captive-link/geometry.mjs';

const rows = JSON.parse(readFileSync(process.argv[2], 'utf8'));
assert.equal(rows.length, 8);
for (const hz of [960, 1920]) {
  const atRate = rows.filter(row => row.hz === hz);
  assert.equal(atRate.length, 4);
  for (const mode of ['solid', 'pad-cut', 'rod-cut', 'follower-cut']) {
    const matches = atRate.filter(row => row.mode === mode);
    assert.equal(matches.length, 1, `${hz} Hz: expected one ${mode} row`);
    const [row] = matches;
    if (mode === 'follower-cut') {
      assert.equal(row.passed, false);
      assert.equal(row.reads.length, 4);
      assert.ok(row.reads.every(({minAngle}) => minAngle >= rad(75)));
      assert.ok(row.outsideAngle > rad(5) || row.outsideStroke > .00025);
    } else {
      assert.ok(row.passed, `${hz} Hz: ${mode} dry contract failed`);
    }
  }
}
console.log('Dry qualification and follower-reset negative control verified at both rates.');
