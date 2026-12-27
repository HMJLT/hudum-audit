"""Integration checks for the native executable (uses only synthetic data)."""
import hashlib
import json
import pathlib
import subprocess
import sys
import tempfile

binary = pathlib.Path(sys.argv[1]).resolve()
with tempfile.TemporaryDirectory() as d:
    sample = pathlib.Path(d) / 'sample.txt'
    sample.write_bytes(b'\xef\xbb\xbf' + '\u1820\u180b\u180e\u182a\r\n\U000f0000'.encode('utf-8'))
    before = hashlib.sha256(sample.read_bytes()).digest()
    proc = subprocess.run([binary, sample], capture_output=True, check=True)
    r = json.loads(proc.stdout)
    assert r['scalar_count'] == 8, r
    assert [f['rule'] for f in r['findings']] == ['LEADING_BOM', 'FVS_PRESENT', 'MVS_PRESENT', 'PRIVATE_USE'], r
    assert r['findings'][-1]['line'] == 2 and r['findings'][-1]['column'] == 1, r
    assert r['review_count'] == 1 and r['info_count'] == 3, r
    assert hashlib.sha256(sample.read_bytes()).digest() == before
    assert str(sample).encode() not in proc.stdout
    sample.write_bytes(b'\xff\xfe')
    assert subprocess.run([binary, sample], capture_output=True).returncode != 0
    assert subprocess.run([binary, sample.with_name('missing.txt')], capture_output=True).returncode != 0
    assert subprocess.run([binary], capture_output=True).returncode != 0
    assert subprocess.run([binary, '--help'], capture_output=True, check=True).stdout.startswith(b'Hudum Audit')
print('CLI smoke checks passed: UTF-8/BOM, CRLF, astral scalar, read-only, report privacy, malformed UTF-8, missing file, argument validation, help.')
