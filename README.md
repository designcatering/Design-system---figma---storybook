# Design System: Figma → Component → Storybook

> A workflow guide and installable AI agent skill for teams building component
> libraries from Figma designs.

This repository contains **`design-system-figma-storybook.md`** — a 1,500-line
reference that covers every stage of the design-system workflow, from reading a Figma
node to running a pre-merge fidelity audit. It ships with an interactive installer that
drops it into whichever AI coding agent your team uses.

---

## What's inside

| Section | What it covers |
|---|---|
| Philosophy | Tokens over magic numbers, Figma as source of truth |
| Component Architecture | The `forwardRef` + `cn()` + inline-style pattern and why |
| Reading a Figma Node | States, anatomy, token extraction checklist |
| Token Mapping | Colours, typography, spacing, shadows |
| Implementing a Component | Props interface, defaults, state, clickable areas |
| Asset Export | JPEG images and how to clean Figma SVG junk |
| Layering & Z-index | DOM order rule, overlap/peek pattern, z-index ladder |
| Scroll & Layout | `maxHeight` vs `flex:1`, compact-on-scroll, body scroll lock |
| Animation | Scale+fade modal, slide drawer, double-rAF trick |
| Storybook Story Structure | File convention, required stories, trigger wrappers, autodocs |
| Composing Existing Components | When to reuse, status mapping pattern, when not to |
| Accessibility Checklist | 10-item pre-ship checklist |
| Versioning & Git | Semver rules, branch strategy, PR bundling rules |
| Common Mistakes | Real bugs and their fixes, explained for others |
| **Figma Fidelity Audit** | 4-pass verification — token, layout, state, asset |
| **Installing as a Skill** | Interactive installer for 8 AI agents × 6 frameworks |

---

## Quick install

```bash
curl -fsSL https://raw.githubusercontent.com/designcatering/Design-system---figma---storybook/main/install.sh | bash
```

The installer will ask:

1. **Which AI agent** you are installing for
2. **Which UI framework** your team uses
3. Three follow-up questions (styling, TypeScript, Storybook)

Then it writes the skill to the correct location for your agent, with all code examples
adapted to your framework.

---

## Supported agents

| Agent | Install path | Invocation |
|---|---|---|
| Claude Code (global) | `~/.claude/commands/design-system.md` | `/design-system` |
| Claude Code (project) | `.claude/commands/design-system.md` | `/design-system` |
| Cursor | `.cursor/rules/design-system.mdc` | `@design-system` |
| Windsurf | `.windsurf/rules/design-system.md` | Always-on |
| GitHub Copilot | `.github/copilot-instructions.md` | Always-on |
| Continue | `~/.continue/rules/design-system.md` | `/design-system` |
| Aider | `.aider.conventions.md` | Auto-loaded |
| Antigravity | `.antigravity/skills/design-system.md` | `/design-system` |

---

## Supported frameworks

React · React + Next.js · Vue 3 · Svelte 5 · Angular · Solid.js

The installer appends a config block to the skill file so the AI agent substitutes
idiomatic patterns for your chosen framework automatically — a Vue 3 team sees
`<script setup>` and `defineProps`, not `React.forwardRef`.

---

## Manual install (no script)

**Claude Code — global:**

```bash
mkdir -p ~/.claude/commands
curl -fsSL https://raw.githubusercontent.com/designcatering/Design-system---figma---storybook/main/design-system-figma-storybook.md \
  -o ~/.claude/commands/design-system.md
```

**Claude Code — project (commit to repo):**

```bash
mkdir -p .claude/commands
curl -fsSL https://raw.githubusercontent.com/designcatering/Design-system---figma---storybook/main/design-system-figma-storybook.md \
  -o .claude/commands/design-system.md
```

**Cursor:**

```bash
mkdir -p .cursor/rules
printf -- "---\ndescription: Figma to Storybook design system workflow\nalwaysApply: false\n---\n\n" \
  > .cursor/rules/design-system.mdc
curl -fsSL https://raw.githubusercontent.com/designcatering/Design-system---figma---storybook/main/design-system-figma-storybook.md \
  >> .cursor/rules/design-system.mdc
```

**Windsurf:**

```bash
mkdir -p .windsurf/rules
curl -fsSL https://raw.githubusercontent.com/designcatering/Design-system---figma---storybook/main/design-system-figma-storybook.md \
  -o .windsurf/rules/design-system.md
```

**GitHub Copilot:**

```bash
mkdir -p .github
curl -fsSL https://raw.githubusercontent.com/designcatering/Design-system---figma---storybook/main/design-system-figma-storybook.md \
  >> .github/copilot-instructions.md
```

**Aider:**

```bash
curl -fsSL https://raw.githubusercontent.com/designcatering/Design-system---figma---storybook/main/design-system-figma-storybook.md \
  -o .aider.conventions.md
```

---

## npm install

```bash
npm install -g @designcatering/design-system-skill
ds-install
```

Install globally, then run `ds-install`. The interactive prompt asks which agent and
framework you use, then writes the skill to the right location — no manual file-wrangling.

---

## git submodule (version-pinned, team-wide)

```bash
git submodule add https://github.com/designcatering/Design-system---figma---storybook.git \
  .ai-skills/design-system

git submodule update --init

# Install for your agent
cd .ai-skills/design-system && bash install.sh
```

Add to `CONTRIBUTING.md`:

```bash
git submodule update --init
cd .ai-skills/design-system && bash install.sh
```

---

## The Figma Fidelity Audit

Every component must pass four passes before it is marked done:

| Pass | Checks |
|---|---|
| 1 — Token audit | Computed CSS values match Figma (colour, size, weight, shadow) |
| 2 — Layout audit | Dimensions, padding, gap match Figma inspect panel |
| 3 — State audit | Every Figma interactive state has a matching Storybook story |
| 4 — Asset audit | Images load (HTTP 200), SVGs render correctly, zero console errors |

The full checklist, DevTools snippets, and CI pipeline recommendations are in
[`design-system-figma-storybook.md § 15`](./design-system-figma-storybook.md#15-figma-fidelity-audit).

---

## Contributing

Found a pattern that belongs here? Open a PR.

- One section per PR
- Include a real-world example of the bug or pattern
- Update the Table of Contents

---

## License

MIT — use freely, attribute optionally.
