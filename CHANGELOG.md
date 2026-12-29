# Changelog

All notable changes to the Playwright Scaffold are documented here. Entries are listed in reverse chronological order (newest first).

---

## v3.0.3 -- Rule Scope Qualifiers, Stricter Selector and Contract Rules -- 2026-11-13

Ported from the open-source scaffold; every item below applies to this repo too.

### Rules layer

- **Test Isolation is a MUST** (was SHOULD): the Constitution now has 15 MUST, 4 SHOULD and 17 WON'T rules. The `pr-reviewer` checklist gains a row for it (31 rows).
- **CSS class and id selectors are banned**, not a last resort: when no semantic locator fits, the agent asks for a test id and uses `getByTestId`.
- **No documented API contract: the agent asks first.** Live capture starts only once the human confirms no document exists, and stays flagged; the `ai-native-workflow` conversation contract says the same.
- **An unreachable app stops the work** on a UI message enum; the `// FIXME: unverified` placeholder is gone.
- **Scope qualifiers restored on four Constitution rows**: Imports (spec files), No Manual Instantiation (test files), No Hardcoded Test Content (test-created content) and JSDoc on Actions (page objects). No Magic Numbers names `playwright.config.ts` as a home for constants.
- `ci-replay` no longer suggests `console.log`, which `npm run lint` rejects; the `helpers` example carries the JSDoc its own rule requires.
- `scan-constitution.sh` row 12 messages name `process.env`, matching the checklist row.

### Docs

- The README API example is the real `tests/app/api/login.spec.ts` test (enum endpoint, env credentials) instead of a hardcoded path, and the selector sections match the CSS rule.

---

## v3.0.2 -- Windows Fixes, Smaller Gate Fixes -- 2026-11-03

Found by a review of the open-source port; every item below applied to this repo too.

### Windows

- **`playwright-cli` exploration now arms the explore gate.** `scripts/playwright-cli.cmd` started the CLI's own `.cmd` without `call`, and a batch file that starts another one that way never returns, so `.playwright-cli/.last-explored` was never touched and the hook blocked every new page object. The wrapper now runs the CLI's JavaScript entry with `node` (`call` would expand `%` in the arguments a second time, breaking a `%20` in a URL).
- **The hooks run without `python3`.** Windows usually has `python` or `py`, and its `python3` is often the Microsoft Store stub, so `python3 ... || exit 2` blocked every write. `.claude/settings.json` runs each Python hook through the new `.claude/scripts/run-python.sh`, which takes the first working `python3`, `python` or `py` on `PATH` (a candidate under `WindowsApps` is probed first: the Store stub there is skipped, a Python installed from the Store is used) and still fails closed, with a message, when there is none. The pre-commit scan uses it too. No measurable cost per call (47 vs 48 ms).
- **Line endings.** `.gitattributes` keeps every text file LF (batch files CRLF), so a checkout with `core.autocrlf=true` no longer turns `AGENTS.md` and the skills into CRLF and fails the gates.

### Gates and scan

- **`--scan` from a subfolder.** A relative path given to `enforce_constitution.py --scan` is now relative to the current folder, as a shell path is; from `tests/` the path-scoped rules saw `app/x.spec.ts` instead of `tests/app/x.spec.ts` and stayed silent.
- **The hooks canary runs each blocking hook through its exact `settings.json` command** (payload on stdin, as Claude Code sends it). The other probes call the scripts directly, so a wrapper or launcher that lost stdin, which lets every write through, passed them all; this happened during this release and is now caught by `check:skills` and CI.
- The pre-commit scan passes file names NUL-separated: a staged name with a space was split and its violations missed.
- `stamp-version.sh` keeps the file mode of `package.json` and the lock (it left them at 0600).
- `check-skill-crossrefs.sh` falls back to `find` when `git ls-files` returns nothing (a fresh `git init`).
- `check-skill-references-drift.sh` no longer reads a sentence-ending period as part of a `references/` link.

### Docs

- README: the Browser Projects table and the setup troubleshooting name `setup-api` and `setup-ui`; `playwright-cli` is credited to Microsoft's `@playwright/cli`; `lint.yml` runs on pushes to `main` and on every PR; `run-python.sh` is in the project tree.

### Updating from 3.0.1

- Copy `.claude/scripts/run-python.sh`, `.claude/scripts/enforce_constitution.py`, `.claude/settings.json`, `.gitattributes`, `.husky/pre-commit`, `scripts/playwright-cli.cmd`, `scripts/stamp-version.sh`, `scripts/check-skill-crossrefs.sh`, `scripts/check-skill-references-drift.sh` and `scripts/check-hooks-canary.sh`.
- After the new `.gitattributes`, run `git add --renormalize .` once and commit what it reports (nothing, on a macOS or Linux checkout).

---

## v3.0.1 -- Browser Install Path, Test-Runner Check in CI -- 2026-11-03

### Fixes

- **`npm run playwright-cli:install-browsers` installs where `playwright-cli` looks.** On a local machine the Node installer put Chromium in Playwright's default browser folder, while `scripts/playwright-cli.sh` and `.cmd` always read `PLAYWRIGHT_CLI_BROWSERS_PATH` (default `~/.cache/playwright-cli-browsers`), so the first exploration failed with "Browser chromium not installed". `scripts/install-playwright-cli-browsers.js` now uses the wrappers' cache on every machine, like the bash installer and the Dev Container already did, and skips the download when that cache already holds the CLI's Playwright version.
- **CI checks the test runner.** `lint.yml` fails when `node_modules/playwright` is not the `@playwright/test` version (the hoisted `@playwright/cli` alpha that the 3.0.0 `playwright` pin guards against) and when `npx playwright test --list` collects no tests. It needs no browser and no env file. A Dependabot bump of `@playwright/test` without `playwright` now fails here instead of on a developer's machine.

### Updating from 3.0.0

- Copy `scripts/install-playwright-cli-browsers.js` and `.github/workflows/lint.yml`, then run `npm run playwright-cli:install-browsers` once. A Chromium that 3.0.0 put in Playwright's default folder can stay; `npx playwright install` uses that folder for the test runner anyway.

---

## v3.0.0 -- One Orchestrator, One Skill Tree, Enforcement Proven Everywhere, Dependencies Refreshed -- 2026-11-01

**Branch:** `refactor/skills-and-harness`

### Rules layer (BREAKING: the project layout changes)

