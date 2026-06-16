#!/usr/bin/env bash
# Design System Figma→Storybook — skill installer
# Usage:
#   ds-install                                          (after npm install -g)
#   bash install.sh                                     (local clone)
#   curl -fsSL <raw-url>/install.sh | bash              (one-liner)

set -e

REPO_RAW="https://raw.githubusercontent.com/designcatering/Design-system---figma---storybook/main"
SOURCE_FILENAME="design-system-figma-storybook.md"
SKILL_NAME="design-system"

# ── Resolve the skill file ────────────────────────────────────────────────────
# When run as an npm bin, __dirname is the package root.
# When run via curl | bash, $0 is "bash" — download from the repo.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || echo "")"
LOCAL_COPY="$SCRIPT_DIR/$SOURCE_FILENAME"

# ── Colours ───────────────────────────────────────────────────────────────────
BOLD='\033[1m'
CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
DIM='\033[2m'
RESET='\033[0m'

header()  { echo -e "\n${BOLD}${CYAN}━━  $1${RESET}"; }
success() { echo -e "  ${GREEN}✓${RESET}  $1"; }
info()    { echo -e "  ${YELLOW}→${RESET}  $1"; }
dim()     { echo -e "  ${DIM}$1${RESET}"; }

# Ensure prompts work whether run interactively or via pipe
exec </dev/tty 2>/dev/null || true

# ── Welcome ───────────────────────────────────────────────────────────────────
clear 2>/dev/null || true
echo ""
echo -e "${BOLD}  Design System: Figma → Component → Storybook${RESET}"
echo -e "${DIM}  Skill installer — v$(grep '"version"' "$SCRIPT_DIR/package.json" 2>/dev/null | head -1 | sed 's/.*: *"\(.*\)".*/\1/' || echo "1.0.0")${RESET}"
echo ""

# ── Step 1: detect installed agents ──────────────────────────────────────────
header "Step 1 of 3  —  Which AI agent are you installing for?"
echo ""

detect() {
  local name="$1" check="$2"
  eval "$check" &>/dev/null && echo "$name" || true
}

DETECTED_LIST=""
DETECTED_LIST+="$(detect "Claude Code"   'command -v claude') "
DETECTED_LIST+="$(detect "Cursor"        '[ -d "$HOME/.cursor" ] || [ -d ".cursor" ]') "
DETECTED_LIST+="$(detect "Windsurf"      '[ -d "$HOME/.codeium" ] || [ -d ".windsurf" ]') "
DETECTED_LIST+="$(detect "Copilot"       '[ -f ".github/copilot-instructions.md" ]') "
DETECTED_LIST+="$(detect "Aider"         'command -v aider') "
DETECTED_LIST+="$(detect "Continue"      '[ -d "$HOME/.continue" ]') "
DETECTED_LIST+="$(detect "Antigravity"   '[ -d ".antigravity" ]') "

label_agent() {
  local label="$1"
  if echo "$DETECTED_LIST" | grep -qi "$(echo "$label" | awk '{print $1}')"; then
    echo -e "$label  ${GREEN}[detected]${RESET}"
  else
    echo "$label"
  fi
}

echo -e "  1)  $(label_agent 'Claude Code')  ${DIM}— global, available in every project${RESET}"
echo -e "  2)  $(label_agent 'Claude Code')  ${DIM}— project-local, committed to this repo${RESET}"
echo -e "  3)  $(label_agent 'Cursor')"
echo -e "  4)  $(label_agent 'Windsurf')"
echo -e "  5)  $(label_agent 'GitHub Copilot')"
echo -e "  6)  $(label_agent 'Continue')"
echo -e "  7)  $(label_agent 'Aider')"
echo -e "  8)  $(label_agent 'Antigravity')"
echo -e "  9)  Other / manual"
echo ""
read -rp "  Enter number [1-9]: " AGENT_CHOICE
echo ""

