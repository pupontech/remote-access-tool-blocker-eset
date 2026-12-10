"""Verify release ZIP payloads byte-for-byte against an exact Git commit."""
import argparse
import hashlib
from pathlib import Path, PurePosixPath
import subprocess
import zipfile

# ZIP folders that map to a different repo folder
PREFIXES = {'revert-docs/': 'revert/docs/', 'gui/': 'kit/gui/'}


def source_for(name, tracked):
    for zp, rp in PREFIXES.items():
        if name.startswith(zp):
            return rp + name[len(zp):]
    if name in tracked:
        return name
    candidates = [p for p in tracked if PurePosixPath(p).name == PurePosixPath(name).name]
    assert len(candidates) == 1, (name, candidates)
    return candidates[0]


def verify(archive, commit):
    tracked = subprocess.check_output(
        ['git', 'ls-tree', '-r', '--name-only', commit], text=True
    ).splitlines()
    with zipfile.ZipFile(archive) as bundle:
        names = bundle.namelist()
        assert bundle.testzip() is None, 'ZIP corruption'
        assert len(names) == len(set(names)), 'duplicate ZIP members'
        for name in names:
            path = PurePosixPath(name)
            assert not path.is_absolute() and '..' not in path.parts and chr(92) not in name, name
            source = source_for(name, tracked)
            expected = subprocess.check_output(['git', 'show', commit + ':' + source])
            assert bundle.read(name) == expected, ('source mismatch', name, source)
    digest = hashlib.sha256(archive.read_bytes()).hexdigest()
    assert archive.with_suffix('.zip.sha256').read_text().split()[0] == digest, 'checksum mismatch'
    print(f'PASS: {len(names)} members exactly match {commit}; SHA256 {digest}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('archive', type=Path)
    parser.add_argument('--commit', default='HEAD')
    args = parser.parse_args()
    verify(args.archive, args.commit)
