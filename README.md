# testsrc examples

[![libvlc](https://github.com/testsrc/examples/actions/workflows/libvlc.yml/badge.svg)](https://github.com/testsrc/examples/actions/workflows/libvlc.yml)
[![ffmpeg](https://github.com/testsrc/examples/actions/workflows/ffmpeg.yml/badge.svg)](https://github.com/testsrc/examples/actions/workflows/ffmpeg.yml)
[![your player](https://github.com/testsrc/examples/actions/workflows/your-player.yml/badge.svg)](https://github.com/testsrc/examples/actions/workflows/your-player.yml)

Working GitHub Actions workflows that play [testsrc](https://testsrc.com) test files through a player on every push
and pull request, with the [`testsrc/run`](https://github.com/testsrc/run) action. testsrc makes video and audio
files that break players (rotated video, odd frame rates, edit lists, timestamp jumps, damaged files and hundreds
more) and checks what your player shows and plays against each file's fact sheet. Copy the workflow that matches
your player.

| Workflow | For | What testsrc checks | Starter cases |
| --- | --- | --- | --- |
| [`libvlc.yml`](.github/workflows/libvlc.yml) | An app that plays through libvlc | Every frame, its time, orientation, aspect and colour; the audio against its beeps | 20 |
| [`ffmpeg.yml`](.github/workflows/ffmpeg.yml) | A player built on FFmpeg | The same, through `ffmpeg` and `ffprobe` | 12 |
| [`your-player.yml`](.github/workflows/your-player.yml) | Any player with a command line | What the process does: exit code, crash, hang, time | 10 |

`starter` is 10 general cases plus, for libvlc and FFmpeg, the cases testsrc's own runs find that engine getting
wrong. Each workflow takes a few minutes. GStreamer and mpv work the same way (`player: gstreamer`, `player: mpv`):
see the [action's README](https://github.com/testsrc/run#readme).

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

## What this repository shows

The workflows run on pushes to `main`, on pull requests and every Monday, with the starter cases only. They install
Ubuntu 24.04's own packages (libvlc 3.0.20, FFmpeg 6.1.1), which is what an `ubuntu-24.04` job gets. testsrc's own
runs use the newest releases.

- **`your-player.yml`:** `player/play.sh` stands in for your player. It decodes each file to the end with FFmpeg,
  and passes all 10 starter cases.
- **`ffmpeg.yml`:** it reads `testsrc-ffmpeg.lock`, whose `expected` list holds `edge/mp3-vbr-no-xing.mp3`.
  Without a Xing header, FFmpeg estimates a VBR MP3's duration from its bitrate (5.48 s of 6). The case still runs
  and is reported, but it doesn't fail the job, and the summary says when it passes again. That's how to keep a known
  failure in your repo. The other 11 starter cases pass.
- **`libvlc.yml`:** it runs with `report-only: true`, because Ubuntu 24.04's libvlc 3.0.20 fails 11 of its 20 starter
  cases (the run of 30 November 2026). Most are the last frame never shown, audio 37 to 48 ms out of sync where 20 ms
  is allowed, and the player stopping a second before the end of an Opus file. They are real findings, listed in
  each run's summary. The badge stays green because the job doesn't fail on them. In your repo, leave `report-only`
  out, or put the failures you accept on the lock file's `expected` list.
- Each job stops after 15 minutes (`time-limit: 15`) and keeps the report of the cases it played.

More inputs (case sets, `exclude`, snapshots, retries):
[testsrc/run](https://github.com/testsrc/run#the-actions-inputs). The API:
[testsrc.com/docs/api](https://testsrc.com/docs/api).

## Licence and questions

Copy the workflows and `player/play.sh` into your own repository freely. The test files and fact sheets come from
the testsrc API, under the [testsrc file licence](https://testsrc.com/licence). Questions, or help with a player
that fails: [testsrc.com/#contact](https://testsrc.com/#contact).
