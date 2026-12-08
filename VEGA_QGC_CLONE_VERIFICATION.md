# VEGA QGC Clone Verification — Windows

Date of audit: 2026-12-08
Host: Windows (`win32`), Git 2.50.1.windows.1
Audit type: read-only Git and source inspection (no branch/commit/tag/reset/fetch-branch changes)

---

## Verdict at a glance

| Check | Result |
|---|---|
| Repository is valid Git | **Yes** |
| Expected working directory | **No** — repo is in a subdirectory (see §1) |
| Remote | `origin` = fork only (no upstream remote) |
| Branch | `master`, up to date with `origin/master` |
| HEAD | `2f9ad436085d4874adbd391259c110fc16aa6cbf` |
| Working tree | **Clean** (no modifications, no untracked files) |
| Local tags | **0** (fork carries no tags) |
| Source version | **Post-V5.1 `master` (`v5.2.0-dev` line)**, 219 commits after 2026-09-30 |
| Matches upstream QGC v5.1.5 (`3a67d31…`) | **No** |
| Matches upstream QGC `master` (`2f9ad43…`) | **Yes — byte-identical tree** |
| VEGA-specific changes present | **None found** — the fork is currently an unmodified upstream mirror |

**Bottom line:** This clone is a complete, clean clone of the fork's `master`, and that `master` is exactly upstream `mavlink/QGroundControl` `master` at `2f9ad436…` (the V5.2 development line). It is **not** QGC v5.1.5, and the previously verified v5.1.5 commit `3a67d31f0c36bf3fe38ec52970d250a89d0aaf67` is not present in this clone's object database. No local modifications, no untracked files, no VEGA patches.

---

## 1. Working directory

- Shell working directory: `C:\dev\qgc`
- The directory `C:\dev\qgc` is **not** a Git repository; it contains one subdirectory:
  - `C:\dev\qgc\qgroundcontrol-vega`
- `git rev-parse --show-toplevel` inside that subdirectory returns:

```
C:/dev/qgc/qgroundcontrol-vega
```

- A second, unrelated path `C:\dev\qgroundcontrol-vega` also exists but is **not** a Git repository and is not this clone.

So the actual QGC repository root for this audit is **`C:\dev\qgc\qgroundcontrol-vega`**. All findings below refer to that path. The requested `C:\dev\qgc` is the parent folder.

---

## 2. Valid Git repository

- `C:\dev\qgc\qgroundcontrol-vega\.git` exists and is a directory (not a worktree file).
- `git rev-parse --show-toplevel` succeeds.
- Clone type: **full clone**, `git rev-parse --is-shallow-repository` → `false`.
- No partial-clone/object filter configured in `.git/config`.
- Reachable history: **22,194 commits**, root commit `4fa6562e5c8c86b98e81b541495ab9c5d9f3fdb9` — `Initial import`, 2010-04-03.
- Repository size: `.git` ≈ **481.6 MB**.
- Tracked files at HEAD: **6,158**.
- `git worktree list` → single worktree at `C:/dev/qgc/qgroundcontrol-vega` on `master`.
- No `.gitmodules`, no submodules (`git submodule status` empty).
- Clone recorded in reflog: `2026-12-08 13:59:17 +0530: clone: from https://github.com/dennis-sabu/qgroundcontrol-vega.git`.

---

## 3. `git remote -v`

```
origin  https://github.com/dennis-sabu/qgroundcontrol-vega.git (fetch)
origin  https://github.com/dennis-sabu/qgroundcontrol-vega.git (push)
```

- Only one remote: **`origin`** (the fork named in the task).
- **No `upstream` remote is configured.** Adding one would modify `.git/config`, so it was not done during this read-only audit.
- `.git/config` fetch refspec: `+refs/heads/*:refs/remotes/origin/*` (normal). No tag refspec, which is consistent with the tagless clone.

---

## 4. Current branch

```
master
```

- `git status`: `On branch master` / `Your branch is up to date with 'origin/master'.`
- Local refs present: `refs/heads/master`, `refs/remotes/origin/master`, `refs/remotes/origin/HEAD`.
- No release branch (`Stable_V5.1`) exists locally — only `master` was cloned.
- No branch was switched, created, or deleted during this audit.

