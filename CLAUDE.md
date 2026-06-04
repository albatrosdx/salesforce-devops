# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Lint LWC and Aura JavaScript
npm run lint

# Run all LWC unit tests (Jest)
npm run test:unit

# Run tests in watch mode
npm run test:unit:watch

# Run a single test file
npx sfdx-lwc-jest path/to/component/__tests__/myComponent.test.js

# Run tests with coverage
npm run test:unit:coverage

# Format all source files
npm run prettier

# Check formatting without writing
npm run prettier:verify
```

### Salesforce CLI (sf / sfdx)

```bash
# Authorize an org
sf org login web --set-default

# Create a scratch org
sf org create scratch --definition-file config/project-scratch-def.json --set-default --duration-days 30

# Push local source to scratch org
sf project deploy start

# Pull changes from scratch org
sf project retrieve start

# Open the scratch org in a browser
sf org open

# Run Apex tests
sf apex run test --test-level RunLocalTests --result-format human

# Execute an anonymous Apex script
sf apex run --file scripts/apex/hello.apex

# Run a SOQL query
sf data query --query "$(cat scripts/soql/account.soql)"
```

## Architecture

This is a **Salesforce DX (SFDX) project** using the source-format layout. All Salesforce metadata lives under [force-app/main/default/](force-app/main/default/) — the single package directory declared in [sfdx-project.json](sfdx-project.json). The API version is **66.0**.

### Source types

| Folder | Content |
|---|---|
| `force-app/main/default/lwc/` | Lightning Web Components (JS + HTML + CSS + `__tests__/`) |
| `force-app/main/default/aura/` | Aura components (legacy) |
| `force-app/main/default/classes/` | Apex classes (`.cls` + `-meta.xml`) |
| `force-app/main/default/triggers/` | Apex triggers |
| `force-app/main/default/staticresources/` | Static resources |

### Testing

LWC unit tests use **@salesforce/sfdx-lwc-jest** (Jest). Test files live alongside components in a `__tests__/` subfolder and are excluded from Salesforce deploys via [.forceignore](.forceignore). Jest is configured in [jest.config.js](jest.config.js).

### Code quality

- **ESLint** ([eslint.config.js](eslint.config.js)) applies `@salesforce/eslint-config-lwc/recommended` to LWC files and `@salesforce/eslint-plugin-aura` recommended + locker rules to Aura files. Test files have `@lwc/lwc/no-unexpected-wire-adapter-usages` turned off.
- **Prettier** ([.prettierrc](.prettierrc)) formats all source types including Apex (`prettier-plugin-apex`) and XML metadata (`@prettier/plugin-xml`). LWC HTML uses the `lwc` parser; Aura/Visualforce markup uses `html`.
- **Husky** runs `lint-staged` on pre-commit: Prettier formats staged files, ESLint checks Aura/LWC JS, and Jest runs related LWC tests with `--bail`.

### Deployment

[manifest/package.xml](manifest/package.xml) covers ApexClass, ApexTrigger, AuraDefinitionBundle, LightningComponentBundle, ApexPage, ApexComponent, ApexTestSuite, and StaticResource — used for org-to-org or CI deployments with `sf project deploy start --manifest manifest/package.xml`.

Scratch org settings are defined in [config/project-scratch-def.json](config/project-scratch-def.json) (Developer edition, Lightning Experience enabled).
