# Research: Alarm Flow Refactoring

## Research Questions

### 1. Flutter Widget Extraction Best Practices
**Decision**: Extract widgets using composition over inheritance, with clear prop interfaces

**Rationale**:
- Flutter's widget system favors composition
- Stateless widgets for presentational components (TimePicker, DaySelector, OptionCard)
- StatefulWidget wrappers in feature code when state management needed
- Props passed explicitly to maintain testability and reusability

**Alternatives Considered**:
- InheritedWidget for shared state: Rejected - adds unnecessary complexity for simple UI components
- Provider/Riverpod at widget level: Rejected - keep shared widgets framework-agnostic for maximum reusability

### 2. Theme Adherence in Shared Widgets
**Decision**: All shared widgets MUST use `Theme.of(context)` for colors, fonts, and spacing

**Rationale**:
- Constitution v1.1.1 mandates strict theme adherence
- Shared widgets used across features must respect global theme
- No hardcoded values allowed (Colors.white, Colors.black, etc.)
- Custom theme extensions for app-specific design tokens

**Implementation**:
- TimePicker: Use `Theme.of(context).colorScheme.primary` for selected state
- DaySelector: Use `Theme.of(context).colorScheme.surface` for unselected state
- OptionCard: Use `Theme.of(context).textTheme` for typography

### 3. Refactoring Strategy: Big Bang vs Incremental
**Decision**: Incremental refactoring with feature flags (if needed) to preserve working functionality

**Rationale**:
- Minimizes risk of breaking existing alarm functionality
- Allows testing at each step
- Can revert individual changes if issues arise

**Approach**:
1. Extract shared widgets first (TimePicker, DaySelector, OptionCard)
2. Create alarm-specific section widgets
3. Refactor AlarmScreen to use new widgets
4. Remove old widget code after verification

**Alternatives Considered**:
- Big bang refactor: Rejected - too risky for production alarm feature
- Branch-based incremental: Rejected - all changes on same branch for atomic PR

### 4. Widget API Design Patterns
**Decision**: Use callback props for actions, value props for state, builder props for customization

**Rationale**:
- Follows Flutter convention (e.g., TextField, Switch patterns)
- Clear separation: parent manages state, child manages presentation
- Testable: can mock callbacks and verify interactions

**Shared Widget APIs**:
- **TimePicker**: `onTimeChanged(int hour, int minute, bool isAM)`, initial values via props
- **DaySelector**: `onDaysChanged(Set<int> days)`, `onDailyToggled(bool enabled)`, initial via props
- **OptionCard**: `onToggle(bool value)`, `onTap()`, icon/title/subtitle via props

### 5. Testing Strategy for Refactored Code
**Decision**: Write widget tests for shared components, maintain existing integration tests

**Rationale**:
- Shared widgets are pure presentation - widget tests sufficient
- Integration tests verify alarm flow still works end-to-end
- No new business logic added - no new unit tests needed

**Test Coverage**:
- TimePicker: Test hour/minute selection, AM/PM toggle, callback invocation
- DaySelector: Test daily checkbox, individual day selection, callback behavior
- OptionCard: Test switch toggle, tap behavior, theme usage
- AlarmScreen: Existing tests should pass after refactoring

**Tools**:
- `flutter test` for widget tests
- `flutter_test` package for test utilities
- Golden tests optional for visual regression

## Summary

Refactoring approach:
1. **Extract shared widgets** following Flutter composition patterns with strict theme adherence
2. **Incremental refactoring** to minimize risk
3. **Clear widget APIs** using callbacks for actions, props for state
4. **Widget-level testing** for shared components
5. **Preserve existing functionality** - all current alarm features work identically

No unknowns remain - ready for Phase 1 design.
