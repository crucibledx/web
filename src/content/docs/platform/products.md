---
title: Products
description: Crucible products for coding-harness resources and agent observability.
---

Crucible is a platform of focused open-source tools. Each product integrates with existing coding harnesses and backends.

## Product overview

| Product     | Type           | Purpose                            | Status                          |
| ----------- | -------------- | ---------------------------------- | ------------------------------- |
| **Forge**   | CLI            | Resource sync for coding harnesses | ✅ Shipped (v0.7.0)             |
| **Ember**   | OTel Collector | Coding-agent telemetry             | 🚧 Pre-release (v0.1.0-alpha.2) |
| **Smelt**   | Library        | Shared plugin engine               | 📋 Designed                     |
| **Anvil**   | SDK            | Plugin development SDK             | 📋 Designed                     |
| **Lathe**   | MCP Server     | Forge commands as MCP tools        | 📋 Designed                     |
| **Foundry** | Web + API      | Plugin registry/marketplace        | 📋 Designed                     |
| **Cast**    | CLI            | Frontend/embed scaffolding         | 📋 Designed                     |

## Shipped

### Forge CLI v0.7.0

Forge distributes skills, rules, and workflows from Git or local sources to coding harnesses. It writes native paths and formats, previews changes, detects drift, and supports scheduled syncs.

Install with npm, Homebrew, or Scoop. Standalone binaries and an install script are also available.

**Released capabilities:**

- **12 commands** — init, sync, status, health, config, source management, scheduler, telemetry, uninstall
- **5 coding harnesses** — Claude Code, Cursor, Windsurf, GitHub Copilot, Cline
- **2 source types** — Git and local directories
- **3 layouts** — canonical, pre-structured, and hybrid, auto-detected
- **Transactional writes** — dry-run, backups, drift detection, and rollback with explicit incomplete-recovery reporting

**Implemented on main, awaiting a tagged release:**

- Droid loose-resource sync and Agent Plugins 1.0 delivery to Droid and Claude Code through `forge sync`
- Locked local and pinned Git plugin sources, per-harness emitted trees, and native settings registration
- Droid marketplace catalogs using `.factory-plugin/marketplace.json` and forge-owned settings keys
- `forge plugin validate` and the read-only, plan-only `forge compile`
- Compile units, lock v2, manifests, and link, normalize, and dedupe passes

Profile, minify, budget, guardian, native plugin import, and harness load checks remain later work. They are not shipped in v0.7.0 or claimed as complete on main.

[Forge documentation →](/forge/commands)

### Forge Skills Starter

A convention-based template for building, testing, and delivering agent skills, rules, and workflows.

- Shared resource conventions for skills, rules, and workflows
- Meta-skills for designing, developing, and testing resources
- Real project specimens for type-aware testing

[Starter documentation →](/starter/overview)

## Pre-release

### Ember v0.1.0-alpha.2

Ember is OpenTelemetry for coding agents, written in Go as a custom OpenTelemetry Collector distribution. The published alpha.2 pre-release provides an offline `darwin-arm64` tarball for macOS on Apple silicon.

The pre-release includes:

- **`ember setup`** — preview or configure detected harnesses, with backups for every changed file
- **`ember doctor`** — check config, Ember, ports, export endpoints, and known harnesses with fixes
- **`ember up` and `ember down`** — start and stop a background Ember process safely
- **`ember run validate`** — validate the rendered collector config without starting it
- **Standard OTLP export** — send telemetry to an existing backend
- **Privacy by default** — content capture off unless explicitly enabled

Alpha.2 does **not** include the local observability stack. Pass `--endpoint URL` to `ember setup`, or start your own backend at the configured loopback addresses.

The broader Ember v1 design includes Droid and Claude Code adapters, deterministic session trees, cross-harness work attribution, optional gateway mode, and Grafana dashboards. Those design goals are not a complete alpha.2 feature list.

[Download Ember alpha.2 →](https://github.com/crucibledx/ember/releases/tag/v0.1.0-alpha.2)

## Planned

### Smelt (`@crucibledx/smelt`)

Shared plugin engine library. It will be extracted from Forge when a second consumer needs it.

### Anvil (`@crucibledx/anvil`)

SDK for third-party plugin development. Provides types, validation, and testing utilities for building Forge and Cast plugins.

### Lathe

MCP server that exposes Forge commands as MCP tools.

### Foundry

Plugin registry and marketplace for discovering and sharing community resources.

### Cast

Frontend and embed scaffolding CLI. Uses `@crucibledx/smelt` for plugin infrastructure.
