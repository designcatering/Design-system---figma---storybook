# Design System: Figma → Component → Storybook

A practical workflow guide for teams building component libraries from Figma designs.
Covers architecture decisions, implementation rules, and the patterns that produce a
maintainable, token-faithful design system.

---

## Table of Contents

1. [Philosophy](#1-philosophy)
2. [Component Architecture](#2-component-architecture)
3. [Reading a Figma Node](#3-reading-a-figma-node)
4. [Token Mapping](#4-token-mapping)
5. [Implementing a Component](#5-implementing-a-component)
6. [Asset Export](#6-asset-export)
7. [Layering & Z-index Patterns](#7-layering--z-index-patterns)
8. [Scroll & Layout Patterns](#8-scroll--layout-patterns)
9. [Animation Patterns](#9-animation-patterns)
10. [Storybook Story Structure](#10-storybook-story-structure)
11. [Composing Existing Components](#11-composing-existing-components)
12. [Accessibility Checklist](#12-accessibility-checklist)
13. [Versioning & Git](#13-versioning--git)
14. [Common Mistakes](#14-common-mistakes)
15. [Figma Fidelity Audit](#15-figma-fidelity-audit)
16. [Installing as a Claude Code Skill](#16-installing-as-a-claude-code-skill)

---

## 1. Philosophy

A design system is a **contract** between designers and engineers. Every rule in this
guide exists to keep that contract stable:

- **Tokens, not magic numbers.** Every colour, spacing, radius, and shadow comes from
  a named token. Hardcoded values drift; tokens don't.
- **One source of truth.** Figma is the source. Code is the output. When they diverge,
  Figma wins unless a change is negotiated.
- **Inline styles for visual properties, utility classes for structure.** This keeps
  visual values auditable in one place and prevents Tailwind purge surprises.
- **No premature abstraction.** Build the component the design specifies. Don't invent
  props the design doesn't have yet.
- **The component surface is a public API.** Every exported prop is a commitment.
  Removing or renaming one is a breaking change.

---

## 2. Component Architecture

Every component follows the **shadcn pattern**:

```tsx
const MyComponent = React.forwardRef<HTMLDivElement, MyComponentProps>(
  ({ prop1, prop2, className, style, ...props }, ref) => {
    return (
      <div
        ref={ref}
        className={cn("structural-classes", className)}
        style={{ /* all visual tokens */ ...style }}
        {...props}
      />
    )
  }
)
MyComponent.displayName = "MyComponent"
```

**Why this pattern?**

| Rule | Reason |
|---|---|
| `React.forwardRef` | Consumers can attach refs for focus management, animation libraries, or third-party integration |
| `cn(...)` on `className` | Allows consumers to override structural Tailwind classes without fighting specificity |
| `...style` spread after inline tokens | Consumers can override individual token values when needed |
| `{...props}` spread | All native HTML attributes (aria, data, event handlers) pass through automatically |
| `displayName` | Required for React DevTools and Storybook autodocs to show the correct name |

### File naming

```
src/components/ui/
  my-component.tsx          ← component implementation
  MyComponent.stories.tsx   ← Storybook stories (PascalCase to match Storybook convention)
```

### Export surface

Every public component is exported from the package root (`src/index.ts`). Anything not
listed there does not ship.

```ts
// src/index.ts
export * from "./components/ui/my-component"
```

Export **types** too — consumers need them to extend or compose.

---

## 3. Reading a Figma Node

Before writing a single line of code, extract all of the following from the Figma node:

### 3.1 States

List every interactive or conditional state the component can be in:

- Default
- Hover / focus / active / disabled
- Error / warning / success
- Empty / loading / populated
- Responsive breakpoints (if applicable)

Each state may introduce different token values — capture them all before starting.

### 3.2 Anatomy

Name every layer in the component hierarchy:

```
[Component root]
  ├── [Container / wrapper]
  │     ├── [Icon or media]
  │     ├── [Label / text]
  │     └── [Action element]
  └── [Overlay / badge / indicator]
```

This becomes your JSX tree. Each named layer is a `<div>`, `<p>`, `<button>`, or
`<img>` — never a generic block unless the layer truly has no semantic role.

### 3.3 Tokens to extract

For each layer record:

| Property | Where to look in Figma |
|---|---|
| Background colour | Fill → Solid / Gradient |
| Border colour & width | Stroke |
| Border radius | Corner radius |
| Padding & gap | Auto-layout spacing |
| Width / height | Frame dimensions (fixed or hug) |
| Font family, size, weight, line-height, letter-spacing | Text styles |
| Foreground / text colour | Text fill |
| Shadow | Drop shadow / inner shadow |
| Opacity | Layer opacity |
| Z-order | Layer stack position |

### 3.4 Assets to export

Note every image or icon that is **not** a Remix Icon or other icon-font glyph:

- Food photos / illustrations → export as JPEG (quality 80–90) to `/public/`
- Custom SVG icons → export as SVG, then clean the paths (see §6)

---

## 4. Token Mapping

### 4.1 Colour tokens

Always use the design token name, never a raw hex value — unless the token doesn't
exist yet, in which case document it immediately.

```tsx
// Bad
backgroundColor: "#073d30"

// Good
backgroundColor: "var(--sherwood-green, #073d30)"
//                          ↑ token name    ↑ fallback for environments without the CSS var
```

When using inline styles for guaranteed rendering (safest for design system packages
that may be consumed without a full Tailwind scan), hardcode the hex but keep the
comment:

```tsx
// --sherwood-green
backgroundColor: "#073d30",
```

### 4.2 Typography tokens

```tsx
fontFamily: "var(--font-title, 'General Sans', sans-serif)",   // headings
fontFamily: "var(--font-body, Inter, sans-serif)",              // body / UI text
```

### 4.3 Spacing

Prefer exact pixel values from the Figma auto-layout panel over arbitrary numbers.
`gap: 12` is correct when the Figma frame says "12". Do not round to the nearest 4-point
grid unless the design does.

### 4.4 Shadows

Copy shadow values verbatim from the Figma effect panel:

```tsx
boxShadow: "0px 20px 24px -4px rgba(16,24,40,0.08), 0px 8px 8px -4px rgba(16,24,40,0.03)",
```

---

## 5. Implementing a Component

### 5.1 Props interface

```ts
export interface MyComponentProps {
  // Required behavioural props first
  open: boolean
  onClose: () => void

  // Optional content props with defaults
  title?: string
  subtitle?: string
  imageUrl?: string

  // Optional customisation
  className?: string   // always include — consumers will need it
  style?: React.CSSProperties  // include if consumers might override tokens
}
```

Rules:
- Every optional prop has a **documented default** via JSDoc or inline comment.
- Props that accept a callback are always optional (`onClose?: () => void`) unless the
  component is non-functional without them.
- Never accept a `children` prop on a component that has a fixed anatomy. Use named
  props (`title`, `icon`, `footer`) instead.

### 5.2 Defaults

Define defaults as named constants at module level, not inside the component:

```ts
const DEFAULT_TITLE = "Untitled"
const DEFAULT_SECTIONS: Section[] = [...]
```

This prevents re-allocation on every render and makes the defaults testable.

### 5.3 State management

Keep state local unless a parent genuinely needs to control it.

| Pattern | When to use |
|---|---|
| `useState` | Fully uncontrolled internal state (hover, scroll position, open/close animation) |
| Prop + callback | Controlled state the parent owns (e.g. `open` + `onClose`) |
| `useEffect` cleanup | Any side-effect that must be reversed (scroll lock, event listeners, timers) |

Always return the cleanup function from `useEffect`:

```ts
React.useEffect(() => {
  document.addEventListener("keydown", handler)
  return () => document.removeEventListener("keydown", handler)
}, [dep])
```

### 5.4 Clickable areas

Wrap any element that triggers an action in a `<button>`, not a `<div>` with an
`onClick`. This is both an accessibility requirement and avoids focus management bugs.

```tsx
// Bad
<div onClick={handleSelect} style={{ cursor: "pointer" }}>
  <Checkbox checked={checked} />
  <span>{label}</span>
</div>

// Good
<button
  onClick={handleSelect}
  style={{ background: "none", border: "none", cursor: "pointer",
           display: "flex", gap: 10, alignItems: "center", width: "100%",
           padding: 0, textAlign: "left" }}
>
  <Checkbox checked={checked} tabIndex={-1} />  {/* tabIndex={-1} prevents double-focus */}
  <span>{label}</span>
</button>
```

Key details:
- Reset all button browser defaults: `background: none; border: none; padding: 0`.
- Set `textAlign: "left"` — buttons default to `center`.
- Add `tabIndex={-1}` to any focusable child (checkbox, radio) inside the button to
  avoid the user having to tab through the container AND the child separately.

---

## 6. Asset Export

### 6.1 Images

Export food photography and illustrations from Figma as **JPEG at 80–90% quality**.
Place them in `/public/` at the project root.

Naming convention: `kebab-case-description.jpg`

```
public/
  checkout-hero.jpg
  category-breakfast.jpg
  product-sandwich-tray.jpg
```

Reference in components:

```tsx
imageUrl = "/checkout-hero.jpg"   // default prop — starts with /
```

### 6.2 SVG icons (custom / Streamline / non-icon-font)

When the design uses a custom icon that is **not available in the icon font** (e.g.
Remix Icon, Lucide), export the SVG from Figma and clean it.

**Figma SVG export often contains canvas junk** — clip paths, group wrappers, and
incorrect `viewBox` values. Clean the SVG before committing:

Steps:
1. Export the icon layer (not the frame) as SVG.
2. Open the SVG in a text editor.
3. Keep only the inner `<path>` / `<circle>` / `<rect>` elements.
4. Set `viewBox` to match the actual content bounds (Figma shows this as the layer
   width × height).
5. Remove any `<clipPath>`, `<defs>`, `<mask>`, or `<g transform="matrix(...)">` that
   wraps the entire content.
6. Set `fill="currentColor"` for icons that should inherit text colour, or `fill="white"`
   for icons that are always white (e.g. on a coloured badge).

**Clean SVG example:**

```svg
<svg width="14" height="14" viewBox="0 0 14 14" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path fill-rule="evenodd" clip-rule="evenodd"
    d="M7 0C3.13 0 0 3.13 0 7s3.13 7 7 7 7-3.13 7-7S10.87 0 7 0z..."
    fill="white"/>
</svg>
```

Place cleaned SVGs in `/public/` and reference them with `<img src="/icon-name.svg" />`.

---

## 7. Layering & Z-index Patterns

### 7.1 The DOM order rule

In CSS, a later sibling paints over an earlier sibling **in the same stacking context**,
regardless of z-index, unless explicit z-index values are set.

```
[A: position relative, z-index 1]   ← rendered first
[B: position relative, z-index 0]   ← rendered second, but z-index 1 > 0 → A is on top
```

Always set `position: relative` (or `absolute`) before setting `z-index` — z-index has
no effect on `position: static` elements.

### 7.2 Overlapping sibling pattern (banner behind/above image)

To make element A appear in front of element B when both are siblings:

```tsx
{/* A — higher z-index, sits on top visually */}
<div style={{ position: "relative", zIndex: 2 }}>...</div>

{/* B — lower z-index, sits behind A */}
<div style={{ position: "relative", zIndex: 1, marginTop: -12 }}>...</div>
```

The `marginTop: -12` on B pulls B up by 12px, so its top edge overlaps the bottom
of A by 12px — but since A has higher z-index, A paints over that overlapping area.
The visible portion of B is only what sticks out below A.

This pattern is used for:
- Notification banners peeking above/below an image
- Cards that partially overlap a header
- Tooltips / popovers layered over content

### 7.3 Absolute overlay pattern

When one element must cover part of another without affecting layout flow:

```tsx
<div style={{ position: "relative" }}>
  {/* Base — in normal flow */}
  <img style={{ display: "block", width: "100%", height: 195, objectFit: "cover" }} />

  {/* Overlay — absolutely positioned, does not affect layout */}
  <div style={{ position: "absolute", top: 0, left: 0, right: 0, zIndex: 1 }}>
    Badge or label
  </div>
</div>
```

Rule: the container must have `position: relative` to establish a stacking context for
the absolute child.

### 7.4 Modal / drawer z-index ladder

Use a consistent global z-index ladder to avoid collisions:

| Layer | z-index |
|---|---|
| Page content | 0 |
| Sticky headers / floating buttons | 10–19 |
| Dropdown menus / tooltips | 20–29 |
| Modals backdrop | 40 |
| Modals / drawers panel | 50 |
| Toasts / notifications | 60 |
| Developer tools overlays | 9999 |

---

## 8. Scroll & Layout Patterns

### 8.1 Scrollable modal with sticky header and footer

The common pattern: header + footer are pinned, only the body scrolls.

```
modal panel: display flex, flex-direction column, maxHeight calc(100vh - 48px), overflow hidden
  ├── header:   flex-shrink 0   (never shrinks)
  ├── body:     maxHeight calc(100vh - Npx), overflow-y auto   (scrolls)
  └── footer:   flex-shrink 0   (never shrinks)
```

**Critical rule: use `maxHeight` on the scrollable child, not `flex: 1`.**

`flex: 1` on a child requires the parent to have a defined `height` (not just
`maxHeight`). Modals typically only have `maxHeight` because their natural height
should fit content when content is short. Using `flex: 1` causes the scrollable area
to collapse to zero height in this case.

```tsx
// Bad — body collapses when modal is shorter than maxHeight
<div style={{ flex: "1 1 0", minHeight: 0, overflowY: "auto" }}>

// Good — body is explicitly bounded
<div
  className="overflow-y-auto"
  style={{ maxHeight: `calc(100vh - ${HEADER_HEIGHT + FOOTER_HEIGHT + VIEWPORT_MARGIN}px)` }}
>
```

Calculate `N` by summing:
- Sticky header height (px)
- Sticky footer height (px)  
- Top + bottom viewport margin (e.g. 48px total for a centered modal)

### 8.2 Compact header on scroll

When content has scrolled past a threshold, swap the full header for a compact one:

```tsx
const [scrolled, setScrolled] = React.useState(false)

const handleScroll = (e: React.UIEvent<HTMLDivElement>) => {
  setScrolled(e.currentTarget.scrollTop > SCROLL_THRESHOLD)
}

// Compact header (outside scrollable div, flex-shrink 0)
{scrolled && <CompactHeader />}

// Scrollable body
<div onScroll={handleScroll} style={{ maxHeight: `calc(100vh - ${scrolled ? 288 : 220}px)` }}>
  <FullHeader />
  {/* ... content */}
</div>
```

Key points:
- The compact header lives **outside** the scrollable div so it never scrolls away.
- Adjust `maxHeight` when the compact header appears to prevent the body from growing
  taller than the viewport (the compact header takes vertical space).
- Reset `scrolled` to `false` when the modal closes.

### 8.3 Body scroll lock

Prevent the page from scrolling while a modal or drawer is open:

```tsx
React.useEffect(() => {
  if (open && !disableScrollLock) {
    const prev = document.body.style.overflow
    document.body.style.overflow = "hidden"
    return () => { document.body.style.overflow = prev }
  }
}, [open, disableScrollLock])
```

Always restore the **previous** value (not `""`) — the page may have had
`overflow: hidden` set by another component.

Expose a `disableScrollLock` prop for Storybook stories and testing environments where
locking the body breaks the canvas layout.

---

## 9. Animation Patterns

### 9.1 Modal entrance (scale + fade)

```tsx
const ANIM_MS = 250

// Two-state approach: mounted controls DOM presence, visible controls CSS values
const [mounted, setMounted] = React.useState(open)
const [visible, setVisible] = React.useState(false)

React.useEffect(() => {
  if (open) {
    setMounted(true)
    // Double rAF ensures the element is in the DOM before the transition starts
    const raf = requestAnimationFrame(() => {
      requestAnimationFrame(() => setVisible(true))
    })
    return () => cancelAnimationFrame(raf)
  } else {
    setVisible(false)
    const t = setTimeout(() => setMounted(false), ANIM_MS)
    return () => clearTimeout(t)
  }
}, [open])

if (!mounted) return null
```

```tsx
// Modal panel styles
style={{
  transform: visible ? "translate(-50%, -50%) scale(1)" : "translate(-50%, -50%) scale(0.96)",
  opacity: visible ? 1 : 0,
  transition: `transform ${ANIM_MS}ms cubic-bezier(0.16,1,0.3,1), opacity ${ANIM_MS}ms ease`,
}}
```

`cubic-bezier(0.16, 1, 0.3, 1)` is the **spring-like** easing used for entrance
animations — fast initial motion, gentle overshoot correction. Use linear or `ease`
for exit.

### 9.2 Drawer entrance (slide from edge)

```tsx
style={{
  transform: visible ? "translateX(0)" : "translateX(100%)",
  transition: `transform ${ANIM_MS}ms cubic-bezier(0.16,1,0.3,1)`,
}}
```

### 9.3 Backdrop fade

```tsx
style={{
  opacity: visible ? 1 : 0,
  transition: `opacity ${ANIM_MS}ms ease`,
}}
```

---

## 10. Storybook Story Structure

### 10.1 File convention

```tsx
/**
 * ComponentName stories
 * Figma: <node URL>
 */

import type { Meta, StoryObj } from "@storybook/nextjs-vite"

const meta = {
  title: "Components/ComponentName",    // Group/Name — determines sidebar tree
  parameters: {
    layout: "centered",                 // or "fullscreen" for overlays
    docs: { description: { component: `...autodocs markdown...` } },
  },
  tags: ["autodocs"],                   // generates the Docs tab automatically
} satisfies Meta

export default meta
type Story = StoryObj<typeof meta>
```

### 10.2 Story naming

Each story is a named export. The export name is the story ID; the `name` field is the
display label in the sidebar.

```tsx
export const Default: Story = {
  name: "Default",
  render: () => <Component />,
}

export const WithWarning: Story = {
  name: "Warning State",
  render: () => <Component status="warning" />,
}
```

### 10.3 Required stories per component

Every component must have at minimum:

| Story | Purpose |
|---|---|
| **Default** | Base state, no optional props |
| **All variants** | One story per visual variant (status, size, colour) |
| **Edge cases** | Long text, no image, empty data, zero count |
| **Always Open** | For overlays (modal, drawer) — renders open without a trigger; use `disableScrollLock` |

### 10.4 Trigger wrapper for overlays

Overlays (modals, drawers, sheets) need a button to open them in stories:

```tsx
function TriggerWrapper({ label = "Open", props = {} }) {
  const [open, setOpen] = React.useState(false)
  return (
    <div style={{ minHeight: "100vh", display: "flex", alignItems: "center",
                  justifyContent: "center", backgroundColor: "#f8f9fb" }}>
      <button onClick={() => setOpen(true)}>{label}</button>
      <MyModal
        open={open}
        onClose={() => setOpen(false)}
        {...props}
      />
    </div>
  )
}
```

### 10.5 Autodocs content

The `component` description in `parameters.docs` is the public API documentation.
Include:

1. **Behaviour** — what the component does, how it opens/closes, keyboard support
2. **Props table** — rendered automatically by Storybook from the TypeScript interface
3. **Usage snippet** — a minimal working example
4. **Variant table** — for components with named statuses or sizes
5. **Design tokens** — list every token the component uses, its value, and what it styles

---

## 11. Composing Existing Components

### 11.1 Use the design system's own components

When a sub-element of a new component matches an existing component, **always use the
existing component** rather than reimplementing it. This ensures visual consistency and
propagates future token updates automatically.

```tsx
// Bad — reimplements the StatusBadge inline
<div style={{ backgroundColor: "#fff2e5", borderRadius: 4, padding: "2px 7px" }}>
  <span style={{ color: "#984900", fontSize: 12, fontWeight: 600 }}>Pending</span>
</div>

// Good — uses the design system StatusBadge
import { StatusBadge } from "@/components/ui/status-badge"
<StatusBadge status="pending" />
```

### 11.2 Mapping local tokens to component props

When a parent component has its own status vocabulary that differs from the child
component's prop type, create an explicit mapping constant:

```ts
// Parent uses: "pending" | "accepted" | "preparing" | "completed" | "declined"
// StatusBadge accepts: "pending" | "confirmed" | "preparing" | "completed"

const ORDER_STATUS_TO_BADGE: Partial<Record<OrderStatus, BadgeStatus>> = {
  pending:   "pending",
  accepted:  "confirmed",   // semantic equivalent
  preparing: "preparing",
  completed: "completed",
  // declined has no StatusBadge variant — handle separately
}
```

Then render conditionally:

```tsx
const badgeStatus = ORDER_STATUS_TO_BADGE[status]

{badgeStatus
  ? <StatusBadge status={badgeStatus} />
  : <FallbackChip status={status} />   // only for unmapped statuses
}
```

### 11.3 When NOT to reuse

Do not force reuse when:
- The visual spec for the sub-element differs significantly from the existing component.
- Reusing would require adding multiple special-case props to the existing component.
- The existing component carries behaviour (click handlers, state) that conflicts with
  its use as a display-only sub-element.

In those cases, build a local sub-component inside the file (unexported) and open a
design review to align the specs.

---

## 12. Accessibility Checklist

Before marking any component complete:

- [ ] Interactive elements are `<button>` or `<a>` — never `<div onClick>`
- [ ] All images have `alt` text; decorative images have `alt=""`
- [ ] `aria-hidden="true"` on purely decorative SVGs and icons
- [ ] Modals and drawers have `role="dialog"` and `aria-modal="true"`
- [ ] Modals have `aria-label` or `aria-labelledby` pointing to the title
- [ ] Escape key closes overlays
- [ ] Keyboard focus is not trapped outside the overlay when it is open
- [ ] Colour is not the only means of conveying state (pair colour with a label)
- [ ] Touch targets are at least 44×44px for interactive controls
- [ ] `tabIndex={-1}` on focusable children inside a `<button>` wrapper to prevent double-focus

---

## 13. Versioning & Git

### 13.1 Semver rules

| Change | Version bump |
|---|---|
| Bug fix, style correction (props unchanged) | **Patch** `0.1.0 → 0.1.1` |
| New component or new optional prop | **Minor** `0.1.0 → 0.2.0` |
| Renamed prop, removed prop, changed prop type | **Major** `0.1.0 → 1.0.0` |

### 13.2 Branch strategy

Work on a feature branch per component or feature group:

```
main              ← published, always stable
feat/component-name   ← development branch
```

Do not commit directly to `main`. Open a PR for review even for small changes — the
design system is a public API.

### 13.3 What to commit together

A component PR should include exactly:

```
src/components/ui/my-component.tsx          ← component
src/components/ui/MyComponent.stories.tsx   ← stories
public/my-asset.jpg                         ← assets (if any)
public/my-icon.svg                          ← icons (if any)
src/index.ts                                ← updated export
```

Do **not** bundle unrelated app changes in the same commit.

### 13.4 Commit message format

```
feat: add MyComponent

- Brief description of what the component does
- Notable implementation decisions
- Any token additions

Co-Authored-By: Name <email>
```

---

## 14. Common Mistakes

### Rendering order vs z-index

**Mistake:** Placing a banner in the DOM after an image and wondering why the image
covers it despite a `z-index: 1` on the banner.

**Explanation:** Both elements must have a non-static `position` for z-index to take
effect. A later sibling with no z-index will paint over an earlier sibling even with
z-index set, unless both are positioned.

**Fix:** Set `position: relative` on both elements and set explicit z-index values.

---

### `flex: 1` on a scrollable child

**Mistake:** Using `flex: 1` on the scrollable body of a modal and seeing only the
footer — the body collapses.

**Explanation:** `flex: 1` (grow to fill remaining space) only works when the flex
container has a defined `height`. Modals use `maxHeight`, not `height`, so the flex
container has no height to distribute — the child collapses.

**Fix:** Use `maxHeight: calc(100vh - Npx)` directly on the scrollable div.

---

### Double-focus on clickable rows

**Mistake:** Wrapping a checkbox row in a `<button>` and noticing the user must press
Tab twice to move past it — once for the button, once for the checkbox inside.

**Fix:** Add `tabIndex={-1}` to the inner focusable child. The row button receives
focus; the checkbox is click-activated but skipped in the tab order.

---

### Stale scroll state after close

**Mistake:** Opening a modal, scrolling to the bottom, closing it, reopening it — the
compact header appears immediately without scrolling.

**Fix:** Reset scroll-derived state in the close animation's `setTimeout` callback,
after the exit transition completes:

```ts
const t = setTimeout(() => {
  setMounted(false)
  setScrolled(false)   // reset here, not on the open→close transition
}, ANIM_MS)
```

---

### Missing `alt` on Figma-exported images

**Mistake:** Using `alt=""` on a food image that is the primary content.

**Fix:** `alt=""` is correct only for **decorative** images. Content images need
descriptive alt text:

```tsx
<img src={imageUrl} alt={title} />        // content image — use the item title
<img src="/icon.svg" alt="" aria-hidden /> // decorative icon — empty alt is correct
```

---

## 15. Figma Fidelity Audit

A component is not done when it renders. It is done when it **passes a structured
audit against the Figma source**. Run this audit before every PR, before every
Storybook publish, and before marking any issue resolved.

The audit has four passes. Each pass must fully complete before the next begins.

---

### Pass 1 — Token Audit (computed styles vs Figma)

For every layer in the component, open browser DevTools and verify the computed value
matches the Figma spec exactly.

| Property | How to verify |
|---|---|
| Background colour | `getComputedStyle(el).backgroundColor` — compare to Figma fill hex |
| Text colour | `getComputedStyle(el).color` |
| Font size | `getComputedStyle(el).fontSize` — must match Figma in px |
| Font weight | `getComputedStyle(el).fontWeight` — `400`, `500`, `600`, not `"normal"` |
| Font family | `getComputedStyle(el).fontFamily` — first family must be the correct token |
| Letter spacing | `getComputedStyle(el).letterSpacing` — Figma shows em; convert: `Npx / font-size` |
| Line height | `getComputedStyle(el).lineHeight` — compare as px, not ratio |
| Border radius | `getComputedStyle(el).borderRadius` — all four corners if asymmetric |
| Padding | `getComputedStyle(el).padding` — or inspect box model in the Computed panel |
| Gap | Check child offsets directly if `gap` isn't accessible |
| Box shadow | `getComputedStyle(el).boxShadow` |

**Fail condition:** Any computed value that differs from the Figma spec by more than
1px or 1% — except letter-spacing rounding errors under 0.1px.

**DevTools snippet — bulk token check:**

```js
// Run in browser console on the rendered component
const el = document.querySelector('[data-testid="my-component"]')
const s = getComputedStyle(el)
console.table({
  bg:           s.backgroundColor,
  color:        s.color,
  fontSize:     s.fontSize,
  fontWeight:   s.fontWeight,
  fontFamily:   s.fontFamily.split(',')[0].trim(),
  borderRadius: s.borderRadius,
  padding:      s.padding,
  boxShadow:    s.boxShadow,
})
```

---

### Pass 2 — Layout & Dimension Audit

Verify dimensions, spacing, and proportions against Figma's inspect panel.

**Checklist:**

- [ ] Component width matches the Figma frame width (or is fluid as designed)
- [ ] Component height matches, or correctly expands with content (hug behaviour)
- [ ] Internal padding on all four sides matches auto-layout values
- [ ] Gap between child elements matches the Figma auto-layout gap
- [ ] Icon/image sizes are exact (width × height in px)
- [ ] Border widths match (1px, 1.5px, 2px — not approximated)
- [ ] Fixed-height elements (chips, badges, avatars) match Figma exactly
- [ ] Truncation (`text-overflow: ellipsis`) triggers at the correct container width

**How to measure in browser:**

```js
// Inspect element bounding rect
document.querySelector('.my-element').getBoundingClientRect()
// Returns: { width, height, top, left, right, bottom }
```

Compare against the Figma frame dimensions from the inspect panel (right sidebar →
Frame → W / H).

---

### Pass 3 — State & Interaction Audit

Every interactive state defined in Figma must be triggered and verified in Storybook.

| State | How to trigger |
|---|---|
| Hover | Move mouse over element, check colour/shadow transition |
| Focus | Tab to element, check focus ring |
| Active / pressed | Hold mouse down, check pressed style |
| Disabled | Pass `disabled` prop, verify opacity / cursor / no-pointer-events |
| Error | Pass error prop or trigger validation, verify error colour + icon |
| Loading | Pass loading prop, verify skeleton / spinner |
| Empty | Pass empty data, verify empty state copy + illustration |

For each state, verify **both** the visual (colours, shadows) and the behaviour
(click does not fire on disabled, focus ring appears on keyboard nav only).

**Fail condition:** Any Figma state that has no corresponding Storybook story, or any
story whose rendered output differs visually from the Figma state.

---

### Pass 4 — Asset & Render Audit

Verify that every asset loads, renders at the correct size, and is not a placeholder.

**Checklist:**

- [ ] All images load (no broken-image icon in the browser, HTTP 200 in Network tab)
- [ ] Images render at the intended dimensions (not distorted, not cropped incorrectly)
- [ ] `objectFit` is correct — `cover` for photos, `contain` for icons/logos
- [ ] Custom SVG icons render (not missing, not showing a broken path)
- [ ] SVG icons are the exact Figma icon — not a substituted glyph from a different set
- [ ] SVG icons are the correct colour (white on coloured bg, token colour on white bg)
- [ ] No console errors (missing asset 404s, prop type warnings, key warnings)

**Browser console check:**

```js
// Should be empty before marking done
console.error   // no React warnings
// Network tab → filter by "img" or "svg" → all 200, no 404
```

---

### Definition of Done

A component is **done** when all four passes are clean:

```
[ ] Pass 1 — Every computed token value matches Figma ± 1px / 1%
[ ] Pass 2 — Every dimension and spacing value matches Figma
[ ] Pass 3 — Every Figma state has a Storybook story that matches
[ ] Pass 4 — Every asset loads at the correct size with no console errors
[ ] TypeScript compiles with zero errors on this component's file
[ ] No ESLint errors or warnings on this component's file
[ ] Component is exported from src/index.ts
[ ] All stories have a name, a render function, and a doc description
```

Do not open a PR, merge, or publish until every item is checked. If any item cannot
be checked (e.g. a Figma state was removed from the design), document the reason in the
PR description.

---

### Audit in CI (automated checks)

For teams that want to encode the audit into their pipeline, the following tools
complement the manual checklist:

| Tool | What it automates |
|---|---|
| **Storybook test-runner** | Renders every story in a headless browser, fails on console errors or render exceptions |
| **Chromatic** | Compares story screenshots against a baseline; flags visual regressions |
| **jest-axe** | Runs axe accessibility checks against rendered stories |
| **TypeScript strict mode** | `tsc --noEmit` catches type errors before merge |
| **Figma REST API** | Can be scripted to pull token values and compare against the codebase at build time |

Minimum recommended CI pipeline:

```yaml
- tsc --noEmit              # type safety
- storybook build           # confirms all stories compile
- storybook test-runner     # confirms all stories render without errors
- chromatic --exit-zero-on-changes  # visual diff (manual review required)
```

---

## 16. Installing as a Skill

This guide installs as a **slash command / custom rule** into whichever AI coding
agent your team uses. The installer asks two questions — which agent you are targeting
and which UI framework your project uses — then writes the skill to the correct location
in the correct format, with framework-specific code examples substituted in.

---

### Agent install locations

Each agent has a specific directory or file where custom rules and slash commands live:

| Agent | Scope | Install path | Invocation |
|---|---|---|---|
| **Claude Code** | Global | `~/.claude/commands/design-system.md` | `/design-system` |
| **Claude Code** | Project | `.claude/commands/design-system.md` | `/design-system` |
| **Cursor** | Project | `.cursor/rules/design-system.mdc` | Always-on rule or `@design-system` |
| **Windsurf** | Project | `.windsurf/rules/design-system.md` | Always-on rule |
| **GitHub Copilot** | Project | `.github/copilot-instructions.md` | Always-on context |
| **Continue** | Global | `~/.continue/config.yaml` (custom command) | `/design-system` |
| **Aider** | Project | `.aider.conventions.md` | Loaded on every session |
| **Antigravity** | Project | `.antigravity/skills/design-system.md` | `/design-system` |

> **Cursor note:** Cursor rules use `.mdc` (Markdown with YAML frontmatter). The
> installer adds `alwaysApply: false` so the rule is opt-in, not injected into every
> prompt.

> **GitHub Copilot note:** Copilot has no slash commands — the guide is appended to
> `.github/copilot-instructions.md` as an always-on context block. Copilot reads it
> on every request in that repo.

---

### Framework adaptations

The skill is rendered differently depending on your UI framework. The installer
replaces the generic React/JSX examples with idiomatic patterns for your stack:

| Framework | Component pattern | Props | Reactivity | Storybook package |
|---|---|---|---|---|
| **React** | `React.forwardRef` + JSX | Interface + destructure | `useState` / `useEffect` | `@storybook/react` |
| **React + Next.js** | Same + `"use client"` directive | Same | Same | `@storybook/nextjs` |
| **Vue 3** | `<script setup>` SFC | `defineProps` / `defineEmits` | `ref` / `computed` / `watch` | `@storybook/vue3` |
| **Svelte 5** | `.svelte` SFC | `$props()` rune | `$state` / `$derived` runes | `@storybook/svelte` |
| **Angular** | `@Component` decorator | `@Input` / `@Output` | `signal` / `computed` | `@storybook/angular` |
| **Solid.js** | Function component | `splitProps` | `createSignal` / `createEffect` | `@storybook/solid` |

---

### The interactive installer

Save this file as `install.sh` at the root of your design system repo.

```bash
#!/usr/bin/env bash
# install.sh — Design System Figma→Storybook skill installer
# Usage: bash install.sh
#        curl -fsSL <raw-url>/install.sh | bash

set -e

REPO_RAW="https://raw.githubusercontent.com/YOUR_ORG/YOUR_REPO/main"
SOURCE_FILE="design-system-figma-storybook.md"
SKILL_NAME="design-system"

# ── Colours ───────────────────────────────────────────────────────────────────
BOLD='\033[1m'; CYAN='\033[0;36m'; GREEN='\033[0;32m'
YELLOW='\033[0;33m'; RESET='\033[0m'

header()  { echo -e "\n${BOLD}${CYAN}$1${RESET}"; }
success() { echo -e "${GREEN}✓${RESET} $1"; }
info()    { echo -e "  ${YELLOW}→${RESET} $1"; }

# ── Step 1: detect installed agents ───────────────────────────────────────────
header "Design System Skill Installer"
echo "Detects your AI agent and UI framework, then installs to the right place."

detect_agents() {
  local found=()
  command -v claude    &>/dev/null && found+=("Claude Code")
  [ -d "$HOME/.cursor" ] || [ -f ".cursor/settings.json" ] && found+=("Cursor")
  [ -d "$HOME/.codeium" ] || [ -d ".windsurf" ]             && found+=("Windsurf")
  [ -f ".github/copilot-instructions.md" ] || \
    git remote -v 2>/dev/null | grep -q github               && found+=("GitHub Copilot")
  command -v aider     &>/dev/null                           && found+=("Aider")
  [ -d "$HOME/.continue" ]                                   && found+=("Continue")
  [ -d ".antigravity" ]                                      && found+=("Antigravity")
  echo "${found[@]}"
}

DETECTED=($(detect_agents))

# ── Step 2: pick agent ────────────────────────────────────────────────────────
header "Step 1 of 3 — Which AI agent are you installing for?"

AGENTS=(
  "Claude Code (global — available in every project)"
  "Claude Code (project — committed to this repo)"
  "Cursor"
  "Windsurf"
  "GitHub Copilot"
  "Continue"
  "Aider"
  "Antigravity"
  "Other / manual"
)

for i in "${!AGENTS[@]}"; do
  label="${AGENTS[$i]}"
  # Mark detected agents
  for d in "${DETECTED[@]}"; do
    [[ "$label" == *"$d"* ]] && label="$label  ${GREEN}[detected]${RESET}"
  done
  echo -e "  $((i+1))) $label"
done

echo ""
read -rp "Enter number [1-${#AGENTS[@]}]: " AGENT_CHOICE

case "$AGENT_CHOICE" in
  1) AGENT="claude-global"  ;;
  2) AGENT="claude-project" ;;
  3) AGENT="cursor"         ;;
  4) AGENT="windsurf"       ;;
  5) AGENT="copilot"        ;;
  6) AGENT="continue"       ;;
  7) AGENT="aider"          ;;
  8) AGENT="antigravity"    ;;
  9) AGENT="other"          ;;
  *) echo "Invalid choice."; exit 1 ;;
esac

# ── Step 3: pick UI framework ─────────────────────────────────────────────────
header "Step 2 of 3 — Which UI framework does your team use?"

FRAMEWORKS=(
  "React"
  "React + Next.js"
  "Vue 3"
  "Svelte 5"
  "Angular"
  "Solid.js"
  "Other / framework-agnostic"
)

for i in "${!FRAMEWORKS[@]}"; do
  echo "  $((i+1))) ${FRAMEWORKS[$i]}"
done

echo ""
read -rp "Enter number [1-${#FRAMEWORKS[@]}]: " FW_CHOICE

case "$FW_CHOICE" in
  1) FRAMEWORK="react"      ;;
  2) FRAMEWORK="nextjs"     ;;
  3) FRAMEWORK="vue"        ;;
  4) FRAMEWORK="svelte"     ;;
  5) FRAMEWORK="angular"    ;;
  6) FRAMEWORK="solid"      ;;
  7) FRAMEWORK="agnostic"   ;;
  *) echo "Invalid choice."; exit 1 ;;
esac

# ── Step 4: framework follow-up ───────────────────────────────────────────────
header "Step 3 of 3 — A few more details"

# Styling approach
echo "Styling approach:"
echo "  1) Tailwind CSS"
echo "  2) CSS Modules"
echo "  3) CSS-in-JS (styled-components / emotion)"
echo "  4) Plain CSS / SCSS"
echo "  5) Other"
read -rp "Enter number [1-5]: " STYLE_CHOICE

case "$STYLE_CHOICE" in
  1) STYLING="tailwind"     ;;
  2) STYLING="css-modules"  ;;
  3) STYLING="css-in-js"    ;;
  4) STYLING="plain-css"    ;;
  5) STYLING="other"        ;;
  *) STYLING="other"        ;;
esac

# TypeScript?
read -rp "Does the project use TypeScript? [Y/n]: " TS_CHOICE
[[ "$TS_CHOICE" =~ ^[Nn] ]] && USE_TS="false" || USE_TS="true"

# Storybook?
read -rp "Does the project use Storybook? [Y/n]: " SB_CHOICE
[[ "$SB_CHOICE" =~ ^[Nn] ]] && USE_SB="false" || USE_SB="true"

# ── Step 5: download and adapt skill file ─────────────────────────────────────
header "Installing..."

TMP=$(mktemp)

# Download from repo or use local copy
if [ -f "$SOURCE_FILE" ]; then
  cp "$SOURCE_FILE" "$TMP"
  info "Using local $SOURCE_FILE"
else
  curl -fsSL "$REPO_RAW/$SOURCE_FILE" -o "$TMP"
  info "Downloaded from $REPO_RAW"
fi

# Append a framework config block that the AI agent will read first
CONFIG_BLOCK=$(cat <<CONF

---
<!-- SKILL CONFIG — generated by install.sh, do not edit manually -->
<!-- agent: $AGENT | framework: $FRAMEWORK | styling: $STYLING | typescript: $USE_TS | storybook: $USE_SB -->

## Active Configuration

When running this skill, apply the following project-specific settings:

- **Framework:** $(echo "$FRAMEWORK" | tr '[:lower:]' '[:upper:]')
- **Styling:** $STYLING
- **TypeScript:** $USE_TS
- **Storybook:** $USE_SB

### Framework-specific overrides

$(case "$FRAMEWORK" in
  react|nextjs)
    echo "- Component pattern: \`React.forwardRef<El, Props>\`"
    echo "- Props: TypeScript interface + destructure in function signature"
    echo "- State: \`useState\` / \`useEffect\` / \`useRef\`"
    [ "$FRAMEWORK" = "nextjs" ] && echo '- Add `"use client"` directive to all interactive components'
    echo "- Storybook: \`@storybook/react\` or \`@storybook/nextjs\`"
    ;;
  vue)
    echo "- Component pattern: \`<script setup lang=\"ts\">\` Single File Component"
    echo "- Props: \`const props = defineProps<{ ... }>()\`"
    echo "- Emits: \`const emit = defineEmits<{ close: [] }>()\`"
    echo "- State: \`ref()\` / \`computed()\` / \`watch()\`"
    echo "- Storybook: \`@storybook/vue3\`"
    ;;
  svelte)
    echo "- Component pattern: \`.svelte\` Single File Component with Svelte 5 runes"
    echo "- Props: \`const { prop1, prop2 } = \$props<Props>()\`"
    echo "- State: \`let value = \$state(initialValue)\`"
    echo "- Derived: \`const derived = \$derived(expression)\`"
    echo "- Effects: \`\$effect(() => { ... })\`"
    echo "- Storybook: \`@storybook/svelte\`"
    ;;
  angular)
    echo "- Component pattern: \`@Component({ standalone: true, ... })\` decorator"
    echo "- Props: \`@Input() propName: Type\` / \`input<Type>()\` signal input"
    echo "- Emits: \`@Output() eventName = new EventEmitter<Type>()\`"
    echo "- State: \`signal()\` / \`computed()\` / \`effect()\`"
    echo "- Storybook: \`@storybook/angular\`"
    ;;
  solid)
    echo "- Component pattern: plain function component (no \`forwardRef\`)"
    echo "- Props: \`const [local, others] = splitProps(props, ['prop1', 'prop2'])\`"
    echo "- State: \`createSignal()\` / \`createEffect()\` / \`createMemo()\`"
    echo "- Storybook: \`@storybook/solid\`"
    ;;
  *)
    echo "- Framework-agnostic patterns apply. Adapt code examples to your stack."
    ;;
esac)

$(case "$STYLING" in
  tailwind)
    echo "- Use Tailwind utility classes for structure; inline styles for design token values"
    echo "- Use \`cn()\` (clsx + tailwind-merge) to compose class names"
    ;;
  css-modules)
    echo "- Import \`styles from './Component.module.css'\`"
    echo "- Inline styles for token values that cannot be in a static CSS file"
    ;;
  css-in-js)
    echo "- Use styled-components or emotion; reference tokens as JS variables"
    ;;
  plain-css)
    echo "- Use BEM naming for CSS classes; CSS custom properties for tokens"
    ;;
esac)

CONF
)

echo "$CONFIG_BLOCK" >> "$TMP"

# ── Step 6: write to agent-specific location ──────────────────────────────────
install_skill() {
  local dest="$1"
  local dir
  dir=$(dirname "$dest")
  mkdir -p "$dir"
  cp "$TMP" "$dest"
  success "Installed → $dest"
}

case "$AGENT" in
  claude-global)
    install_skill "$HOME/.claude/commands/$SKILL_NAME.md"
    info "Invoke with: /design-system  (in any Claude Code session)"
    ;;

  claude-project)
    install_skill ".claude/commands/$SKILL_NAME.md"
    info "Invoke with: /design-system  (in this project's Claude Code session)"
    info "Commit .claude/commands/ so teammates get the skill automatically"
    ;;

  cursor)
    # Cursor uses .mdc files with YAML frontmatter
    MDC_DEST=".cursor/rules/$SKILL_NAME.mdc"
    mkdir -p ".cursor/rules"
    printf -- "---\ndescription: Figma to Storybook design system workflow\nalwaysApply: false\n---\n\n" > "$MDC_DEST"
    cat "$TMP" >> "$MDC_DEST"
    success "Installed → $MDC_DEST"
    info "Reference with @design-system in any Cursor chat"
    info "Or set alwaysApply: true to inject into every prompt"
    ;;

  windsurf)
    install_skill ".windsurf/rules/$SKILL_NAME.md"
    info "Windsurf loads all files in .windsurf/rules/ automatically"
    ;;

  copilot)
    COPILOT_DEST=".github/copilot-instructions.md"
    mkdir -p ".github"
    if [ -f "$COPILOT_DEST" ]; then
      echo "" >> "$COPILOT_DEST"
      echo "---" >> "$COPILOT_DEST"
      cat "$TMP" >> "$COPILOT_DEST"
      success "Appended to existing $COPILOT_DEST"
    else
      cp "$TMP" "$COPILOT_DEST"
      success "Created $COPILOT_DEST"
    fi
    info "Copilot reads this file as context on every request in this repo"
    ;;

  continue)
    CONTINUE_DIR="$HOME/.continue"
    mkdir -p "$CONTINUE_DIR/rules"
    install_skill "$CONTINUE_DIR/rules/$SKILL_NAME.md"
    info "Add to ~/.continue/config.yaml:"
    info "  rules:"
    info "    - ~/.continue/rules/$SKILL_NAME.md"
    ;;

  aider)
    install_skill ".aider.conventions.md"
    info "Aider loads .aider.conventions.md automatically on every session"
    info "Or pass it explicitly: aider --read .aider.conventions.md"
    ;;

  antigravity)
    install_skill ".antigravity/skills/$SKILL_NAME.md"
    info "Invoke with: /design-system  (in any Antigravity session)"
    ;;

  other)
    install_skill ".ai-skills/$SKILL_NAME.md"
    info "Saved to .ai-skills/ — load it manually in your agent of choice"
    ;;
esac

rm -f "$TMP"

# ── Done ──────────────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}Installation complete.${RESET}"
echo ""
echo "  Agent:     ${AGENTS[$((AGENT_CHOICE-1))]}"
echo "  Framework: ${FRAMEWORKS[$((FW_CHOICE-1))]}"
echo "  Styling:   $STYLING"
echo "  TypeScript: $USE_TS"
echo "  Storybook:  $USE_SB"
echo ""
echo "The skill will adapt all code examples to your stack."
echo "Re-run install.sh at any time to update or change the configuration."
```

---

### Running the installer

**From the repo (local clone):**

```bash
git clone https://github.com/YOUR_ORG/YOUR_REPO.git
cd YOUR_REPO
bash install.sh
```

**One-line remote install:**

```bash
curl -fsSL https://raw.githubusercontent.com/YOUR_ORG/YOUR_REPO/main/install.sh | bash
```

> When piped through `bash`, interactive `read` prompts still work — the installer
> reads directly from `/dev/tty` if stdin is a pipe. If your shell blocks this, clone
> and run locally instead.

---

### What the installer does

```
1. Auto-detects which agents are installed on the machine
2. Presents a numbered menu — detected agents are marked [detected]
3. Asks for the UI framework
4. Asks three follow-up questions:
     - Styling approach (Tailwind / CSS Modules / CSS-in-JS / plain CSS)
     - TypeScript? (Y/n)
     - Storybook? (Y/n)
5. Downloads the latest skill file from the repo (or uses the local copy)
6. Appends a <!-- SKILL CONFIG --> block with all answers
7. Writes the file to the agent-specific directory in the correct format
8. Prints the invocation command for that agent
```

The config block at the bottom of the installed file is read by the AI agent when the
skill is invoked. It overrides the generic examples with framework-specific patterns —
so a Vue 3 team sees `<script setup>` and `defineProps`, not `React.forwardRef`.

---

### npm package variant

To ship the installer as an npm package so teams can install without cloning:

`package.json`:

```json
{
  "name": "@your-org/design-system-skill",
  "version": "1.0.0",
  "bin": { "ds-install": "./install.sh" },
  "scripts": { "postinstall": "bash install.sh" }
}
```

Install and run:

```bash
npm install -g @your-org/design-system-skill
# postinstall runs install.sh automatically

# Or invoke the binary directly after install:
ds-install
```

---

### Git submodule + auto-install on clone

For teams that want every contributor to get the skill when they clone the project:

```bash
# Add as submodule
git submodule add https://github.com/YOUR_ORG/YOUR_REPO.git .ai-skills/design-system

# Create a project setup script
cat > scripts/setup-skills.sh <<'EOF'
#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/../.ai-skills/design-system"
bash install.sh
EOF
chmod +x scripts/setup-skills.sh
```

Add to your project's `README.md` and `CONTRIBUTING.md`:

```bash
# After cloning
git submodule update --init
bash scripts/setup-skills.sh
```

---

### Updating

| Method | Command |
|---|---|
| Re-run installer | `bash install.sh` — re-asks questions, overwrites previous install |
| npm global | `npm install -g @your-org/design-system-skill@latest` |
| git submodule | `cd .ai-skills/design-system && git pull` then `bash install.sh` |
| curl | `curl -fsSL <raw-url>/install.sh \| bash` |

---

### Verifying installation

After install, confirm the file exists at the expected path for your agent:

```bash
# Claude Code (global)
ls ~/.claude/commands/design-system.md

# Cursor
ls .cursor/rules/design-system.mdc

# Windsurf
ls .windsurf/rules/design-system.md

# GitHub Copilot
ls .github/copilot-instructions.md

# Aider
ls .aider.conventions.md
```

Then open your agent and invoke the skill. For agents with slash commands, type
`/design-system`. For always-on agents (Copilot, Windsurf), the skill is active
immediately — ask it to implement a Figma component and it will follow the workflow
automatically.

---

*This document reflects patterns discovered in production design system development.
Treat it as a living guide — update it whenever a new pattern is established or an
existing rule is revised.*
