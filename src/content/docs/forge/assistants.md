---
title: Supported Coding Harnesses
description: What Forge does for each coding harness.
---

Forge v0.7.0 supports five coding harnesses for loose-resource sync. Each has different config paths, directory structures, and file formats. Forge handles the differences automatically. Main adds Droid support, which is not in v0.7.0 yet.

## Harness comparison

| Harness            | Project Paths                                              | Transforms                               | Availability |
| ------------------ | ---------------------------------------------------------- | ---------------------------------------- | ------------ |
| **Claude Code**    | `.claude/skills/`, `.claude/rules/`, `.claude/commands/`   | None (passthrough)                       | v0.7.0       |
| **Cursor**         | `.cursor/rules/`                                           | `.md` → `.mdc` + frontmatter             | v0.7.0       |
| **Windsurf**       | `.windsurf/rules/`, `.windsurf/workflows/`                 | Frontmatter injection                    | v0.7.0       |
| **GitHub Copilot** | `.github/skills/`, `.github/instructions/`                 | `.md` → `.instructions.md` + frontmatter | v0.7.0       |
| **Cline**          | `.cline/skills/`, `.clinerules/`, `.clinerules/workflows/` | None (passthrough)                       | v0.7.0       |
| **Droid**          | `.factory/skills/`, `.factory/commands/`                   | None (passthrough)                       | Main         |

Main also delivers Agent Plugins 1.0 packages to Droid and Claude Code. Plugin delivery uses each harness's native plugin system rather than the loose-resource paths below.

## Per-harness details

### Claude Code

Claude Code uses the canonical Markdown format. No transforms needed — files are placed as-is.

**Project paths:**

- `.claude/skills/` — skill files
- `.claude/rules/` — rule files
- `.claude/commands/` — command files

**Global paths:**

- `~/.claude/skills/`, `~/.claude/rules/`, `~/.claude/commands/`

### Cursor

Cursor uses `.mdc` files with YAML frontmatter.

**Transform:** Forge renames `.md` → `.mdc` and injects frontmatter headers.

**Project paths:**

- `.cursor/rules/` — all resource types

**Global paths:**

- `~/.cursor/rules/`

### Windsurf

Windsurf uses Markdown with YAML frontmatter.

**Transform:** Forge injects frontmatter headers (no rename needed).

**Project paths:**

- `.windsurf/rules/` — rule files
- `.windsurf/workflows/` — workflow files

### GitHub Copilot

Copilot uses `.instructions.md` files with YAML frontmatter.

**Transform:** Forge renames `.md` → `.instructions.md` and injects frontmatter.

**Project paths:**

- `.github/skills/` — skill files
- `.github/instructions/` — instruction files

**Global paths:**

- `~/.copilot/skills/`, `~/.copilot/instructions/`

### Cline

Cline uses standard Markdown. No transforms needed.

**Project paths:**

- `.cline/skills/` — skill files
- `.clinerules/` — rule files
- `.clinerules/workflows/` — workflow files

**Global paths:**

- `~/Cline/Rules/`, `~/Cline/Workflows/`

### Droid (on main)

Droid uses standard Markdown for loose skills and commands. It has no loose-rule target; plugin rules use the native plugin delivery flow instead.

**Project paths:**

- `.factory/skills/` — skill files
- `.factory/commands/` — command files

**Global paths:**

- `~/.factory/skills/`, `~/.factory/commands/`

## Adding a new coding harness

Adding a new coding harness requires one file and one registry entry:

1. Create `domain/assistants/<name>/index.ts` with the `AssistantDefinition`
2. Add the entry to `registry.ts`

Zero changes to any command handler. See the [Architecture](/forge/architecture) docs for details.
