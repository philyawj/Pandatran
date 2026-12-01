# Pandatran

Pandatran is a minimal UCI chess engine written from scratch in modern Fortran. It uses classical search with phase-interpolated evaluation.

Pandatran started with one goal:

*Can a chess engine written in a language introduced in 1957 beat our chess engine written in a language introduced in 2009?*

**Yes. Pandatran met its goal of beating Pandafish, a chess engine written in Go.** It won both local head-to-head matches against Pandafish v1.0, and its four bots averaged a higher Lichess blitz rating than GoPandaFish. [Local matches](#pandafish-benchmark) · [Lichess ratings](#lichess-blitz)

## Download v1.0

Choose the archive for your operating system and processor. [Release notes and checksums](https://github.com/philyawj/Pandatran/releases/tag/v1.0)

| Platform | Processor | Download |
| --- | --- | --- |
| macOS | Apple Silicon | [darwin-arm64](https://github.com/philyawj/Pandatran/releases/download/v1.0/Pandatran-v1.0-darwin-arm64.tar.gz) |
| macOS | Intel | [darwin-amd64](https://github.com/philyawj/Pandatran/releases/download/v1.0/Pandatran-v1.0-darwin-amd64.tar.gz) |
| Linux | ARM64 | [linux-arm64](https://github.com/philyawj/Pandatran/releases/download/v1.0/Pandatran-v1.0-linux-arm64.tar.gz) |
| Linux | x64 | [linux-amd64](https://github.com/philyawj/Pandatran/releases/download/v1.0/Pandatran-v1.0-linux-amd64.tar.gz) |
| Windows | x64 | [windows-amd64](https://github.com/philyawj/Pandatran/releases/download/v1.0/Pandatran-v1.0-windows-amd64.zip) |

## Pandafish benchmark

On the same M2 Mac with equal clocks and resource limits, Pandatran scored **77.0% at `5+0.05` and 85.0% at `10+0.1`** over 208 games against frozen Pandafish v1.0. Both paired 95% confidence intervals cleared 50%. [Confirmation report](benchmarks/CONFIRMATION.md)

## Lichess blitz

The November 30, 2026 snapshot followed several days of blitz play with Pandatran on the four Panda bots. All five bots, including GoPandaFish running Pandafish, ran simultaneously on the same Raspberry Pi alongside Lichess Fishnet.

| Lichess bot | Engine | Blitz rating |
| --- | --- | ---: |
| [OneZenPanda](https://lichess.org/@/OneZenPanda/perf/blitz) | Pandatran | 1,858 |
| [TwoSillyPandas](https://lichess.org/@/TwoSillyPandas/perf/blitz) | Pandatran | 1,856 |
| [FourCuriousPandas](https://lichess.org/@/FourCuriousPandas/perf/blitz) | Pandatran | 1,874 |
| [FiveJoyousPandas](https://lichess.org/@/FiveJoyousPandas/perf/blitz) | Pandatran | 1,849 |
| [GoPandaFish](https://lichess.org/@/gopandafish/perf/blitz) | Pandafish | 1,735 |

The four Pandatran bots averaged **1,859.25**, **124.25 rating points higher** than GoPandaFish.

## Try it

Launch the downloaded executable with no arguments, or run `fpm run --profile release` from source on macOS or Linux with gfortran and fpm 0.13 or later. For a quick UCI check, enter the commands below.

```text
uci
isready
position startpos moves e2e4
go depth 3
```

Wait for `bestmove`, then enter `quit`. Pandatran works with lichess-bot. Leave pondering off in the client because UCI `go ponder` and `ponderhit` are unimplemented. [Local bot checklist](benchmarks/README.md#local-bot-dry-run)

The executable also counts legal move paths from the standard start or a six-field FEN. Use `divide` to see the count for each legal root move.

```sh
fpm test
fpm run --profile release -- perft 5
fpm run --profile release -- divide 3 "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1"
fpm run --profile release -- bench
```

The benchmark reports each position’s move, score, completed depth, and node count. Pass `bench 3 4096` for a depth-three run capped at 4,096 nodes per position.

## Project docs

- [Initial research](INITIAL_RESEARCH.MD)
- [Implementation plan](IMPLEMENTATION_PLAN.MD)
- [Benchmark setup](benchmarks/README.md)
- [Experiment log](EXPERIMENTS.MD)
- [Contributing](CONTRIBUTING.md)
- [MIT License](LICENSE)