---

## 5. Latest commit

```
SHA:     2f9ad436085d4874adbd391259c110fc16aa6cbf
Author:  Don Gagne <don@thegagnes.com>
AuthorDate: 2026-12-07 16:41:59 -0800  (2026-12-08T00:41:59Z)
Subject: fix(GeoMap): show both sides of the antimeridian
```

Recent history (top 5):

```
2f9ad4360 2026-12-07 Don Gagne  fix(GeoMap): show both sides of the antimeridian
bf130924d 2026-12-07 Don Gagne  feat(Joystick): raw joystick mode for RC transmitters misdetected as gamepads
7bf5f5909 2026-12-06 Don Gagne  feat(PlanView): show and edit Structure Scan on the GeoMap Plan map
5a68bb069 2026-12-05 Don Gagne  feat(PlanView): show and edit Corridor Scan on the GeoMap Plan map and remember its 2D/3D view
9b32f783d 2026-12-05 Don Gagne  feat(PlanView): show and edit Survey on the GeoMap Plan map, draped over the terrain
```

`git describe --tags --always` → `2f9ad4360` (bare hash, **not** a version tag).

---

## 6. `git status`

```
On branch master
Your branch is up to date with 'origin/master'.

nothing to commit, working tree clean
```

- `git status --porcelain=v1 -uall` → **0 lines** (no staged, unstaged, or untracked files at audit start).
- `git status --porcelain --ignored` → **0 lines** (no ignored build artifacts; this is a fresh clone).
- This report file (`VEGA_QGC_CLONE_VERIFICATION.md`) is the only file added, and it is added by this audit as requested.

---

## 7. QGroundControl source version identification

### 7.1 How this code base derives its version

Version numbers are **not hardcoded**. `cmake/modules/Git.cmake` runs:

```
git describe --always --tags --match "v[0-9]*" --match "[0-9]*"
git describe --always --tags --abbrev=0 --match "v[0-9]*" --match "[0-9]*"
```

and falls back to `v0.0.0` only if `git describe` returns nothing. `src/qgc_version.h.in` just substitutes the resulting `@QGC_APP_VERSION_STR@`. There is no static version file to read.

### 7.2 Version facts in this clone

| Evidence | Value |
|---|---|
| Local tag count | **0** (`git tag -l` empty; `packed-refs` holds only `origin/master`) |
| Fork tag count (remote) | **0** (`git ls-remote --tags` on the fork returns nothing) |
| Upstream `mavlink/QGroundControl` tag refs | **213** |
| `git describe` output here | `2f9ad4360` (bare short hash) |
| `git describe --abbrev=0` output | `2f9ad436085d4874adbd391259c110fc16aa6cbf` (full hash) |
| Effect on build version | A build from this clone would label itself from the raw commit hash, not a release version |

Because the clone has no tags, the tag-based version mechanism cannot produce `vX.Y.Z` here; it degrades to the commit hash. That is a clone-metadata limitation, not a source difference.

### 7.3 Version identified from source metadata

| Source | Finding |
|---|---|
| `docs/en/qgc-user-guide/getting_started/whats_new.md` | "changes since the last stable release (**V5.1**)"; documents GeoMap-only Fly View, terrain tiles, etc. → this is the **next** release line, not 5.1 |
| `docs/.vitepress/navbar.json` | Stable docs link points to `Stable_V5.1` |
| `docs/en/qgc-dev-guide/release_branching_process.md` | States v5.1.5 "was published on 2026-10-01"; explains `v5.2.0-dev` tag is created on master after branching Stable 5.1 |
| Upstream tags (read-only `ls-remote`) | `v5.1.5` exists; **`v5.2.0-dev`** exists (`c66db8c7…`, deref `99517443…`) |
| Commit dates | 219 commits on this branch since 2026-09-30; HEAD is 2026-12-07/08 |

**Conclusion:** the source is **upstream `master` on the V5.2 development line** (`v5.2.0-dev` lineage), 219 commits after the v5.1.5 era. It is not a 5.1.x source tree.

---

