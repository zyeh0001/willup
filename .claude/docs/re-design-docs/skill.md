# Skill: Supabase-like UI for Flutter (Theme + Components)

## Goal
Transform an existing Flutter app UI to match the “Supabase look”:
- token-driven theming (light/dark + future themes)
- layered backgrounds/surfaces (depth without heavy shadows)
- restrained accent usage (brand green mainly for primary actions/links)
- consistent spacing/radius/typography scale

This skill outputs:
1) a Flutter `ThemeData` + tokens
2) updated core components (Button/Input/Card/Dialog/Table-like list rows)
3) a small “style audit report” of what changed and what’s left

## Source of truth (design principles)
Supabase’s documented approach:
- Use primitives/tokens for `background`, `foreground`, `border`, `brand`, `warning`, `destructive` and consume them everywhere (token → component).  [oai_citation:1‡supabase-design-system.vercel.app](https://supabase-design-system.vercel.app/design-system/docs/tailwind-classes)
- Layer backgrounds via “surfaces” and “overlays”:
  - main background
  - surface-100/200/300 for stacked depth
  - overlay for popovers/menus
  - control for inputs/radios/checkboxes  [oai_citation:2‡supabase-design-system.vercel.app](https://supabase-design-system.vercel.app/design-system/docs/tailwind-classes)
- Maintain multiple themes (Light / Dark / Deep Dark + System switching).  [oai_citation:3‡supabase-design-system.vercel.app](https://supabase-design-system.vercel.app/design-system/docs/theming)
- Prefer shorthand colors (contrast-checked defaults) and use accent text colors sparingly to avoid overload.  [oai_citation:4‡supabase-design-system.vercel.app](https://supabase-design-system.vercel.app/design-system/docs/color-usage)

## Non-goals
- Rebuilding the entire app navigation or IA.
- Pixel-perfect replication of supabase.com marketing pages unless you provide computed style export.

## Constraints (important)
- Keep it token-driven: no ad-hoc colors inside widgets.
- Keep contrast accessible: default text uses foreground; muted text is used for secondary metadata.
- Avoid heavy shadows; depth comes from surfaces and borders.
- Accent colors (brand/warning/destructive) are used intentionally, not everywhere.

---

## Token Model (Flutter)
Create a central token set (a single “source of truth”) and map to Flutter:
- Colors: background layers, borders, text variants, brand/warn/destructive
- Typography: a simple scale + semantic styles
- Spacing: 4-based system
- Radius: small/med/large used consistently
- Border widths: typically 1px
- Elevation: minimal; prefer borders + subtle overlay

### Background layering (must follow)
Map these conceptual layers to Flutter:
- `bg` (app background)
- `surface100` (cards/panels on same level as bg)
- `surface200` (menus/dropdowns)
- `surface300` (higher stacked surfaces)
- `overlay` (popovers/overlays)
- `control` (inputs/toggles)
This layering mirrors Supabase’s documented surface model.  [oai_citation:5‡supabase-design-system.vercel.app](https://supabase-design-system.vercel.app/design-system/docs/tailwind-classes)

---

## Typography (practical Flutter guidance)
Because Supabase’s public docs emphasize “shorthands” and token usage (rather than publishing a full numeric scale on that page), implement a clean, Supabase-like scale:

Recommended base:
- Font family: `Inter` (fallback to system if unavailable)
- Base size: 14
- Titles: 20/24/32 (depending on screen)
- Small labels/meta: 12
- Line height: ~1.2–1.5 depending on size
- Weight: 400/500/600 (avoid lots of 700+)

Semantics:
- `titleLarge` (page header)
- `titleMedium` (section header)
- `body` (default)
- `bodyMuted` (secondary)
- `label` (inputs/buttons)
- `codeInline` (monospace chip style)

(If you later provide a DevTools export from supabase.com, replace these numbers with measured values.)

---

## Spacing + Layout (practical Flutter guidance)
Adopt a consistent spacing system (4-based):
- 4, 8, 12, 16, 24, 32, 48
Rules:
- Most component padding: 12–16
- Card padding: 16
- Dense lists/rows: 12 vertical
- Section gaps: 24–32
- Large page padding: 24 desktop / 16 mobile

---

## Radius + Borders (practical Flutter guidance)
Supabase-style tends to be:
- modest rounding
- borders for separation
Recommended:
- radiusSm: 6
- radiusMd: 8
- radiusLg: 12
- border: 1px using `border` token
- focus ring: 2px brand (subtle alpha)

---

## Component recipes (must implement)
Implement or refactor these first (highest ROI):
1) Buttons
   - Primary: brand bg + high-contrast text
   - Secondary: surface bg + border
   - Tertiary/link: text brand link style (use brand carefully)
2) Inputs
   - control bg + border-control
   - focus state uses border-strong / brand ring concept
3) Cards/Panels
   - surface100 + border-muted
4) Dialog/Popover
   - dialog uses background or surface200 + border-overlay
   - overlay backdrop uses overlay token concept  [oai_citation:6‡supabase-design-system.vercel.app](https://supabase-design-system.vercel.app/design-system/docs/color-usage)
5) Table-like lists
   - row bg (bg-200 equivalent concept) + border-secondary separators  [oai_citation:7‡supabase-design-system.vercel.app](https://supabase-design-system.vercel.app/design-system/docs/color-usage)

---

## Migration procedure (Claude Code steps)
1) Inventory current UI
   - list screens + shared widgets
   - identify “style hotspots” (hard-coded colors/paddings)
2) Create tokens + theme
   - add `supabase_tokens.dart`
   - add `supabase_theme.dart` ThemeData builder
3) Replace primitives
   - replace direct `Colors.*` usage with tokens
   - replace raw paddings/radii with constants
4) Upgrade shared components
   - Button, Input, Card, Dialog, ListRow
5) Screen pass
   - migrate screen-by-screen
   - remove local overrides unless justified
6) QA checklist
   - light/dark theme parity
   - contrast + tap targets
   - spacing consistency

---

## Output format (what to commit)
- `lib/theme/supabase_tokens.dart`
- `lib/theme/supabase_theme.dart`
- `lib/ui/components/...` (updated shared components)
- `docs/supabase_style_guide.md` (short, for humans)
- A short markdown report: `docs/ui_migration_report.md`

---

## “Do / Don’t” rules (keep the vibe)
DO:
- Use surfaces to create depth, not shadows
- Use muted text for secondary info
- Use borders to define structure
- Keep layouts airy but not wasteful

DON’T:
- Use brand green everywhere (only for primary actions/links)  [oai_citation:8‡supabase-design-system.vercel.app](https://supabase-design-system.vercel.app/design-system/docs/color-usage)
- Add random radii and paddings
- Mix multiple shadow styles
- Hardcode colors in widgets

---

## If you want pixel-perfect supabase.com matching
Ask the user for one of:
- DevTools “Computed” export for key elements (H1, body, button, card, input)
- or a saved HTML + CSS bundle from supabase.com home page

But do not block the migration on this.