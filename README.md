# dulce

How much space, and where: a disk-usage tool written in [CleverLang](../cleverlang).

```
dulce ~/projects            # the biggest entries as a tree
dulce -i ~/projects         # browse: arrows move, → opens, ← goes up, s sorts, a apparent size, y copies, p prints the path
dulce --json -n 50 ~/data   # JSON lines, for scripts and agents
```

- **Fast.** 8 tasks list directories in parallel, a whole batch of entries (names, sizes,
  inodes, times) per system call (`getattrlistbulk` on macOS; `readdir` + `fstatat`
  elsewhere). A coordinator task hands a directory only to an idle lister and builds the tree
  as listings arrive, one message per directory.
- **Read-only, and confined.** The compiler reports that the only host capabilities `main`
  can reach are the file system, standard input and output, and the clock: no network
  (`clever c src/main.clvr --exe --sandbox --print-sandbox`). The process starts with the
  whole file system as its root (`bin/dulce` sets `CLEVER_ROOT=/`), and `main`'s first step
  narrows it to `fs.under(PATH).readOnly()`. The runtime enforces that view: it refuses to open a
  file for writing (so nothing can be written or truncated) and refuses every delete, rename
  and new folder, and opens each folder by name, relative to its
  parent's handle, without following symbolic links, so nothing outside PATH is opened.
  These checks live in CleverLang's runtime, not in the type system, and dulce is not run
  under a kernel sandbox.
- **Exact.** Totals are space used on disk (`-s`: file lengths), each hard-linked file counted
  once, like `du`. Unreadable folders are marked and counted, never silently dropped.

## Options

`-n N` lines (default: the terminal's height), `-d N` depth, `-s` apparent size, `-f` file
counts, `-x` one file system, `-j N` listing tasks, `-i` browse, `--json`, `--color` /
`--no-color`.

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
