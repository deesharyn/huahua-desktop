#!/usr/bin/env python3
"""Heuristic public-data audit of index, unignored files, and every reachable Git blob.
Never prints matching secret values. Manual diff and image review are still required.
"""
import re
import subprocess
import sys
import zipfile

def git(*args):
    return subprocess.run(['git', *args], stdout=subprocess.PIPE, stderr=subprocess.PIPE)

rules = {
    'private absolute path': re.compile(rb'/(?:Users|home)/[A-Za-z0-9_.-]+/'),
    'Windows personal path': re.compile(rb'[A-Za-z]:\\(?:Users|Documents and Settings)\\[^\\\s]+'),
    'GitHub credential': re.compile(rb'(?:gh[pousr]_|github_pat_)[A-Za-z0-9_]{20,}'),
    'API credential': re.compile(rb'sk-(?:proj-)?[A-Za-z0-9_-]{24,}'),
    'AWS key': re.compile(rb'(?:AKIA|ASIA)[A-Z0-9]{16}'),
    'private key': re.compile(rb'-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----'),
    'URL credentials': re.compile(rb'https?://[^\s/@:]+:[^\s/@]+@'),
}
email = re.compile(rb'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b')
problems = []
checked = set()

def inspect(label, data):
    for name, pattern in rules.items():
        if pattern.search(data):
            problems.append(f'{label}: {name}')
    # Email checks are for text and commit metadata, not compressed binary pixels.
    if b'\0' not in data[:8192]:
        for match in email.finditer(data):
            if not match.group().endswith(b'@users.noreply.github.com'):
                problems.append(f'{label}: non-noreply email')
                break

def inspect_path(path):
    lower = path.lower()
    if lower.endswith(('.heic', '.jpg', '.jpeg', '.pem', '.p12', '.pfx', '.key')) or '/photos/' in '/'+lower:
        problems.append(f'{path}: private photograph or credential file type')

listing = git('ls-files', '--cached', '--others', '--exclude-standard', '-z')
if listing.returncode:
    sys.exit('Run inside the project Git repository.')
paths = [p.decode('utf-8') for p in listing.stdout.split(b'\0') if p]
for path in paths:
    inspect_path(path)
    try:
        with open(path, 'rb') as file:
            inspect(path, file.read())
    except OSError:
        pass  # A tracked deletion is reviewed via its staged snapshot/history.
    staged = git('show', ':'+path)
    if staged.returncode == 0:
        inspect('index:'+path, staged.stdout)

history = git('rev-list', '--objects', '--all')
for line in history.stdout.splitlines():
    oid, _, path = line.partition(b' ')
    if oid in checked:
        continue
    checked.add(oid)
    if git('cat-file', '-t', oid.decode()).stdout.strip() == b'blob':
        if path:
            inspect_path(path.decode('utf-8', errors='replace'))
        inspect('history:'+oid.decode()[:12], git('cat-file', 'blob', oid.decode()).stdout)
log = git('log', '--all', '--format=%an <%ae>%n%cn <%ce>%n%B')
inspect('commit metadata', log.stdout)
if '--release' in sys.argv:
    index = sys.argv.index('--release')
    with zipfile.ZipFile(sys.argv[index+1]) as archive:
        for item in archive.infolist():
            if not item.is_dir():
                inspect_path(item.filename)
                inspect('release:'+item.filename, archive.read(item))
if problems:
    print('\n'.join(sorted(set(problems))), file=sys.stderr)
    sys.exit(1)
print(f'PASS: public-data heuristic audit; {len(paths)} paths and {len(checked)} reachable objects reviewed. No matching private data found.')