## 8. Comparison with upstream QGC v5.1.5

Upstream reference (read-only `git ls-remote` and GitHub API):

```
v5.1.5 tag object : 9428722253158ae7600e45a72f2951c8e60b88b1
v5.1.5 commit     : 3a67d31f0c36bf3fe38ec52970d250a89d0aaf67
v5.1.5 tree       : 1280c5197d9dc64ae336dec039024945b9a0622b
commit date       : 2026-09-30T22:30:58Z
subject           : fix(iOS): pin dated CA bundle snapshot to match the checksum in build-config.json
```

Local HEAD tree: `488d46fd74d06caad11b0dd54db3c0128a7885f0` — **different**.

File-level comparison (local HEAD tree vs v5.1.5 recursive tree, Git blob SHA comparison):

| Metric | Count |
|---|---|
| Files in upstream v5.1.5 | 4,833 |
| Files in local HEAD | 6,158 |
| **Identical content (same blob SHA)** | **2,337** (48.4% of v5.1.5) |
| **Modified** (same path, different content) | **1,776** |
| **Only in local HEAD** (added since 5.1.5) | **2,045** |
| **Only in v5.1.5** (removed/renamed since) | **720** |

Distribution by top-level directory:

| Directory | Modified | Only local | Only 5.1.5 |
|---|---|---|---|
| `src/` | 771 | 704 | 337 |
| `docs/` | 378 | 52 | 1 |
| `test/` | 281 | 757 | 110 |
| `tools/` | 114 | 356 | 94 |
| `cmake/` | 60 | 78 | 23 |
| `.github/` | 59 | 32 | 110 |
| `translations/` | 46 | 2 | 0 |
| root files | 20 | 0 | 11 |
| `custom-example/` | 16 | 5 | 1 |
| `deploy/` | 14 | 13 | 20 |
| `android/` | 12 | 35 | 9 |
| `resources/` | 0 | 4 | 4 |

Representative new areas in local HEAD (absent from v5.1.5): `src/AnalyzeView/VideoRecordings/*`, `src/Android/Serial/*`, and the GeoMap-driven Plan/Fly view rework referenced by the recent commits.

This magnitude of difference is consistent with **68 days of active upstream development** (v5.1.5 was 2026-09-30; HEAD is 2026-12-07/08), not with a small patch set.

---

## 9. Match against the previously verified v5.1.5 commit `3a67d31…`

**Result: NO — the local source does not match that commit.**

Evidence:

1. The commit object `3a67d31f0c36bf3fe38ec52970d250a89d0aaf67` **does not exist** in the local object database:
   - `git cat-file -t 3a67d31…` → `fatal: git cat-file: could not get object info`
   - `git log -1 3a67d31…` → `fatal: bad object`
   - `git merge-base --is-ancestor 3a67d31… HEAD` → exit 128, "Not a valid commit name"
2. The clone is complete (not shallow, no partial filter), so this is genuine absence from `master`'s ancestry — the v5.1.5 tag lives on the release line (`Stable_V5.1`, upstream `8229b895…`), not on `master`.
3. Local HEAD tree `488d46fd…` ≠ v5.1.5 tree `1280c519…`.
4. 1,776 shared paths differ and 2,045 files exist only locally.
5. Local HEAD instead equals upstream `master` exactly (see §10).

Upstream v5.1.4/v5.1.1/v5.1.0 tag commits are likewise absent locally (checked via `git cat-file`).

---

## 10. What the local source actually equals

Read-only remote check:

```
mavlink/QGroundControl   refs/heads/master → 2f9ad436085d4874adbd391259c110fc16aa6cbf
dennis-sabu/…-vega       refs/heads/master → 2f9ad436085d4874adbd391259c110fc16aa6cbf
```

GitHub API for upstream `master`:

```
sha  : 2f9ad436085d4874adbd391259c110fc16aa6cbf
tree : 488d46fd74d06caad11b0dd54db3c0128a7885f0
```

Local `git rev-parse HEAD^{tree}`:

```
488d46fd74d06caad11b0dd54db3c0128a7885f0
```

**Trees are identical.** Matching commit SHA plus matching root tree SHA proves the entire directory structure and every file (contents, names, modes) is the same as upstream `master`. Therefore:

