---
name: explain-code
description: Use when explaining what a feature, component, or hook does - including business logic, GraphQL calls, feature flags, and code flow
---

# Explain Code

## Overview

Explain features/components from a business logic perspective. Cover what it does, how data flows, what backend calls are made, and how feature flags affect behavior.

## When to Use

- "What does this component do?"
- "Explain the onboarding flow"
- "How does this feature work?"
- "What queries does this page call?"
- "What happens when user clicks submit?"

## Output Format

Structure explanations with these sections:

```markdown
## Feature: [Name]

### Purpose
[1-2 sentences: What business problem does this solve?]

### User Flow
1. User does X → `ComponentA.tsx:42`
2. System calls Y → `useHook.ts:15`
3. Backend updates Z → `Mutation.graphql:1`

### Business Logic
| Logic | Description | Location |
|-------|-------------|----------|
| Validation | Checks ABN format | `validators.ts:23` |
| Submission | Saves business details | `useSubmit.ts:45` |

### GraphQL Operations
| Operation | Type | Purpose | Location |
|-----------|------|---------|----------|
| `GetBusinessDetails` | Query | Fetch existing data | `GetBusinessDetails.graphql:1` |
| `SaveEntityDetails` | Mutation | Save to backend | `SaveEntityDetails.graphql:1` |

### Feature Flags
| Flag | When ON | When OFF | Location |
|------|---------|----------|----------|
| `UseNewOnboarding` | Shows new form | Shows legacy form | `Component.tsx:28` |

### Key Components
| Component | Responsibility | Location |
|-----------|---------------|----------|
| `ParentPage` | Orchestrates flow | `ParentPage.tsx:1` |
| `ChildForm` | Handles input | `ChildForm.tsx:1` |

### Data Updates
What gets saved to backend:
- `entityName` → Entity table
- `abn` → Business details
- `onboardingStatus` → Progress tracking
```

## Explanation Process

### 1. Start with Entry Point
Read the main component/page first to understand the high-level flow.

### 2. Trace User Actions
Follow what happens when user interacts:
- Button clicks → handlers → mutations
- Form inputs → validation → state updates
- Navigation → route changes → data fetching

### 3. Find GraphQL Operations
Search for `.graphql` files and `.generated.ts` files to find:
- Queries (data fetching)
- Mutations (data updates)
- What variables are passed
- What response is expected

### 4. Identify Feature Flags
Look for:
- `useFeatureFlag('FlagName')`
- `MockedFeatureFlagsProvider`
- Conditional rendering based on flags

### 5. Map Data Flow
Track how data moves:
- Props passed down
- Context/state updates
- Reactive variables (`rv*`)
- Backend responses

## Link Format

Always include clickable links in format `file.tsx:line`:

```markdown
- Validates ABN format → `validators.ts:23`
- Calls mutation on submit → `useSubmitForm.ts:45`
- Updates reactive variable → `rvEntityDetails.ts:12`
```

## Handling Specific Questions

When user asks specific questions, focus on that first:

**"Does this update the entity name?"**
```markdown
### Answer: Yes

The entity name is updated in:
1. `RegisteredBusinessForm.tsx:89` - Captures input
2. `useConfirmBusinessDetails.ts:34` - Calls mutation
3. `SaveEntityDetails.graphql:5` - Mutation includes `name` field

### Mutation Variables
```graphql
mutation SaveEntityDetails($input: EntityInput!) {
  saveEntityDetails(input: $input) {
    name  # ← Updated here
  }
}
```
```

**"What happens under FeatureFlag X?"**
```markdown
### Feature Flag: `UseNewOnboarding`

| Scenario | Behavior | Location |
|----------|----------|----------|
| Flag ON | Uses new `RegisteredBusinessForm` with ABN lookup | `YourBusinessPage.tsx:45` |
| Flag OFF | Uses legacy `LegacyBusinessForm` with manual entry | `YourBusinessPage.tsx:52` |

### Code Path (Flag ON)
1. Checks flag → `YourBusinessPage.tsx:28`
2. Renders new form → `RegisteredBusinessForm.tsx:1`
3. Calls new mutation → `ConfirmBusinessInitialDetails.graphql:1`

### Code Path (Flag OFF)
1. Checks flag → `YourBusinessPage.tsx:28`
2. Renders legacy form → `LegacyBusinessForm.tsx:1`
3. Calls old mutation → `SaveBusinessDetails.graphql:1`
```

## Depth Levels

Adjust detail based on request:

**Quick overview**: Purpose + main components + key operations
**Standard**: All sections, moderate detail
**Deep dive**: Trace every function call, show code snippets, explain edge cases

## Tips

- **Start broad, go deep on request** - Don't overwhelm with details initially
- **Always include file:line links** - Makes tracing easy
- **Show both flag states** - Don't assume which is active
- **Explain WHY, not just WHAT** - Business context matters
- **Use tables for comparisons** - Easier to scan than paragraphs
