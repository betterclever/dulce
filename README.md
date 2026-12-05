# dulce

How much space, and where: a disk-usage tool written in [CleverLang](../cleverlang).

```
dulce ~/projects            # the biggest entries as a tree
dulce -i ~/projects         # browse: arrows move, → opens, ← goes up, s sorts, a apparent size, y copies, p prints the path
dulce --json -n 50 ~/data   # JSON lines, for scripts and agents
dulce --plan ~/p ~/p/a ~/p/b > plan.jsonl   # what removing a and b means, as they are now
dulce --apply ~/p < plan.jsonl              # check again, then move them to the Trash
```

- **Fast.** 8 tasks list directories in parallel, a whole batch of entries (names, sizes,
  inodes, times) per system call (`getattrlistbulk` on macOS; `readdir` + `fstatat`
  elsewhere). A coordinator task hands a directory only to an idle lister and builds the tree
  as listings arrive, one message per directory.
- **Confined; read-only unless applying a plan.** The compiler reports that the only host
  capabilities `main` can reach are the file system, standard input and output, and the
  clock: no network (`clever trust src/main.clvr --sandbox`, or `clever c ... --exe --sandbox
  --print-sandbox`). The process starts with the whole file system as its root (`bin/dulce`
  sets `CLEVER_ROOT=/`), and `main` narrows it at once: to `fs.under(PATH).readOnly()` for
  everything but `--apply`, which gets a writable view of PATH and of the Trash folder only.
  The runtime enforces a view: a read-only one refuses to open a file for writing (so nothing
  can be written or truncated) and refuses every delete, rename and new folder, and every
  view opens each folder by name, relative to its parent's handle, without following
  symbolic links, so nothing outside it is opened. These checks live in CleverLang's runtime,
  not in the type system, and dulce is not run under a kernel sandbox.
- **Exact.** Totals are space used on disk (`-s`: file lengths), each hard-linked file counted
  once, like `du`. Unreadable folders are marked and counted, never silently dropped.

## Options

`-n N` lines (default: the terminal's height), `-d N` depth, `-s` apparent size, `-f` file
counts, `-x` one file system, `-j N` listing tasks, `-i` browse, `--json`, `--color` /
`--no-color`, `--plan`, `--apply`, `--permanent`, `--trash DIR`.

## Removing: plan, then apply

For agents (and people) that should not delete what they have not looked at.

- `dulce --plan PATH ENTRY...` changes nothing. It prints one JSON line for PATH (device,
  inode) and one per entry: kind, device, inode, mtime, and the bytes, length, files and
  folders below it. It refuses entries outside PATH, PATH itself, entries inside other
  entries, and anything holding an unreadable folder or another file system (a mount).
- `dulce --apply PATH < PLAN` reads the plan's lines unchanged; drop a line to keep that
  entry. It checks every entry again before changing anything: same device, inode, kind and
  mtime, same totals below it (by the same code as the plan), and still nothing unreadable or
  mounted below it. One difference refuses the whole plan and nothing changes (exit 3). Then
  each entry is moved into the Trash (`~/.Trash`, or `--trash DIR`), never replacing anything
  there: a taken name becomes "name 2.ext". It prints one JSON line per entry, with the name
  it got in the Trash. An entry on another file system than the Trash fails and names
  `--permanent`.
- `--apply --permanent` removes instead: a folder's contents first, a symbolic link itself and
  never what it points to, never crossing into a mounted file system.

The Trash move is `renameatx_np(RENAME_EXCL)` (`renameat2(RENAME_NOREPLACE)` on Linux)
between two views, through the runtime's `Fs.moveTo`; the removal is `Fs.scanUnlink`, by name
in an open folder. On macOS without Full Disk Access, `~/.Trash` can be entered but not listed;
the runtime then opens it search-only (`O_SEARCH`), which is all a move into it needs.

Checked in scratch copies of the generated tree: a change to a file inside a planned folder,
a touched mtime, a same-name replacement (another inode), a plan for another PATH, a line
edited to `../victim` and overlapping entries are all refused with nothing changed; a mounted
disk image inside a folder is refused at plan time; links to a folder outside PATH are moved
or removed as links and the folder is untouched; the 300-deep tree and 20,000 files are
removed in 0.9 s; the other name of a hard-linked file keeps its data; Trash name clashes get
"odd 2" and "sparse 2"; a move from a mounted volume fails and names `--permanent`.

## Build

```sh
tools/build.sh     # out/dulce; needs the cleverlang build with Fs.scanOpen (branch feat/fs-dir-cursors)
bin/dulce PATH     # runs out/dulce with / as the capability root and PATH resolved physically
```

## Checked

Totals and entry lists equal `du -sk` and `find` on a generated tree with hard links,
symbolic links (to files, folders and nowhere), a 1 GB sparse file, an unreadable folder,
names with newlines, tabs, quotes and non-ASCII, 300 nested folders and a folder of 20,000
files, and on real trees of up to 1.67 million files.

`-s` is the sum of file lengths, each hard-linked file once. `du -A` is a little higher on
the same tree: it rounds every entry up to 512 bytes and adds folders' own lengths (977,644K
against dulce's 976,860K on the generated tree; that rule reproduces du's figure exactly).
`-f` equals `find PATH ! -type d -print0` counted.

With `-x`, the folders on another file system (six in macOS's `/System/Volumes`) are the
ones `du -x` leaves out, and the unreadable count equals du's (789 there). A folder met twice
by device and inode (macOS firmlinks: `/Users` is also `/System/Volumes/Data/Users`) is
counted once and marked "counted elsewhere"; a whole-disk scan of `/` (15.2 million files)
takes 56 s with a 1.5 GB peak.

The default of 8 listing tasks was measured on an 18-core M-series Mac (6 performance cores),
warm cache, alternating runs: 1.67 million files take 15–20 s with `-j 1`, 6.0 s with 4,
4.0–4.5 s with 8, 3.8–4.5 s with 16; the 13.5-million-file data volume takes 38–51 s with 8
and 43–57 s with 16, with half the system time at 8.
