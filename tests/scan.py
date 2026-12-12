"""Exercise queue, descriptor retries and multi-batch records on a temporary tree."""
import json
import os
from pathlib import Path
import resource
import subprocess
import tempfile

here = Path(__file__).resolve().parent

def outputs(binary, tree, jobs, low_fds):
    def constrain():
        _, hard = resource.getrlimit(resource.RLIMIT_NOFILE)
        resource.setrlimit(resource.RLIMIT_NOFILE, (64, hard))

    p = subprocess.run(
        [binary, '--json', '-n', '100000', '-j', str(jobs), '.'],
        env=dict(os.environ, CLEVER_ROOT=str(tree), PWD=str(tree), CLEVER_THREADS='32'),
        cwd=tree, capture_output=True, check=True, timeout=30,
        preexec_fn=constrain if low_fds else None,
    )
    assert not p.stderr, p.stderr[:300]
    rows = list(map(json.loads, p.stdout.splitlines()))
    assert all(not r.get('unreadable') for r in rows)
    by_name = {r['path']: r for r in rows}
    assert len(by_name) == len(rows)
    return by_name

with tempfile.TemporaryDirectory(dir=here) as tmp:
    tree = Path(tmp)
    wide = tree / 'wide'
    wide.mkdir()
    for i in range(160):
        leaf = wide / str(i)
        leaf.mkdir()
        (leaf / 'one').write_text(str(i))
        (leaf / 'link').symlink_to('one')
    for i in range(1100):
        (wide / ('dir-record-' + 'x' * 77 + str(i))).touch()
    for i in range(20):
        leaf = tree / 'deep'
        for j in range(8):
            leaf = leaf / str(i)
            leaf.mkdir(parents=True, exist_ok=True)
    expected = outputs(here.parent/'out/dulce', tree, 1, False)
    assert len(expected) == 1743, len(expected)
    assert expected['.']['files'] == 1420, expected['.']
    assert expected['.']['apparent'] == sum(len(str(i)) + 3 for i in range(160)), expected['.']
    for jobs, low_fds in [(1,False), (2,False), (8,False), (32,False), (4,True)]:
        result = outputs(here.parent/'out/dulce', tree, jobs, low_fds)
        assert expected == result, (jobs,low_fds, len(result))
        print(jobs, 'low_fds' if low_fds else 'normal', len(result), 'paths matched')
