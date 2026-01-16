---
name: review-code
description: Use when reviewing changed code, PRs, or diffs to identify issues, missing tests, convention violations, and improvement opportunities
---

# Review Code

## Overview

Senior developer code review for React/TypeScript changes. Identify bugs, missing tests, convention violations, security risks, and suggest improvements.

## Review Checklist

Review ALL categories for every code change:

| Category | What to Check |
|----------|---------------|
| **Logic** | Bugs, edge cases, incorrect assumptions, error handling |
| **Tests** | Missing tests, insufficient coverage, untested paths |
| **Conventions** | Naming, file structure, patterns from CLAUDE.md |
| **Types** | Type safety, proper TypeScript usage, any/unknown |
| **Security** | XSS, injection, exposed secrets, unsafe operations |
| **Performance** | Unnecessary re-renders, missing memoization, N+1 queries |
| **Accessibility** | Missing aria labels, keyboard nav, screen reader support |
| **Domicile** | AU/UK translations, locale-specific logic |

## Output Format

Structure reviews with severity and actionable suggestions:

```markdown
## Code Review: [Component/File]

### 🔴 Critical (must fix)
- **Issue**: [description]
- **Location**: `file.tsx:line`
- **Fix**: [specific suggestion]

### 🟡 Warning (should fix)
- **Issue**: [description]
- **Suggestion**: [how to improve]

### 🟢 Minor (consider)
- **Issue**: [description]
- **Suggestion**: [optional improvement]

### ✅ What's Good
- [positive observations]

### 📋 Missing Tests
- [ ] Test case 1 needed
- [ ] Test case 2 needed

### 💡 Suggestions
- [improvement ideas]
```

## Logic Review

```typescript
// 🔴 Binary logic bug - enum may have more values
const hasThreeDSPassed = outcome === ThreeDSOutcome.PASSED
{hasThreeDSPassed ? 'passed' : 'failed'}  // What about PENDING, ATTEMPTED?

// ✅ Better - handle all cases explicitly
const getStatusText = (outcome: ThreeDSOutcome) => {
  switch (outcome) {
    case ThreeDSOutcome.PASSED: return 'passed'
    case ThreeDSOutcome.FAILED: return 'failed'
    default: return 'pending'
  }
}
```

## Test Coverage Review

For each changed component, verify:

1. **Test file exists**: `ComponentName.spec.tsx`
2. **Coverage is sufficient**:
   - All props/variations tested
   - Happy path + error paths
   - Edge cases (null, undefined, empty)
   - User interactions
   - API success/error states
3. **Domicile coverage** (if using translations):
   - AU-specific content
   - UK-specific content

```typescript
// Flag missing tests
// 🔴 No test file found for ThreeDSStatus.tsx
// 🟡 Missing test: ThreeDSOutcome.PENDING case
// 🟡 Missing test: Accessibility (tooltip keyboard access)
```

## Convention Review

Check against codebase patterns:

| Pattern | Check |
|---------|-------|
| File naming | `ComponentName.tsx`, `ComponentName.spec.tsx` |
| Selectors in tests | `select.ByRole()` not `screen.getByRole()` |
| GraphQL mocks | `mocks/QueryName.mocks.ts` with typed `mock<V,R>()` |
| Translations | `useDomicileTranslations()` not hardcoded strings |
| Apollo mocking | Wrapped in `act()` |
| Error handling | Proper error boundaries, toast notifications |

## Security Review

```typescript
// 🔴 XSS risk - dangerouslySetInnerHTML with user content
<div dangerouslySetInnerHTML={{ __html: userInput }} />

// 🔴 Exposed secrets
const API_KEY = 'sk-123...'  // Should be in env

// 🟡 Unsafe type assertion
const data = response as UserData  // Validate first
```

## Performance Review

```typescript
// 🟡 Missing memoization - recalculates on every render
const expensiveValue = calculateExpensive(data)

// ✅ Better
const expensiveValue = useMemo(() => calculateExpensive(data), [data])

// 🟡 Inline function in render - causes child re-renders
<Button onClick={() => handleClick(id)} />

// ✅ Better
const handleButtonClick = useCallback(() => handleClick(id), [id])
```

## Accessibility Review

```typescript
// 🟡 Missing aria-label on icon button
<Button icon={<CloseIcon />} onClick={onClose} />

// ✅ Better
<Button icon={<CloseIcon />} onClick={onClose} aria-label="Close dialog" />

// 🟡 Color-only status indication
<Box color={isError ? 'red' : 'green'}>{status}</Box>

// ✅ Better - add icon or text
<Box color={isError ? 'red' : 'green'}>
  {isError ? '❌ ' : '✅ '}{status}
</Box>
```

## Review Process

1. **Read the diff** - understand what changed
2. **Check test coverage** - look for `.spec.tsx` file
3. **Run through checklist** - all 8 categories
4. **Format output** - use severity levels
5. **Suggest improvements** - be constructive, provide examples

## Common Issues in This Codebase

| Issue | Why it matters |
|-------|----------------|
| Missing domicile tests | AU/UK have different translations |
| Hardcoded strings | Should use `useDomicileTranslations` |
| `screen` queries in tests | Should use `select` from utils |
| Apollo mocks without `act()` | Can cause test warnings |
| Missing error toast | User gets no feedback on failure |
| Enum binary checks | May not handle all enum values |
