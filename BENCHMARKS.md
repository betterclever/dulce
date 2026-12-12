# Dulce benchmarks

| Task | Dulce | bdu 0.1.1 | Blood time / Clever time |
|---|---:|---:|---:|
| Disk usage | 14.112 ms | 10.754 ms | 0.762× |
| Single worker | 27.435 ms | 26.948 ms | 0.982× |

Apple M5 Max, macOS arm64, CleverLang 0.2.3, default repository build. Median of 16 alternating warm runs per executable. Wall time includes startup and output to the null device. Both commands use their own default scheduling unless labeled. Ratios above 1 favor Clever. Small differences can vary across runs.

The script generates 16,384 files in 512 directories under 32 groups. The check compares root allocated bytes, apparent bytes and file counts.

Build the default executable as described in the README. Install bdu 0.1.1 on PATH and run the following from the checkout with Python 3. The harness checks output before timing and writes a fresh results file.

```sh
python3 benchmark.py ./out/dulce bdu
```

[Recorded samples in milliseconds](benchmarks/samples.json). In each pair of arrays the first belongs to Dulce and the second to bdu 0.1.1.
