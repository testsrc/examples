# testsrc examples

[![libvlc](https://github.com/testsrc/examples/actions/workflows/libvlc.yml/badge.svg)](https://github.com/testsrc/examples/actions/workflows/libvlc.yml)
[![ffmpeg](https://github.com/testsrc/examples/actions/workflows/ffmpeg.yml/badge.svg)](https://github.com/testsrc/examples/actions/workflows/ffmpeg.yml)
[![ffmpeg latest](https://github.com/testsrc/examples/actions/workflows/ffmpeg-latest.yml/badge.svg)](https://github.com/testsrc/examples/actions/workflows/ffmpeg-latest.yml)
[![your player](https://github.com/testsrc/examples/actions/workflows/your-player.yml/badge.svg)](https://github.com/testsrc/examples/actions/workflows/your-player.yml)

[testsrc](https://testsrc.com) is test media for video players. It makes video and audio files that break players
(rotated video, odd frame rates, edit lists, timestamp jumps, HDR tags, damaged files and hundreds more), each with a
fact sheet saying what a correct player shows and plays. The [`testsrc/run`](https://github.com/testsrc/run) action
plays them through your player in CI and checks every frame, its timing, and the audio against those facts.

This repository holds working workflows for it, run on every push, pull request and Monday. Copy the one that
matches your player.

## How it works

```mermaid
flowchart LR
  A["Your workflow<br/>(a file from this repo)"] --> B["testsrc/run action"]
  B -- "TESTSRC_TOKEN" --> C["testsrc API<br/>test files + fact sheets"]
  C --> B
  B --> D["Your player<br/>libvlc · FFmpeg · GStreamer · mpv · any command"]
  D -- "frames and audio" --> E["Checker<br/>against each fact sheet"]
  E --> F["Job summary<br/>JUnit, results.json"]
  E --> G["testsrc.com<br/>Runs and dashboard"]
```

The test files are made with a code on every frame and beeps on a one-second grid, so the checker can tell a
dropped, repeated, late or rotated frame and audio that drifts, without comparing pictures. `testsrc.lock` in your
repo pins the snapshot of files, so every run plays the same bytes.

## The workflows

| Workflow | For | What testsrc checks |
| --- | --- | --- |
| [`libvlc.yml`](.github/workflows/libvlc.yml) | An app that plays through libvlc | Every frame, its time, orientation, aspect and colour; the audio against its beeps |
| [`ffmpeg.yml`](.github/workflows/ffmpeg.yml) | A player built on FFmpeg | The same, through `ffmpeg` and `ffprobe` |
| [`ffmpeg-latest.yml`](.github/workflows/ffmpeg-latest.yml) | The same, on the newest FFmpeg release | As `ffmpeg.yml` |
| [`your-player.yml`](.github/workflows/your-player.yml) | Any player with a command line | What the process does: exit code, crash, hang, time |
| [`scheduled-sets.yml`](.github/workflows/scheduled-sets.yml) | Different sets on different days | As `ffmpeg.yml`: the starter set on pull requests, two sets on a schedule, every case monthly on your own runner |

Each runs the `starter` cases, a few minutes of playback: 10 general cases plus, for libvlc and FFmpeg, the ones
that engine most often gets wrong. GStreamer and mpv work the same way (`player: gstreamer`, `player: mpv`): see the
[action's README](https://github.com/testsrc/run#readme).

## Use one in your repo

1. Get a token: sign in at [testsrc.com/account](https://testsrc.com/account) with GitHub. Companies start a free
   14-day evaluation there, and open-source projects ask for a free token on the same page.
2. Save it as a repository secret named `TESTSRC_TOKEN` (Settings > Secrets and variables > Actions).
3. Copy the workflow to `.github/workflows/testsrc.yml` in your repo, and replace the install step with how you build
   your player.
4. Push. The job summary lists each case that failed and why. `testsrc-results/` holds `results.json`, a JUnit
   report and each case's events.

On the first run, the action writes `testsrc.lock`, which pins the snapshot of test files. Commit it, so every run
plays the same bytes. Pull requests from forks get no secrets, so there the action skips itself.

Each run is also sent to your account: [Runs](https://testsrc.com/account/runs) has every run's failed cases with
the checks they failed and the player's log, and the [dashboard](https://testsrc.com/account/dashboard) shows each
case run by run for every branch and engine. Set `upload: false` to keep the results in the job.

To see it on your machine first: from runner 0.4.0, `testsrc run --player ffmpeg` works without a token. See
[Running it on your machine](https://github.com/testsrc/run#running-it-on-your-machine).

## With an AI assistant

Paste this into Claude Code, Cursor, Codex or another coding assistant, in your player's repo:

```text
Set up testsrc in this repository: read https://testsrc.com/llms.txt, find how this project plays video (libvlc, FFmpeg, GStreamer, mpv, or its own player with a command line), add a GitHub Actions workflow that runs testsrc/run on pull requests, and tell me which secret to add.
```

Once it runs, the assistant can read the results through testsrc's MCP server with the same token: what failed,
what changed since the last run, and a `testsrc.lock` edit for the failures you accept. Setup is in
[the API reference](https://testsrc.com/docs/api#mcp).

## What each workflow shows you how to do

- **`your-player.yml`: test any player through its command line.** `player/play.sh` stands in for your player:
  replace it with your own build and its command (`{file}` is the case's path).
- **`ffmpeg.yml`: keep a known failure from failing the job.** It reads `testsrc-ffmpeg.lock`, which pins the
  snapshot of test files and lists one case under `expected`. That case still runs and is reported, and the summary
  says when it passes again.
- **`ffmpeg-latest.yml`: test a newer engine than your distribution ships.** It installs a static FFmpeg release
  pinned by its SHA-256, next to `ffmpeg.yml`'s Ubuntu package, so the dashboard shows both versions side by side.
- **`libvlc.yml`: report without failing.** It runs with `report-only: true`, so failures show in the job summary
  but the job passes. Useful while you triage a first run; in your repo, leave it out once you've moved the failures
  you accept to the lock file's `expected` list.

- **`scheduled-sets.yml`: choose the set from the schedule.** Several `cron` lines in one workflow, and the set picked
  from `github.event.schedule`: starter on pull requests, set A on Monday and Thursday, set B on Sunday, every case on
  the 1st of the month on a self-hosted runner. Schedules are UTC, only the default branch runs them, and GitHub may
  delay or drop one at busy times.

**Caching.** In a private repository the action caches each case's files with `actions/cache`, keyed by snapshot, set and `exclude`,
so a second run downloads nothing: on GitHub's hosted runners a warm run of 30 cases took about 45 seconds
against about 2 minutes cold. In a public repository like this one nothing is cached (anyone's pull request can
restore a public repository's cache), and each case's files are deleted once played. GitHub keeps 10 GB of cache per
repository and evicts an entry not used for 7 days. All the settings, with where each lives:
[testsrc.com/docs/customise](https://testsrc.com/docs/customise).

Every job stops after 15 minutes (`time-limit: 15`) and keeps the report of the cases it played. The workflows run
on pushes to `main`, on pull requests and every Monday.

More inputs (case sets, `exclude`, snapshots, retries):
[testsrc/run](https://github.com/testsrc/run#the-actions-inputs). The API:
[testsrc.com/docs/api](https://testsrc.com/docs/api).

## Licence and questions

Copy the workflows and `player/play.sh` into your own repository freely. The test files and fact sheets come from
the testsrc API, under the [testsrc file licence](https://testsrc.com/licence). Questions, or help with a player
that fails: [testsrc.com/#contact](https://testsrc.com/#contact).
