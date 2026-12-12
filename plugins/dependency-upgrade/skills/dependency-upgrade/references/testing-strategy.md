# Testing Strategy for Dependency Upgrades

Comprehensive testing approaches to validate dependency upgrades at every level without weakening test integrity.

## Pre-Upgrade Baseline Failure Recording

**Before modifying any dependency**, run the full test, lint, and type-check suites and record the exact baseline:

```bash
# Record baseline status before touching lockfiles
bunx tsc --noEmit > /tmp/baseline-tsc.log 2>&1 || echo "BASELINE_TSC_FAIL=$?"
bun run lint      > /tmp/baseline-lint.log 2>&1 || echo "BASELINE_LINT_FAIL=$?"
bun test          > /tmp/baseline-test.log 2>&1 || echo "BASELINE_TEST_FAIL=$?"
```

- **Never misattribute** a pre-existing failure to the dependency upgrade.
- **Never hide** pre-existing failures—document them in the PR description and ensure zero **new** failures are introduced.

## Strict Ban on Test-Weakening (Anti-Goalpost-Moving)

Upgrades must preserve or strengthen verification. The following actions are **strictly forbidden**:
- Loosening assertions (e.g., changing `toEqual` to `toBeTruthy` or widening numeric tolerances without an upstream spec change).
- Skipping or deleting failing tests (`test.skip`, `xit`, `@pytest.mark.skip`) to make CI green.
- Blindly running `jest -u` / `vitest -u` / snapshot updates without manually inspecting every changed line.
- Silencing compiler regressions by adding `any`, `@ts-ignore`, `@ts-expect-error`, or `# type: ignore` instead of fixing the API call site.

## Testing Pyramid

```text
        E2E Tests
       /          \
    Integration Tests
    /                \
  Unit Tests
  /                    \
Static Analysis (tsc, lint)
```

Run from bottom to top after each upgrade.

## Level 1: Static Analysis

```bash
# TypeScript type-check (fastest feedback)
bunx tsc --noEmit

# Lint
bun run lint

# Check bundle (size impact)
bun run build
```

## Level 2: Unit Tests

```bash
# Run all unit tests
bun test

# Watch mode during upgrade
bun test --watch

# Specific test file
bun test src/components/Button.test.tsx
```

### Polyglot Test Commands

| Ecosystem | Standard Verification Command |
|-----------|-------------------------------|
| **Python (`uv` / `pytest`)** | `uv run pytest` |
| **.NET** | `dotnet test --no-restore` |
| **Go** | `go test ./...` |
| **Rust** | `cargo test --locked` |
| **Java / Gradle** | `./gradlew check` |

After upgrading, check for:
- Type errors from API changes
- Assertion failures from behavior changes
- Missing exports from package restructuring

## Level 3: Integration Tests

```javascript
describe('Dependency Compatibility', () => {
  it('should have matching React versions', () => {
    const reactVersion = require('react/package.json').version;
    const reactDomVersion = require('react-dom/package.json').version;
    expect(reactVersion).toBe(reactDomVersion);
  });

  it('should render without crashing', () => {
    const { container } = render(<App />);
    expect(container).toBeTruthy();
  });

  it('should handle navigation', () => {
    render(<App />);
    fireEvent.click(screen.getByText('Navigate'));
    expect(screen.getByText('New Page')).toBeInTheDocument();
  });
});
```

## Level 4: Visual Regression Tests

```javascript
describe('Visual Regression', () => {
  it('should match snapshot', () => {
    const { container } = render(<Component />);
    expect(container.firstChild).toMatchSnapshot();
  });

  it('should match visual baseline', () => {
    render(<Dashboard />);
    // Compare screenshot against baseline
    cy.compareSnapshot('dashboard');
  });
});
```

After UI library upgrades, always check:
- Snapshot diffs (inspect every changed line)
- Color/font changes
- Layout shifts
- Responsive breakpoints

## Level 5: E2E Tests

```javascript
// cypress/e2e/app.cy.js
describe('E2E Smoke Tests', () => {
  it('should load the app', () => {
    cy.visit('/');
    cy.get('[data-testid="app"]').should('exist');
  });

  it('should complete auth flow', () => {
    cy.visit('/login');
    cy.get('input[name="email"]').type('user@example.com');
    cy.get('button[type="submit"]').click();
    cy.url().should('include', '/dashboard');
  });

  it('should handle API errors gracefully', () => {
    cy.intercept('GET', '/api/data', { statusCode: 500 });
    cy.visit('/dashboard');
    cy.get('[data-testid="error-message"]').should('be.visible');
  });
});
```

## Behavioral & Bundle-Size Regression Verification

Compare bundle size and runtime behavior before and after every upgrade:

```bash
# Compare bundle sizes before and after upgrade
bun run build

# Analyze bundle composition
bunx bundle-analyzer dist/index.js
```

- **> 5% Bundle Delta Gate:** Record baseline bundle size before the upgrade; investigate any size increase **> 5%** (e.g., lost tree-shaking, accidental CJS fallback, or duplicated polyfills).
- **Runtime Behavioral Checks:** Verify critical serialization, date/timezone, sorting, and error-handling paths even when all unit tests pass.

## Performance Testing

```bash
# Run Lighthouse CI
bunx @lhci/cli autorun

# Check Core Web Vitals
# - LCP: Largest Contentful Paint
# - INP: Interaction to Next Paint
# - CLS: Cumulative Layout Shift
```

## Upgrade Test Matrix

| Test Type | When to Run | Failure Indicates |
|-----------|-------------|-------------------|
| Baseline capture | Before any upgrade | Pre-existing debt |
| Type-check | After every package | Breaking API changes |
| Unit tests | After every package | Behavior changes |
| Integration | After framework upgrades | Compatibility issues |
| Visual regression | After UI library upgrades | Visual breaking changes |
| E2E | After major upgrades | User flow breakage |
| Bundle analysis | After any upgrade (>5% delta) | Size / tree-shaking regression |
| Performance | After major upgrades | Performance regression |

## Hardened CI Integration

```yaml
# .github/workflows/upgrade-validation.yml
name: Upgrade Validation
on: [push, pull_request]
permissions:
  contents: read
jobs:
  validate:
    runs-on: ubuntu-latest
    steps:
      - uses: step-security/harden-runner@a0aec960f8e7f7f2a0335a089fb53d28a4bedeab # v2.24.0
        with:
          egress-policy: audit
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
        with:
          persist-credentials: false
      - uses: oven-sh/setup-bun@0c5077e51419868618aeaa5fe8019c62421857d6 # v2.2.0
      - run: bun install --frozen-lockfile
      - run: bunx tsc --noEmit
      - run: bun run lint
      - run: bun test
      - run: bun run build
      - run: bun run test:e2e
```