- The fork currently contains **no VEGA-specific commits, files, or edits** — it is an unmodified mirror of upstream `master` at this commit.
- A case-insensitive, word-boundary search for `vega` in tracked files (excluding translations) returned **no matches**.
- Nothing named "VEGA" appears in the source tree.

---

## 11. Local modifications and untracked files

At audit start:

- Modified tracked files: **0**
- Staged changes: **0**
- Deleted tracked files: **0**
- Untracked files: **0**
- Ignored files (build output, caches): **0**
- Stash entries: none observed
- Extra worktrees: none

Created by this audit (requested deliverable, currently untracked):

- `VEGA_QGC_CLONE_VERIFICATION.md` (repository root)

No files were modified or deleted; no branches, tags, remotes, or history were changed.

---

## 12. Methods and commands used

Read-only local commands:

```
Get-Location
Test-Path .git
git rev-parse --show-toplevel
git remote -v
git config --get-regexp ^remote\.
git branch -a
git branch --show-current
git rev-parse HEAD
git rev-parse 'HEAD^{tree}'
git log -1 --date=iso --pretty=fuller
git log -25 --date=short --pretty=format:'%h %ad %an %s'
git status
git status --porcelain=v1 -uall
git status --porcelain --ignored
git rev-parse --is-shallow-repository
git rev-list --count HEAD
git tag -l
git describe --always --tags --match "v[0-9]*" --match "[0-9]*"
git cat-file -t <sha>            # existence checks, read-only
git merge-base --is-ancestor <sha> HEAD
git ls-tree -r HEAD
git worktree list
git submodule status
git reflog
git grep -i -n -E '\bvega\b'
```

Read-only remote checks (no fetch into the repository):

```
git ls-remote --tags https://github.com/mavlink/QGroundControl.git 'v5.1*'
git ls-remote --tags https://github.com/mavlink/QGroundControl.git 'v5.2*'
git ls-remote https://github.com/mavlink/QGroundControl.git refs/heads/master refs/heads/Stable_V5.1
git ls-remote --tags https://github.com/dennis-sabu/qgroundcontrol-vega.git
GitHub REST API: /repos/mavlink/QGroundControl/commits/{sha}
GitHub REST API: /repos/mavlink/QGroundControl/git/trees/{tree}?recursive=1
```

No `git fetch`, `git pull`, `git switch`, `git checkout`, `git reset`, `git rebase`, `git commit`, `git tag`, or `git remote add` was executed against the local repository.

---

## 13. Observations and cautions

1. **Directory mismatch:** the task named `C:\dev\qgc`, but the clone lives in `C:\dev\qgc\qgroundcontrol-vega`. `C:\dev\qgc` itself is not a repository.
2. **Fork has no tags:** 0 local tags and 0 tags on the fork remote, whereas upstream has 213. This silently breaks tag-based versioning (`Git.cmake` will stamp the raw commit hash rather than `vX.Y.Z`). If reproducible release versioning is needed, tags must be fetched from upstream (which would require a write operation) or the clone re-made with tags.
3. **v5.1.5 baseline not available locally:** the previously verified commit `3a67d31…` cannot be checked out or diffed inside this clone because it is not in `master`'s history and tags were not fetched. Any future v5.1.5 comparison requires the tag objects from upstream.
4. **Fork is currently pristine:** at this commit the fork is identical to upstream `master`. If VEGA customizations are expected, they have not been committed/pushed (or were pushed to a different branch that is not present in this clone).
5. **This audit did not touch the firmware repository** or any other directory.
6. **The report file itself** will appear as an untracked file in `git status`; that is the only change produced by this audit.

---

## 14. Recommended next steps (not performed)

- Confirm which branch/commit is supposed to carry the VEGA modifications; only `master` exists locally and it matches upstream exactly.
- When v5.1.5 must be audited again, obtain the upstream tags (`v5.1.5` tag `9428722…` → commit `3a67d31…`) in a separate read-only step, or clone with tags enabled.
- If a permanent upstream reference is wanted, add a second remote in an explicitly approved, non-read-only step.
