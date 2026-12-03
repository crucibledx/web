---
title: Platform Architecture
description: Crucible product architecture, plugin delivery, and OpenTelemetry design.
---

## Focused tools with clear boundaries

Crucible uses a platform of focused tools rather than a universal CLI. Forge and the planned plugin-based products use TypeScript and Bun. Shared plugin infrastructure can be extracted when a second product needs it.

Ember is the deliberate exception. It is a telemetry pipeline, not a plugin-based CLI, so it uses Go and the OpenTelemetry Collector directly.

Each product is useful alone. Files and open protocols connect them without requiring a Crucible-hosted service.

## Forge

Forge v0.7.0 is a TypeScript and Bun CLI compiled into a single binary. It uses three layers:

- **Domain** — pure types, sync logic, transforms, and schemas
- **Application** — command handlers and orchestration
- **Infrastructure** — filesystem, Git, configuration, prompts, and scheduling

Forge v0.7.0 syncs canonical `skills/`, `rules/`, and `workflows/` resources, as well as pre-structured harness directories.

### Plugin delivery and compile core on main

Main implements Agent Plugins 1.0 packages and native plugin delivery to Droid and Claude Code. Forge validates packages, resolves local or pinned Git sources, emits harness-specific output, and records locked content and output hashes. This development-branch functionality is not in v0.7.0 yet.

Droid and Claude Code load the installed plugins. Forge does not reimplement their plugin runtimes or host a registry. For Droid, sync emits `.factory-plugin/marketplace.json` with a `local` source and merges forge-owned `extraKnownMarketplaces` and `enabledPlugins` keys into the appropriate settings file.

The main compile core creates one unit per harness and scope, writes lock v2 and manifests during sync, and runs link, normalize, and dedupe passes. Normalize adapts frontmatter for the target harness; dedupe defers repeated skills and reports near-duplicates. `forge compile` is read-only and plan-only. Profile, minify, budget, guardian, and native plugin import remain later work.

## Ember

Ember v0.1.0-alpha.2 is a published pre-release of a custom OpenTelemetry Collector distribution written in Go. It provides setup, doctor, background lifecycle, and config-validation commands and exports standard OTLP to an existing backend.

The broader Ember v1 design includes:

- **Agent mode** on each machine, with adapters reading native telemetry and local session records
- **Optional gateway mode** for merging telemetry from multiple machines
- **Deterministic IDs** that reconnect sessions, subagents, and tool calls into trace trees
- **`ember.work.id`** for joining work across harnesses without splitting a workstream's trace by ticket
- **Standard OTLP** export of traces, logs, and metrics to an existing backend

Upstream collector components provide batching, retries, memory limits, and exporters. The v1 design implements the harness adapters, session registry, tree reconstruction, enrichment, and privacy controls specific to coding agents. These design goals are not a complete alpha.2 feature list.

Content capture is off by default. An explicit allowlist controls exported attributes.

## Configuration

Forge uses YAML configuration at two levels:

```text
Global (~/.crucible/forge.config.yaml)
  ↓ overridden by
Project (.crucible/forge.config.yaml)
```

Ember uses `~/.ember/config.yaml` by default. The `EMBER_HOME` environment variable changes that directory. `ember run validate` validates the rendered collector config without starting Ember.

Alpha.2 does not include the local observability stack. Use `ember setup --endpoint URL` with an existing backend, or start a backend at the configured loopback addresses.

## Technology stack

| Product                           | Language and runtime           | Distribution                                                                 |
| --------------------------------- | ------------------------------ | ---------------------------------------------------------------------------- |
| Forge                             | TypeScript and Bun             | v0.7.0 single binary through `bun build --compile`; npm, Homebrew, and Scoop |
| Ember                             | Go and OpenTelemetry Collector | v0.1.0-alpha.2 offline `darwin-arm64` tarball; pre-release                   |
| Smelt and planned plugin products | TypeScript and Bun             | Planned                                                                      |

All products use MIT licenses.