case "$AGENT_CHOICE" in
  1) AGENT="claude-global";  AGENT_LABEL="Claude Code (global)"  ;;
  2) AGENT="claude-project"; AGENT_LABEL="Claude Code (project)" ;;
  3) AGENT="cursor";         AGENT_LABEL="Cursor"                ;;
  4) AGENT="windsurf";       AGENT_LABEL="Windsurf"              ;;
  5) AGENT="copilot";        AGENT_LABEL="GitHub Copilot"        ;;
  6) AGENT="continue";       AGENT_LABEL="Continue"              ;;
  7) AGENT="aider";          AGENT_LABEL="Aider"                 ;;
  8) AGENT="antigravity";    AGENT_LABEL="Antigravity"           ;;
  9) AGENT="other";          AGENT_LABEL="Other"                 ;;
  *) echo "  Invalid choice."; exit 1 ;;
esac

# ── Step 2: UI framework ──────────────────────────────────────────────────────
header "Step 2 of 3  —  Which UI framework does your team use?"
echo ""
echo "  1)  React"
echo "  2)  React + Next.js"
echo "  3)  Vue 3"
echo "  4)  Svelte 5"
echo "  5)  Angular"
echo "  6)  Solid.js"
echo "  7)  Other / framework-agnostic"
echo ""
read -rp "  Enter number [1-7]: " FW_CHOICE
echo ""

case "$FW_CHOICE" in
  1) FRAMEWORK="react";     FW_LABEL="React"                  ;;
  2) FRAMEWORK="nextjs";    FW_LABEL="React + Next.js"        ;;
  3) FRAMEWORK="vue";       FW_LABEL="Vue 3"                  ;;
  4) FRAMEWORK="svelte";    FW_LABEL="Svelte 5"               ;;
  5) FRAMEWORK="angular";   FW_LABEL="Angular"                ;;
  6) FRAMEWORK="solid";     FW_LABEL="Solid.js"               ;;
  7) FRAMEWORK="agnostic";  FW_LABEL="Framework-agnostic"     ;;
  *) echo "  Invalid choice."; exit 1 ;;
esac

# ── Step 3: follow-up questions ───────────────────────────────────────────────
header "Step 3 of 3  —  A few more details"
echo ""

echo "  Styling approach:"
echo "    1)  Tailwind CSS"
echo "    2)  CSS Modules"
echo "    3)  CSS-in-JS  (styled-components / emotion)"
echo "    4)  Plain CSS / SCSS"
echo "    5)  Other"
echo ""
read -rp "  Enter number [1-5]: " STYLE_CHOICE
echo ""

case "$STYLE_CHOICE" in
  1) STYLING="tailwind";    STYLE_LABEL="Tailwind CSS"   ;;
  2) STYLING="css-modules"; STYLE_LABEL="CSS Modules"    ;;
  3) STYLING="css-in-js";   STYLE_LABEL="CSS-in-JS"      ;;
  4) STYLING="plain-css";   STYLE_LABEL="Plain CSS/SCSS" ;;
  *) STYLING="other";       STYLE_LABEL="Other"          ;;
esac

read -rp "  TypeScript? [Y/n]: " TS_ANS
echo ""
[[ "$TS_ANS" =~ ^[Nn] ]] && USE_TS="false" && TS_LABEL="No" || USE_TS="true" && TS_LABEL="Yes"

read -rp "  Storybook? [Y/n]: " SB_ANS
echo ""
[[ "$SB_ANS" =~ ^[Nn] ]] && USE_SB="false" && SB_LABEL="No" || USE_SB="true" && SB_LABEL="Yes"

# ── Download or use local skill file ─────────────────────────────────────────
header "Installing..."
echo ""

TMP=$(mktemp /tmp/ds-skill-XXXXXX.md)

if [ -f "$LOCAL_COPY" ]; then
  cp "$LOCAL_COPY" "$TMP"
  dim "Using bundled skill file"
else
  dim "Downloading from GitHub..."
  curl -fsSL "$REPO_RAW/$SOURCE_FILENAME" -o "$TMP"
  dim "Downloaded ✓"
fi

