---
name: refactor
description: Use when code has duplication, poor organization, or needs decomposition into smaller testable units
---

Refactor the specified code: #ARGUMENTS

## Before Writing Any Code

1. **Read and understand** - What problem does this code solve?
2. **Check for existing utilities** - Search `libs/common/` and domain libs before creating new abstractions
3. **Identify dependencies** - What other code relies on this?

## Refactoring Rules

### DO
- **Preserve functionality exactly** - No behavior changes
- **Make incremental changes** - Small, reviewable modifications
- **Scan for duplication first** - Consolidate before creating new
- **Run tests after each change** - `yarn test:changed`
- **Maintain type safety** - Keep or improve TypeScript definitions

### DON'T
- Create utilities for code used only once
- Abstract without clear reuse need (3+ usages)
- Break existing public APIs
- Create catch-all utility functions
- Lose business logic clarity

## Atomic Design Principles

- **Single Responsibility**: One function = one purpose
- **Pure functions**: Immutable, side-effect-free where possible
- **Clear interfaces**: Explicit TypeScript types for inputs/outputs
- **Small units**: If a function needs comments to explain sections, split it

## Validation Checklist

After refactoring:
- [ ] `yarn test:changed` passes
- [ ] `yarn type-check` passes
- [ ] No new utilities created for single-use code
- [ ] Business logic remains clear and traceable
- [ ] Related utilities are grouped together
