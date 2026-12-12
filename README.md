![Dulce, parallel disk usage written in CleverLang](assets/banner.svg)

Dulce shows where disk space goes. Scan a directory once, browse the tree interactively or stream its largest entries as JSON Lines. Written in [CleverLang](https://github.com/cleverlang/cleverlang).

## Build and run

Install [CleverLang 0.2.3](https://github.com/cleverlang/cleverlang/releases/tag/v0.2.3), Clang and Bash. Run these commands at the top of the checkout. Set `CLEVER_BIN` to the absolute path of the compiler if it is outside your PATH.

```sh
tools/build.sh
bin/dulce .
bin/dulce -i .
bin/dulce --json -n 50 .
```

![Tree view with file sizes, percentages and bars](assets/demo.svg)

| Option | Behavior |
|---|---|
| `-n 20` | Show the largest 20 entries |
| `-d 2` | Limit the displayed depth |
| `-s` | Rank by apparent size |
| `-f` | Rank by file count |
| `-x` | Stay on the starting filesystem |
| `-j 4` | Request four listing tasks |
| `-i` | Browse with the arrow keys |
| `--json` | Output one JSON object per displayed entry |

The wrapper resolves the input path and runs `out/dulce`. The scanner uses a read-only filesystem view. `--plan` creates a proposed removal list for review. **Only use `--apply` with a plan you have reviewed.** It rechecks the selected entries and moves them to the Trash. Combining `--apply` with `--permanent` deletes the entries and their contents.

## Runtime variants

The default build adds [two compatibility methods](src/compat.clvr) for CleverLang 0.2.3. The scanner requests all metadata with `Fs.scanRead` and defaults to eight tasks. Override the task count with `-j`.

The optimized build requires a compiler and runtime that expose `Fs.scanReadFull` and `Args.cpus`. These methods allow a scan to omit modification times until ranking and to choose the default number of tasks from the machine's online CPUs. To use that compiler, run the following command.

```sh
DULCE_IO=full CLEVER_BIN=/path/to/clever tools/build.sh
```

Both builds use local worker stacks. Workers donate pending directories when a peer needs work. After traversal, a breadth-first pass places each directory's children together so the browser can navigate the result without a second scan.

## Check the build

```sh
python3 tests/scan.py
```

The test creates a temporary tree with 1,743 entries, checks expected totals and compares every JSON record by path across multiple task counts. It includes symlinks, deep paths, wide directories that require several reads and a run limited to 64 file descriptors. The local build and tests ran on macOS arm64.

## macOS on Apple silicon

Download the [release archive and SHA-256 checksum](https://github.com/betterclever/dulce/releases/latest), verify the checksum and unpack it. The executable is in `out/`. Use `bin/dulce` for the path-handling launcher. The binary is ad hoc signed and has not been notarized. You can also build from source as described above.

The registry verifier does not yet support all the I/O operations used here. This version is distributed through GitHub.

## Release measurements

| Task | Dulce | bdu 0.1.1 | Blood time / Clever time |
|---|---:|---:|---:|
| Disk usage | 14.112 ms | 10.754 ms | 0.762× |
| Single worker | 27.435 ms | 26.948 ms | 0.982× |

Apple M5 Max, macOS arm64, CleverLang 0.2.3, default repository build. Median of 16 alternating warm runs per executable. Wall time includes startup and output to the null device. Both commands use their own default scheduling unless labeled. Ratios above 1 favor Clever. Small differences can vary across runs.

[Inputs, commands and raw results](BENCHMARKS.md)

## License

[Apache 2.0 with LLVM Exceptions](LICENSE). See [NOTICE](NOTICE) for attribution.