# ── Append config block ───────────────────────────────────────────────────────
FW_PATTERNS=""
case "$FRAMEWORK" in
  react|nextjs)
    FW_PATTERNS="- Component: \`React.forwardRef<El, Props>\` + JSX"$'\n'
    FW_PATTERNS+="- Props: TypeScript interface + destructure"$'\n'
    FW_PATTERNS+="- State: \`useState\` / \`useEffect\` / \`useRef\`"$'\n'
    [ "$FRAMEWORK" = "nextjs" ] && FW_PATTERNS+='- Add `"use client"` to all interactive components'$'\n'
    FW_PATTERNS+="- Storybook: \`@storybook/nextjs\` or \`@storybook/react\`"
    ;;
  vue)
    FW_PATTERNS="- Component: \`<script setup lang=\"ts\">\` Single File Component"$'\n'
    FW_PATTERNS+="- Props: \`const props = defineProps<Props>()\`"$'\n'
    FW_PATTERNS+="- Emits: \`const emit = defineEmits<{ close: [] }>()\`"$'\n'
    FW_PATTERNS+="- State: \`ref()\` / \`computed()\` / \`watch()\`"$'\n'
    FW_PATTERNS+="- Storybook: \`@storybook/vue3\`"
    ;;
  svelte)
    FW_PATTERNS="- Component: \`.svelte\` SFC with Svelte 5 runes"$'\n'
    FW_PATTERNS+="- Props: \`const { prop1 } = \$props<Props>()\`"$'\n'
    FW_PATTERNS+="- State: \`let value = \$state(initial)\`"$'\n'
    FW_PATTERNS+="- Derived: \`const x = \$derived(expr)\`"$'\n'
    FW_PATTERNS+="- Effects: \`\$effect(() => { ... })\`"$'\n'
    FW_PATTERNS+="- Storybook: \`@storybook/svelte\`"
    ;;
  angular)
    FW_PATTERNS="- Component: \`@Component({ standalone: true })\` decorator"$'\n'
    FW_PATTERNS+="- Props: \`input<Type>()\` signal input or \`@Input()\`"$'\n'
    FW_PATTERNS+="- Emits: \`@Output() ev = new EventEmitter<Type>()\`"$'\n'
    FW_PATTERNS+="- State: \`signal()\` / \`computed()\` / \`effect()\`"$'\n'
    FW_PATTERNS+="- Storybook: \`@storybook/angular\`"
    ;;
  solid)
    FW_PATTERNS="- Component: plain function (no \`forwardRef\`)"$'\n'
    FW_PATTERNS+="- Props: \`const [local, rest] = splitProps(props, [...])\`"$'\n'
    FW_PATTERNS+="- State: \`createSignal()\` / \`createEffect()\` / \`createMemo()\`"$'\n'
    FW_PATTERNS+="- Storybook: \`@storybook/solid\`"
    ;;
  *)
    FW_PATTERNS="- Framework-agnostic — adapt examples to your stack."
    ;;
esac

STYLE_NOTES=""
case "$STYLING" in
  tailwind)    STYLE_NOTES="Use Tailwind classes for structure; inline styles for design token values. Compose with \`cn()\` (clsx + tailwind-merge)." ;;
  css-modules) STYLE_NOTES="Import \`styles from './Component.module.css'\`. Use inline styles only for token values that can't live in a static CSS file." ;;
  css-in-js)   STYLE_NOTES="Use styled-components or emotion. Reference tokens as JS variables or theme keys." ;;
  plain-css)   STYLE_NOTES="Use BEM naming for classes. Reference tokens via CSS custom properties (\`var(--token-name)\`)." ;;
  *)           STYLE_NOTES="Adapt styling examples to your approach." ;;
esac

cat >> "$TMP" <<CONFIG

---
<!-- SKILL CONFIG — generated by ds-install, do not edit manually -->
<!--
  agent:      $AGENT
  framework:  $FRAMEWORK
  styling:    $STYLING
  typescript: $USE_TS
  storybook:  $USE_SB
