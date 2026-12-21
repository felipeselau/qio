const { describe, it } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { SLOT_GRACE_MS } = require('../src/slots');

describe('slot grace', () => {
  it('app usa a mesma tolerância da joinQueue', () => {
    const dart = fs.readFileSync(
      path.join(__dirname, '../../app/lib/services/wait_format.dart'),
      'utf8',
    );
    const match = dart.match(
      /const Duration slotGrace = Duration\(minutes: (\d+)\);/,
    );
    assert.ok(match, 'slotGrace não encontrado em wait_format.dart');
    assert.equal(Number(match[1]) * 60 * 1000, SLOT_GRACE_MS);
  });
});
