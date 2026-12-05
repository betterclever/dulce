<p align="center">
  <img src="assets/banner.svg" alt="dulce: the sweetest disk usage" width="760">
</p>

<p align="center">
  Like <code>du</code>, but fast, exact, and safe to hand to an agent.<br>
  Written in <a href="https://github.com/cleverlang/cleverlang">CleverLang</a>.
</p>

## Benchmarks

<p align="center">
  <img src="assets/bench.svg" alt="median wall time: dulce 4.98 s, dua 5.50 s, pdu 7.93 s, dust 8.34 s, gdu 9.61 s" width="680">
</p>

| tool | median | fastest | runs |
| --- | ---: | ---: | --- |
| **dulce** | **4.98 s** | **4.74 s** | 9.57 4.91 8.06 4.98 4.86 4.74 5.09 |
| dua | 5.50 s | 5.16 s | 9.93 5.16 9.23 5.60 5.29 5.50 5.49 |
| pdu | 7.93 s | 7.68 s | 8.47 9.22 7.68 7.93 8.00 7.81 7.72 |
| dust | 8.34 s | 7.79 s | 16.40 8.34 10.59 8.73 7.79 7.83 7.91 |
| gdu | 9.61 s | 7.85 s | 19.67 7.85 10.98 9.78 9.33 9.61 9.28 |

`~/projects/clever` (1.68 million files, 199 GB) on an M5 Max, warm cache, tools run in turn
for 7 rounds with `tools/bench.sh`. The machine was busy (load average about 25), so expect
lower times on a quiet one. Cold-cache numbers are still to come.

## What it looks like

<p align="center">
  <img src="assets/demo.svg" alt="dulce output: a tree of the biggest folders with bars and percentages" width="560">
</p>

## Why

- **Fast.** Lists folders in parallel and reads a whole batch of entries per system call.
  1.68 million files in about 5 s, faster than dua, pdu, dust and gdu.
- **Exact.** Totals match `du` to the kilobyte. It counts hard links once and doesn't
  double-count macOS firmlinks. Folders it can't read are flagged, not quietly skipped.
- **Browsable.** `dulce -i` opens a full-screen browser over the tree it scanned, so moving
  around is instant.
- **Agent-safe.** Output can be JSON. Deleting is two steps: a plan, then an apply that
  re-checks everything before it touches anything.
- **Read-only by default.** dulce only reads below the folder you give it. Only `--apply`
  can change anything.

## Usage

```sh
dulce                      # the current folder
dulce ~/projects           # biggest entries as a tree, as many as fit the terminal
dulce -n 50 -d 3 ~/data    # 50 lines, at most 3 levels deep
dulce -s ~/data            # apparent size (file lengths) instead of disk usage
dulce -f ~/data            # file counts instead of bytes
dulce -x /                 # stay on one file system
dulce -i ~/projects        # browse
dulce --json -n 100 ~/data # JSON lines
```

### Browse (`-i`)

| Key | Does |
| --- | --- |
| `↑` `↓` or `k` `j` | move |
| `→` or `enter` | open folder |
| `←` or `h` | go up |
| `s` | sort: size, name, newest |
| `a` | disk usage / apparent size |
| `y` | copy path to clipboard |
| `p` | quit and print path |
| `q` | quit |

### Cleaning up (`--plan` / `--apply`)

```sh
dulce --plan ~/p ~/p/node_modules ~/p/build > plan.jsonl   # changes nothing
dulce --apply ~/p < plan.jsonl                             # moves them to the Trash
dulce --apply --permanent ~/p < plan.jsonl                 # deletes instead
```

The plan records each entry's inode, mtime and size. `--apply` checks all of it again and
refuses the whole plan if anything changed: a file edited, a folder swapped, something new
inside. It also refuses entries outside the folder and anything with a mount inside.
Symbolic links are removed, never followed. To keep an entry, delete its line from the plan.

## Options

| Flag | |
| --- | --- |
| `-n N` | show the N biggest entries (default: terminal height) |
| `-d N` | at most N levels deep |
| `-s`, `--apparent` | file lengths instead of disk usage |
| `-f`, `--files` | count files instead of bytes |
| `-x`, `--one-file-system` | stay on PATH's file system |
| `-i`, `--browse` | interactive browser |
| `-j N` | parallel listers: 1, 2, 4, 8 (default), 16, 32 |
| `--json` | JSON lines |
| `--plan PATH ENTRY...` | write a removal plan |
| `--apply PATH < PLAN` | re-check, then move to the Trash |
| `--permanent` | with `--apply`: delete instead |
| `--trash DIR` | Trash folder (default `~/.Trash`) |
| `--color` / `--no-color` | |

## Install

dulce needs a CleverLang compiler with the file-listing runtime
([cleverlang#16](https://github.com/cleverlang/cleverlang/pull/16)) until that lands.

```sh
git clone https://github.com/betterclever/dulce && cd dulce
CLEVER_BIN=/path/to/clever tools/build.sh
bin/dulce ~
```

macOS and Linux.

## Notes

- `-s` adds up exact file lengths. `du -A` comes out slightly higher because it rounds each
  file up to 512 bytes and counts folder sizes too.
- How the folder restriction works: the CleverLang runtime only lets dulce open folders
  below PATH, one name at a time, without following links. It isn't a kernel sandbox.
  dulce can't reach the network at all; the compiler confirms it
  (`clever trust src/main.clvr --sandbox`).
- `tools/bench.sh` times dulce against dust, dua, gdu and pdu.