-->

## Active Project Configuration

> This block was written by the installer. When this skill is invoked, apply
> all settings below instead of the generic examples in the guide above.

| Setting | Value |
|---|---|
| Agent | $AGENT_LABEL |
| Framework | $FW_LABEL |
| Styling | $STYLE_LABEL |
| TypeScript | $TS_LABEL |
| Storybook | $SB_LABEL |

### Framework patterns

$FW_PATTERNS

### Styling

$STYLE_NOTES

$([ "$USE_TS" = "false" ] && echo "### JavaScript (no TypeScript)

Use JSDoc annotations for prop types instead of TypeScript interfaces:
\`\`\`js
/** @param {{ label: string, onClick: () => void }} props */
function MyComponent({ label, onClick }) { ... }
\`\`\`")

$([ "$USE_SB" = "false" ] && echo "### No Storybook

This project does not use Storybook. Skip all story-related steps in the
workflow. For visual testing, use the project's existing dev server and
browser to verify each Figma state manually.")
CONFIG

# ── Install to agent-specific path ───────────────────────────────────────────
install_to() {
  local dest="$1"
  mkdir -p "$(dirname "$dest")"
  cp "$TMP" "$dest"
  success "Installed  →  $dest"
}

case "$AGENT" in
  claude-global)
    install_to "$HOME/.claude/commands/$SKILL_NAME.md"
    info "Invoke with: /design-system  (in any Claude Code session)"
    ;;

  claude-project)
    install_to ".claude/commands/$SKILL_NAME.md"
    info "Invoke with: /design-system  (in this project)"
    info "Commit .claude/commands/ so teammates get the skill automatically"
    ;;

  cursor)
    MDC=".cursor/rules/$SKILL_NAME.mdc"
    mkdir -p ".cursor/rules"
    { printf -- "---\ndescription: Figma to Storybook design system workflow\nalwaysApply: false\n---\n\n"; cat "$TMP"; } > "$MDC"
    success "Installed  →  $MDC"
    info "Reference with @design-system in Cursor chat"
    ;;

  windsurf)
    install_to ".windsurf/rules/$SKILL_NAME.md"
    info "Windsurf loads all files in .windsurf/rules/ automatically"
    ;;

  copilot)
    DEST=".github/copilot-instructions.md"
    mkdir -p ".github"
    if [ -f "$DEST" ]; then
      { echo ""; echo "---"; cat "$TMP"; } >> "$DEST"
      success "Appended to  →  $DEST"
    else
      cp "$TMP" "$DEST"
      success "Created  →  $DEST"
    fi
    info "Copilot reads this as context on every request in this repo"
    ;;

  continue)
    install_to "$HOME/.continue/rules/$SKILL_NAME.md"
    info "Add to ~/.continue/config.yaml:"
    dim "  rules:"
    dim "    - ~/.continue/rules/$SKILL_NAME.md"
    ;;

  aider)
    install_to ".aider.conventions.md"
    info "Aider loads .aider.conventions.md automatically each session"
    ;;

  antigravity)
    install_to ".antigravity/skills/$SKILL_NAME.md"
    info "Invoke with: /design-system  (in any Antigravity session)"
    ;;

  other)
    install_to ".ai-skills/$SKILL_NAME.md"
    info "Saved to .ai-skills/ — load manually in your agent of choice"
    ;;
esac

rm -f "$TMP"

# ── Summary ───────────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}  Done.${RESET}"
echo ""
echo -e "  ${DIM}Agent      ${RESET}${AGENT_LABEL}"
echo -e "  ${DIM}Framework  ${RESET}${FW_LABEL}"
echo -e "  ${DIM}Styling    ${RESET}${STYLE_LABEL}"
echo -e "  ${DIM}TypeScript ${RESET}${TS_LABEL}"
echo -e "  ${DIM}Storybook  ${RESET}${SB_LABEL}"
echo ""
echo -e "  Run ${BOLD}ds-install${RESET} again to update or change your configuration."
echo ""
