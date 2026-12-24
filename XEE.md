# Xee Classic's fork

The branch `xee` is the XADMaster that [Xee Classic](https://github.com/Metal-Snake/xee-classic)
uses to read archives. It carries Xee's corrections on top of the branch
`cooviewer-modernization` of [shunnag/XADMaster](https://github.com/shunnag/XADMaster), which
is in turn a fork of [MacPaw/XADMaster](https://github.com/MacPaw/XADMaster) (its changes are
in [MODERNIZATION.md](MODERNIZATION.md)). XADMaster is the work of Dag Ågren, MacPaw and many
others; the licence is still LGPL 2.1, and that of the parts in `libxad/`, `lzma/`, `wavpack/`,
`zstd/` and `Crypto/` their own.

Base: `2a3fedc` of cooViewer's branch, 2026-08-31.

## Changes

`git log --stat 2a3fedc..xee` lists all changes with their dates and files. Those of the audit
are marked `[Xee]` in the code. In short:

- December 2026: an audit by fuzzing with AddressSanitizer and by reading. It corrects writes
  and reads outside of memory, use after free, endless recursion and endless loops in almost
  all formats, `libxad/` included. One commit per group of formats.
- RAR 5 files with a small dictionary and LHA files with `-lh3-` unpack correctly.
- ZIP files packed with XZ (method 95). An XZ file with an unknown filter is refused instead of
  giving wrong data.
- Zstandard: `.zst` files (`.tar.zst` included), method 93 (and 20) in ZIP, and the unofficial
  method of 7-Zip ZS in 7z. The decoder is in `zstd/`, see its `README.md`.
- Taken from open pull requests of MacPaw/XADMaster: clearing the table in ZIP's method Shrink
  (#180) and archives by SEA ARC 7 (#181) by Ray Chason, RAR 5 archives inside of a TAR (#170) by
  aonez, garbage in the Unix permissions of ZIP files by MS-DOS (#183) by Steinar H. Gunderson.
- Left out, as they never worked on 64-bit little-endian machines: S-Pack, and Amiga Plus
  Unpack except on big-endian ones.

## Rules

- Small, local changes, one concern per commit, so that they can be offered to the projects
  above and are easy to merge. Conventional Commits. Mark changes in the code with `[Xee]`.
- Manual retain and release, no ARC, like the rest of the library.
- Xee's tests (`XeeArchiveTests`) must pass with the framework built from the new commit. An
  error in a parser gets a small broken archive in Xee's `XeeTests/archive/broken`.

## Taking changes from cooViewer or MacPaw

    git remote add cooviewer https://github.com/shunnag/XADMaster.git
    git fetch cooviewer
    git merge cooviewer/cooviewer-modernization

Merge instead of rebasing: Xee pins a commit of this branch, and it has to stay reachable.
Update the base above, then the commit in Xee's `scripts/build-xadmaster.sh`.
