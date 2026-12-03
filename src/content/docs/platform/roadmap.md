---
title: Roadmap
description: Current Forge and Ember releases, development-branch functionality, and planned milestones.
---

## Current releases

| Product              | Version          | Status         | Capabilities                                                      |
| -------------------- | ---------------- | -------------- | ----------------------------------------------------------------- |
| Forge CLI            | v0.7.0           | ✅ Released    | Skills, rules, and workflows sync for five coding harnesses       |
| Forge Skills Starter | Current template | ✅ Released    | Resource development conventions, meta-skills, and test specimens |
| Ember                | v0.1.0-alpha.2   | 🚧 Pre-release | Setup, diagnostics, collector lifecycle, and OTLP export          |

Forge v0.7.0 is available through npm, Homebrew, and Scoop. Standalone binaries and an install script are also available.

Ember alpha.2 is an offline `darwin-arm64` pre-release. It does not include the local observability stack; configure an existing OTLP backend with `ember setup --endpoint URL` or run one at the configured loopback addresses.

## Forge on main

The following functionality is implemented on Forge's `main` branch but is not in v0.7.0 or another tagged release yet.

### Plugin packages and delivery

- Agent Plugins 1.0 packages for skills, commands, agents, hooks, MCP servers, rules, and output styles
- Droid and Claude Code native plugin delivery through `forge sync`
- Local sources and Git sources pinned to resolved commits
- Lockfiles with content hashes, per-harness output hashes, and deterministic variants
- Portability reports for harness-specific adaptations and unsupported components
- Transactional installation and keyed merges that preserve user settings
- Droid marketplace catalogs with `local` sources and forge-owned settings registration

### Compile core

- One compile unit per harness and scope
- Lock v2 and canonical compile manifests
- Link, normalize, and dedupe passes, including Droid tool mapping and duplicate-skill deferral
- Read-only, plan-only `forge compile` reports and CI checks

## Forge later work

- Plugin add, remove, update, and list commands and expanded drift reporting
- Producer marketplace commands and native harness load checks
- Profile, minify, and budget compiler passes
- Guardian and native Droid, Claude Code, and Codex plugin import
- Additional harness waves

These items are not current v0.7.0 features and are not claimed as complete on main.

## Ember v1

**Status:** in development beyond the published alpha.2 pre-release.

Ember v1 is designed as a custom OpenTelemetry Collector distribution written in Go. It reconstructs session and workstream trees across processes and machines, groups cross-harness work with `ember.work.id`, and exports standard OTLP to an existing backend.

| Milestone | Scope                                                                                                                      |
| --------- | -------------------------------------------------------------------------------------------------------------------------- |
| M1        | Droid adapter, deterministic session trees, collector pipeline, usage metrics, privacy controls, setup and doctor commands |
| M2        | Claude Code adapter, human attribution, and optional gateway mode                                                          |
| M3        | Local observability stack, install scripts, and v0.1.0 release                                                             |

The v1 design includes four Grafana dashboards: Agent tree, Overview, Tools and MCP, and Cost. These dashboards and the local stack are not included in alpha.2. Content capture is off by default.

## Platform direction

- Keep each product useful independently.
- Integrate with coding harnesses instead of replacing them.
- Export open protocols instead of requiring a Crucible-hosted backend.
- Extract shared infrastructure only when another product needs it.
- Keep all projects open source under MIT.
