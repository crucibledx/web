---
title: Commands
description: Forge CLI commands for released resource sync and main plugin workflows.
---

Forge v0.7.0 is the latest tagged release. Sections marked **on main** describe implemented development-branch functionality that is not in v0.7.0 yet.

## Core Commands

### `forge init`

Interactive wizard that detects coding harnesses, configures sources, and writes `.crucible/forge.config.yaml`.

```bash
forge init          # interactive setup
forge init --force  # re-initialize existing config
```

### `forge sync`

Fetches from all configured sources, resolves targets, and places files for each coding harness.

```bash
forge sync            # sync all sources
forge sync --dry-run  # preview changes without writing
forge sync --silent   # suppress output (for scheduled runs)
```

**Features:**

- Multi-source parallel fetching via `Promise.allSettled`
- SHA-256 change detection — only writes when content changed
- Fail-closed acquisition and planning — errors abort before protected writes
- Compensating rollback on mutation failure, with explicit incomplete-recovery reporting

### `forge status`

Shows drift between last sync state and current filesystem.

```bash
forge status
```

**Drift statuses:**
| Status | Meaning | |---|---| | `in-sync` | File matches last sync | | `modified` | Locally changed since last sync | | `deleted` | Removed from disk, still in sync state | | `remote-updated` | Changed in source since last sync | | `conflict` | Both local and remote changed | | `new-in-source` |
Exists in source, not yet synced | | `removed-from-source` | Was synced, no longer in source |

### `forge health`

SLI dashboard showing operational metrics.

```bash
forge health
```

Displays: last sync time, sync frequency, drift count, source reachability, active coding harnesses, log and report statistics.

## Plugin and Compile Commands (on main)

The commands and configuration in this section are implemented on Forge's `main` branch and await a tagged release.

### `forge plugin validate`

Validates an Agent Plugins 1.0 package and reports its per-harness portability.

### Plugin delivery through `forge sync`

Declare plugins in `.crucible/forge.config.yaml` for project scope or `~/.crucible/forge.config.yaml` for user scope. A plugin's scope must match the config file that declares it.

```yaml
plugins:
  - name: crucible-loop
    source:
      type: git
      url: git@github.com:crucibledx/factory-loop.git
      path: plugins/crucible-loop
      ref: main
    harnesses: [claude-code, droid]
    scope: project
```

`forge sync` validates and resolves each package, records the lockfile, emits one tree per supported harness, and registers the plugin. Droid and Claude Code are supported; an invalid package or unreachable source aborts before any write.

For Droid, Forge emits `.factory-plugin/marketplace.json` with a `local` marketplace source. It merges only its own `extraKnownMarketplaces` and `enabledPlugins` keys into `.factory/settings.local.json` at project scope or `~/.factory/settings.json` at user scope. Restart Droid after sync so it installs the settings-declared plugins.

### `forge compile`

Shows what `forge sync` would compile without writing to the project, plugin cache, lockfile, or manifests.

```bash
forge compile
forge compile --harness droid
forge compile --check
```

The current compile core creates one unit per harness and scope, lock v2 entries, and canonical manifests. It runs **link**, **normalize**, and **dedupe** passes. Normalize adapts frontmatter for the target harness, including Droid tool mapping, and marks an agent invalid when none of its tools map. Dedupe defers repeated skills and reports near-duplicates. Profile, minify, budget, guardian, and reading native harness plugins as sources remain later work.

## Configuration Commands

### `forge config`

Interactive config editor with section-based menu.

```bash
forge config       # interactive menu
forge config show  # display current config
```

Sections: assistants, sources, sync settings, scheduler, telemetry.

## Source Management Commands

### `forge source list`

```bash
forge source list
```

Shows configured sources with type, detail, synced file counts, and advanced options.

### `forge source add`

```bash
forge source add
```

Add a new source interactively. Supports git (SSH/HTTPS) and local paths.

### `forge source remove`

```bash
forge source remove
```

Remove a source with optional cleanup of synced files and sync state.

### `forge source edit`

```bash
forge source edit
```

Edit existing source configuration with pre-filled current values.

## Scheduler Commands

### `forge scheduler install`

```bash
forge scheduler install
```

Registers an OS-level auto-sync task:

- **macOS** — launchd
- **Linux** — crontab
- **Windows** — Task Scheduler

### `forge scheduler uninstall`

```bash
forge scheduler uninstall
```

Removes the scheduled sync task.

### `forge scheduler status`

```bash
forge scheduler status
```

Shows next run time, schedule description, and scheduler status.

## Other Commands

### `forge telemetry`

```bash
forge telemetry        # show status and what's collected
forge telemetry reset  # clear stored events
```

Opt-in anonymous usage tracking. Local JSONL storage. No data sent anywhere by default.

### `forge uninstall`

```bash
forge uninstall
```

Removes `.crucible` directory, uninstalls scheduler, deletes all synced files. Requires confirmation.

## Global Options

| Flag                  | Description                                                |
| --------------------- | ---------------------------------------------------------- |
| `--global`            | Operate on global config (`~/.crucible/forge.config.yaml`) |
| `--log-level <level>` | Set log level: silent, error, warn, info, debug, trace     |
| `--version`           | Show version                                               |
| `--help`              | Show help                                                  |
