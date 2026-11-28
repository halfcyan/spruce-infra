# gh-dispatch

Triggers GitHub Actions workflows through `workflow_dispatch` on a cron-like schedule.

GitHub's `schedule` trigger drops runs under load, especially on the hour, so
Ultramarine-Linux/packages' hourly `update.yml` only ran a few times a day. This
container calls the dispatch API instead.

## Schedule

Jobs live in `schedule`, one per line:

```
minute  hour  repository  ref  workflow-file
```

`minute` and `hour` are in UTC, the same as GitHub cron. Each is `*` or a comma
separated list of numbers. Blank lines and lines starting with `#` are skipped. The
script checks once a minute, so edits only need a `systemctl --user restart gh-dispatch`.

| Repository                   | Ref         | Workflow                 | When (UTC)          |
| ---------------------------- | ----------- | ------------------------ | ------------------- |
| `Ultramarine-Linux/packages` | `umrawhide` | `update.yml`             | hourly              |
| `terrapkg/packages`          | `frawhide`  | `report.yml`             | 06:17               |
| `terrapkg/packages`          | `frawhide`  | `update-nightly.yml`     | 00:00, 06, 12, 18   |
| `terrapkg/packages`          | `frawhide`  | `update-quaterdaily.yml` | 03:00, 09, 15, 21   |

## Setup

The token needs **Actions: Read and write** on every repository in `schedule`. A
fine-grained token only covers one resource owner, so for both `Ultramarine-Linux` and
`terrapkg` use either a classic token with the `repo` scope or one fine-grained token
per owner.

Store it as the `GITHUB_TOKEN` field of a `gh-dispatch` item in the `spruce` 1Password
vault, then:

```sh
op inject -i .env.tpl -o .env
systemctl --user start gh-dispatch
```

The target workflow must keep `workflow_dispatch:` in its `on:` block. Once this is
running, drop its `schedule:` trigger so it doesn't double up when GitHub does fire it.

## Logs

```sh
journalctl --user -u gh-dispatch -f
```

It doesn't fire on start, so restarts and redeploys don't trigger extra runs. Use
`gh workflow run <file> -R <repository>` to trigger one by hand.
