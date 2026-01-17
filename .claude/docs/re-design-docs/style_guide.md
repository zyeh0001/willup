# Supabase-like Style Guide (Flutter)

## Theme philosophy
Token-first styling with layered backgrounds:
- App background
- Surfaces (100/200/300)
- Overlay (menus/popovers)
- Controls (inputs/toggles)

This mirrors Supabase’s documented surface/overlay/control model.  [oai_citation:9‡supabase-design-system.vercel.app](https://supabase-design-system.vercel.app/design-system/docs/tailwind-classes)

## Color usage rules
- Default text: foreground
- Secondary text: foreground-muted
- Accent text (warning/destructive/brand): use sparingly  [oai_citation:10‡supabase-design-system.vercel.app](https://supabase-design-system.vercel.app/design-system/docs/color-usage)
- Separation: borders, not shadows

## Component defaults
Buttons:
- Primary = brand background
- Secondary = surface + border
- Link = brand link text

Inputs:
- Background = control
- Border = border-control
- Focus = border-strong + subtle brand ring

Cards:
- Background = surface100
- Border = border-muted

Dialogs/Popovers:
- Background = surface200 (or dialog token)
- Border = border-overlay
- Backdrop = overlay behavior  [oai_citation:11‡supabase-design-system.vercel.app](https://supabase-design-system.vercel.app/design-system/docs/color-usage)

## Spacing system
Use 4-based spacing: 4/8/12/16/24/32/48
- Screen padding: 16 mobile, 24 desktop
- Card padding: 16
- Row padding: 12–16
- Section spacing: 24–32

## Radius system
- sm: 6
- md: 8
- lg: 12
Use consistently across all components.