- **`AGENTS.md` is the orchestrator for every harness.** 93 lines / 795 words: the Constitution as 36 one-line rules (14 MUST, 5 SHOULD, 17 WON'T, same row keys as before so every hook and ESLint message still cites them), the workflow (proceed, verify, commit), a Skills Index of 17 names with one read-when line each, and the done checklist. Codex, Cursor and GitHub Copilot read it natively. `scripts/check-agents-md.sh` (`npm run check:agents-md`) caps it at 100 lines / 800 words, forbids a bare `@` outside a code span (Claude Code would import it), and keeps the index equal to the skill directories.
- **`CLAUDE.md` imports `AGENTS.md`** (`@AGENTS.md` on line 1) and keeps only the Claude Code notes: the canonical tree, the hooks, the protected paths, the exploration marker, the status line. 17 lines / 216 words, capped at 30 / 250 by the same gate. The always-loaded pair went from about 2,800 tokens to about 1,300.
- **One canonical skill tree, one generated copy.** `.claude/skills/` is edited; `.agents/skills/` is generated byte-for-byte by `scripts/sync-skills.sh` (`npm run skills:sync`, rsync with a tar fallback) and gated by `scripts/check-skills-sync.sh` (`npm run check:skills-sync`). Codex, Cursor and Copilot load skills from `.agents/skills/`.
- **Removed:** `.cursor/skills/`, `.cursor/rules/rules.mdc`, `.github/instructions/`, `.github/skills/`, `.github/copilot-instructions.md` (22,000 lines of hand-mirrored copies), with their generators and gates `sync-skills-mirror.sh`, `sync-github-instructions.sh`, `check-mirror-parity.sh`, `check-handmaintained-drift.sh` and the npm scripts `skills:sync-mirror`, `skills:sync-github`, `check:skills-mirror`, `check:skills-github`, `check:skills-handmaintained`. The Copilot prompt `.github/prompts/pr-reviewer.prompt.md` stays and now names `AGENTS.md` and `.agents/skills/`; its git-flow anchors are checked by `check-agents-md.sh`.
- **All 15 scaffold skills rewritten to one authoring standard:** `SKILL.md` at most 100 lines / 600 words, three sections (Critical: the rules; Procedure: the steps; References: the long material), harness-neutral wording (no hook or `.claude/` talk in a shared skill), `{area}` resolved with `ls`, one rule with one home. Long material moved to `references/`; 27 stale reference files deleted. The vendored `playwright-cli` and `skill-creator` skills are untouched and hash-locked as whole directories (`skills-lock.json` now covers their references and scripts, and `npm run skills:verify` is part of `npm run check:skills`). `scripts/check-skill-shape.sh` (`npm run check:skills-shape`) enforces the standard's caps and shape (100 lines / 600 words, a 50-word description, a 25-line Critical block, at most 8 steps, 150-line references, harness-neutral wording).
- `AI-WORKFLOWS.md` cites `AGENTS.md` and the generated tree; its 64 skill-step cites were kept in range through the rewrite, and `check-heading-pointers.sh` now resolves every `` `skill` step N `` pointer against that skill's Procedure. `check-skill-crossrefs.sh` also checks single-word skill names in a skill context ("see `enums`"), walks the scaffold references, `CLAUDE.md` and the Copilot prompt, and resolves a path-shaped token by exact name only. `check-skills-sync.sh` compares file types and modes and refuses symlinks in the generated tree.

### Enforcement

- **Five new mechanical rules.** In both layers: `no-unknown-tag` (a tag outside `@smoke`, `@sanity`, `@regression`, `@e2e`, `@api`, `@destructive` on a test-level call), `no-missing-tag` (a `*.spec.ts` test with no tag at all; setup projects are exempt), `no-jsdoc-on-locators` (a JSDoc block before a `Locator` getter in `pages/**`), `no-hardcoded-test-content` (a string literal in `toHaveText`, `toContainText`, `toHaveValue`, `toHaveTitle` or `getByText()` in a spec). In the hook and the scan: `no-eslint-disable-scaffold` (an inline `eslint-disable` naming a `scaffold/*` rule, or a blanket one). `no-hard-wait` also rejects the `timers/promises` sleep. The hook carries 18 rules, the ESLint plugin 15 `scaffold/*` rules.
- **The hook judges what a call produces.** An `Edit` or `MultiEdit` is applied to the file in memory and only what it adds is judged (a fragment that completes a violation is caught; a pre-existing violation elsewhere does not block an unrelated edit); a `Write` is judged whole. Comments are blanked before matching, so a `//` note naming `waitForTimeout` or `z.object` no longer blocks. `[protected-path]` also covers `.claude/settings.local.json` (it can disable every hook) and normalizes the path (`./`, `..`, symlinks, letter case). The Bash guard covers every `.ts` under `pages/` and `tests/`, interpreter heredocs, `ln`, `tar -x`, `unzip`, the bare `.claude/scripts` directory and `settings.local.json`.
- **`lint-fixtures/forbidden/`**: one violation per rule shape, 19 files, listed in `manifest.tsv` with the path each is planted at, the ESLint rule and the hook rule. `scripts/check-enforcement.sh` (`npm run check:enforcement`) plants them, lints once and proves ESLint reports exactly the expected rule, the hook blocks the same write with the same id, and the hook's `--scan` mode (the `pr-reviewer` scan) agrees. It replaces `check-eslint-rules-canary.sh` / `npm run check:eslint-rules`.
- **`scripts/check-static-data.sh`** (`npm run check:static-data`): `test-data/static/` holds `.ts` only, tracked or not.
- `scripts/check-hook-eslint-parity.sh` now reads the fixture manifest: every hook rule and every plugin rule needs a fixture, and every `scaffold/*` rule in `eslint.config.mts` must be at `error` (a `warn` downgrade is drift). `scripts/check-rules-drift.sh` maps the five new hook ids to their Constitution rows.
- The hook keeps its regexes on measured grounds: ESLint with typed linting costs 1.3 s per file, the hook 0.06 s per call. `scripts/check-hooks-canary.sh` keeps the contract and regex-hardening probes and gained probes for the new rules.
- `NavigationComponent`: the two JSDoc blocks on locator getters became line comments (the new rule would otherwise flag them).

### Pre-commit and CI

- `.husky/pre-commit` runs lint-staged (`eslint --fix --max-warnings 0`, Prettier), the Constitution scan over the staged TypeScript (the hook's rules, so the regex-only rules gate every harness at commit time), then three path-triggered blocks over one staged list: the rule layer (eight skill gates when `AGENTS.md`, `CLAUDE.md`, `AI-WORKFLOWS.md`, a skill tree, the Copilot prompt, the manifest, `skills-lock.json` or a gate script is staged), the enforcement layer (`check:hooks`, `check:enforcement`, `check:static-data`, `check:hook-eslint-parity`, `check:skills-drift` when the hook, settings, ESLint plugin or config, fixtures, static data or a gate script is staged) and the version surfaces. Deleted and renamed files trigger their block too. A commit touching none of them pays for lint-staged alone; `set -e` makes a failing gate abort the commit under any runner.
- `npm run check:skills` is twelve gates; `skill-lint.yml` runs all of them, path-filtered to the rule layer, with `check-enforcement.sh` and the vendored-skill verify in the Node job. `lint.yml` runs the Constitution scan after ESLint over the changed TypeScript, and lints the whole project when the ESLint plugin, config, `tsconfig.json`, the lock or the hook changed.

### Harness verification

- Codex 0.166 verified with no Codex-specific folder: its own prompt dump carries the `AGENTS.md` body and all 17 skills from `.agents/skills/`; a local model through `codex exec --oss --local-provider ollama` listed the WON'T rules and the skills without opening a file. Notes for Codex users: no write-time hook (lint, pre-commit and CI gate it), the macOS workspace-write sandbox cannot launch Chromium (`--sandbox danger-full-access` for the exploration step), Ollama needs `OLLAMA_CONTEXT_LENGTH=131072`.
- The Explore-Before-Generate rule in `AGENTS.md` names who explores ("you explore ... before you write") after a weak model read it as a step for the human.

### Product fixes found by the skill behaviour checks

- `fix(auth)`: the API access token reaches every worker. `helpers/app/createStorageState.ts` writes `.auth/app/apiAccessToken.json` (`StorageStatePaths.API_ACCESS_TOKEN`) from the `setup-api` project; a worker-scoped auto fixture in `fixtures/api/api-request-fixture.ts` loads it; the `api` project depends on `setup-api`.
- `fix(config)`: the auth setup is two projects. `setup-api` (`tests/app/auth-api.setup.ts`) mints the token over HTTP; `setup-ui` (`tests/app/auth.setup.ts`) signs in through the browser for the storage state. The `api` project depends on `setup-api` only, so an API run never launches a browser and passes where the UI is unreachable (fresh environments, CI behind bot protection); `chromium` depends on both. The single `setup` project is gone.
- `fix(fixtures)`: `resetStorageState` also clears the app's web storage (navigates to `APP_URL`, clears `localStorage` and `sessionStorage`).
- `fix(config)`: the three config objects are typed as the type-safety rule requires (`!` on guaranteed `process.env` reads).
- `fix(schemas)`: `UnauthorizedResponseSchema` is the union of the login `{ error }` body and the `{ message }` body every token-protected route returns.
- `chore(lint)`: `playwright/prefer-lowercase-title` ignores `test.describe` titles, so `METHOD /path` describe titles are fine.

### Dependencies (every pin moved to the latest release, majors included)

- **Lint toolchain.** `eslint` 9.39 → 10.14, `@typescript-eslint/eslint-plugin` and `parser` 8.54 → 8.72, `eslint-plugin-playwright` 2.5 → 2.12, `eslint-plugin-prettier` 5.5.7, `eslint-config-prettier` 10.1.8, `jiti` 2.7. The local AST plugin (`eslint-rules/scaffold-plugin.mts`), the flat config and both enforcement canaries run unchanged on ESLint 10. `eslint-define-config` removed (unused; deprecated upstream).
- **Playwright.** `@playwright/test` 1.60 → 1.64.1 (run `npx playwright install` for the new browser builds), `@playwright/cli` 0.1.13 → 0.1.23. `playwright` 1.64.1 is now a direct dev dependency: `@playwright/cli` 0.1.23 depends on a `playwright` 1.65 alpha, and without the pin npm hoists that alpha over the test runner, so `npx playwright test` loads the wrong runner and finds no tests. Dependabot bumps `playwright` and `@playwright/test` together in the dev-dependencies group. After `npm install`, run `bash scripts/playwright-cli.sh install-browser chromium` once so the CLI finds its browser build.
- **Runtime libraries.** `@faker-js/faker` 9.9 → 10.6 (the factory's `internet.email`, `internet.password`, `number.int`, `string.alphanumeric` are unchanged), `zod` 4.3.6 → 4.6.7 (`zod/v4` imports unchanged; clears the memory-exhaustion advisory), `dotenv` 16.6 → 18.0 with `quiet: true` in `playwright.config.ts` (v17+ otherwise prints promotional banners on every run), `lint-staged` 16 → 17, `@types/node` 24 → 26.
- **`npm audit`:** 18 findings (4 high) → 12 moderate, all in the `minimatch` chain under ESLint with no upstream fix yet; 0 high, 0 critical.
- **GitHub Actions** `actions/checkout`, `actions/setup-node`, `actions/upload-artifact` pinned to v7 in every workflow.

### Vendored `playwright-cli` skill refreshed to 0.1.23

- `SKILL.md` and `references/` replaced with the copies bundled in `@playwright/cli` 0.1.23 (the tool itself now warns when the vendored skill does not match its version). 0.1.23 on top of 0.1.22: `mousewheel` scrolling notes, `tab-new --isolated-context`, the `--raw` output contract (keeps the result, errors and the snapshot), a per-domain `cookie-delete` example, `goto`-based tracing examples; the explore-marker list is unchanged. New in the docs: `find`, `drop`, `eval` attribute lookup, `requests` / `request` (replacing `network`), emulation commands, `screenshot --hires`, `run-code --filename`; three new references (`element-attributes.md`, `playwright-tests.md`, `pr-attachments.md`).
- The scaffold's local customization is re-applied on top (description, `allowed-tools: Bash(playwright-cli:*)`, the "This repo: read `references/scaffold-usage.md` first" pointer) and `skills-lock.json` re-locked with `npm run skills:update`. `references/scaffold-usage.md` is unchanged.
- **Explore-marker gate** (`scripts/playwright-cli.sh` / `.cmd`): `network` (gone in 0.1.22) replaced by `requests` and `request`; `find`, `highlight`, `generate-locator` and `drop` now count as exploration evidence. Emulation and state-bookkeeping commands still do not arm the gate.
- `check-skill-crossrefs.sh` allowlists `webmcp-list` (a CLI subcommand named in the upstream skill).

### Housekeeping

- **Version single-source covers the lock.** `stamp-version.sh` also stamps the two root `version` fields of `package-lock.json`; `check-version-drift.sh` asserts them as a fourth surface; the pre-commit hook and `skill-lint.yml` trigger on the lock. (The 2.5.0 lock had been left at 1.0.0, so every `npm install` dirtied the tree.)
- **Prettier in CI.** `lint.yml` runs `prettier --check .` after ESLint and `tsc`, on every push and PR (path filter dropped), so web-UI and Dependabot edits can no longer land unformatted.
- **Pruned-tree guard.** `check-rules-drift.sh`, `check-skill-crossrefs.sh`, `check-skill-shape.sh` and the other skill gates exit 0 with a SKIP only when neither `AGENTS.md` nor `.claude/` exists. A project pruned with `--no-claude` keeps `AGENTS.md` and `.agents/skills/`, so those gates run there and need the canonical tree; the open-source CLI redefines the flag accordingly.
- `.github/dependabot.yml` added (weekly npm with grouped dev dependencies, weekly GitHub Actions).
- `package.json` declares `engines.node >=22`; CI, `.nvmrc`, `scripts/setup.sh` and `npm run setup:check` are on Node 22 (Node 20 reached end of life in April 2026). The Dev Container pins Playwright 1.64.1 to match `@playwright/test`.
- `type-safety` skill: three `{ /* ... */ }` example bodies replaced with real code (Prettier 3.8 and 3.9 format them differently).
- `temp/` is gitignored (working folder for the refactor; nothing in it is part of the product).

### Updating an existing project

- Replace the dependency pins in `package.json` with the ones above, then `npm install` and `npx playwright install`.
- `playwright.config.ts`: `dotenv.config({ path: environmentPath, quiet: true })`.
- Copy over the refreshed vendored skill: `.claude/skills/playwright-cli/`, `skills-lock.json`, `scripts/playwright-cli.sh`, `scripts/playwright-cli.cmd`; and `scripts/stamp-version.sh`, `scripts/check-version-drift.sh`, `.github/workflows/lint.yml`, `.github/workflows/skill-evals.yml`, `.github/dependabot.yml`, `.devcontainer/Dockerfile`, `.devcontainer/devcontainer.json`, `.gitignore`, `.nvmrc`.
- Add `AGENTS.md`; replace `CLAUDE.md` with the importer (`@AGENTS.md` plus the Claude Code block); replace every skill under `.claude/skills/` except `playwright-cli/` and `skill-creator/`.
- Run `npm run skills:sync` to create `.agents/skills/`; add `.agents/README.md`.
- Delete `.cursor/`, `.github/instructions/`, `.github/skills/`, `.github/copilot-instructions.md`, `scripts/check-eslint-rules-canary.sh`, `scripts/check-handmaintained-drift.sh`, `scripts/check-mirror-parity.sh`, `scripts/sync-skills-mirror.sh`, `scripts/sync-github-instructions.sh`.
- Copy over: `scripts/check-agents-md.sh`, `scripts/check-skills-sync.sh`, `scripts/sync-skills.sh`, `scripts/check-skill-shape.sh`, `scripts/check-enforcement.sh`, `scripts/check-static-data.sh`, the updated `scripts/check-rules-drift.sh`, `check-skill-references-drift.sh`, `check-skill-crossrefs.sh`, `check-heading-pointers.sh`, `check-hooks-canary.sh`, `check-hook-eslint-parity.sh`, `sync-upstream-skills.sh`, `setup.sh`, `rules-manifest.txt`; `lint-fixtures/`; `eslint-rules/scaffold-plugin.mts`; `eslint.config.mts`; `tsconfig.json` (the `exclude` list); `.prettierignore`; `.husky/pre-commit`; `.github/workflows/skill-lint.yml`; `.github/prompts/pr-reviewer.prompt.md`; `.claude/scripts/enforce_constitution.py`, `guard_bash_writes.py`, `remind_refactor_values.py`; the `scripts`, `lint-staged` and `engines` blocks of `package.json`.
- Product code: `helpers/app/createStorageState.ts`, `fixtures/api/api-request-fixture.ts`, `fixtures/pom/page-object-fixture.ts`, `fixtures/api/schemas/util/errorResponseSchema.ts`, `config/`, `enums/app/app.ts`, `playwright.config.ts` (the `setup-api` / `setup-ui` projects and the `api` / `chromium` dependencies), `tests/app/auth.setup.ts`, the new `tests/app/auth-api.setup.ts`, `pages/components/navigation.component.ts`.
- Then `npm run check:skills` and `npm run lint`: existing locator getters with JSDoc, specs with inline assertion text and untagged tests will be reported by the new rules.

## v2.5.0 -- Enforcement Hardening: AST Rules, Generated Rule Trees, Drift Gates, Repaired Evals -- 2026-08-13

**Branch:** `feat/enforce-skill-quality`

### Licensing (BREAKING)

- **License changed from MIT to PolyForm Internal Use License 1.0.0.** From this version, the scaffold may be used and modified for the internal business operations of you and your company, but may **not** be redistributed, sublicensed, or transferred. Versions received under MIT keep their MIT rights; this change applies to v2.5.0 and later. `package.json` `license` is now `SEE LICENSE IN LICENSE`; the README badge and License section reflect the new terms.
- Third-party components vendored into the repo (`skill-creator` from anthropics/skills, the `playwright-cli` skill from `@playwright/cli`) remain under their own upstream licenses (Apache-2.0).

### Demo-App Alignment (live-verified against practicesoftwaretesting.com)

- **API endpoint paths fixed.** The demo API dropped its `/api` prefix; `ApiEndpoints` now uses `/users/login`, `/users/logout`, `/users/me`, `/users/register` (previous values returned 404).
- **Login response schema rebuilt from the OpenAPI contract.** `UserResponseSchema` is now the documented `TokenResponse` (`access_token`, `token_type`, `expires_in`); the old `{id, email, token}` shape never matched. Token consumer and user factory updated to match.
- **Error-response schemas rebuilt from live responses.** The spec documents error status codes but no body schemas (flagged via `FIXME`), so `errorResponseSchema.ts` now carries live-captured shapes: 401 `{error}`, 404 `{message}`, and a new 422 validation-map schema; the never-observed NestJS-style envelopes (and the unused `BadRequestResponseSchema`) are gone.
- **Client-side validation handled honestly.** `AppPage.login()` no longer waits for a login response the browser may never send (Angular blocks malformed submits client-side). `INVALID_LOGIN_ATTEMPTS` entries now declare `expectedErrors` kinds, and the functional spec asserts the real per-field messages ("Email is required", "Password is required", "Email format is invalid") alongside the server-side "Invalid email or password".
- **Login flow navigates like a user.** New `AppRoutes.LOGIN` enum + `AppPage.openLoginPage()`; storage-state setup and login specs no longer assume the home page hosts the login form. `testIdAttribute` set to `data-test` (the demo app's convention); `username` locator now targets the real `nav-menu` element; email/password labels tightened to the exact accessible names.
- **Dedicated `api` Playwright project.** API specs run request-context only — no browser `storageState` dependency, so they pass on fresh environments (CI) without the UI setup project; the `chromium` project ignores API specs and `test:api` uses `--project=api`.
- **`NavigationComponent` aligned to the real app.** Fabricated Dashboard/Settings/`user-menu-button`/Logout locators replaced with the live nav: Contact link, Categories button, Sign in link, `nav-menu` user dropdown, `nav-sign-out` item.
- **Fabricated `Messages` values removed.** Only live-verified UI messages remain; placeholder members (`LOGIN_SUCCESS`, `LOGIN_FAILED`, `LOGOUT_SUCCESS`, `SESSION_EXPIRED`, `REQUIRED_FIELD`) that did not match the demo app are gone, and the fake `appTitle` locator was replaced with the real login-page heading.

### Enforcement Layer (deterministic)

- **Fail-open holes closed.** All hook commands in `.claude/settings.json` are `$CLAUDE_PROJECT_DIR`-anchored and every hook script resolves the repo root itself — launching Claude Code from a subdirectory no longer silently disables enforcement or mis-relativizes paths. `scan-constitution.sh` now `cd`s to the git toplevel (kills a reproduced CWD false-pass) and anchors `--files` args to the caller's CWD.
- **Blocking hooks now fail CLOSED on crash.** `enforce_constitution.py` and `guard_bash_writes.py` previously caught only malformed-JSON payloads; any other exception (a bug in a rule regex, an `os` error) fell through to a bare traceback = exit 1, which `PreToolUse` treats as **non-blocking** — a silent fail-open. Both now wrap `main()` and exit 2 (block) on any unexpected crash, so a hook bug blocks the write instead of waving it through. Malformed payloads stay fail-open (hook-infra noise, not the agent's change). Two new canary probes force a crash and assert exit 2, so the guard itself can't rot.
- **AST enforcement layer (new).** Local ESLint plugin `eslint-rules/scaffold-plugin.mts` with 9 path-scoped Constitution rules (`no-loose-schema`, `no-manual-instantiation`, `no-xpath`, `no-hardcoded-goto-url`, `no-hardcoded-url-prop`, `no-playwright-test-import`, `no-tag-on-describe`, `no-functional-tag`, `static-data-literals-only`). AST matching survives formatting/aliasing that regexes miss and gates human commits (lint-staged + CI), not just agent writes. The PreToolUse hook remains the write-time backstop with hardened regexes (formatter-split `z.object`, spaced `waitForTimeout (`, parenthesized XPath) plus a new `no-hardcoded-goto-url` rule.
- **CI lint gate (new).** `.github/workflows/lint.yml` runs ESLint over every PR's changed TypeScript (three-dot diff vs the merge-base). Pre-commit lint-staged only fixes staged files and is bypassable with `git commit --no-verify`; `skill-lint.yml` is path-filtered to the rule trees and never fires on `pages/**`/`tests/**`/`fixtures/**`. This job is the un-bypassable backstop that makes the AST layer's "gates human commits (… CI)" claim true for product code.
- **Bash write-guard (new hook).** `guard_bash_writes.py` blocks shell writes (`>`/`>>`/`tee`/`cp`/`mv`/`sed -i`/…) into Constitution-enforced paths — the shell can no longer bypass the Write/Edit content gate. (Deliberately narrow: interpreter writes / variable-indirected paths are out of scope; the Write/Edit content hook is the real gate, this only stops the obvious shell bypass.)
- **Explore-marker gate made honest.** The `playwright-cli` wrappers (`.sh`/`.cmd`) record `.playwright-cli/.last-explored` only for page-interaction/observation commands — `--version`, `close`, and state bookkeeping no longer satisfy Explore-Before-Generate.
- **Two new PostToolUse reminders.** `remind_test_verification.py` injects the Test Verification MUST after any spec/setup edit; `remind_refactor_values.py` (P1 of the prior audit) covers enum/static-data edits.
- **Hook + ESLint canaries (new).** `check-hooks-canary.sh` (25 probes: known-bad payloads must block, clean payloads must pass, reminders must fire, Bash guard must block/allow correctly, and both blocking hooks must fail closed on a forced crash) and `check-eslint-rules-canary.sh` (plants one violation per path scope; all 9 rules must fire). Both now wired into `npm run check:skills` (the aggregate previously omitted the ESLint canary — local runs and CI now exercise the same set) — a dead enforcement layer fails the build instead of failing open.

### Rule-Tree Architecture (single-source)

- **`.github/instructions/` is now GENERATED** from `.claude/skills/` (`sync-github-instructions.sh`, with `--check` parity mode in CI) — per-skill `applyTo` frontmatter + canonical body with sanctioned path adaptations. Hand maintenance of that tree (which drifted repeatedly) is over; references stay canonical-only pointers.
- **`.cursor/rules/rules.mdc` is now GENERATED** from `CLAUDE.md` (`sync-skills-mirror.sh`), verified by `check-mirror-parity.sh`.
- **Bidirectional Constitution drift check.** `check-rules-drift.sh` now parses `CLAUDE.md` itself: all 36 MUST/SHOULD/WON'T row keys are asserted both directions, and every mechanical hook rule id must map to a living Constitution row (and vice versa). 19 → 82 checks (as shipped, after the later gate-coverage bullets below). Anchor manifest single-sourced into `scripts/rules-manifest.txt`.
- **Hand-maintained parity gate.** `check-handmaintained-drift.sh` (141 points as shipped) covers the remaining hand surface (`copilot-instructions.md`) plus belt-and-suspenders presence checks across the generated trees.
- **Heading-pointer drift check (new).** `check-heading-pointers.sh` — cross-skill `→ "Heading"` pointers must resolve to a real heading in the referenced file (this bug class shipped once; now gated).
- **Promotion threshold de-duplicated.** The helper-fixture "3+ test files" threshold now lives in exactly one canonical statement per tree (api-testing Phase 8); all 12 other restatements became pointers.

### Post-Audit Hardening (same branch, pre-merge audit findings)

- **`.playwright-cli/` re-gitignored (P0).** A P2-commit edit narrowed the ignore to `__pycache__/` only, making the whole exploration-session dir (auth storage state, cookies, snapshots, traces) committable while `scaffold-usage.md` still promised it was gitignored. Whole-dir ignore restored + a global `__pycache__/` ignore added.
- **Bash write-guard broadened.** Now also blocks `touch` (which defeated the explore gate via empty-file creation), interpreter one-liners (`python/node/... -c/-e`), `curl -o`/`wget -O`, `git checkout/restore` into enforced paths, and any shell write into the enforcement infrastructure itself (`.claude/scripts/`, `.claude/settings.json`, `.playwright-cli/`). cp/mv now checks the TARGET position only (no more false positive on `cp spec.ts /tmp/`), and patterns no longer span newlines. 14 block + 8 allow canary probes.
- **Enforcement infrastructure protected (`[protected-path]`).** The Write/Edit hook blocks agent writes to `.claude/scripts/**`, `.claude/settings.json`, and `.playwright-cli/**` — an agent can no longer rewrite its own gates or forge exploration evidence; the explore gate also now treats an empty existing file as creation.
- **Pre-main crashes fail closed.** `settings.json` wraps both blocking hooks with `|| exit 2` — a module-level syntax error or missing `python3` (exit 1/127, previously non-blocking) now blocks; the canary asserts the wrapper.
- **Shared blind spots closed in BOTH layers.** `z.looseObject()` / aliased zod imports / destructured builders / `.catchall()` (ESLint now tracks import aliases); Playwright's real `baseURL` option casing (+ case-insensitive `https?://`); the official `test.describe('t', { tag: ... })` options API; XPath axes without a leading `//` (`descendant::…`), `frameLocator`/`$`/`$$`, and `..` parent selectors; aliased/member-access page-object instantiation; namespace/default `@playwright/test` imports; computed-member `page['waitForTimeout']` and `new Promise(... setTimeout ...)` sleeps.
- **New rule `no-multiple-tags` in both layers** — the Constitution's "exactly one tag" MUST was previously unenforced (two tags in a title or a `tag: [...]` array now block/lint).
- **Hook↔ESLint parity gate (new).** `check-hook-eslint-parity.sh` (45 points, in `check:skills` + CI): every hook rule id maps to an ESLint rule (or a documented `-`), every plugin rule is enabled in `eslint.config.mts` and asserted by the ESLint canary, both directions. Rule-id extraction is now marker-based (`# hook-rule-id`, any id shape — no longer blind to non-`no-*` ids) with a tuple-count cross-check; hook/ESLint semantics aligned (`no-tags-on-describe` id, `import type` from `@playwright/test` allowed in both).
- **False positives fixed.** `@functional` substring no longer flags `@functional-tests.example.com`-style strings (both layers); `describeScenario(...)` no longer flags as a describe; prose comments mentioning `xpath=` no longer block (quote-context required).
- **Gate coverage extended.** skill-lint.yml path filters now include `rules-manifest.txt`, `sync-*.sh`, `playwright-cli.cmd`, `.github/prompts/**`, and `copilot-instructions.md`; `check-handmaintained-drift.sh` gates the Copilot pr-reviewer prompt (which had silently kept the pre-hardening git flow — now synced to the canonical skill); weak manifest anchors (`.ts`, `exactly one`, `JSDoc`, `Phase 1`) replaced with distinctive tokens and 8 previously-unanchored Constitution rows anchored (19 → 31 anchors); `skill-evals.yml` gets `pipefail` (a failing eval no longer reports green through `tee`); lint CI runs `--max-warnings 0` and lints the full push range; URL rules now also cover `helpers/**`, `enums/**`, `config/**`.
- **`playwright/no-skipped-test` off, deliberately** — it contradicted the Constitution-mandated `test.skip` + `// FIXME` protocol for documented-but-broken endpoints; unjustified skips stay a review-time finding.
- **Routing residue swept.** `common-tasks` body no longer opens with "codegen sub-router"; `ai-native-workflow`'s unmatched-intent fallback is ask-first; `AI-WORKFLOWS.md` confidence-threshold restatements replaced with pointers to the canonical Phase 4 section.
- **Two dual-layer coverage holes closed (re-audit).** (1) Hard waits: the hook's `setTimeout`-Promise arm forbade a newline between `new Promise` and `setTimeout`, so the idiomatic multi-line sleep slipped; it now matches across a bounded window. The ESLint side previously delegated to `eslint-plugin-playwright/no-wait-for-timeout` (which sees only `page.waitForTimeout`) — a new AST rule **`scaffold/no-hard-wait`** now also catches computed-member `waitForTimeout` and `new Promise(setTimeout)` sleeps on the commit/CI path. (2) `no-multiple-tags` now **sums** tags across the title AND the `{ tag: ... }` option in both layers — a split one-in-title-one-in-option (each single in isolation) previously passed both; the AST rule is also scoped to test-level calls, removing the false positive on any two-tag string literal. Parity 45 → 48 points; hooks canary +2 regression probes; ESLint canary 10 → 11 rules.

### Pre-Merge Review Fixes (same branch, full PR review pass)

- **Bash write-guard bypass routes closed.** cp/mv into an enforced DIRECTORY target (`cp /tmp/evil.page.ts pages/app/`) now blocks; the cp/mv verb is found past `sudo`/`command`/`env`/`xargs`/absolute-path prefixes instead of only at token 0; mv/cp of enforcement infrastructure in SOURCE position (`mv .claude/settings.json /tmp/`) blocks like `rm`; the spaced `>|` noclobber redirect is modeled.
- **Bash write-guard false positives killed.** `-c`/`-e` must be standalone tokens (no more blocking `node --experimental-vm-modules … tests/x.spec.ts`); `->`/`=>` arrows in commit messages no longer read as redirects; `rsync`/`git restore --staged` with an enforced path in read-only position no longer block.
- **Constitution hook regex gaps.** Bare-`//` XPath now caught on `click`/`fill`/`waitForSelector`/`frameLocator` etc., not just `locator(`; describe/multi-tag option windows survive nested braces; the value-import window no longer crosses statements in semicolon-less code; inline `import { type Foo }` allowed in static data.
- **ESLint plugin.** `no-loose-schema` also flags `.passthrough()`/`.loose()`/`.nonstrict()` and tracks variable aliases of `z`; tag pattern no longer matches emails/domains (`user@api.example.com`); `no-hard-wait` catches `window`/`globalThis.setTimeout` sleeps but no longer flags reject-only `Promise.race` watchdogs; `no-xpath` covers deprecated `page.click/fill/waitForSelector` selector strings; `static-data-literals-only` reports tagged templates; URL rules now scope `playwright.config.ts`.
- **Wrappers.** `playwright-cli.cmd` rewritten with `setlocal EnableDelayedExpansion` — parse-time `%`-expansion armed the explore marker for EVERY command on Windows; both wrappers now touch the marker only AFTER the CLI exits successfully, and the `.sh` pattern-match quotes the first argument (glob args no longer forge the marker).
- **Gates.** `skill-evals.yml` now fails on eval failures (run_eval.py always exits 0 — the JSON summary is parsed), uploads results on red runs (`always()`), pins the Claude CLI, and fails loud in the canonical repo when the secret is missing; `lint.yml` drops a `|| true` that silently passed on git errors and feeds eslint NUL-delimited paths (`git diff -z`, `--no-warn-ignored`); mirror-parity regenerates rules.mdc byte-exact (no `$()` newline stripping) and matches sync's exclusion set; parity/drift scripts no longer abort mute on empty marker extraction; the ESLint canary plant is self-contained (no phantom import); all three workflows declare `permissions: contents: read`; missing exec bits fixed.
- **Docs/skills.** pr-reviewer tsc detour uses a self-identifying stash (a bare `git stash` + `pop` could dump the user's Phase-1 stash onto the reviewed branch) and guards the empty-`$CHANGED` tsc filter; `no-multiple-tags` mapped to checklist row 25; `as any` scan pattern gets a word boundary; Copilot prompt's false "known pre-existing tsc errors" claim replaced with the canonical verify-on-base guidance; negative-testing.md defers three-tier ownership to data-strategy; selector-chain restatements carry the labelled-form-field carve-out; three-layer-model.md spacing regression fixed.

### Workflow / Skill Content

- **Routing reconciled.** `common-tasks` no longer claims artifact-building triggers (templates + verification checklist only); `ai-native-workflow` Phase 7 now genuinely points at the canonical post-codegen checklist; `CLAUDE.md` index row aligned across trees.
- **Eval suite repaired** (`ai-native-workflow`, 13 evals): answer-key leak removed, false-premise pair redesigned (premise-agnostic Direct-Mode grading), fictional repo state (nonexistent `docs/openapi.yml` + `front-office` area) replaced with inline OpenAPI fragments + the real `app` area, real spec paths.
- **Eval CI (new).** `.github/workflows/skill-evals.yml` — weekly + on-demand trigger-rate run of the `ai-native-workflow` eval set via `claude -p`; skips loudly (not silently green) when `ANTHROPIC_API_KEY` is absent.
- **pr-reviewer git flow hardened.** Base ref keeps the `origin/` prefix (stale-local-main merge-base drift), unpushed-commit guard before `switch -C`, detached-HEAD-safe restore, tsc base detour returns to the branch.
- **Factual fixes.** 401-null-body falsehood corrected against the real `UnauthorizedResponseSchema`; phantom `ItemNotFoundResponse` → `NotFoundResponse` (+ body validation + auth header); selectors' exploration section renamed to "Exploration-First Workflow" so all pointers resolve; bare `Schema.parse()` in fixture code explicitly sanctioned (api-testing + fixtures skills); false `Date.now()` parallel-safety comment corrected; `UTILITY_URL` JSDoc added.

---

## v2.4.0 -- New `pr-reviewer` Skill + Enforcement Hook Wired + Version Single-Source -- 2026-06-24

**Branch:** `feat/pr-review-new-skill`

### What Changed

Added a new **`pr-reviewer`** skill: reviews a Git branch as a pull request **against this repo's own contract** (the orchestrator Constitution + the routed `.claude/skills/`), not generic best practice. It is a review-only deliverable — fixing and committing are separate, opt-in phases the user must request after seeing the report.

### New Skill -- `pr-reviewer`

- **9-phase workflow.** Phases 1–7 always run (fetch & switch → **three-dot** merge-base diff → route changed paths to applicable skills → verify → review against rules → mandatory Constitution-checklist gate → tiered report + confidence). Phases 8–9 (implement fixes, commit) are gated on explicit user opt-in.
- **Three-dot diff is mandatory.** `master...HEAD` diffs against the merge-base so only the branch's own work is reviewed; two-dot (`master..HEAD`) is called out as a defect because it drags in the base branch's later commits and produces false findings against code the author never wrote.
- **Mechanical Constitution scan -- `scripts/scan-constitution.sh`.** Greps the changed files for the deterministically-detectable WON'T violations (`any`, `z.object(`, `waitForTimeout`, XPath, `@playwright/test` in specs, manual page-object `new`, `@functional`, tags on `describe`, `.json` under `test-data/static`, magic-number timeouts, hardcoded URLs) and lists every `Schema.parse()` call site for manual confirmation. Maps each check to a row in `references/constitution-checklist.md`.
- **Supporting files.** `references/constitution-checklist.md` (30-item mandatory gate derived from the Constitution), `assets/report-template.md` (tiered 🔴/🟠/🟡 + ✅ Good + verdict + confidence + open-questions), `assets/review-prompt.md` (ready-to-paste kick-off).
- **Contract-fidelity hard line.** Runtime API behaviour that disagrees with the documented OpenAPI/Swagger contract is a **bug to report** via `test.skip` + `// FIXME`, never a schema to loosen — any schema-loosening introduced to swallow a runtime surprise is itself flagged 🔴.
- **Env failures ≠ branch defects.** Specs that die for missing runtime tokens are reported verbatim as "could not run — missing env"; tokens are never invented/stubbed to force a green run.

### Cross-Repo / Cross-Platform Robustness

- **Base branch auto-resolved.** Phase 1 reads `origin/HEAD` (`main` or `master`) and only falls back to `master` — no hardcoded main-branch assumption in the workflow. Prose, index rows, checklist, and prompts say "the base branch (auto-resolved — main/master)".
- **Playwright project name discovered, not assumed.** Phase 4 greps `playwright.config.*` for the real project names instead of hardcoding `<area>-chromium`; the scheme varies per repo, with a graceful "run without `--project` and note it" fallback.
- **macOS-safe verification.** Replaced GNU-only `xargs -r` with an explicit `[ -n "$CHANGED" ] && … xargs` guard (BSD/macOS `xargs` has no `-r`).
- **Scan-script hardening.** `g()` helper now filters empty args before its no-files guard (the `"${ARR[@]:-}"` empty-string-arg trap); the `test.describe()` tag regex dropped hardcoded repo-area tags (`Front|Back|Wallet|Kyc`) and keeps only the six canonical Constitution tags.

### Mirrors & Index

- **Claude + Cursor parity.** Skill lives at `.claude/skills/pr-reviewer/` and `.cursor/skills/pr-reviewer/` (paths rewritten `.claude/` → `.cursor/` and `CLAUDE.md` → `.cursor/rules/rules.mdc` per the mirror convention). Indexed in both `CLAUDE.md` and `.cursor/rules/rules.mdc` skills tables.
- **Copilot.** Exposed as a `/pr-reviewer` prompt file at `.github/prompts/pr-reviewer.prompt.md` (Copilot has no on-demand `references/` loading, so a full `.github/instructions/` skill mirror was deferred).
- **README.** Added to the Skills Index and to the `.claude/` + `.cursor/` directory trees.

### Constitution Enforcement Hook -- Now Wired

The deterministic enforcement hook shipped dormant in v2.3 (the script existed but registration was left as "a separate step"). This release wires it.

- **New `.claude/settings.json`** (committed, shared) registers `.claude/scripts/enforce_constitution.py` as a Claude Code `PreToolUse` hook with matcher `Write|Edit|MultiEdit`. The hook is no longer dead code -- mechanical WON'T violations are now blocked before the file is written, not just discouraged in prose.
- **Verified** end-to-end against the hook contract (stdin JSON → exit 0 allow / exit 2 block): a `waitForTimeout` spec and a `z.object` schema are blocked with the rule message fed back to the agent; clean specs, non-target files (e.g. `README.md`), and malformed payloads all pass. The hook never blocks on its own infrastructure errors.
- `.claude/settings.local.json` is unchanged -- it keeps the personal status-line config; the enforcement hook lives in the shared `settings.json` so it applies to everyone who clones the repo.

### Version Single-Source

Replaced the silent drift between `package.json` (was stuck at `1.0.0`) and the CHANGELOG with one source of truth.

- **New `VERSION` file** -- the single source of truth for the product version.
- **New `scripts/stamp-version.sh`** -- writes `VERSION` into `package.json`'s `version` field via a precise line-replace (no JSON reflow diff). Optional `<x.y.z>` arg sets `VERSION` first; rejects non-semver input. Wired as `npm run version:stamp`.
- **New `scripts/check-version-drift.sh`** -- asserts `VERSION` == `package.json` version == the latest `## v<x.y.z>` CHANGELOG heading; exits non-zero on any mismatch. Wired as `npm run check:version`.
- **Fixed real drift:** `package.json` version corrected `1.0.0 → 2.4.0` (stamped from `VERSION`).
- **Gated in two places:** `.husky/pre-commit` runs `check:version` whenever `VERSION`, `package.json`, or `CHANGELOG.md` is staged; a new `version-lint` job in `.github/workflows/skill-lint.yml` runs it in CI (the workflow's path triggers now include the three version surfaces).

### Files Changed

New: `.claude/skills/pr-reviewer/` (SKILL.md + references/constitution-checklist.md + assets/report-template.md + assets/review-prompt.md + scripts/scan-constitution.sh), its `.cursor/skills/pr-reviewer/` mirror, and `.github/prompts/pr-reviewer.prompt.md`; plus `.claude/settings.json`, `VERSION`, `scripts/stamp-version.sh`, `scripts/check-version-drift.sh`. Edited: `CLAUDE.md`, `.cursor/rules/rules.mdc`, `README.md`, `CHANGELOG.md`, `package.json` (version `1.0.0 → 2.4.0`, `+version:stamp`, `+check:version`), `.husky/pre-commit` (version gate), `.github/workflows/skill-lint.yml` (`version-lint` job + version path triggers). **Verified:** scan script `bash -n` clean and runs from both `.claude` and `.cursor` paths; enforcement hook blocks/allows correctly across five payload cases; `stamp-version.sh` arg + bad-arg paths work; `check-version-drift.sh` reports OK when aligned and exit 1 on mismatch; `check:skills-drift` still green; `settings.json` is valid JSON; zero residual `.claude/` or `CLAUDE.md` refs in the cursor mirror.

---

## v2.3.0 -- Constitution Enforcement Layer + `@destructive` Narrowed to Shared/Global State -- 2026-06-15

**Branch:** `feat/skills-v2.3-minor-improvements`

### What Changed

The Constitution gained a **deterministic enforcement layer** so prompt-only rules now have a mechanical backstop, and the `@destructive` tag policy was **narrowed to shared/global state** with the cleanup obligation decoupled from the tag.

### Constitution Enforcement (deterministic layer)

- **PreToolUse hook -- `.claude/scripts/enforce_constitution.py`.** Blocks writes that violate mechanically-checkable WON'T rules: hard waits (`waitForTimeout`), `z.object` in schemas, XPath, `@playwright/test` imports in spec files, JSON static data, the `@functional` tag, and tags on `test.describe()`. Not yet wired -- registering it in `.claude/settings.json` is a separate step.
- **New crossref linter -- `scripts/check-skill-crossrefs.sh` + `.github/workflows/skill-lint.yml`.** Closes the lint gap (Skills Index ↔ disk sync, frontmatter validity, dangling skill-name refs) and gates **all three** drift linters in CI, fulfilling the linter promise in `three-layer-model.md`.
- **`skill-creator` routed.** Added to the `ai-native-workflow` routing matrix; it was indexed in `CLAUDE.md` but previously unreachable from the router.
- **Phase 4 confidence thresholds single-sourced.** The Critical block and `conversation-contract.md` now link to the canonical section instead of restating it (drift risk removed).

### `@destructive` Tag Narrowed to Shared/Global State

- **Tag reserved for shared/global state** -- state other tests, users, or sessions depend on (locale, permissions, roles, guest access, feature flags, global settings). A test that creates and cleans up **only its own isolated data** is no longer destructive; it keeps its importance tag (`@smoke`/`@regression`/`@api`/…) and runs in the parallel suite.
- **Cleanup decoupled from the tag.** The Constitution row **Destructive Cleanup** → **State Cleanup** now requires `afterEach`/`afterAll` revert hooks on **any** state-mutating test -- both `@destructive` shared-state tests and isolated own-data tests.
- **Applied across all four rule trees** (`CLAUDE.md`, `.cursor/rules/rules.mdc`, `.github/copilot-instructions.md`, plus `test-standards` / `common-tasks` / `ai-native-workflow` in `.claude/`, `.cursor/`, `.github/instructions/`), the `README.md` tag reference, and the `AI-WORKFLOWS.md` guardrails table. `test-standards` Phase 7 gained a shared-state definition list and a NOT-destructive isolated-CRUD counter-example; the `common-tasks` worked example was retargeted from create+delete-user to a genuine locale-switch case.

### Files Changed

Two commits: `feat(orchestration): add enforcement hook, crossref linter, CI gate` (7 files -- new `enforce_constitution.py`, `check-skill-crossrefs.sh`, `skill-lint.yml`, plus routing/threshold edits) and `docs(constitution): narrow @destructive to shared/global state only` (16 files across the four rule trees, README, and AI-WORKFLOWS). **Verified:** `rules-drift`, `refs-drift`, and `crossrefs` linters all report 0 drift; the `@destructive` anchor token is retained in the `test-standards` Critical block.

---

## v2.2.0 -- Anthropic Frontmatter Compliance, Per-Theme Templates, Playwright 1.60, Workflow Playbook -- 2026-05-30

**Branch:** `v2.2.0-orchestration-hardening`

### What Changed

Three skill descriptions and one large reference file were brought into line with Anthropic's _Building Skills for Claude_ spec, the `common-tasks` prompt-template library was split for finer progressive disclosure, Playwright was bumped to 1.60.0 across the package and the dev container, and a new root-level `AI-WORKFLOWS.md` playbook documents the exact step sequence for every common task flow. All skill edits are mirrored across `.claude/` and `.cursor/`; the `.github/` Copilot mirror uses `applyTo:` frontmatter (no `name` / `description`) and is unaffected by the frontmatter fixes.

### Anthropic Skill-Spec Compliance

- **`debugging` description trimmed** 1079 → 828 characters, under Anthropic's **1024-char frontmatter limit**. The two cross-skill pointers removed from the `description` already live in the skill body's `See Also` section, so no information was lost.
- **`selectors` frontmatter `>` removed.** The locator priority chain in the `description` (`getByRole > getByLabel > ...`) was rewritten with `then` (`getByRole then getByLabel then ...`) — Anthropic forbids angle brackets (`<` / `>`) in skill frontmatter. The body keeps the `>` chain (valid in Markdown).

### Progressive Disclosure -- `common-tasks` Templates Split

- The monolithic 343-line `common-tasks/references/templates.md` was replaced by **six per-theme files** under `references/templates/`: `page-objects.md`, `tests.md`, `api-schemas.md`, `data.md`, `fixtures.md`, `components.md`.
- `common-tasks/SKILL.md` dropped from **441 → 109 lines**: the inline template block became a linked index, and Phase 2 now points at the per-theme file for the task at hand.
- Net effect: the agent loads only the relevant theme (~15–90 lines) at execution time instead of all 343 lines of templates — finer-grained L3 disclosure.
- Applied to `.claude/` and `.cursor/`. The `.github/` Copilot mirror keeps templates inline on purpose (Copilot has no on-demand `references/` loading, so slimming it would hide the templates).

### Tooling / Dependencies

- **`@playwright/test`** bumped `^1.59.1 → ^1.60.0`; **`@playwright/cli`** bumped `^0.1.11 → ^0.1.13` (`package-lock.json` updated).
- **Dev container `PLAYWRIGHT_VERSION` 1.58.1 → 1.60.0** in `.devcontainer/Dockerfile` and `.devcontainer/devcontainer.json`, realigning the pre-built base image (`mcr.microsoft.com/playwright:v1.60.0-noble`) with `@playwright/test`. The image tag was previously behind the package version.

### New: `AI-WORKFLOWS.md`

A root-level, table-driven workflow playbook that keeps AI-assisted execution drift-free. Covers the 8-phase universal spine, the confidence gate, the intent → skill routing table, **12 task flows** (API suite for a controller, functional tests from a ticket, E2E suite, debug, page object, Zod schema, factories / static data, fixtures, refactor enum / static, add enum, add config, add helper / component), an anti-drift guardrails table, and a command cheat-sheet. Every step cites its owning `skill · phase`, so the doc is a **map**, not a competing rulebook — if it ever disagrees with a skill, the skill wins.

### Files Changed

One commit (`Align AI skills with Anthropic skill spec and bump Playwright to 1.60.0`) plus the new `AI-WORKFLOWS.md`. Net: 3 skills edited across the `.claude/` + `.cursor/` mirrors (`debugging`, `selectors`, `common-tasks`); 12 new per-theme template files; the monolithic `templates.md` removed in both trees; `package.json` + `package-lock.json` + `.devcontainer/Dockerfile` + `.devcontainer/devcontainer.json` bumped. **Verified:** `npm run check:skills-references` and `npm run check:skills-drift` report 0 drift; ESLint + Prettier clean.

### Migration Notes

- **Rebuild the dev container** to pick up the new base image and dependencies (`Dev Containers: Rebuild Container`).
- **The old template file is gone.** `common-tasks/references/templates.md` was removed; templates now live at `common-tasks/references/templates/<theme>.md`, linked from the skill's `## Prompt Templates` index.
- **No code changes** required in tests, page objects, fixtures, or schemas — this is a documentation + dependency release.

---

## v2.1.0 -- Orchestrator Hardening, Self-Contained Trees, Drift Lints -- 2026-05-02

**Branch:** `refactor/skills-workflow-confidence-gate`

### What Changed

The `ai-native-workflow` skill is now the sole entry-point router for non-trivial work and ships with a mandatory **confidence gate** (1-10 + Rationale + Unknowns) and a strict `< 5 → ASK` rule that forbids agents from emitting plausible-looking plans built on guesses. Every leaf skill was slimmed and pushed examples / troubleshooting into per-skill `references/` to keep the always-loaded surface small. The three rule trees (`.claude/`, `.cursor/`, `.github/instructions/`) are now **self-contained** -- no cross-tree references -- and `playwright-cli` + `skill-creator` are reinstalled fresh from the upstream Anthropic packages, tracked via `skills-lock.json` for reproducible reinstalls. Two CI-gated drift lints were added.

### New / Restructured

- **`ai-native-workflow` is the orchestrator.** Sole entry-point router; CLAUDE.md and `.cursor/rules/rules.mdc` collapse their old inline AI workflow and point at the skill instead. Owns the 8-phase main lifecycle (classify → route → explore → plan+confidence → human gate → apply → verify → report), the routing matrix, the conversation contract, and the confidence-gate format.
- **Confidence gate (Phase 4) is mandatory.** Every Plan output before the human gate must include `Confidence: <1-10>`, `Rationale`, `Unknowns`. **`< 5` is forbidden** -- the agent must return to Phase 3 and ASK the user for the missing primary input (URL, OpenAPI link, area folder, field list) instead of emitting a low-confidence proposal.
- **Direct Mode now verifies the user's premise.** Even one-line typo fixes must confirm the reported defect actually exists in the cited file. If the premise doesn't match, the agent stops and asks instead of inventing a "fix" for a defect that isn't there.
- **`Refuse placeholders` rule extended.** `TODO` / `skeleton` / "to fill in later" outputs explicitly count as placeholders -- offering a "skeleton page object with TODO locators while we wait for `playwright-cli`" is the same failure mode as inventing locators outright.

### Skill Slimming + `references/` Migration

Every leaf skill's `SKILL.md` was trimmed to Critical + decision tables; deep examples and troubleshooting moved into `references/*.md` under each skill. Net effect: smaller hot context, deeper material loaded only when needed.

| Skill                  | SKILL.md change                                                                                                            |
| ---------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| **api-testing**        | -382 lines → references: `examples`, `helper-fixture-example`, `negative-testing`, `test-step-patterns`, `troubleshooting` |
| **page-objects**       | -98 lines → references: `examples`, `troubleshooting`                                                                      |
| **selectors**          | -155 lines → references: `examples`, `feedback-selectors-example`, `troubleshooting`                                       |
| **type-safety**        | -154 lines → references: `examples`, `troubleshooting`                                                                     |
| **debugging**          | -98 lines → references: `examples`, `troubleshooting`                                                                      |
| **test-standards**     | refactored → references: `examples`, `troubleshooting`                                                                     |
| **data-strategy**      | refactored → references: `examples`, `troubleshooting`                                                                     |
| **fixtures**           | refactored → references: `examples`, `troubleshooting`                                                                     |
| **refactor-values**    | refactored → references: `examples`, `troubleshooting`                                                                     |
| **common-tasks**       | refactored → references: `examples`, `troubleshooting`                                                                     |
| **ai-native-workflow** | -239 lines → references: `conversation-contract`, `examples`, `principles`, `three-layer-model`, `troubleshooting`         |

### Self-Contained Rule Trees

`.claude/`, `.cursor/`, and `.github/instructions/` no longer cross-reference each other. A Claude Code user reading `.claude/` + `CLAUDE.md` never sees mention of `.cursor/`, `.github/instructions/`, Cursor, or Copilot. A Cursor user reading `.cursor/` + `.cursor/rules/rules.mdc` never sees mention of `.claude/`, `CLAUDE.md`, Claude Code, or Anthropic-platform terminology. A Copilot user reading `.github/instructions/` never sees mention of `.claude/` / `.cursor/` paths. Each tree stands alone.

The `.cursor/rules/rules.mdc` orchestrator file stays the Cursor-native equivalent of `CLAUDE.md` (`alwaysApply: true`).

### Out-of-the-Box Skills

`playwright-cli` and `skill-creator` are now reinstalled fresh from the upstream Anthropic packages on every invocation rather than tracked as scaffold-authored copies:

- `skills-lock.json` records the upstream source, path, and computed hash for reproducible reinstalls.
- The previous scaffold-specific `playwright-cli` SKILL.md (with its own `## Critical` block) was retired; the upstream version is loaded as-is. The `Explore Before Generate` MUST in `CLAUDE.md` still mandates `playwright-cli` as the only sanctioned UI explorer, so enforcement survives at the Constitution layer even though the skill itself no longer carries scaffold-shaped Critical bullets.
- The `playwright-cli :: Exclusive UI explorer` rule was removed from `scripts/check-rules-drift.sh` for the same reason.

### Drift Lints

Two CI-gated lints, fired from `.husky/pre-commit` whenever files in any of the four rule trees are staged (`.claude/skills/`, `.cursor/skills/`, `.github/instructions/`, `.github/skills/`):

- **`npm run check:skills-drift`** -- existing Constitution-vs-leaf-Critical anchor lint, refreshed (19 rules, was 20 -- `playwright-cli :: Exclusive UI explorer` retired). Scans `.claude/skills/` only.
- **`npm run check:skills-references`** -- catches three drift modes between each SKILL.md (or `*.instructions.md`) and its `references/` siblings: broken pointer (missing reference file), orphan reference (file exists but no SKILL.md link), broken anchor (`#section` link with no matching `## heading`). Walks all three rule trees plus `.github/skills/`; folder-form (`<root>/<name>/SKILL.md`) and Copilot's flat-form (`<root>/<name>.instructions.md` paired with optional sibling `<name>/references/`) are both supported. Currently 49 skill entries × 135 reference links, 0 drift.

### Upstream Skill Sync

`skills-lock.json` now tracks both lock-managed skills explicitly with `sourceType` (`github` for `skill-creator` from `anthropics/skills`, `npm` for `playwright-cli` bundled with `@playwright/cli`), `ref` (defaults to `main`), `skillPath`, and the SHA-256 `computedHash` of the locally vendored copy. `scripts/sync-upstream-skills.sh` consumes the lock; three modes wired as npm scripts:

- **`npm run skills:verify`** -- re-hash local files and compare against lock; exits non-zero on drift. Useful as a CI guard.
- **`npm run skills:reinstall`** -- fetch upstream (raw GitHub or `node_modules/<source>/<skillPath>`), overwrite `.claude/skills/<name>/SKILL.md` and `.cursor/skills/<name>/SKILL.md`, refresh the lock. Copilot's `.github/instructions/<name>.instructions.md` is intentionally not touched -- it carries Copilot-specific frontmatter and is hand-maintained per the v2.1 self-contained-trees policy.
- **`npm run skills:update`** -- re-hash local files and write new hashes back into the lock. Use after intentional local edits to a vendored skill (e.g. tuning the description for trigger accuracy) so subsequent `verify` runs pass.

### Orchestration Eval

A 7-prompt orchestration eval suite was authored under `.claude/skills/ai-native-workflow/evals/evals.json` covering codegen-with-complete-info, codegen-with-missing-area, codegen-with-missing-source, refactor-cascading-rename, debug-flaky-test, ui-explore-with-no-cli, and direct-mode-trivial. Iteration-1 vs main-branch baseline showed `<5 → ASK` and `Refuse placeholders (incl. TODO)` close two real failure modes; iteration-2 closes a Direct Mode regression. Final iteration-2 score: 35/35 = 100%. The eval prompts ship in the repo so the evaluation can be re-run.

### Tooling

- **`@playwright/cli`** bumped 0.1.8 → 0.1.11. `@playwright/test` already on the latest stable 1.59.1 (1.60 is alpha-only). `npm audit fix` cleared 6 transitive ReDoS advisories (minimatch / picomatch / yaml) without moving any playwright version.
- **`.prettierignore` added.** Excludes the upstream-tracked vendored skills (`skill-creator/` + `playwright-cli/` across all three trees) plus build artifacts, the npm lockfile, and skill-creator's static eval-viewer assets. Without this, `npm run format` would mutate the vendored SKILL.md files and break `npm run skills:verify` (lock-tracked hash drift).
- **`<!-- prettier-ignore -->` markers** placed above the MUST / SHOULD / WON'T / File Naming Conventions / Skills Index tables in `CLAUDE.md`, `.cursor/rules/rules.mdc`, and `.github/copilot-instructions.md`. Without them, Prettier widens every column to the longest cell -- and the `Explore Before Generate` row's content runs ~1500 chars, producing unreadable raw markdown. The markers preserve the compact column widths while still letting the rest of each file be Prettier-managed.
- **No more mirror-sync script.** `scripts/sync-skill-mirrors.sh` was removed. Mirrors are now hand-maintained per tree -- any PR that changes `.claude/skills/` or `CLAUDE.md` must hand-update the matching `.cursor/skills/` files and `.github/instructions/*.instructions.md` files in the same PR. The references-drift lint walks all three trees, so reference / orphan / anchor drift across mirrors is caught at commit time.
- **New: `scripts/sync-upstream-skills.sh`** -- different beast from the removed mirror-sync. Manages only the lock-tracked vendored skills (`skill-creator`, `playwright-cli`) by re-fetching from upstream and refreshing `skills-lock.json`. See "Upstream Skill Sync" above.

### Files Changed

39 commits on `refactor/skills-workflow-confidence-gate`. Net: 14 leaf skills slimmed + reorganised under `references/`; orchestrator restructured; `CLAUDE.md` / `.cursor/rules/rules.mdc` / `.github/copilot-instructions.md` AI Workflow sections collapsed to a 1-paragraph pointer at each tree's `ai-native-workflow` skill; rule-tree mirrors decoupled and rewritten; drift-lint scripts (`check-rules-drift.sh`, `check-skill-references-drift.sh`) + npm scripts + husky hook added; references-drift lint extended to walk all three rule trees plus `.github/skills/`; sync script removed; `playwright-cli` + `skill-creator` reinstalled from upstream and tracked via `scripts/sync-upstream-skills.sh` + `skills-lock.json`; `<!-- prettier-ignore -->` markers added above the Constitution / File-Naming / Skills-Index tables in all three orchestrators so future `prettier --write` runs do not re-widen them; `.prettierignore` added to exclude lock-tracked vendored skills (`skill-creator/` and `playwright-cli/` in all trees) so reformatting cannot drift their hashes.

### Migration Notes

- **No code changes required in tests / page objects / fixtures.** The Constitution's MUST/SHOULD/WON'T tables are unchanged; rule slimming is a documentation refactor, not a behavioural one.
- **PR workflow change.** When editing a rule, edit it in three places now (canonical + two mirrors). `check-rules-drift` still scans `.claude/skills/` only (so missing-anchor coverage is canonical-tree-bound), but `check-skills-references` walks all three rule trees, so broken references / orphaned reference files / broken anchors in any mirror will fail the gate. The husky pre-commit fires on changes to any of the four rule trees (`.claude/skills/`, `.cursor/skills/`, `.github/instructions/`, `.github/skills/`).
- **`playwright-cli` skill behaviour.** The upstream skill replaces the scaffold's previous version. Some scaffold-specific guidance (e.g. the dedicated `## Mandatory` block listing forbidden substitute tools) now lives only in `CLAUDE.md` / `.cursor/rules/rules.mdc` -- if you have downstream prompts that reference `.claude/skills/playwright-cli/SKILL.md` for those rules, redirect them to the Constitution.
- **Pre-merge snapshot of the v2.0 skill suite.** The state of `main` immediately before the v2.1.0 merge is preserved on the branch `archive/skills-v2.0-used-to-workshop-2026-04-29` so the v2.0 skill suite (the version used during the 2026-04-29 workshop) can be checked out as-is for comparison or rollback. Use `git checkout archive/skills-v2.0-used-to-workshop-2026-04-29` to inspect, or `git diff archive/skills-v2.0-used-to-workshop-2026-04-29..main` to review the full v2.0 → v2.1 delta.

---

## v2.0.0 -- Skill Suite Refresh, Single-Tag Rule, TypeScript Static Data, Playwright 1.59 -- 2026-04-18

**Branch:** `refine-skills-with-opus-4.7` (18 commits)

### What Changed

The entire skill suite was refactored to follow the Anthropic _Building Skills for Claude_ progressive-disclosure pattern. Every skill now has a **Critical** block (non-negotiables), phased **Instructions**, scenario-based **Examples**, **Troubleshooting**, and **See Also** sections. Two new skills (`debugging`, `ai-native-workflow`) join the suite. Static test data migrated from JSON to TypeScript with `as const` exports. The combined-tag rule is replaced with a single-tag rule where `@destructive` is the heaviest tag. Playwright upgraded to 1.59.1 with new agent-native debugging tools surfaced. All changes mirrored across `.claude/`, `.cursor/`, and `.github/`. A commercial metadata block was added to all 14 skills × 3 mirrors.

### New Skills

- **`debugging`** -- Canonical entry point for after a test breaks. Covers the scaffold's actual `playwright.config.ts` capture defaults (trace `on-first-retry`, screenshot `only-on-failure`, video `retain-on-failure`), the failure-mode taxonomy (TimeoutError / ZodError / strict-mode violation / network errors / passes-alone-fails-in-suite / etc.), 7 phases (read failure, classify, reproduce, investigate with the right tool, fix at root cause, re-run for stability, CI-only failure replay), 4 examples and 8 troubleshooting entries.
- **`ai-native-workflow`** -- Meta-skill that ties the suite together. Covers the three-layer model (orchestrator / specialized skills / code conventions), the human↔agent conversation contract (audit-then-edit, when to ask vs do, when to refuse), a 12-row skill-routing matrix, the standard 7-phase task lifecycle, and the five engineering principles that make the scaffold AI-native.

### All 12 Existing Skills Refined

Every skill received the same restructure: rich `description` with explicit triggers and disambiguation, `## Critical` block of non-negotiables, `## Instructions` with numbered phases, `## Examples` with named scenarios, `## Troubleshooting`, `## See Also`. Major content additions per skill:

| Skill               | Key changes                                                                                                                                                                                                                                                                                                            |
| ------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **api-testing**     | 8 phases (Phase 1 contract-source, Phase 4 `test.step` for >1 call, Phase 5 status-code matrix, Phase 6 three-tier negative testing, Phase 7 behaviour-mismatch protocol, Phase 8 helper-fixture promotion). Mandatory `expect(SchemaName.parse(body)).toBeTruthy();` codified in Critical.                            |
| **common-tasks**    | 7 phases (identify task → discover paths → select template → load specialized skill → apply Critical → verify → run tests). Critical block consolidated from the legacy "Common Mistakes" + "Verification Checklist".                                                                                                  |
| **config**          | 5 phases including the missing dotenv + `ENVIRONMENT` loading mechanism. Decision table that disambiguates `config/` from `enums/`, `playwright.config.ts`, and shell-only env vars.                                                                                                                                   |
| **data-strategy**   | 5 phases. Three-tier static data rule (universal `static/util/`, domain-specific `static/{area}/`, field-specific inline). TS-only policy. Two canonical Tier-2 shapes (per-field arrays vs test-case objects). Replaced the dangling `Timeouts` import example with web-first assertion guidance.                     |
| **enums**           | 6 phases. Decision table preventing overlap with `config/` and `test-data/static/`. PascalCase / SCREAMING_SNAKE_CASE counterexample table. Mandatory `playwright-cli` verification of UI text.                                                                                                                        |
| **fixtures**        | 6 phases. Decision table separating fixtures from plain helpers (`helpers/`). Built-in Fixtures table preserved. Counterexample showing when NOT to create a fixture.                                                                                                                                                  |
| **helpers**         | 6 phases. Corrected the helper-vs-fixture criterion to "no fixture lifecycle needed". Treats the scaffold's auth helpers (`createAppStorageState`, `setUserAccessToken`) as demo code rather than canonical features.                                                                                                  |
| **page-objects**    | 6 phases. Mandatory `playwright-cli` exploration codified. Three locator sections required for forms/CRUD. JSDoc rules: forbidden on locators, required on actions. Fixed wrong "stale-reference" rationale for `get` accessors -- it's style/readability/consistency, not correctness (Playwright `Locator` is lazy). |
| **refactor-values** | Promoted to formal Critical / Phases / Examples / Troubleshooting. Added the new rule against loosening `z.literal` / `z.enum` to mask drift (Anti-Pattern 4).                                                                                                                                                         |
| **selectors**       | 4 phases for the exploration-first workflow. Counterexample table fixing illustrative-only enum names. Same `Locator`-is-lazy correction as page-objects.                                                                                                                                                              |
| **test-standards**  | 9 phases. Single-tag rule with `@destructive` wins replaces the old combined-tag framing. Data-driven example migrated to TS named import (`INVALID_LOGIN_ATTEMPTS`).                                                                                                                                                  |
| **type-safety**     | 6 phases. New Critical rules: no `as T` / `as unknown as T` casts (parse instead), mandatory `expect(Schema.parse(body)).toBeTruthy();`, `createApiResponseSchema` envelope helper. Concrete `zInput` vs `zOutput` example.                                                                                            |

### Breaking Changes

- **Single-tag rule** -- Each test now has exactly **one** tag from `@smoke` | `@sanity` | `@regression` | `@e2e` | `@api` | `@destructive`. **`@destructive` is the heaviest tag and always wins** -- a state-mutating test that would otherwise be `@smoke` is tagged **only** `@destructive`. Combining tags (`['@smoke', '@destructive']`) is forbidden. Practical impact: a previously-combined `['@smoke', '@destructive']` test now runs **only** under `npm run test:destructive`, not under `npm run test:smoke`. `package.json` scripts are unchanged.
- **Static data is TypeScript only** -- All files under `test-data/static/**` are now `.ts` files exporting `as const` literal values. `test-data/static/app/invalidCredentials.json` migrated to `invalidCredentials.ts` with three named exports (`INVALID_EMAILS`, `INVALID_PASSWORDS`, `INVALID_LOGIN_ATTEMPTS`). The two consumer specs (`tests/app/{functional,api}/login.spec.ts`) updated to the named import. New supporting file: `test-data/static/util/invalid-values.ts` with seven universal type-mismatch tuples (`INVALID_STRING_VALUES`, `INVALID_NUMBER_VALUES`, etc.). Rationale: JSON cannot represent `undefined`, has no comments, no type safety, no narrow literal autocomplete -- TS-only future-proofs the scaffold against the same gap that triggered the migration.
- **Mandatory API response assertion pattern** -- The exact pattern `expect(SchemaName.parse(body)).toBeTruthy();` is now enforced across `api-testing`, `helpers`, `type-safety`, `test-standards`, and `common-tasks` Critical blocks. A bare `Schema.parse(body)` (no assertion wrap) or a type-generic-only API call is no longer sufficient.
- **Documentation-first API contract sourcing** -- For API tests, OpenAPI / Swagger documentation is now the source of truth. Live HTTP exploration is the **fallback** for undocumented endpoints only. Runtime mismatches against the documented contract are bugs to report via `test.skip` + `// FIXME: <ticket-url>`, never schema-loosening.

### New Constitutional Rules

Added to every orchestrator (`CLAUDE.md`, `.cursor/rules/rules.mdc`, `.github/copilot-instructions.md`):

- **MUST -- Response Validation** -- `expect(SchemaName.parse(body)).toBeTruthy();` on every API response.
- **MUST -- Sources of Truth** -- URLs and credentials from `process.env.*` (declared in `env/.env.example`); endpoint paths, route constants, UI message strings, storage-state paths from `enums/{area}/*` and `enums/util/*`. Never hardcode.
- **MUST -- Data Strategy** (enriched) -- Universal invalid arrays in `test-data/static/util/invalid-values.ts`; domain-specific curated sets in `test-data/static/{area}/*.ts`; dynamic happy-path data in `test-data/factories/{area}/`.
- **MUST -- Explore Before Generate** (reframed) -- API: documentation-first, exploration as fallback. UI: `playwright-cli` only (existing rule preserved).
- **WON'T -- No JSON Static Data** -- Files under `test-data/static/**` must be `.ts` with `as const` exports.
- **WON'T -- No Multiple Tags** (rewritten) -- Single tag from six valid options; `@destructive` is the heaviest tag and always wins.

### Cross-Tool Mirror Sync

- **`.claude/skills/` is now the canonical source.** The `.cursor/skills/` and `.github/instructions/` mirrors are synchronized but may lag behind a recent skill refactor. All three orchestrators carry an explicit "canonical source" note.
- **`.cursor/skills/`** -- All 14 skill SKILL.md files synced (12 refined + 2 new); paths swapped `.claude/` → `.cursor/`. Orchestrator (`.cursor/rules/rules.mdc`) carries every constitutional change.
- **`.github/instructions/`** -- All 14 `.instructions.md` files rebuilt from the `.claude` SKILL.md sources (frontmatter swap: `name`/`description` dropped, `applyTo:` glob preserved or added). New skills get `applyTo: "tests/**/*.ts"` (debugging) and `applyTo: "**/*"` (ai-native-workflow). Bonus fix: `refactor-values` `applyTo:` migrated from `test-data/static/**/*.json` to `**/*.ts`. Orchestrator (`.github/copilot-instructions.md`) carries every constitutional change.

### Playwright Upgraded to 1.59.1

- **`@playwright/test`** 1.58.1 → 1.59.1 (one minor); **`@playwright/cli`** 0.1.1 → 0.1.8 (seven patches). Chromium 147.0.7727.15 (matching `@playwright/test`) and 147.0.7727.49 (matching `@playwright/cli`'s bundled Playwright 1.60.0-alpha) installed for both browser caches.
- **`scripts/install-playwright-cli-browsers.{js,sh}`** fix -- Both scripts hardcoded the path `node_modules/@playwright/cli/node_modules/playwright` and silently skipped when newer npm hoisted the bundled `playwright` to the top-level `node_modules/playwright/`. Both now resolve via two-stage lookup: prefer the nested copy, fall back to the hoisted top-level only if its version matches what `@playwright/cli` declares as its `dependencies.playwright`.
- **`debugging` skill** documents the new agent-native tools introduced in 1.59:
    - `npx playwright trace open <path>` -- CLI Trace inspector with `actions` / `action <id>` / `snapshot <id>` / `requests` / `console` / `errors` / `screenshot` / `close` subcommands. Best for agent-driven post-mortem in headless / CI / SSH contexts.
    - `npx playwright test --debug=cli` -- CLI debugger that pairs with `playwright-cli attach <session-id>` for agentic step-over.
- Verification: `npx tsc --noEmit` clean, `npm run lint` clean, `npx playwright test --list` parses all 19 tests.

### Commercial Metadata Added

A 7-field metadata block was added to every refined and new skill (14 skills × 3 mirrors = 42 files):

```yaml
metadata:
    author: Ivan Davidov
    version: 2.0.0
    repository: https://github.com/Agentic-QE/Playwright-Scaffold-AI-Assisted-Development
    support: https://www.linkedin.com/in/ivdavidov
    purchase: https://buymeacoffee.com/idavidov/e/513835
    copyright: '© 2026 Ivan Davidov. All rights reserved.'
    last-updated: 2026-04-18
```

Skipped: `playwright-cli` (external Playwright tool) and `skill-creator` (out of scope for this pass).

### Files Changed

- 14 `.claude/skills/<name>/SKILL.md` (12 refined + 2 created)
- 14 `.cursor/skills/<name>/SKILL.md` (12 refreshed + 2 created)
- 14 `.github/instructions/<name>.instructions.md` (12 refreshed + 2 created)
- 3 orchestrators: `CLAUDE.md`, `.cursor/rules/rules.mdc`, `.github/copilot-instructions.md`
- `test-data/static/util/invalid-values.ts` (new)
- `test-data/static/app/invalidCredentials.ts` (new; replaces `.json`)
- `tests/app/functional/login.spec.ts`, `tests/app/api/login.spec.ts` (import migrations)
- `package.json`, `package-lock.json` (Playwright upgrade)
- `scripts/install-playwright-cli-browsers.{js,sh}` (hoisted-path fix)

### Why

The pre-2.0 skill suite covered authoring well but had three structural gaps: skills were inconsistent in shape (some had Critical sections, some didn't), the combined-tag rule produced subtle test-runner double-execution bugs, and JSON static data hit a hard wall the moment we needed `undefined` in a value list. The refresh closes all three. The two new skills (`debugging`, `ai-native-workflow`) cover the gaps the original suite never addressed: what to do _after_ a test breaks, and how a human and an AI agent should actually collaborate on this scaffold. The Playwright 1.59 upgrade lands new agent-native tooling (`npx playwright trace`, `--debug=cli`) that aligns directly with the new `debugging` skill. The commercial metadata block formalizes the paid-access offering at the file level so attribution and purchase URL ship with every skill load.

---

## Strengthen API Test Coverage Rules -- 2026-03-23

**PR:** [#16](../../pull/16) `Strengthen API test coverage rules with coverage-plan step`

### What Changed

Expanded API testing rules to require complete status-code coverage driven by the OpenAPI spec. Added a mandatory coverage-plan step to the AI workflow, new WON'T rule against silently dropping tests, and detailed guidance for behavior mismatches and path parameter validation.

### New WON'T Rule

- **No Silent Coverage Drops** -- Never omit a test because the API doesn't behave as expected. Use `test.skip` with `// FIXME` comment instead. Every status code in the OpenAPI spec must have a test.

### Orchestrator Rules Updated

- **`CLAUDE.md`**, **`.cursor/rules/rules.mdc`**, **`.github/copilot-instructions.md`**:
    - Added "No Silent Coverage Drops" to the WON'T table
    - Inserted new AI Workflow step 3: "Build Coverage Plan (API tests)" -- enumerate every status code from the OpenAPI spec before writing test code

### Skills Updated

| Skill / Instruction                                   | Key Changes                                                                                                                                                                                                                                                                                                              |
| ----------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **api-testing** (`.claude/`, `.cursor/`, `.github/`)  | Expanded coverage matrix with 204, 405, 409, 422, and invalid path parameter rows. Changed 400 to 400/422. Updated 401/403 assertion guidance. Added "Behavior Mismatch Protocol" section (5 rules for handling spec vs reality discrepancies). Added "Path Parameter Validation" section with data-driven loop example. |
| **common-tasks** (`.claude/`, `.cursor/`, `.github/`) | Added "FIRST: Build a coverage plan" to API test prompt template. Added 4 new requirements (path params, auth matrix, 405, behavior mismatches). Added 5 new verification checklist items (coverage audit, path parameter tests, 405 tests, auth matrix, behavior mismatches).                                           |

### Documentation

- **README.md** -- Added "No Silent Coverage Drops" to the WON'T table in Core Principles

### Why

API test generation was producing incomplete coverage -- agents would test only the happy path and a few obvious error codes, silently skipping status codes they couldn't easily reproduce. The coverage-plan step forces explicit enumeration before code generation, and the behavior mismatch protocol ensures no test is ever quietly dropped.

---

## Enforce Exclusive `playwright-cli` Exploration -- 2026-03-23

**PR:** [#14](../../pull/14) `Enforce exclusive playwright-cli exploration across all AI rules`

### What Changed

Added a new **No Substitute UI Exploration** WON'T rule and strengthened the existing **Explore Before Generate** MUST rule across all three tool chains. AI agents are now explicitly forbidden from using IDE browser MCP, Cursor browser tools, Playwright Test `codegen`, or any other browser automation to satisfy the pre-code exploration requirement. Only `playwright-cli` is accepted.

### Orchestrator Rules Updated

- **`.cursor/rules/rules.mdc`**, **`CLAUDE.md`**, **`.github/copilot-instructions.md`**:
    - Expanded "Explore Before Generate" to separate UI vs API exploration, explicitly require `playwright-cli` as the only tool, and reference the skill file first
    - Added "No Substitute UI Exploration" to the WON'T table
    - Updated AI Workflow step 2 to forbid substitute browsers by name
- **`.github/copilot-instructions.md`**: Added a new "AI Workflow" section (7 steps) that was previously missing from the Copilot orchestrator

### Skills Updated

| Skill / Instruction                                     | Key Changes                                                                                                         |
| ------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------- |
| **playwright-cli** (`.claude/`, `.cursor/`, `.github/`) | Added "Mandatory — exclusive tool for pre-code UI exploration" section with must/must-not/blocked requirement table |
| **selectors** (`.claude/`, `.cursor/`, `.github/`)      | Updated exploration-first workflow opening to reference the no-substitute rule and stop-and-notify protocol         |
| **page-objects** (`.claude/`, `.cursor/`, `.github/`)   | Updated step 1 (Open and authenticate) to enforce `playwright-cli` only                                             |
| **common-tasks** (`.claude/`, `.cursor/`, `.github/`)   | Updated page object task note to forbid substitute browsers                                                         |
| **enums** (`.claude/`, `.cursor/`, `.github/`)          | Updated "Verify Message Values Against the Real App" to enforce `playwright-cli` only                               |
| **fixtures** (`.claude/`, `.cursor/`, `.github/`)       | Updated prerequisite for new page object fixtures to enforce `playwright-cli` only                                  |

### Documentation

- **README.md** -- Updated "Explore Before Generate" MUST rule and added "No Substitute UI Exploration" to the WON'T table in Core Principles

### Why

AI agents in some IDEs would satisfy the "Explore Before Generate" rule by opening the site in a built-in browser (IDE browser MCP, Cursor browser tools) instead of `playwright-cli`. This produced selectors based on rendered DOM rather than the accessibility tree, bypassing the snapshot-driven workflow the scaffold relies on. The explicit prohibition closes this loophole.

---

## Update AI Skills -- 2026-03-22

**PR:** [#12](../../pull/12) `update-skills`

### What Changed

Comprehensive skill update across all three tool chains (`.cursor/`, `.claude/`, `.github/`). Every updated skill was eval-tested (with-skill vs baseline) to measure quality improvement. A new `skill-creator` meta-skill was added for authoring and iterating on skills.

### New Skill

- `**skill-creator**` -- Meta-skill for creating, evaluating, and improving AI skills. Includes eval runner, benchmark aggregation, description optimizer, and blind comparison tooling. Added to `.cursor/skills/`, `.claude/skills/`, and `.github/skills/`.

### Skills Updated

| Skill              | Key Changes                                                                                                                                                                                                | Eval Delta |
| ------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------- |
| **api-testing**    | Added "Negative / Validation Testing" section: per-field `for...of` loops with type-specific invalid values, spread-and-override pattern, omitted-field pattern, forbidden empty-body-only testing         | +48%       |
| **selectors**      | Added mandatory "Exploration-First Workflow" (4 steps: open+auth, explore, plan, generate), auth failure protocol, "Feedback & Validation Message Selectors" section with type table and forbidden pattern | +32%       |
| **common-tasks**   | Synced `.cursor` with `.claude`/`.github`: replaced broken E2E+generic templates with Functional+E2E split, fixed JSDoc guidance, added missing Common Mistakes (9-13), expanded Verification Checklist    | +37%       |
| **page-objects**   | Replaced weak exploration section with mandatory workflow referencing selectors skill, added three-section locator structure (interactive, feedback, actions), fixed JSDoc example                         | +29%       |
| **test-standards** | Fixed critical `.cursor` bug: `@functional` shown as valid tag and multi-tag example shown as correct. Added Functional vs E2E distinction, factory data in examples                                       | +12%       |
| **fixtures**       | Added "Prerequisites for New Page Object Fixtures" requiring exploration-first and feedback locators before registration                                                                                   | --         |
| **enums**          | Added "Verify Message Values Against the Real App" section tying enum values to the exploration-first workflow                                                                                             | --         |

### Orchestrator Rules Updated

- `**.cursor/rules/rules.mdc`**, `**CLAUDE.md**`, `**.github/copilot-instructions.md\*\*`:
    - Promoted "Explore Before Generate" from SHOULD to MUST
    - Added "No Empty-Body-Only 400" to WON'T table
    - Added "No Feedback-Less POM" to WON'T table
    - Synced fixtures skill index row across orchestrators

### Pre-existing Fixes

- **api-testing**: Replaced hardcoded example strings (`'John Doe'`, `'john@example.com'`) with factory calls (`generateUser()`)
- **enums**: Changed Organization section from hardcoded `enums/app/` to `enums/{area}/`

### Why

The skills are the primary mechanism that guides AI agents when generating code for the scaffold. Several skills had gaps (no exploration workflow, insufficient negative testing patterns, contradictory tagging rules) that caused agents to produce incomplete or incorrect output. These updates close those gaps with tested, measurable improvements.

---

## Remove browser-use -- 2026-03-20

**PR:** [#9](../../pull/9) `remove browser-use`

### What Changed

Removed all `browser-use` references, skill files, and installation steps from the scaffold. `playwright-cli` is now the sole browser exploration tool.

### Deleted

- `.claude/skills/browser-use/` -- Claude Code browser-use skill
- `.cursor/skills/browser-use/` -- Cursor browser-use skill
- `.github/instructions/browser-use.instructions.md` -- Copilot browser-use scoped instructions

### AI Rules and Instructions

- `**CLAUDE.md`\*\* -- Removed browser-use workflow bullet and Skills Index row.
- `**.cursor/rules/rules.mdc**` -- Removed browser-use workflow bullet, Skills Index row, and Container Environment notes.
- `**.github/copilot-instructions.md**` -- Removed "Browser Automation Policy" section.
- `**common-tasks` skill\*\* (`.claude/`, `.cursor/`, `.github/` copies) -- Changed page-object exploration references from browser-use to `playwright-cli`.

### Setup and Dev Container

- `**.devcontainer/Dockerfile`\*\* -- Removed browser-use Python venv creation (`/opt/browser-use-env`) and PATH entry. Python 3 remains installed.
- `**.devcontainer/post-create.sh**` -- Removed browser-use availability check and "browser-use doctor" hint.
- `**scripts/link-cli.sh**` -- Removed browser-use source paths and linking logic.
- `**scripts/setup.sh**` -- Removed browser-use installation step; renumbered from 8 steps to 6.

### Documentation

- `**README.md**` -- Removed browser-use from Quick Start, Local Setup, Manual Installation, Verify Installation, project structure tree, Tool Comparison table, and Skills Index.

### Why

`browser-use` was optional and never the default exploration path. Removing it simplifies the Docker image, reduces build time, and eliminates a Python dependency that is no longer needed.

---

## Default to Playwright CLI -- 2026-03-19

**PR:** [#7](../../pull/7) `playwright-cli`

### What Changed

This update makes `playwright-cli` the default browser exploration path across the scaffold, adds isolated browser-cache handling for `@playwright/cli`, and aligns setup/docs around the new workflow.

### AI Rules and Instructions

- **New `playwright-cli` skill/instruction set** -- Added mirrored skill docs under `.claude/skills/playwright-cli/`, `.cursor/skills/playwright-cli/`, and `.github/instructions/playwright-cli/` with references for tracing, storage state, request mocking, video recording, session management, and running custom Playwright code.
- **Default exploration policy updated** -- `CLAUDE.md`, `.cursor/rules/rules.mdc`, and `.github/copilot-instructions.md` now direct AI assistants to use `playwright-cli` by default for UI exploration and test case creation. `browser-use` remains available only on explicit request.

### Setup and Dev Container

- `**@playwright/cli` added\*\* -- Added `@playwright/cli` to `package.json` and `package-lock.json`.
- **Dedicated CLI browser cache** -- Added `.playwright/cli.config.json`, `scripts/playwright-cli.sh`, and `scripts/install-playwright-cli-browsers.sh` so `playwright-cli` uses a separate browser cache from `@playwright/test`.
- **CLI linking support** -- Added `scripts/link-cli.sh` to link `playwright`, `playwright-cli`, and `browser-use` into `~/.local/bin`.
- **Dev Container cache volumes** -- `.devcontainer/Dockerfile`, `.devcontainer/devcontainer.json`, and `.devcontainer/post-create.sh` now provision persistent mounts for `~/.npm` and `/ms-playwright-cli`, fix volume ownership on first attach, install `playwright-cli` browsers, and report both `playwright` and `playwright-cli` during verification.
- **Local setup and health checks** -- `scripts/setup.sh` and `npm run setup:check` now validate `playwright-cli` directly, keep `browser-use` optional, and document `~/.local/bin` as the main CLI PATH location.

### Documentation

- **README.md** -- Updated setup, manual install, verification, project structure, AI workflow, and troubleshooting sections to reflect the `playwright-cli` default path and separate CLI browser cache.
- `**.gitignore`\*\* -- Ignores `.playwright-cli/` runtime artifacts generated by the CLI.

### Why

`@playwright/cli` bundles a different Playwright version than `@playwright/test`, so the scaffold now treats browser exploration as a separate workflow with its own cache, scripts, and docs. This prevents cache conflicts and makes the default AI-assisted exploration path explicit.

---

## Customize Claude Code Terminal -- 2026-03-12

**PR:** [#3](../../pull/5) `Customize-Claude-Code-Terminal`

### What Changed

This update adds a custom Claude Code status line, switches to native Claude Code installation, and adds GitHub CLI to the Dev Container.

### Dev Container

- **Claude Code native install** -- Replaced `npm install -g @anthropic-ai/claude-code` with the native installer (`curl -fsSL https://claude.ai/install.sh | bash`). Removes the npm dependency and installs as the `pwuser` user at `~/.local/bin`.
- **GitHub CLI added** -- Installed `gh` in the Dockerfile. Required by the status line script for PR status display. Version check added to `post-create.sh`.

### Claude Code Custom Status Line

- `**.claude/scripts/status_line.py`\*\* -- New custom status line renderer using a Gruvbox Dark color palette. Displays git branch (with dirty indicator), PR review status (via `gh` CLI), workspace directory, active Claude model, session duration, cumulative API cost, lines changed, and a visual context window usage bar scaled to the autocompact threshold.
- `**.claude/settings.local.json**` -- Local settings file configuring the status line command.

### Documentation

- **README.md** -- Added "Claude Code Custom Status Line" section with setup instructions, segment reference table, and example output. Updated project structure tree to reflect `.claude/scripts/` and `settings.local.json`. Updated Dockerfile description to note native install.

---

## Align Skills and Scaffold Code -- 2026-03-06

**PR:** [#2](../../pull/2) `update-api-testing-skills`

### What Changed

This update brings the AI-assisted development skills and scaffold code into full alignment. The changes span all three IDE rulesets (Claude Code, Cursor, GitHub Copilot) and the scaffold's source files.

### Skill Files Updated

- **api-testing** -- Expanded with Comprehensive Testing Flow coverage matrix, DELETE step example, and `expect(createdUser).toBeTruthy()` assertion pattern. Fixed a trailing `|` formatting artifact.
- **type-safety** -- Added `z.ipv4()`, `z.base64()` validators to the reference table. Added `z.object().merge()` removal note, `z.looseObject()`, and `z.infer` to `zOutput` migration guidance. Updated schema example to use `zod/v4` imports.
- **selectors** -- Removed JSDoc from locator getter examples to match the "No JSDoc on Locators" rule.
- **Copilot instructions** (api-testing, type-safety) -- Synced with the expanded content from Claude/Cursor skills.

### Scaffold Code Aligned with Rules

- **Zod imports** -- Schema files (`userSchema.ts`, `errorResponseSchema.ts`) now use `import { z } from 'zod/v4'` and `zOutput<>` instead of the Zod 3 compat `'zod'` + `z.infer<>`.
- **No JSDoc on locators** -- Removed JSDoc comments from all locator getters in `app.page.ts` and `navigation.component.ts`. Action methods retain their JSDoc as required.
- **helper-fixture.ts** -- Updated comment to reference `zOutput<>` instead of `z.infer<>`.

### Formatting

- Prettier-formatted markdown tables across `CLAUDE.md` and skill files for consistent readability.

### Why

The scaffold is a template -- its code should be the reference implementation of the rules it teaches. These changes close the gap between "what the skills say" and "what the code does," so AI assistants generate code that matches the scaffold from day one.

---

## Initial Commit -- 2026-02-25

**Commit:** `b9e96f7`

### What Changed

Initial release of the Playwright Scaffold with the full AI-assisted development architecture.

### Included

- **Orchestrator rules** -- `CLAUDE.md`, `.cursor/rules/rules.mdc`, `.github/copilot-instructions.md` with MUST/SHOULD/WON'T constitution
- **13 AI skills** -- Mirrored across `.claude/skills/` and `.cursor/skills/`: api-testing, browser-use, common-tasks, config, data-strategy, enums, fixtures, helpers, page-objects, refactor-values, selectors, test-standards, type-safety
- **Fixtures** -- `test-options.ts` (single import point), `page-object-fixture.ts`, `api-request-fixture.ts`, `helper-fixture.ts`
- **Page objects** -- `AppPage` with `NavigationComponent` composition
- **Zod schemas** -- `UserResponseSchema`, `LoginRequestSchema`, error response schemas (400, 401, 403, 404)
- **Test data** -- `user.factory.ts` (Faker + Zod), `invalidCredentials.json` (static boundary data)
- **Tests** -- Functional login (`@smoke`, `@regression`), API login (`@api`), E2E (`@e2e`), auth setup
- **Enums** -- Messages, ApiEndpoints, StorageStatePaths, Roles
- **Dev Container** -- Dockerfile with Playwright browsers, Python, browser-use CLI, Claude Code
- **Configuration** -- `playwright.config.ts`, ESLint, Prettier, Husky, environment management
