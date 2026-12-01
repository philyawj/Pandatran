# Contributing

Issues and focused pull requests are welcome. For a bug report, include the
Pandatran version and steps to reproduce the issue.

The [README](README.md) describes the v1.0 milestone and the current Lichess blitz
comparison. Discuss larger changes in an issue before implementation.

Keep pull requests focused, describe the change, and include its validation.
The README covers setup. The [implementation plan](IMPLEMENTATION_PLAN.MD) and
[Lichess-bot checklist](benchmarks/README.md#local-bot-dry-run) provide more detail.
All program, test, and research source in this repository must be Fortran.

For changes intended to improve playing strength, follow the
[benchmark workflow](IMPLEMENTATION_PLAN.MD#9-improve-and-select-the-confirmation-candidate).
Include the candidate and comparison revisions, command, settings, openings,
and results in your PR. Use development openings for routine screens and save
the reserved openings for confirmation. Add a focused test for changed engine
behavior and record unsuccessful or deferred trials in the [experiment log](EXPERIMENTS.MD).

Before submitting a PR, match the surrounding Fortran style, run the tests,
build the engine, and check whitespace.

```sh
fpm test
fpm test --profile release
fpm build --profile release
git diff --check
```

Engine changes also need local UCI and client checks. Keep credentials, private
configuration, compiled binaries, and local match artifacts out of commits.
Inspect `git diff --cached` before publishing.

When preparing a release, follow the
[confirmation workflow](IMPLEMENTATION_PLAN.MD#10-confirm-the-result) and preserve
the tested binary, source revision, settings, and results.
