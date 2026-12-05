# dulce

**The sweetest disk usage.** Like `du`, but fast, exact, and safe to hand to an agent.

Written in [CleverLang](https://github.com/cleverlang/cleverlang).

```
$ dulce cleverlang
 2.1G  ████████████████████ 100%  cleverlang
 1.5G  ██████████████▏       71%  ├─ .lake/
 1.5G  ██████████████▏       71%  │  └─ build/
 859M  ███████▊              39%  │     ├─ lib/
 847M  ███████▊              38%  │     │  └─ Clever/
 285M  ██▌                   13%  │     │     ├─ Flow/
 242M  ██▏                   11%  │     │     └─ Kernel/
 502M  ████▌                 23%  │     ├─ bin/
 190M  █▋                     8%  │     └─ ir/
 410M  ███▊                  18%  └─ out/
 260M  ██▍                   11%     └─ difftest/
2.1G in 23,262 files, 2,114 folders · 0.027 s
```

## Why

- **Fast.** Lists folders in parallel and reads a whole batch of entries per system call.
  1.67 million files take about 4 s, where `dust` takes 6.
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
