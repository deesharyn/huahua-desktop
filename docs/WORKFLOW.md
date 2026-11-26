# Git and release workflow / 版本管理

`main` should stay buildable. For an independent change, create a short-lived
branch (`feat/...`, `fix/...`, `docs/...`), make the change, run relevant tests,
review the diff and create one focused commit. Small solo changes may be committed
directly on main after the same checks. Suggested commit prefixes: `feat:`,
`fix:`, `docs:`, `test:`, `chore:`. Do not force-push main.

每个独立功能先验证，再提交清楚描述行为的 commit。提交之前检查待暂存内容，
不要把不相关的用户改动一起提交。

```sh
./scripts/build.sh
./scripts/test.sh
python3 scripts/audit-public.py
 git diff --cached
 git commit -m "fix: preserve the displayed pose when typing interrupts movement"
 git push origin main
```

The optional `.githooks/pre-commit` / `pre-push` hooks run the public-data audit.
Enable them once per clone: `git config core.hooksPath .githooks`. The scan is a
heuristic; always inspect new images and history yourself. Never store credentials,
raw pet photographs, private machine paths or signing keys here. Use a GitHub
noreply email (`git config user.email ...`) for public commits.

For a stable release, complete the manual checks in `docs/TESTING.md`, update
`VERSION` and release notes, build and test, commit, then package a clean commit:

```sh
./scripts/package-release.sh
 git tag -a "v$(cat VERSION)" -m "Huahua Desktop $(cat VERSION)"
 git push origin main --follow-tags
 gh release create "v$(cat VERSION)" dist/Huahua-*-macOS-arm64.zip dist/SHA256SUMS.txt \
   --verify-tag --title "Huahua Desktop v$(cat VERSION)" --notes-file docs/RELEASE_NOTES.md
```

Do not overwrite a tag or a release to fix a bug; release the next patch version.
Binary releases use local ad-hoc signing, not Developer ID signing, and are not
notarized. Describe that explicitly. Never recommend disabling Gatekeeper.
Artwork remains outside MIT; verify distribution rights before each public release.
