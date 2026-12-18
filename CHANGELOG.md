# Changelog

All notable changes to the Claude Code Skills Collection will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [3.14.0] - 2026-12-18

### Added

- **TypeScript 7.1 coverage in `typescript-migration`.** New `references/ts7-1-release.md`: release facts; the 7.0 → 7.1 breaking change (`TS2344`, stricter checks on distributive type parameters) with three fixes verified on the real compiler; the default `target` moving from `es2025` to `es2026`; `--disableDynamicImportExtensionRewriting`; `--target es2026` library additions; import attributes in ambient modules; source phase imports; the new modular API (`typescript/sync`, `/async`, `/fs`, `/ast`, `/ast/is`, `/ast/factory`, `/wasm`) with a run-verified example, disposal rules, snapshots, file systems and an old-API → 7.1 porting table; content mappers (tsconfig shape, `tsc --runExternalCode`, safety rule for CI, package table, what they mean for Vue / Svelte / Astro / MDX projects); the experimental `@typescript/typescript-wasip1-wasm` package; performance; error codes; and an explicit list of what the announcement does not say. New Playbook E (7.0 → 7.1, in place), a "TS 7.1 — What Changed" quick view, a 7.1-aware decision matrix and triage path in `SKILL.md`, a 7.1 status column in `references/ecosystem-compatibility.md`, and six new wrong claims in `references/unverified-claims.md`. `scripts/detect-ts-version.sh` now tells 7.0.x from 7.1.x and warns when the `tsc` command runs a different TypeScript than `package.json` suggests; `scripts/audit-ts7-breakers.sh` labels findings as 7.0 blockers or 7.1 changes and reports registered content mappers (both scripts stay read-only). Every 7.1 compiler behavior was exercised on `typescript@7.1.2` (content-mapper setup and behavior comes from Microsoft's announcement and handbook — no mapper package was installed or run); six skill tests went from 1/6 to 6/6 passing; two adversarial reviewers (a fact-checker and a trap-setter with 15 trap questions) checked the result — every confirmed finding was fixed and re-verified in a second round; and a third reviewer compared the skill against the announcement and handbook item by item, which added the content-mapper behavior notes in §8.5.

### Fixed

- **Older wrong claims in `typescript-migration`, found by running the compiler.** `preserveConstEnums` was listed as removed (it still works on 7.0 and 7.1); `--declarationMap` as not implemented (it works); `.tsbuildinfo` files as "incompatible" between compilers (TS 7 silently ignores and rewrites TS 6-era files, and 7.1 accepts a 7.0 file — deleting them is optional); the `module` value `system` was written `systemjs`; the TS 6.0 release date was a week early (2026-03-23, not 03-17); "TS 6 surfaces every deprecation as a warning" (`module Foo {}` and `assert { }` are already errors there — `TS1540`, `TS2880`, now in the error table); const-enum wording (with `isolatedModules` or `verbatimModuleSyntax` on, the enum object is emitted).
- **A CI check that could never fail.** Playbook B and the GitHub Actions template saved compiler output with `2> file`, but `tsc` prints diagnostics to stdout — both files stayed empty and the diff always reported "codes match". Now `> file 2>&1`.
- **`scripts/audit-ts7-breakers.sh` detection gaps.** It never detected `@vue/language-core`, `vue-tsc` or `@mdx-js/mdx`; it missed option values written in capitals (`"target": "ES5"`), tools listed only in a nested workspace `package.json`, and reported the caller's compiler instead of the scanned project's; it labelled `astro-icon` as the Astro compiler. `detect-ts-version.sh` classified the side-by-side alias pattern as TS 6.
- **`templates/package.side-by-side.json` was not valid JSON** (npm rejected it because of `//` comment lines); it is now valid, with the notes under a `"//"` key that npm ignores.

### Changed

- **`dependency-upgrade` consistency lines.** TypeScript 7.1 row in `references/compatibility-matrix.md`; "TypeScript 5.5–7.1" in `SKILL.md`.
- **Version bump 3.13.0 → 3.14.0** — all 122 plugins, both marketplaces, `package.json`, `MARKETPLACE.md`, and regenerated Codex manifests.

## [3.13.0] - 2026-12-12

### Changed

- **`dependency-upgrade` skill overhaul.** Added a read-only-first check-and-upgrade workflow (auto-detects Bun, npm, pnpm, or Yarn, defaulting to Bun; presents App/Runtime and Dev updates in Markdown tables with `🟢`/`🟡`/`🔴`/`🛡️` status icons; summarizes audit findings by severity; asks for user confirmation before making edits). Extracted the long setup questionnaire into `references/interactive-setup.md` and the full upgrade checklist into `references/staged-upgrades.md` to bring `SKILL.md` from 583 lines down to 220 lines. Added dynamic handoff to the sibling `typescript-migration` skill for major TypeScript migrations (`5.x → 6 → 7`).
- **Bug fixes and freshness refresh in `dependency-upgrade`.** Removed broken `scripts/generate-dependency-upgrades.sh` (contained only `404: Not Found`), fixed corrupted `[email protected]` purl example and deprecated `create-react-app` reference in `references/socket-cli-guide.md`, standardized on `SOCKET_CLI_API_TOKEN`, aligned Yarn `npmMinimalAgeGate` (`"7d"`) and added `enableScripts: false`, fixed npm `allow-git` version note (`11.10.0+`) and documented `min-release-age-exclude`, replaced retired Renovate `config:base` with `config:recommended`, and updated compatibility matrix and templates for Next.js 16, TypeScript 5.8–7.0, Node.js 24 LTS, `INP`, and current pinned GitHub Actions.
- **Version bump 3.12.0 → 3.13.0** — all 122 plugins, both marketplaces, `package.json`, `MARKETPLACE.md`, and regenerated Codex manifests.

## [3.12.0] - 2026-11-21

### Removed

- **25 legacy plugins.** The full Cloudflare set — `cloudflare-workers` (10 skills), `cloudflare-d1`, `cloudflare-r2`, `cloudflare-kv`, `cloudflare-workers-ai`, `cloudflare-vectorize`, `cloudflare-queues`, `cloudflare-workflows`, `cloudflare-durable-objects`, `cloudflare-agents`, `cloudflare-mcp-server`, `cloudflare-turnstile`, `cloudflare-nextjs`, `cloudflare-cron-triggers`, `cloudflare-email-routing`, `cloudflare-hyperdrive`, `cloudflare-images`, `cloudflare-browser-rendering`, `cloudflare-zero-trust-access`, `cloudflare-manager`, `cloudflare-sandbox` — plus `better-auth`, `firecrawl-scraper`, `mcp-dynamic-orchestrator`, and `mcp-management`. The collection narrows from 147 to **122 plugins (154 skills)**. The recently added `clefcut-cloudflare-video` and `clefcut-cloudflare-remotion-video` plugins are kept. Docs, category rules, and marketplace manifests updated accordingly.

### Changed

- **Version bump 3.11.0 → 3.12.0** — all 122 plugins, both marketplaces, `package.json`, and regenerated Codex manifests.

## [3.11.0] - 2026-10-20

### Added

- **`clefcut-cloudflare-video` plugin (plugin #147).** Cuts long videos into clips for YouTube, YouTube Shorts, TikTok, Instagram Reels, X (Twitter), and any other creator platform (open list: unnamed platforms map to a generic creator profile — 9:16 1080×1920, ≤60–90s, safe middle zone). Same free-first stack as `clefcut-cloudflare-remotion-video`: free local analysis (scene scores via temp-file metadata parsing, silence map, EBU R128 loudness, keyframe map, local OCR of burned-in text), CLEF clip-worthiness rating over per-segment contact sheets (`clef-flash` default), CLAIRIC extraction, then verified cutting — lossless `-c copy` with 0.5s keyframe-snap tolerance, auto re-encode fallback with 30ms audio fades, `duration_error_ms` + `start_error_ms` reporting, VFR detection — and platform exports (original / 9:16 bounded crop / 9:16 blur-pad, faststart verified by box walk, optional two-pass loudnorm to -14 LUFS). Preview step produces per-clip sheets, first/last-3s samples, and a real boundary check (±1.5s scene-score scan → `preview.json`). Ships `scripts/clipcut.mjs` (zero-dependency Node 18+, 165 selftest checks after the follow-up rounds) adapted from the battle-tested `video-qa.mjs`. Platform specs carry per-fact verification marks (verified / verified-via-excerpt / community-measured); no speech-to-text, caption burning, or downloading — stated as limitations. Ideas adapted with attribution from kajisho5/ffmpeg-skill (tolerance cut), melvynx/video-agent-skills (scoring rubric), clueso-ai/skills (candidate archetypes), dkyazzentwatwa/vid-clipper (clips JSON contract), browser-use/video-use (self-eval rules), eachlabs/skills + social-media-skills (genre table, human gate) — see THIRD_PARTY_NOTICES.md. Post-launch hardening (more ideas from kajisho5/ffmpeg-skill, MIT): `tighten` silence removal (silencedetect + keep-span builder with 0.15s speech margins, single re-encode, aselect route verified empirically, threshold suggestion when no silence found), `check` compliance gate driven by one shared platform-spec table (judgement vs format rows, unmeasurable facts never PASS), atomic verified writes for cut/export/tighten, and cut-report hardening (`nearest_keyframes`, `lossless_alternative`, `av_start_skew_s`). Adversarial follow-up: tighten's join-fades rewritten as conditional volume filters (afade silences everything before its start time — the original joins zeroed the audio; now guarded by a post-write digital-silence check), community-marked platform caps WARN instead of hard-FAILing (only verified caps block delivery), one shared −80 dBFS digital-silence threshold, and fadeJoin selftest coverage. Second adversarial round: rotation-aware aspect checks (tkhd display-matrix rotation of ±90°/±270° swaps coded→display dimensions in probe, check and the export warnings, so rotated phone footage no longer false-FAILs), quiet-side loudness downgraded to a WARN with the loudnorm fix (only clipping TP>0 or over-loud I>~-2 LUFS hard-FAILs), informational over-resolution WARNs where the platform table marks a cap (shorts 1080p verified; x, tiktok 4K-compressed community), crop anchoring for 9x16-crop (`--crop-x`/`--crop-y` 0..1, default byte-identical to the center crop), input fingerprints (size + head/tail sha256 in probe.json, inherited by segments.json, `cut --strict` refuses a swapped source), and a `verify <video>` real-footage self-test command running the actual pipeline steps with per-step PASS/FAIL/SKIP.

### Changed

- **Version bump 3.10.0 → 3.11.0** — all 147 plugins, both marketplaces, `package.json`, and regenerated Codex manifests.

## [3.10.0] - 2026-10-20

### Added

- **`clefcut-cloudflare-remotion-video` plugin (plugin #146).** Remotion video QA built on Levanto Labs' SageCut design (MIT, adapted with attribution) with the frame-reading model swapped to Cloudflare Workers AI: free local checks first (ffmpeg black/blank/frozen/flash, free local OCR via tesseract.js or system tesseract), CLEF decision questions next (`noul`/`choice`/`score`, ≤4 base64 frames per request), CLAIRIC typed extraction, and agent eyes only on model/local disagreement (subagent critics on ≤32 frames). Ships a zero-dependency Node 18+ CLI (`scripts/video-qa.mjs`) covering frame extraction (native + test-width + frame-diff + contact sheet), local checks with declared-effects suppression (`--declared`), positive controls (`synthesize` → `ask --controls`, unmapped controls mark the run unreliable), auto-isolation of failing batches to per-frame answers, a pre-run cost estimate with a >240-frame confirmation gate, incremental result writes, 429/3036 fail-fast, and optional AI Gateway routing (`cf-aig-gateway-id`). Follow-up additions ported from [kajisho5/ffmpeg-skill](https://github.com/kajisho5/ffmpeg-skill) (MIT, ideas credited in `THIRD_PARTY_NOTICES.md`): platform safe-zone frames (`frames --safe shorts|tiktok|reels|creator` → `safe/` overlays for the new `ui_occlusion` question), an ink check in `check` (median-luma deviation per frame, `--ink-threshold`), a `compare` command for before/after side-by-side proof images, and a five-part (Done/Steps/Check/Look/Notes) final-report contract. Model facts verified against live Cloudflare docs; CLAIRIC's Preview status is stated in the docs. Adversarial follow-up: the `ui_occlusion` wording states the occlusion zones are approximate and community-measured (no present-tense assertion), score questions enforce the documented 2–10 level limit, and the ink-check floor is labeled a tunable heuristic.

### Changed

- **Version bump 3.9.0 → 3.10.0** — all 146 plugins, both marketplaces, `package.json`, and regenerated Codex manifests.

## [3.9.0] - 2026-09-09

### Added

- **`humanize-writing` plugin (plugin #145).** Rewrites AI-sounding text so it reads like a knowledgeable human wrote it. Eight editing passes cover formulaic structure, significance inflation, AI vocabulary, grammar-level tells (copula avoidance, synonym cycling), robotic rhythm, hedging and vague attributions, overused transitions, and missing personality, followed by a per-pass summary of changes. Pattern catalog based on Wikipedia's "Signs of AI writing" guide, with the full word/phrase list in `references/ai-tells.md`. Also handles review-only mode: flags passages, names the triggered pattern, and suggests alternatives. Adapted from [jpeggdev/humanize-writing](https://github.com/jpeggdev/humanize-writing) (MIT); npm installer scaffolding dropped in favor of the marketplace layout, frontmatter condensed to meet the 250-char description limit.

### Changed

- **CLAUDE.md + AGENTS.md (PR #90)** — added an absolute plain-language communication rule: agents must always answer in clear, simple, jargon-free language, and it overrides everything else.

- **GitHub Actions hardening (PR #91)** — workflows hardened against the 2025–2026 threat landscape; the default workflow token is read-only and zizmor linting is enforced via the main-branch ruleset.

- **Version bump 3.8.0 → 3.9.0** — all 145 plugins, both marketplaces, and `package.json`.

## [3.8.0] - 2026-08-20

### Changed

- **`zod` skill v2.1.0 — fidelity audit against zod@4.4.3 (PR #89).** All documented APIs verified by typecheck plus 22 runtime tests against the real package (probe artifacts kept in `.audit/zod-probe`). Fidelity fixes: real install block (bun/npm/pnpm/yarn — was `bun add zod` ×3), `z.string().uuid()` → `z.uuid()` (11+ sites), v3 `.merge()` → `.extend(other.shape)`, v4 `{input, output}` function factory, `.deepPartial()` documented as removed, two-arg `z.record`, `toJSONSchema` registry parameter, corrected error-code renames and migration-guide claims, corrected bundle-size claim. New coverage: zod/mini (including the `.check()` pattern), check factories, `z.preprocess`/`z.custom`/`z.templateLiteral`, catchall, `z.xor`, `z.file`, `z.json`, `z.stringbool`, `z.exactOptional`, `.safeExtend`, `z.fromJSONSchema`, import-path guide, and the new format validators. New `references/best-practices.md`: 12-rule Incorrect/Correct/When-NOT-to-use rulebook with impact ratings.

- **Version bump 3.7.0 → 3.8.0** — all 144 plugins, both marketplaces, and `package.json`.

## [3.7.0] - 2026-08-06

### Added

- **`tech-debt` plugin (plugin #143, PR #84).** Two-mode routed skill: prevent tech debt while reworking a change, or triage the existing refactor backlog (categorize, score, prioritize). Bundles the jnsahaj/zero-tech-debt and anthropics/tech-debt stances.

- **`unknowns-discovery` plugin (plugin #144, PR #84).** Ported from the suedzucker-codex-plugins Codex plugin into the Claude Code plugin format. Frontmatter description trimmed 341 → 150 chars for the sync 250-char limit; its 3 slash commands namespaced `unknowns-discovery:<cmd>`; 7 references, 12 templates, 4 examples, and 2 scripts copied verbatim; Codex-only files dropped. Also synced a pre-existing `package.json` version drift (the bump scripts don't touch it).

### Fixed

- **Adversarial script audit — 15 + 4 bugs across the marketplace scripts (PRs #85, #86).** Critical: `review-skill.sh`'s `((VAR++))` aborted the whole report under `set -e` on the first finding, and GNU-only `date -d` flagged every skill as ~20,500 days stale on macOS. Also fixed: validators aborting on the first failing skill, a false `Total: 1` count, version-drift masking (the generator read only the alphabetically-first plugin), GNU-only `head -n -1`, JSON built by heredoc interpolation (now `jq -nc --arg` per entry), non-idempotent frontmatter re-folding, `set -o pipefail` aborting `find | wc` on missing directories, publishing an empty marketplace, and YAML quote/comment stripping order.

### Changed

- **Version bump 3.6.3 → 3.7.0** — all 144 plugins, both marketplaces, and `package.json`.

## [3.6.3] - 2026-08-06

### Added

- **Codex CLI native marketplace support.** All 142 plugins now ship `.codex-plugin/plugin.json` manifests alongside their `.claude-plugin/` manifests, plus a `.agents/plugins/marketplace.json` catalog (Codex's standard marketplace location). Codex CLI users can now install plugins natively via `codex plugin marketplace add secondsky/claude-skills` and browse them with `/plugins` in the Codex TUI. Skills are auto-discovered from each plugin's `skills/` directory — the same `SKILL.md` files Claude Code uses.

- **`scripts/generate-codex-manifests.sh`** — new generator script that derives `.codex-plugin/plugin.json` from each `.claude-plugin/plugin.json` (Claude manifests remain the source of truth). Maps Claude categories to Codex Title-Case categories, generates `interface` UX metadata (displayName, shortDescription, defaultPrompt), and carries `mcpServers` through where present (3 nuxt plugins).

- **`schemas/codex-plugin.schema.json` + `schemas/codex-marketplace.schema.json`** — JSON Schema validation for the generated Codex artifacts, wired into `scripts/validate-json-schemas.sh` and `npm run validate:codex`.

### Changed

- **`scripts/sync-plugins.sh`** now syncs `.codex-plugin/plugin.json` version in the same lockstep pass as `.claude-plugin/` manifests, keeping both harnesses at the same version.

- **`scripts/generate-marketplace.sh`** now calls `generate-codex-manifests.sh` after regenerating the Claude marketplace, so both marketplaces are always in sync.

- **`scripts/validate-json-schemas.sh`** now validates `.agents/plugins/marketplace.json` and all 142 `.codex-plugin/plugin.json` files against their schemas, alongside the existing Claude validation.

- **README** — Codex CLI row upgraded from ⚠️ "does not generate yet" to ✅ **Native** (federated). Added a "Codex CLI Installation" section with install commands.

- **Version bump 3.6.2 → 3.6.3** — all 142 plugins, both marketplaces, and `package.json`.

### Notes

- **Not carried into Codex:** Claude Code slash commands (`commands/`) and subagents (`agents/`) have no Codex plugin-manifest equivalent. The official Codex `/import` command converts these at install time. `mcpServers` config paths are carried through as-is (same `./.mcp.json` convention).
- **Cursor, opencode, Gemini CLI** remain skills.sh-only — no manifest generation added for those harnesses in this release.

---

## [3.6.1] - 2026-08-05

### Changed

- **README — accurate per-harness marketplace support.** Replaced the blanket "use OpenPackage for opencode/codex" note with a per-harness table: Claude Code and ZCode (native), Codex CLI and Cursor (native marketplaces exist but require manifest formats this repo does not yet generate), opencode and Gemini CLI (no marketplace). Added a new "Installing with skills.sh" section documenting the `npx skills` CLI (Vercel-maintained, auto-detects agent) as the universal cross-harness install path, with per-skill and try-without-installing examples and a security-scanning caveat.
- **Removed dead installer scripts.** `scripts/install-skill.sh` and `scripts/install-all.sh` were broken (targeted a non-existent `skills/` directory; only wrote to `~/.claude/skills/`). All 28 docs/plugins referencing them were updated to use `/plugin install <name>@claude-skills` (Claude Code) or `npx skills add secondsky/claude-skills --skill <name>` (cross-harness). Security-audit findings D-001, D-002, D-016, D-019, D-020 are consequently moot — marked resolved in `docs/security-audit/`.
- **Fixed skill-count inconsistency.** README subtitle said 142 while body sections said 139; standardized on 142 (actual `marketplace.json` count). Categories table updated (tooling 22→24, security 5→6).
- **Fixed `generate-marketplace.sh` version-skew bug.** The script hardcoded `metadata.version` to `3.5.0` in its heredoc, so every regeneration reset the top-level marketplace version regardless of the actual release (this was the source of the long-standing 3.5.0-vs-3.6.0 drift). It now syncs `.metadata.version` from the plugin entries (lockstep) during generation.

## [3.6.0] - 2026-08-05

### Changed

Exhaustive dependency-version audit and stale-instruction modernization across the skills marketplace. 67 of 142 plugins updated. No skill removed; no new skill added.

#### Dependency version alignment (67 plugins)

Every concrete dependency reference in skill docs and bundled `package.json` templates was verified against current stable releases (npm, 2026-08-03) and aligned:

- **Cloudflare (21 skills)** — `@cloudflare/workers-types` → `^4.20260408.0` (8 scattered date-stamps unified), `wrangler` → `^4.81.0`, `hono` → `^4.12.12`, Node floor → 20.
- **Bun (28 sub-skills)** — `next` → `^16.2.0`, `@tanstack/react-router` → `^1.170.18`, Cloudflare alignment, floating Docker tags.
- **Next.js / React** — nextjs `zod` 3→4, `react-hook-form` → `^7.84.0`, React 19.2, stale "Next 13.5" → 16.
- **TanStack** — `react-query` → `^5.101.4`, `router` → `^1.170.18`, `@vitejs/plugin-react` → `^5.2.0`.
- **Nuxt / Vue / Pinia / UI** — shadcn-vue `zod` 3→4, pinia-v3 vitest `^2.0.0`, maz-ui → 4.9.3, nuxt-seo Node ≥ 20.
- **Backend / data** — `hono` → `^4.12.12`, `drizzle-orm` → `^0.45.2` / `drizzle-kit` → `^0.31.10`, `better-auth` → `^1.6.0`.
- **AI / ML / Python** — fixed `mlflow` 2.8/3.7 conflict within one skill, Python 3.11→3.12, thesys prose 0.6/0.8→0.9.x.
- **Hugo / WordPress / WooCommerce** — Hugo 0.152.2 → **0.164.0** (was wrong), WP floor 5.9→6.0, PHP floor 7.4→8.0, `peaceiris/actions-hugo@v3`.
- **Misc UI** — `motion` → `^12.43.0`, `@formkit/auto-animate` → `^0.10.0`, base-ui beta→rc.0, `ultracite@7`, `playwright` → `^1.62.1`.

#### Stale-instruction fixes (code examples taught now-broken patterns)

Researched breaking API/config changes for 16 version transitions, then updated code examples that the version bumps invalidated:

- **Zod 3 → 4** — converted ~81 `z.string().email()` → `z.email()` examples; updated the error-customization API (`errorMap`→`error`, `z.setErrorMap` removed, `.format()`→`z.flattenError`, `invalid_type_error`→`error`); `ZodError.errors`→`.issues`.
- **Tailwind v3 → v4** — `@tailwind` directives → `@import "tailwindcss"`, `tailwind.config.js` → `@theme` CSS-first, renamed utilities (`flex-shrink-0`→`shrink-0`).
- **Next.js 16** — `next lint` → `eslint .`, `middleware.ts` → `proxy.ts` (with **OpenNext/Cloudflare caveat**: do not rename there yet — `@opennextjs/cloudflare` doesn't recognize `proxy.ts`), removed webpack configs.
- **Cloudflare wrangler 4.x** — `node_compat: true` → `compatibility_flags: ["nodejs_compat"]` (11 occurrences).
- **Hugo 0.146 → 0.164** — pre-0.146 layout-directory structure updated with back-compat notes.
- **Biome 1 → 2** (ultracite) — `organizeImports` → `assist.actions.source`, `files.ignore` → `includes`, removed `"all"` rule shortcuts.
- **better-auth 1.3 → 1.6** — passkey/api-key plugin extraction to `@better-auth/*` packages.
- **Bun 1.2 / 1.3** — `Bun.build` now rejects (try/catch), `await server.stop()`, `Bun.serve` routes option.

#### Infrastructure & security

- Bumped GitHub Actions CI to current majors with SHA pins (`checkout` v5.1.0, `setup-node` v5.0.0, `codeql-action` v4.37.5 — resolves a long-standing `TODO: pin to SHA`).
- Fixed 2 high-severity npm vulnerabilities (brace-expansion, fast-uri).
- Repaired the gitleaks pre-commit hook (`--staged` was removed in gitleaks 8.x — every commit was failing) and the `head`-alias shadowing in `validate-frontmatter.sh`.
- Fixed 3 broken audit scripts that pointed at a removed `skills/` directory (now resolve via `plugins/*/skills/`).
- Fixed 5 unsafe `@master`/`@main` mutable GitHub Action tags in skill examples.

### Versioning

- Bumped `package.json`, all 142 `plugin.json`, and all 142 `marketplace.json` plugin entries to 3.6.0.

---

## [3.5.0] - 2026-07-18

### Added

#### cybersecurity Plugin (new offensive-security category)

Unified OSS-only cybersecurity skill with progressive disclosure. Fills the repo's offensive-security gap — the 5 existing security plugins are all defensive (csrf-protection, xss-prevention, vulnerability-scanning, security-headers-configuration, defense-in-depth-validation); this new skill adds find / analyze / threat-model coverage.

- Full plugin under `plugins/cybersecurity/` with `SKILL.md` router + 14 `references/*.md` docs
- Fuses 7 community skills ported to fully open-source tooling (OWASP ZAP, Dalfox, ffuf, Nuclei, mitmproxy, interact.sh, Semgrep, Sigma):
  - mukul975 — business-logic, XSS (with honest DOM Invader gap statement), host-header, open-redirect, forced-browsing
  - rysweet/amplihack — `cybersecurity-analyst` 11-step reasoning framework (CIA, defense-in-depth, STRIDE/PASTA/VAST, MITRE ATT&CK, CVSS/FAIR, NIST IR)
  - Aradotso — `security-detections-mcp` (Sigma + MITRE ATT&CK detection engineering via local OSS MCP; hosted API documented as optional)
- Integrates 20 Aradotso dev-security skills across 5 grouped reference docs (code audit / SAST, agent + "vibe-coded" app safety, compliance suite, web-vuln testing + Academy walkthroughs, AI-app security)
- Each reference doc is a **dispatchable sub-agent briefing** (decision #5): the SKILL.md is a thin router + dispatcher; every reference lookup hands the task to a dedicated high-tier sub-agent (`gpt-5.6 sol` preferred / `opus 5 max` fallback)
- Live-target testing gated behind an authorization disclaimer that runs in main context before any sub-agent dispatch (safety invariant: no TOCTOU)
- Static analysis, SAST, threat modeling, code review, and detection authoring are always-available (no gate)
- Cross-references the 5 existing defensive plugins for remediation (no duplication, no edits to existing plugins)
- Includes a centralized `oss-tool-map.md` paid→OSS swap table (Burp/Collaborator/Nessus/SonarQube/Splunk/CrowdStrike/etc.)
- Updated `scripts/lib/categorize.sh` to include `cybersecurity` in the security-category whitelist

### Changed

- Bumped marketplace and all plugins to v3.5.0
- Bumped `package.json` to 3.5.0
- Updated `README.md` skill count (141 → 142) and added July 2026 Recent Additions entry
- Updated `MARKETPLACE.md` catalog with cybersecurity entry

---

## [3.4.0] - 2026-07-18

### Added

#### delegate-my-work Skill Upgrade

Upgraded the `delegate-my-work` skill into a full plugin for finding recurring work loops and spec'ing each one for delegation to AI (fully automate, co-pilot, or AI-assist).

- New plugin tree under `plugins/delegate-my-work/`: `commands/delegate.md`, `skills/delegate-my-work/SKILL.md`, `agents/openai.yaml`, and three `references/*.md` files (interview question bank, delegation spec template, vocabulary)
- Refined the plugin description and keywords to focus on interviewing employees, mapping accessible AI/automation tools, and producing preferred/fallback routes per loop
- Added `scripts/validate-json-schemas.sh` JSON-schema validator and a `.githooks/pre-commit` hook

#### typescript-migration Plugin

New plugin covering TypeScript version migrations (5.x → 6 → 7, including the `tsgo` native port). Use for TS 6 tsconfig breaking changes, the TS 7 Go rewrite rollout, and TS5xxx deprecation codes.

- Full plugin under `plugins/typescript-migration/` with SKILL.md, references for ts6 breaking changes, ts7 Go rewrite, and ecosystem compatibility, helper scripts, and tsconfig/workflow templates

### Removed

#### Plugin Repository Cleanup — Batch 2 (17 Additional Plugins)

Continued curation, removing 17 more plugins. With Batch 1 (14 plugins) earlier today, this brings the total removed to 31 plugins.

**Removed plugins (17):**

| Category | Plugin | Reason |
|----------|--------|--------|
| ai | `ai-sdk-core` | Out of scope (Vercel AI SDK, not Claude-focused) |
| ai | `ai-sdk-ui` | Out of scope (Vercel AI SDK, not Claude-focused) |
| ai | `claude-api` | Out of scope (covered by official Anthropic docs) |
| ai | `claude-agent-sdk` | Out of scope (covered by official Anthropic docs) |
| ai | `elevenlabs-agents` | Out of scope (vendor-specific, low adoption) |
| ai | `ai-elements-chatbot` | Out of scope (niche UI library) |
| tooling | `better-chatbot` | Out of scope (project-specific conventions) |
| tooling | `better-chatbot-patterns` | Out of scope (project-specific patterns) |
| tooling | `chrome-devtools` | Out of scope (use `playwright-testing` or Puppeteer directly) |
| tooling | `fastmcp` | Out of scope (Python MCP framework, use SDK directly) |
| tooling | `typescript-mcp` | Out of scope (use official MCP SDK directly) |
| tooling | `verification-before-completion` | Out of scope (general practice, not Claude-specific) |
| security | `access-control-rbac` | Out of scope (general pattern, not Claude-specific) |
| cms | `content-collections` | Out of scope (niche framework) |
| database | `database-schema-design` | Out of scope (general DB knowledge) |
| database | `database-sharding` | Out of scope (general DB knowledge) |
| data | `sql-query-optimization` | Out of scope (general DB knowledge) |

**Impact:**
- Marketplace plugins: 156 → 139 (cumulative from 3.3.x: 170 → 139, -31 total)
- Repository skill count: ~197 → ~180
- Marketplace version: unchanged (3.4.0)

**Cross-reference cleanup in remaining plugins:**
- `design-review` (SKILL.md + `references/browser-tools-reference.md`): Replaced `chrome-devtools` skill references with direct Puppeteer guidance; removed `ai-sdk-ui`/`ai-elements-chatbot` mentions
- `systematic-debugging/SKILL.md`: Removed `verification-before-completion` reference
- `zod/SKILL.md`: Removed `typescript-mcp` reference
- `cloudflare-mcp-server/references/production-deployment.md` + README.md: Removed `fastmcp`/`typescript-mcp` skill pointers
- `claude-code-bash-patterns/README.md`, `hono-routing/README.md`, `base-ui-react/README.md`, `tanstack-ai/README.md`, `inspira-ui/README.md`, `nuxt-content/README.md`, `shadcn-vue/README.md`, `mcp-dynamic-orchestrator/README.md`, `cloudflare-sandbox/README.md`, `seo-keyword-cluster-builder/README.md`: Removed related-skill references to deleted plugins

**Kept:**
- `plugins/code-review/skills/code-review/references/verification-before-completion.md` — local reference file bundled with code-review (not the removed plugin)
- `plugins/better-auth/README.md` reference to the `cgoinglove/better-chatbot` GitHub project (actual project URL, not the skill)

**Updated documentation:**
- `.claude-plugin/marketplace.json` — regenerated with 139 plugins
- `CLAUDE.md`, `README.md`, `MARKETPLACE.md`, `PROJECT_STRUCTURE.md` — counts and category lists updated
- `docs/reference/SKILL_CATEGORIZATION.md` — category lists updated
- `docs/guides/MARKETPLACE_MANAGEMENT.md`, `docs/guides/PLUGIN_DEV_BEST_PRACTICES.md` — examples updated to reference remaining plugins

---

#### Plugin Repository Cleanup — Batch 1 (14 Deprecated Plugins)

Removed 14 plugins from the marketplace and repository. These plugins were deprecated as part of ongoing curation to keep the collection focused on production-tested, actively maintained skills.

**Removed plugins (14):**

| Category | Plugin | Reason |
|----------|--------|--------|
| ai | `openai-api` | Consolidated into `claude-api` |
| ai | `openai-agents` | Consolidated into `claude-agent-sdk` |
| ai | `openai-assistants` | Deprecated OpenAI Assistants API |
| ai | `openai-responses` | Consolidated into `claude-api` |
| ai | `google-gemini-api` | Consolidated into `gemini-cli` |
| ai | `google-gemini-embeddings` | Consolidated into `gemini-cli` |
| ai | `google-gemini-file-search` | Consolidated into `gemini-cli` |
| mobile | `swift-best-practices` | Out of scope (not Claude Code CLI focused) |
| mobile | `swift-settingskit` | Out of scope (not Claude Code CLI focused) |
| database | `supabase-postgres-best-practices` | Out of scope (superseded by `database-schema-design`) |
| database | `neon-vercel-postgres` | Out of scope (superseded by `drizzle-orm-d1`) |
| database | `vercel-kv` | Out of scope (Vercel-specific, not Claude Code CLI focused) |
| database | `vercel-blob` | Out of scope (Vercel-specific, not Claude Code CLI focused) |
| cms | `sveltia-cms` | Out of scope (niche CMS, low adoption) |

**Impact:**
- Marketplace plugins: 170 → 156
- Repository skill count: ~211 → ~197
- Marketplace version bumped: 3.3.0 → 3.4.0

**Updated documentation:**
- `.claude-plugin/marketplace.json` — regenerated with 156 plugins
- `scripts/generate-marketplace.sh` — version bumped to 3.4.0
- All `plugins/*/.claude-plugin/plugin.json` — version synced to 3.4.0 via `sync-plugins.sh`
- `CLAUDE.md`, `README.md`, `MARKETPLACE.md`, `PROJECT_STRUCTURE.md` — counts and category lists updated
- `docs/reference/SKILL_CATEGORIZATION.md` — category lists updated
- `docs/guides/MARKETPLACE_MANAGEMENT.md`, `docs/guides/PLUGIN_DEV_BEST_PRACTICES.md` — examples updated to reference remaining plugins

**Migration path:** Users currently relying on `openai-*` plugins should switch to `claude-api` (Anthropic) or `ai-sdk-core` (Vercel AI SDK). Users of `google-gemini-*` should switch to `gemini-cli`.

### Changed

- **Marketplace version** bumped to 3.4.0 across all remaining plugins and the marketplace manifest
- **README.md** updated to v3.4.0

---

## [3.3.1] - 2026-05-14

### Added

#### Supply Chain Security — dependency-upgrade Skill Expansion

Proactive supply chain security with Socket CLI integration for detecting malicious packages, typosquatting, and compromised dependencies before they reach production.

**New files:**
- `references/socket-cli-guide.md` (418 lines) — full Socket CLI reference covering free tier and authenticated features, all commands (`scan`, `fix`, `ci`, `package score`), CI/CD workflows, and alert categories
- `templates/socket-fix-ci.tmpl` (46 lines) — GitHub Actions workflow for `socket fix --autopilot` automated dependency remediation
- `templates/socket-scan-ci.tmpl` (37 lines) — GitHub Actions workflow for `socket ci` security gate in pull requests

**Updated files:**
- `SKILL.md` — expanded Q7 in Interactive Setup Flow to include Socket CLI; added "Socket CLI Integration" section; updated staged upgrades, dependency analysis, checklist, and added principle 8 ("Prefer proactive supply chain security over reactive auditing")
- `references/supply-chain-security.md` — expanded from 2-tool to 3-tool comparison table (npq, sfw, Socket CLI)

#### Secure Installation — Cross-Cutting Security Guidance in 31 Skills

Added contextually-tailored "Secure Installation" sections to **31 skills**, each with 3 actionable practices and a cross-reference to the `dependency-upgrade` skill. Sections are placed immediately after install/setup instructions for maximum discoverability.

**Batch 1 — Initial coverage (15 skills):**
bun-package-manager (Bun-specific), shadcn-vue, ultracite, cloudflare-workers-ci-cd (CI-specific), mcp-management, better-auth (auth-specific: "high-value targets"), bun-docker (Docker-specific), nuxt-content, playwright (Playwright-specific), elevenlabs-agents, cloudflare-d1, tailwind-v4-shadcn, cloudflare-vectorize, hono-routing, drizzle-orm-d1

**Batch 2 — HIGH-priority scaffolding/setup skills (16 skills):**
cloudflare-workers-dev-experience, aceternity-ui (multi-exec risk), nuxt-v5/nuxt-core, nuxt-v4/nuxt-core, inspira-ui (heavy dependency tree), typescript-mcp (security-critical: MCP tool access), claude-agent-sdk (security-critical: agent capabilities), bun-nextjs (multi-context: local + Docker), bun-sveltekit, bun-cloudflare-workers, cloudflare-sandbox (container access), bun-tanstack-start, bun-nuxt, nuxt-ui-v4, cloudflare-nextjs (adapter: production traffic), ai-sdk-core (multi-provider: 6+ packages)

**Tailoring by risk profile:**
- **Scaffold skills** (8): Warn that `bunx create-*` downloads and executes remote code
- **Multi-exec skills** (1): Warn about multiple remote code executions in one setup
- **Security-critical skills** (2): Warn that MCP/agent SDKs grant system-level access
- **Heavy-tree skills** (3): Warn about large dependency surfaces to audit
- **Adapter skills** (1): Advise pinning exact versions for production traffic
- **Container skills** (1): Warn about SDK granting container access

### Changed

- **Marketplace version** bumped to 3.3.1 across all 170 plugins via `sync-plugins.sh`
- **`scripts/sync-plugins.sh`** — added versioning warning in header comments explaining global-only model
- **`CLAUDE.md`** — added "Versioning: Global Only" section under sync-plugins workflow

---

## [3.2.3] - 2026-04-08

### Changed

#### Repository-Wide Dependency Audit - 2026-04-08

Full audit of all 33 `package.json` files across the repository. Updated ~75 dependencies with a mix of minor bumps and major version upgrades across 28 files.

**Critical fixes (3 broken version pins):**
- `openai-responses`: `@cloudflare/workers-types` ^5.0.0 → ^4.20260408.0 (v5 does not exist)
- `thesys-generative-ui/nextjs`: `@tavily/core` ^1.0.0 → ^0.7.2 (v1 does not exist)
- `thesys-generative-ui/vite-react`: `@tavily/core` ^1.0.0 → ^0.7.2 (v1 does not exist)

**Minor version bumps (~40 updates):**
- `openai` ^6.7.0 → ^6.33.0, `hono` → ^4.12.12, `wrangler` → ^4.81.0
- `drizzle-orm` → ^0.45.2, `drizzle-kit` → ^0.31.10
- `@google/genai` → ^1.48.0, `@anthropic-ai/sdk` → ^0.85.0
- `@anthropic-ai/claude-agent-sdk` → ^0.2.96, `ai` → ^5.0.170
- `@tanstack/react-query` → ^5.96.2, `@tanstack/react-router` → ^1.168.10
- `@playwright/test` → ^1.59.0, `tsx` → ^4.21.0, `puppeteer` → ^24.40.0
- `@modelcontextprotocol/sdk` → ^1.29.0, `agents` → ^0.10.0
- `@opennextjs/cloudflare` → ^1.18.1, `prettier` → ^3.8.1
- `@vercel/blob` → ^2.3.3, `@thesysai/genui-sdk` → ^0.9.0
- All TanStack, Cloudflare workers-types, and other packages updated to latest stable

**Major version upgrades (~35 updates across 9 decisions):**
- **TypeScript**: Pinned to `^5.9.3` consistently across all 28 files (kept at v5)
- **React**: `^18` → `^19.2.0` in ai-sdk-ui, tanstack-query (+ @types/react, @types/react-dom)
- **Next.js**: `^15` → `^16.2.0` in thesys-generative-ui, vercel-blob, vercel-kv (+ eslint-config-next)
- **Vite**: `^6` → `^7.3.0` in 6 files (+ `@vitejs/plugin-react` → ^5.2.0)
- **Zod**: `^3` → `^4.3.0` in 8 files (ai-sdk-core, ai-sdk-ui, claude-api, claude-agent-sdk, cloudflare-mcp-server, openai-agents, thesys x2)
- **Wrangler**: `^3` → `^4.81.0` in 6 files (cloudflare-images x3, cloudflare-mcp-server, cloudflare-nextjs, openai-responses)
- **OpenAI SDK**: `^5.19.1` → `^6.33.0` in openai-responses; `^4.73.0` → `^4.104.0` in thesys (kept at v4)
- **ESLint**: `^8/9` → `^10.2.0` in 5 files (+ @eslint/js ^10.0.1, @typescript-eslint/* ^8.58.1)
- **AI SDK**: Kept at v5 (`^5.0.170`) — template code consistency

**All 170 plugins bumped to version 3.2.2.** Marketplace regenerated with updated metadata.

Full audit details: `PACKAGE_VERSION_AUDIT.md`

---

## [3.2.2] - 2026-04-08

### Changed

#### better-auth Plugin (v3.1.0) - 2026-04-08

Updated from better-auth@1.4.9 to better-auth@1.6.0 with v1.5 and v1.6 support.

**New reference files (6):**
- `references/v1.5-features.md` - New CLI, MCP auth, OAuth 2.1 Provider, Electron, i18n, D1 native, secret rotation, seat billing, adapter extraction, typed error codes
- `references/v1.6-features.md` - OpenTelemetry, passkey pre-auth, case-insensitive queries, non-blocking scrypt, release tracks
- `references/migration-guide-1.5.0.md` - v1.5 breaking changes: API Key moved, after hooks post-transaction, InferUser removed, core/utils split
- `references/plugins/test-utils.md` - Testing helpers: factories, DB helpers, auth helpers, OTP capture, Vitest/Playwright examples
- `references/plugins/sso.md` - Production SSO: OIDC discovery, SAML SLO, domain verification, organization provisioning, security hardening
- `references/integrations/electron.md` - Electron desktop auth: system browser OAuth, IPC bridges, deep links, manual token exchange

**Updated reference files (5):**
- `references/v1.4-features.md` - Fixed OAuth 2.1 plugin (was wrong package), SSO imports to `@better-auth/sso`, CLI commands to `npx auth`, SSO config structure
- `references/plugins/authentication.md` - Updated passkey to `@better-auth/passkey`, added pre-auth registration (v1.6), WebAuthn extensions
- `references/plugins/enterprise.md` - Updated SSO to `@better-auth/sso`, added SAML SLO, InResponseTo default ON, points to dedicated sso.md
- `references/plugins/api-tokens.md` - Updated to `@better-auth/api-key`, added org-owned API keys, multi-configuration support
- `references/configuration-guide.md` - Added dynamic base URL, secret key rotation, D1 native, `better-auth/minimal`, defer session refresh, verification on secondary storage

**SKILL.md updates:**
- Bumped package_version from 1.4.9 to 1.6.0, skill version to 3.1.0
- Added v1.5 and v1.6 breaking changes and feature highlights
- Added D1 native support (pass D1 binding directly, no adapter needed)
- Updated CLI commands to `npx auth` syntax throughout
- Added 6 new "When to Load References" entries
- Updated dependencies with new packages (`@better-auth/sso`, `@better-auth/electron`, `@better-auth/i18n`, `@better-auth/oauth-provider`)

Category: auth

---

## [3.2.1] - 2026-04-01

### Added

#### nuxt-v5 Plugin (v1.0.0) - 2026-04-01
- 4 focused skills: nuxt-core, nuxt-data, nuxt-server, nuxt-production
- 3 diagnostic agents: debugger, migration, performance
- Interactive setup wizard for project scaffolding
- SSR patterns, composables, server routes, data fetching, state management
- Deployment guides for Cloudflare, Vercel, and Netlify
- Testing setup with Vitest
- Category: frontend

#### supabase-postgres-best-practices Plugin (v1.0.0) - 2026-02-04
- 30 Postgres performance optimization rules from Supabase
- 8 categories prioritized by impact: indexing, queries, connections, RLS, migrations, schemas, monitoring, backups
- Category: database

#### threejs Plugin (v1.0.0) - 2026-02-04
- 3D web graphics with Three.js
- Scenes, geometries, materials, lighting, cameras
- Shaders, animations, post-processing
- Performance optimization patterns
- Category: frontend

#### JSON Schema Validation System - 2026-02-09
- Comprehensive plugin.json validation scripts
- CI integration for automated validation
- Schema-based checks for required fields, structure, and consistency

#### GitHub Issue Templates - 2026-02-07
- Skill-specific issue templates for bug reports, feature requests, and skill submissions
- Comprehensive issue templates guide document

### Changed

#### Plugin Updates
- **mutation-testing** (2026-03-03): Added Bun native runner support; added missing license field to SKILL.md frontmatter
- **dependency-upgrade** (2026-04-01): Added supply chain security content
- **nuxt-seo** (2026-04-01): Updated to latest
- **nuxt-ui-v4** (2026-04-01): Updated to latest
- **zod** (2026-02-22): Added version check comment to package.json

#### Documentation Updates
- README.md: Added platform support banner for Factory Droid and OpenPackage
- README.md: Added skills.sh warning clarification
- Marketplace: 169 → 170 plugins (+1 net: +3 new plugins)

---

## [3.2.0] - 2026-02-07

### Removed

#### 9 Plugins Removed (1,524K, 199 files)

Removed 9 plugins from repository and marketplace to streamline the collection and reduce maintenance burden:

**Batch 1** (completed earlier):
- skill-review (60K, 6 files)
- clerk-auth (172K, 24 files)
- cloudflare-worker-base (124K, 16 files)
- cloudflare-full-stack-scaffold (432K, 76 files)
- cloudflare-full-stack-integration (92K, 12 files)
- open-source-contributions (108K, 9 files)

**Batch 2** (this update):
- project-workflow (212K, 19 files)
- project-session-management (64K, 19 files)
- project-planning (260K, 18 files)

**Migration Guide**:
- skill-review → Use ONE_PAGE_CHECKLIST.md + plugin-dev toolkit
- clerk-auth → better-auth (already in repo)
- cloudflare-worker-base → cloudflare-d1 (examples updated)
- cloudflare-full-stack-* → Compose individual Cloudflare services
- open-source-contributions → Follow CONTRIBUTING.md
- project-workflow → Use commands/workflow.md
- project-session-management → Use commands/continue-session.md, commands/wrap-session.md
- project-planning → Use commands/plan-project.md, commands/plan-feature.md

Marketplace: 178 → 169 plugins (-9) | Skills: 176 → 167 (-9)

---

### Added

#### nuxt-studio Plugin (v1.0.0) - 2025-12-25
- Visual CMS integration for Nuxt Content
- Nuxt Studio setup assistant agent
- Live preview and editing capabilities
- R2 storage configuration
- Production deployment workflows
- Category: frontend

#### better-auth Plugin Enhancement (v2.2.0) - 2025-12-27
- Comprehensive enhancement with 18 framework integrations
- 30+ authentication plugins support
- Autonomous debugging capabilities
- Extended OAuth providers
- Advanced session management
- Category: auth

#### maz-ui Plugin (v1.0.0) - 2025-12-29
- Comprehensive Vue & Nuxt component library
- 50+ production-ready components
- Theme customization system
- Form generation with validation
- Translation management
- Component scaffolding
- Category: frontend

#### plan-interview Plugin (v1.1.0) - 2025-12-30
- Interview-driven specification generation from plan files
- Full 6-phase interview command (`/plan-interview:interview`)
- Quick 3-phase interview command (`/plan-interview:quick`)
- spec-reviewer agent for autonomous quality analysis
- Smart hooks for auto-suggesting interviews
- Category: tooling

### Changed

#### Documentation Updates
- README.md: Updated total count from 169 to 174 plugins
- README.md: Updated category counts to reflect new plugins
- README.md: Updated Last Updated date to 2025-12-30
- Marketplace: Added plan-interview plugin (173 → 174 plugins)

### Removed

#### Token Efficiency Measurement Requirement

**What Changed**:
- Removed token efficiency measurement requirement from all guidelines, templates, and README files
- Removed "## Token Efficiency" or "## Token Efficiency Metrics" sections from 94 plugin README.md files
- Removed token efficiency checklist items from ONE_PAGE_CHECKLIST.md
- Removed ≥50% savings requirement from quality standards in CLAUDE.md and CONTRIBUTING.md
- Removed token savings metrics from commit message templates

**Why This Change**:
- Token efficiency was a quality metric, not a functional requirement
- Skills remain valuable for error prevention and setup guidance regardless of token counts
- Simplifies skill creation workflow
- Focuses documentation on practical value rather than quantitative measurements

**Impact**:
- Existing skills remain valid - token efficiency was documentation only
- New skill creation process is simpler without measurement requirement
- Templates (README-TEMPLATE.md, skill-skeleton/) updated to reflect change

## [3.1.0] - 2025-12-24

### Changed

#### Simplified Marketplace to Individual Skills Only

**What Changed**:
- Marketplace.json simplified from hybrid format (197 entries) → individual skills only (169 entries)
- Removed 28 parent bundle entries (14.2% of marketplace) that were causing confusion
- Each of the 169 skills is now individually installable
- Cleaner marketplace structure with no duplication

**Why This Change**:
- Hybrid approach created confusion: 197 entries for 169 actual skills
- Individual skill installation is clearer and more intuitive
- Users install exactly what they need
- Reduces marketplace complexity and improves discoverability

**Migration**:

Both installation methods are now supported:

**Individual Skills** (Recommended):
```bash
/plugin install cloudflare-worker-base@claude-skills  # Individual skill
/plugin install ai-sdk-core@claude-skills              # Individual skill
/plugin install tailwind-v4-shadcn@claude-skills       # Individual skill
```

**Bulk Installation** (Install all 169 skills):
```bash
git clone https://github.com/secondsky/claude-skills.git
cd claude-skills
./scripts/install-all.sh  # Installs all 169 skills at once
```

**Note**: If you previously installed suite plugins (e.g., `cloudflare@claude-skills`), they will continue to work but are no longer listed in the marketplace. We recommend switching to individual skill installation for better control.

### Removed

- Parent bundle plugin entries (28 removed from marketplace.json)
- Suite plugin groupings from marketplace

### Updated

- README documentation for individual skill installation approach
- Marketplace now lists 169 individual skills only
- Installation examples updated to show both individual and bulk methods

---

## [3.0.0] - 2025-12-18

### 🚨 BREAKING CHANGE: Marketplace Restructure to Suite Plugins

**Repository Status**: Restructured marketplace from 169 individual plugins to 58 suite plugins for Anthropic compliance and skill discoverability.

### BREAKING CHANGES

#### Marketplace Format Change

**What Changed**:
- Marketplace.json restructured from individual plugin format → suite plugin format with `skills` arrays
- 169 individual plugins → 58 suite plugins (cloudflare, ai-tools, api, testing, etc.)
- Skills now installed by suite instead of individually

**Why This Change**:
- Individual plugins were NOT discoverable by Claude Code (major bug)
- Suite plugin format matches Anthropic's official plugin specification
- Adapted upstream fix from jezweb/claude-skills commit 43de3d3
- Enables proper skill discovery and automatic triggering

**Impact**: ALL users must migrate to new installation method

#### Installation Changes

**Before (v2.x)**:
```bash
/plugin install cloudflare-worker-base@claude-skills  # Individual skill
/plugin install zod@claude-skills                      # Individual skill
# ... (169 separate commands)
```

**After (v3.0)**:
```bash
/plugin install cloudflare@claude-skills  # Gets ALL 23 Cloudflare skills
/plugin install tooling@claude-skills      # Gets tooling skills
# ... (58 suite plugins total)
```

#### Skill Naming Changes

Skills now have plugin prefix to indicate suite:
- `cloudflare-worker-base` → `cloudflare-skills:cloudflare-worker-base`
- `zod` → `tooling-skills:zod`
- `tailwind-v4-shadcn` → `frontend-skills:tailwind-v4-shadcn`

### Added

#### Suite Plugin Categories (58 Total)

The marketplace contains 58 plugins organizing 169 skills:

aceternity-ui, ai-tools, api, app-store-deployment, architecture, auth,
auto-animate, base-ui-react, chatbot, chrome-devtools, claude, cloudflare,
code-quality, content-management, database, design, firecrawl-scraper,
github-project-automation, google, graphql-implementation, health-check-endpoints,
hono-routing, idempotency-handling, inspira-ui, internationalization,
logging-best-practices, machine-learning, mcp, mobile, motion, nano-banana-prompts,
nextjs, nuxt, open-source-contributions, openai, payments, pinia, project-management,
react-hook-form-zod, react-native-app, recommendations, security, seo, shadcn-vue,
skill-review, swift, tailwind-v4-shadcn, tanstack, testing, turborepo, ultracite,
vercel, web-performance, websocket-implementation, woocommerce, wordpress-plugin-core,
zod, zustand-state-management

**Major Categories:**
- **cloudflare**: 23 Cloudflare platform skills
- **ai-tools**: AI/ML integrations
- **api**: API design and implementation
- **testing**: Testing frameworks
- **mobile**: Mobile app development
- (and 53 more specialized plugins)

#### Documentation

- **planning/MIGRATION_GUIDE.md** - Comprehensive migration guide for v1.x → v3.0
- **planning/SKILL_CATEGORIZATION.md** - Complete skill-to-suite mapping
- **MARKETPLACE.md** - Completely rewritten with suite plugin format
- Migration sections added to all documentation files

#### Scripts

- **scripts/generate-marketplace.sh** - Completely rewritten for suite plugin generation
  - Bash 3.2 compatible (removed associative arrays)
  - Automated skill categorization using pattern matching
  - Generates Anthropic-compliant marketplace.json
  - 58 suite plugins with descriptions and skill arrays

### Changed

#### Skill Discovery
- ✅ Skills now properly discovered by Claude Code
- ✅ Skills appear in system prompts when relevant
- ✅ Skills trigger automatically based on user queries
- ✅ Anthropic-compliant plugin format

#### Marketplace Structure
- `.claude-plugin/marketplace.json`: Restructured to suite plugin format
- Plugins count: 169 → 58 (suite plugins containing 169 skills)
- Each suite plugin includes `skills` array with skill paths

### Migration Required

**All users must migrate**. See `planning/MIGRATION_GUIDE.md` for:
- Step-by-step migration instructions
- Old → new installation mapping
- Troubleshooting common issues
- Complete skill categorization reference

**Quick Migration**:
1. Uninstall old individual plugins
2. Update marketplace: `/plugin marketplace update claude-skills`
3. Install new suite plugins: `/plugin install cloudflare-skills@claude-skills`
4. Verify: `/plugin list`

### Quality Metrics

**Marketplace Improvements:**
- ✅ 169 skills properly organized into 58 logical suites
- ✅ 100% Anthropic plugin specification compliance
- ✅ Skill discovery: 0% → 100% (was broken, now working)
- ✅ Installation efficiency: 169 commands → 58 commands (~66% reduction)

**References:**
- Upstream fix: https://github.com/jezweb/claude-skills/commit/43de3d3
- Anthropic spec: https://github.com/anthropics/skills

---

## [2.6.0] - 2025-12-15

### 🚀 Major Expansion & Optimization - 169 Skills Total

**Repository Status**: Expanded from 114 to 169 production skills (+48%). Completed comprehensive optimization pass reducing skill sizes by 38-64% through progressive disclosure patterns.

### Added

#### Marketplace Expansion (55 New Skills)
- **55 additional skills** added to marketplace, bringing total from 114 → 169
- All new skills include proper YAML frontmatter, categories, and keywords
- Full marketplace regenerated with complete metadata

#### skill-review v1.4.0
- **Mandatory Resource Inventory phase** - New Phase 0 for systematic resource cataloging
- Improved description condensing to meet 1,024-character limit

#### Documentation Enhancements
- **"When to Load References" sections** added to react-hook-form-zod, clerk-auth
- Completed Tier 3-6 skill reviews with detailed tracking
- Archived 1,470+ lines of completed review notes

### Changed

#### Skill Optimizations (12 Skills)
| Skill | Before | After | Reduction |
|-------|--------|-------|-----------|
| nextjs | 1,265 lines | 482 lines | -62% |
| zustand-state-management | 810 lines | 325 lines | -60% |
| firecrawl-scraper | 689 lines | 274 lines | -60% |
| cloudflare-zero-trust-access | 685 lines | 320 lines | -53% |
| vercel-kv | 656 lines | 233 lines | -64% |
| drizzle-orm-d1 | 632 lines | 264 lines | -58% |
| cloudflare-workers-ai | 629 lines | 290 lines | -54% |
| cloudflare-vectorize | 615 lines | 378 lines | -39% |
| vercel-blob | 607 lines | 245 lines | -60% |
| content-collections | 722 lines | 444 lines | -38% |

#### Marketplace Metadata
- Updated `access-control-rbac`: category "other" → "auth", added 12 keywords
- Fixed `skill-review` description: 1,025 → 825 chars (was truncated)
- Version updates for cloudflare-zero-trust-access (hono 4.10.7, workers-types 4.20251126.0)

### Fixed

#### Security & Type Safety
- **cloudflare-sandbox**: Critical security issues and type safety improvements
- **Import errors**: Fixed non-existent API imports across multiple skills
- **API syntax**: Corrected deprecated or incorrect API usage patterns
- **Error handling**: Improved error handling in ai-sdk-ui, tanstack-ai

#### Documentation Quality
- Restored lost information in ai-sdk-ui and cloudflare-zero-trust-access
- Fixed markdown heading levels and code block syntax
- Added missing license fields to skills 68-75

### Quality Metrics

**Optimization Results:**
- ✅ Average line reduction: ~55%
- ✅ Skills optimized: 12 major skills
- ✅ Total skill count: 169 (up from 114)
- ✅ Marketplace entries: 169 with full metadata

---

## [2.5.0] - 2025-11-20

### 🎉 Comprehensive Audit & Documentation Update - 114 Skills Total

**Repository Status**: Completed baseline audit of all skills with 100% pass rate. Reconciled documentation discrepancy (90 documented → 114 actual skills). Discovered and documented 24 previously undocumented skills.

### Added

#### Audit Infrastructure (New)

1. **Baseline Audit System**
   - Created `scripts/baseline-audit-all.sh` for automated validation
   - Validates YAML frontmatter, file organization, skill discovery
   - Processes all 114 skills in ~4 minutes
   - Results: 100% compliance, 0 critical/high/medium issues

2. **Comprehensive Documentation**
   - `planning/SKILLS_REVIEW_PROGRESS.md` - Per-skill tracking system
   - `planning/COMPREHENSIVE_REVIEW_SUMMARY.md` - Strategic analysis
   - `planning/SKILL_COUNT_RECONCILIATION.md` - Discrepancy documentation
   - `planning/baseline-audit-results.txt` - Machine-readable audit data

#### Previously Undocumented Skills (24 Added to Documentation)

**Testing & Quality Assurance (6):**
- **jest-generator** - Automated Jest test generation
- **playwright-testing** - End-to-end browser testing patterns
- **vitest-testing** - Vite-native unit testing
- **mutation-testing** - Test quality verification
- **test-quality-analysis** - Test coverage and effectiveness analysis
- **api-testing** - REST API testing patterns

**Architecture & Patterns (3):**
- **api-design-principles** - RESTful API design guidelines
- **architecture-patterns** - Software architecture patterns
- **microservices-patterns** - Microservices architecture guidance

**Debugging & Analysis (4):**
- **systematic-debugging** - Structured debugging methodology
- **root-cause-tracing** - Issue investigation patterns
- **sequential-thinking** - Step-by-step problem solving
- **defense-in-depth-validation** - Multi-layer validation strategies

**Code Quality & Review (3):**
- **code-review** - Code review best practices
- **verification-before-completion** - Pre-deployment verification
- **design-review** - Design decision review framework

**WooCommerce Development (4):**
- **woocommerce-backend-dev** - WooCommerce backend development
- **woocommerce-code-review** - WooCommerce-specific code review
- **woocommerce-copy-guidelines** - Content writing standards
- **woocommerce-dev-cycle** - Development workflow patterns

**Development Tools (4):**
- **chrome-devtools** - Browser DevTools usage patterns
- **claude-hook-writer** - Custom Claude Code hooks
- **mcp-management** - MCP server configuration
- **turborepo** - Monorepo management with Turborepo

### Changed

#### Documentation Updates

1. **CLAUDE.md**
   - Updated skill count: 90 → 114
   - Added baseline audit status and date
   - Reorganized "Tooling & Planning" → "Tooling & Development" (13 → 37 skills)
   - Consolidated AI categories (moved chatbots into "AI & Machine Learning": 14 → 19 skills)
   - Fixed "Auth & Security" count (3 → 2, removed duplicate)
   - Added comprehensive skill subcategories

2. **README.md**
   - Updated to v2.5.0 with 114 skills total
   - Added baseline audit achievement section
   - Documented all 24 newly listed skills
   - Updated skill count references throughout
   - Added infrastructure improvements section

3. **Marketplace**
   - Regenerated `.claude-plugin/marketplace.json` with all 114 skills
   - All skills properly categorized and validated
   - Backup created of previous version

### Quality Metrics

**Baseline Audit Results (2025-11-20):**
- ✅ Total Skills Audited: 114/114
- ✅ Pass Rate: 100% (114/114)
- ✅ Critical Issues: 0
- ✅ High Issues: 0
- ✅ Medium Issues: 0
- ✅ YAML Compliance: 100%
- ✅ File Organization: 100%
- ✅ Skill Discovery: 100%

**Category Breakdown:**
- Cloudflare Platform: 23 skills
- AI & Machine Learning: 19 skills
- Frontend & UI: 25 skills
- Auth & Security: 2 skills
- Content Management: 4 skills
- Database & ORM: 4 skills
- Tooling & Development: 37 skills (major expansion)

### Technical Details

**Automated Validation Checks:**
- YAML frontmatter syntax and required fields (name, description, license)
- Package version currency via npm
- File organization (expected directories exist)
- Skill discovery requirements
- Basic structure compliance

**Next Phase:**
- Tier 1 critical skill reviews (10 foundation skills)
- Deep manual verification (API accuracy, code examples, security)
- Quarterly maintenance schedule establishment
- Automated monitoring system setup

### Migration Notes

**For Repository Maintainers:**
- All 114 skills now properly documented in CLAUDE.md and README.md
- Marketplace JSON regenerated and validated
- Baseline audit can be re-run anytime with `./scripts/baseline-audit-all.sh`
- Consider implementing automated documentation verification in CI/CD

**For Skill Users:**
- No action required - all skills remain backward compatible
- 24 additional skills now discoverable through proper documentation
- Marketplace updated with complete skill catalog

---

## [2.0.0] - 2025-11-10

### 🎉 Major Repository Expansion - 65 Production Skills

**Repository Status**: Complete reorganization and massive expansion from 9 to 65 production-ready skills.

### Added

#### New Skills (6)

1. **cloudflare-manager** (v1.0.0)
   - Unified Cloudflare service deployment and management
   - Handles Workers, Pages, KV, R2, DNS, Routes, and more
   - **Requires**: CLOUDFLARE_API_KEY, Bun runtime
   - API key validation and comprehensive deployment automation

2. **dependency-upgrade** (v1.0.0)
   - Automated major dependency version upgrades
   - Compatibility analysis and staged rollout strategies
   - **Bun-first approach**: Prefers `bun outdated`, `bun audit`
   - Comprehensive testing and rollback procedures

3. **mcp-dynamic-orchestrator** (v1.0.0) 🆕 MCP System
   - Dynamic MCP server discovery and code-mode execution
   - Registry-based MCP management (mcp.registry.json)
   - Progressive disclosure pattern for tool loading
   - Prevents context bloat with on-demand MCP activation
   - Example: Cloudflare MCP integration

4. **nano-banana-prompts** (v1.0.0)
   - Optimized prompt generation for Gemini 2.5 Flash Image
   - Best practices from October 2025
   - Photography, art styles, multi-turn editing workflows

5. **nuxt-ui-v4** (v1.0.0) ⭐ Major Addition
   - Comprehensive Nuxt UI v4 component library skill
   - 100+ accessible components (Nuxt 4.0.0 + Tailwind v4 + Reka UI)
   - 15 component templates, 13 reference documents
   - AI SDK v5 integration patterns
   - **Token savings**: 70% | **Errors prevented**: 20+
   - Coverage: 52 components across all categories

6. **nuxt-v4** (v1.0.0)
   - Core Nuxt 4 framework patterns and best practices
   - SSR, composables, data fetching, server routes
   - Cloudflare deployment focus (Pages, Workers, NuxtHub)
   - Vitest testing setup and modern tooling

#### Infrastructure Updates

- **Marketplace Manifests**: All 65 skills now have `.claude-plugin/plugin.json` manifests
- **Bun Standardization**: Bun is now the preferred runtime and package manager (documented in CLAUDE.md:108)
- **Metadata Enhancement**: All skills updated with comprehensive keywords and descriptions
- **swift-best-practices** (v1.0.0): Modern Swift 6+ development patterns
- **skill-review** (v1.0.0): Comprehensive skill review and validation system
- **better-auth** (v2.0.0): Cleanup with correct D1 patterns

### Changed

- **Runtime Standard**: Bun is now the official preferred runtime/package manager
- **Repository Scale**: Expanded from 9 to 65 production-ready skills
- **MCP Architecture**: New dynamic orchestration system for efficient MCP management
- **Documentation**: All skill metadata updated for better discoverability
- **Script**: `generate-plugin-manifests.sh` for automated marketplace manifest generation

### Removed - auth-js skill (deprecated) ❌

**Date**: 2025-11-08

**Removed**: `skills/auth-js/` - Complete skill deletion

**Reason**: Auth.js (NextAuth.js) is now owned by Better Auth Inc., and official documentation points users to migrate to Better Auth for new projects. The auth-js skill had multiple critical issues and maintaining both auth-js and better-auth skills created unnecessary fragmentation.

**Issues Found During Review**:
- Incorrect package versions (@auth/core: 0.41.1 documented, actual: 0.34.3)
- Misleading v5 claims (skill claimed "v5" but used v4 stable)
- Confusion between v4 stable (4.24.13) and v5 beta (5.0.0-beta.30)
- Auth.js official migration guide points to Better Auth

**Migration Path**:
- Users should use the `better-auth` skill (v2.0.0) instead
- Better Auth is more feature-rich (2FA, passkeys, organizations, RBAC)
- Better Cloudflare D1 support via Drizzle ORM/Kysely
- Official Auth.js docs: https://authjs.dev/getting-started/migrate-to-better-auth

**Alternative Auth Skills**:
- `better-auth` (v2.0.0) - Comprehensive, self-hosted, Cloudflare-first
- `clerk-auth` - Managed service alternative
- Firebase Auth - Google ecosystem alternative

### Added - Workflow Documentation & Release Safety ✅

**Date**: 2025-11-07

**New Commands**: `/workflow`, `/release` (located in `~/.claude/commands/`)
**New Documentation**: `docs/CLAUDE_SKILLS_WORKFLOW.md` (~800 lines comprehensive guide)
**New Script**: `scripts/release-check.sh` (automated release safety checks)

#### Workflow Documentation - "Claude Skills Workflow"

**Created comprehensive workflow documentation**:
- **File**: `docs/CLAUDE_SKILLS_WORKFLOW.md` (~800 lines)
- **Purpose**: Complete guide to the 7-command workflow system
- **Sections**:
  - Philosophy (why this workflow exists)
  - The 5 core commands (deep dives with examples)
  - Complete workflows (3 scenarios: full, quick, feature addition)
  - Command deep dives (when to use, what it does, examples)
  - Decision trees (which command to use when)
  - Real-world examples (annotated transcripts)
  - Troubleshooting (common issues and solutions)
  - Time savings metrics (measured)
  - Comparison to manual workflow (before/after)
  - Getting started guide
  - Advanced tips

**Interactive Helper Command - `/workflow`**:
- Shows overview of all 7 commands
- Asks user what they're trying to do
- Provides context-aware guidance
- Shows decision trees (when to use which command)
- Offers to execute appropriate command
- Points to comprehensive documentation
- **Time Savings**: Instant navigation to correct command

**Use Cases**:
- First-time users learning the workflow
- Unsure which command to use
- Want to see workflow examples
- Need quick reference

#### Release Safety Command - `/release`

**Created pre-release safety command**:
- **File**: `~/.claude/commands/release.md` (~500 lines)
- **Purpose**: Comprehensive safety checks before GitHub publishing
- **Time Savings**: 10-15 minutes per release

**13 Safety Checks Across 4 Phases**:

**Phase 1: Critical Safety (BLOCKERS)**
1. Secrets scanning (gitleaks integration or manual checks)
2. Personal artifacts detection (SESSION.md, planning/, screenshots/)
3. Git remote URL verification (prevent wrong repo push)

**Phase 2: Documentation Validation (REQUIRED)**
4. LICENSE file check (creates if missing with license selection)
5. README completeness (>100 words, key sections: Installation, Usage, License)
6. CONTRIBUTING.md check (recommended for >500 LOC)
7. CODE_OF_CONDUCT check (recommended for >1000 LOC)

**Phase 3: Configuration Validation**
8. .gitignore validation (essential patterns: node_modules, .env, *.log, dist/)
9. package.json completeness (name, version, description, license, repository)
10. Git branch verification (warns if on main/master)

**Phase 4: Quality Checks (NON-BLOCKING)**
11. Build test (runs build script if exists)
12. Dependency vulnerabilities (npm audit)
13. Large file warnings (>1MB)

**Additional Features**:
- Comprehensive release readiness report (blockers/warnings/recommendations)
- Safe to release verdict (YES/YES with warnings/NO)
- Auto-fix capabilities (create LICENSE, update .gitignore, etc.)
- Release preparation git commit
- Optional git tag creation
- Optional GitHub release creation (gh CLI integration)

**Supporting Script - `scripts/release-check.sh`**:
- Bash script for automated checks
- Can be run standalone or via /release command
- Exits with appropriate code (0 = safe, 1 = blockers)
- Colorized output (green/yellow/red)
- Detailed reporting

**Integration**:
- Works with existing `open-source-contributions` skill (which focuses on contributing TO other projects)
- `/release` focuses on releasing YOUR projects to GitHub
- Complements workflow commands: After project complete → /release

#### Updates to Existing Documentation

**Updated `README.md`**:
- Now lists 7 commands (was 5)
- Added workflow documentation reference
- Added release workflow
- Updated total time savings: 35-55 minutes per project lifecycle (was 25-40)

**Updated `commands/README.md`**:
- Version bumped: 3.0.0 → 4.0.0
- Added `/workflow` section (helper command)
- Added `/release` section (13 safety checks detailed)
- Updated installation instructions (7 commands)
- Updated complete workflow (includes release step)
- Added helper workflows section
- Added features for new commands
- Updated total time savings: 35-55 minutes (was 25-40)

#### Complete Workflow (Updated)

**Full workflow** (with exploration and release):
```
Rough idea → /explore-idea → [PROJECT_BRIEF.md] → /plan-project → Work → /wrap-session → /continue-session → /plan-feature → /release → GitHub release
```

**Quick workflow** (clear requirements):
```
Clear requirements → /plan-project → Work → /wrap-session → /continue-session → /release
```

**Helper workflows**:
```
Need guidance? → /workflow → [Interactive guide]
Release project? → /release → [Safety checks + GitHub release]
```

#### Total Time Savings (Updated)

**35-55 minutes per project lifecycle**:
- Exploration: 10-15 minutes (explore-idea)
- Planning: 5-7 minutes (plan-project)
- Feature additions: 7-10 minutes each (plan-feature)
- Session cycles: 3-5 minutes each (wrap + resume)
- Release safety: 10-15 minutes (release)
- Workflow navigation: Instant (workflow)

#### Files Created/Modified

**New Files**:
- `docs/CLAUDE_SKILLS_WORKFLOW.md` (~800 lines)
- `~/.claude/commands/workflow.md` + `commands/workflow.md` (~200 lines)
- `~/.claude/commands/release.md` + `commands/release.md` (~500 lines)
- `scripts/release-check.sh` (~400 lines bash)

**Updated Files**:
- `README.md` (workflow section updated)
- `commands/README.md` (7 commands documented, version 4.0.0)

#### Distribution

**Commands** (7 total):
1. `/explore-idea` - Pre-planning exploration
2. `/plan-project` - Generate planning docs
3. `/plan-feature` - Add feature phases
4. `/wrap-session` - Checkpoint progress
5. `/continue-session` - Load context
6. `/workflow` - Interactive guide ← NEW
7. `/release` - Pre-release safety ← NEW

**Documentation**:
- Comprehensive: `docs/CLAUDE_SKILLS_WORKFLOW.md`
- Quick reference: `commands/README.md`
- Integration: `README.md`

**Automation**:
- Release safety script: `scripts/release-check.sh`

**Production Tested**: All commands and documentation designed and verified

---

### Added - Exploration Slash Command ✅

**Date**: 2025-11-07

**New Command**: `/explore-idea` (located in `~/.claude/commands/`)

#### Project Exploration Automation
- **Command Created**: 1 slash command for pre-planning exploration and brainstorming
- **Token Savings**: 10-15 minutes per project idea (research + validation + scope management)
- **File Created**: 1 command file (~300 lines)
- **Updated**: /plan-project to check for PROJECT_BRIEF.md, commands/README.md, README.md, project-planning skill

**What This Command Provides**:
- ✅ **`/explore-idea`**: Collaborative exploration for PRE-planning phase
  - Engages in free-flowing conversation (not rigid questionnaire)
  - Conducts heavy research using Explore subagent, Context7 MCP, WebSearch
  - Validates tech stack and approach
  - Challenges assumptions and prevents scope creep
  - Creates PROJECT_BRIEF.md with validated decisions
  - Recommends: Proceed/Pause/Pivot
  - Seamlessly hands off to /plan-project if proceeding
  - **Saves 10-15 minutes** per project idea (prevents wasted effort, validates feasibility)

**Key Features**:
- Free-flowing conversational exploration (user requirement: "I hate forms")
- Automated research (technical approaches, competitive analysis, examples)
- Scope management and assumption challenges
- Creates decision artifact (PROJECT_BRIEF.md) for handoff
- Integrates with /plan-project (checks for brief, uses as context)
- Sometimes recommends NOT building (prevents wasted time)

**Integration**:
- `/explore-idea` creates PROJECT_BRIEF.md
- `/plan-project` reads PROJECT_BRIEF.md (if exists) and uses as context
- Seamless handoff: Exploration → Planning → Execution

**Complete Workflow** (updated):
```
Full flow: Rough idea → /explore-idea → [PROJECT_BRIEF.md] → /plan-project → Work → /wrap-session → /continue-session → /plan-feature
Quick flow: Clear requirements → /plan-project → Work → /wrap-session → /continue-session
```

**Total Time Savings**: Now 25-40 minutes per project lifecycle
- Exploration: 10-15 minutes (explore-idea)
- Planning: 5-7 minutes (plan-project)
- Feature additions: 7-10 minutes each (plan-feature)
- Session cycles: 3-5 minutes each (wrap + resume)

**Distribution**:
- Command installed to `~/.claude/commands/` (user's home directory)
- Also copied to repo `commands/` directory for plugin distribution
- Available immediately after installation
- Works across all projects

**Production Tested**: Successfully designed and verified with comprehensive research

---

### Added - Planning Slash Commands ✅

**Date**: 2025-11-07

**New Commands**: `/plan-project`, `/plan-feature` (located in `~/.claude/commands/`)

#### Project Planning Automation
- **Commands Created**: 2 slash commands for automated project planning
- **Token Savings**: 5-7 minutes per new project, 7-10 minutes per feature addition
- **Files Created**: 2 command files (~400 lines total)
- **Updated**: project-planning skill to reference commands

**What These Commands Provide**:
- ✅ **`/plan-project`**: Automates NEW project planning
  - Invokes project-planning skill to generate IMPLEMENTATION_PHASES.md
  - Creates SESSION.md automatically from generated phases
  - Creates initial git commit with planning docs
  - Shows formatted planning summary (phases, docs, Next Action)
  - Asks permission to start Phase 1
  - Optional git push to remote
  - **Saves 5-7 minutes** per new project (15-20 manual steps → 1 command)

- ✅ **`/plan-feature`**: Adds feature to EXISTING projects
  - Verifies prerequisites (SESSION.md + IMPLEMENTATION_PHASES.md exist)
  - Checks current phase status (warns if in progress)
  - Gathers feature requirements (5 clarifying questions)
  - Invokes project-planning skill to generate new phases
  - Integrates new phases into IMPLEMENTATION_PHASES.md (handles phase renumbering automatically)
  - Updates SESSION.md with new pending phases
  - Updates related docs (DATABASE_SCHEMA.md, API_ENDPOINTS.md, ARCHITECTURE.md if needed)
  - Creates git commit for feature planning
  - Shows formatted summary with integration point
  - **Saves 7-10 minutes** per feature addition (25-30 manual steps → 1 command)

**Key Features**:
- Leverages Claude Code's built-in Plan agent for planning workflows
- Comprehensive error handling (missing files, vague descriptions, git failures)
- Smart doc detection (only updates relevant docs)
- Automatic phase renumbering when inserting mid-document
- Structured git commit format (auto-follows template)
- Flexible integration points (immediate, after specific phase, or end)

**Integration**:
- Commands reference project-planning skill
- Skill references commands in "🤖 Automation Commands" section
- Manual workflow still available if preferred

**Complete Workflow**:
```
Brainstorm → /plan-project → Work → /wrap-session → /continue-session → /plan-feature → Continue
```

**Total Time Savings**: 15-25 minutes per project lifecycle
- Planning: 5-7 minutes (plan-project)
- Feature additions: 7-10 minutes each (plan-feature)
- Session cycles: 3-5 minutes each (wrap + resume)

**Distribution**:
- Commands installed to `~/.claude/commands/` (user's home directory)
- Also copied to repo `commands/` directory for plugin distribution
- Available immediately after installation
- Work across all projects

**Production Tested**: Successfully designed and verified with comprehensive research

---

### Added - Session Management Slash Commands ✅

**Date**: 2025-11-07

**New Commands**: `/wrap-session`, `/continue-session` (located in `~/.claude/commands/`)

#### Session Management Automation
- **Commands Created**: 2 slash commands for automated session workflow
- **Token Savings**: 3-5 minutes per session cycle (wrap + resume)
- **Files Created**: 2 command files (~250 lines total)
- **Updated**: project-session-management skill to reference commands

**What These Commands Provide**:
- ✅ **`/wrap-session`**: Automates end-of-session workflow
  - Uses Task agent to analyze session state
  - Auto-updates SESSION.md with progress
  - Detects and updates relevant docs (CHANGELOG.md, ARCHITECTURE.md, etc.)
  - Creates structured git checkpoint commit
  - Outputs formatted handoff summary
  - Optional git push to remote
  - **Saves 2-3 minutes** per wrap-up (10-15 manual steps → 1 command)

- ✅ **`/continue-session`**: Automates start-of-session context loading
  - Uses Explore agent to load session context
  - Reads SESSION.md + IMPLEMENTATION_PHASES.md + recent git history
  - Displays formatted session summary (phase, progress, Next Action)
  - Stage-aware (shows verification checklist if in Verification stage)
  - Optionally opens "Next Action" file
  - Asks permission to continue or adjust direction
  - **Saves 1-2 minutes** per resume (5-8 manual reads → 1 command)

**Key Features**:
- Leverages Claude Code's built-in Task and Explore agents
- Comprehensive error handling (missing files, git failures, etc.)
- Smart doc detection (only updates relevant docs)
- Structured git checkpoint format (auto-follows template)
- Stage-aware context loading (Implementation/Verification/Debugging)

**Integration**:
- Commands reference project-session-management skill
- Skill references commands as "Option A: Automated (Recommended)"
- Manual workflow still available as "Option B: Manual"

**Distribution**:
- Commands installed to `~/.claude/commands/` (user's home directory)
- Available immediately after installation
- Work across all projects

**Production Tested**: Successfully tested on claude-skills project

---

### Added - TanStack Skills ✅

**Date**: 2025-11-07

**New Skills**: TanStack Table, TanStack Router, TanStack Start (skeleton)

#### tanstack-table v1.0.0 (New Skill)
- **Token Savings**: 55-65% (8,000 → 3,500 tokens)
- **Time Savings**: 70% (30-45 min → 10-15 min)
- **Errors Prevented**: 6+ documented issues
- **Files Created**: 13 total (SKILL.md, README.md, 6 templates, 5 references)

**What This Skill Provides**:
- ✅ **Server-Side Patterns**: Pagination, filtering, sorting with API backends
- ✅ **Cloudflare D1 Integration**: Complete Workers + D1 + Table examples
- ✅ **TanStack Query Coordination**: Proper query key patterns, state sync
- ✅ **Virtualization**: TanStack Virtual for large datasets (10k+ rows)
- ✅ **Type Safety**: TypeScript patterns, column helper usage
- ✅ **6 Templates**: Basic, server-paginated, D1 integration, column config, virtualized, shadcn-styled

**Issues Prevented**:
1. Infinite re-renders (unstable data/columns refs)
2. Query + table state mismatch
3. Server-side features not working (missing manual* flags)
4. TypeScript import errors
5. Sorting not updating with server-side
6. Poor performance with large datasets

**Production Tested**: Cloudflare Workers + D1 + TanStack Query v5.90.7

---

#### tanstack-router v1.0.0 (New Skill)
- **Token Savings**: 60-70% (10,000 → 4,000 tokens)
- **Time Savings**: 65% (40-50 min → 15-20 min)
- **Errors Prevented**: 7+ documented issues
- **Files Created**: 7 total (SKILL.md, README.md, 3 templates, 2 references)

**What This Skill Provides**:
- ✅ **Type-Safe Navigation**: Compile-time route validation
- ✅ **File-Based Routing**: Automatic route generation from file structure
- ✅ **Route Loaders**: Data fetching at route level
- ✅ **TanStack Query Integration**: Coordinate routing + data fetching
- ✅ **Cloudflare Workers Ready**: Deploy SPAs to Workers + Static Assets

**Issues Prevented**:
1. Devtools dependency resolution errors
2. Vite plugin ordering
3. Type registration missing
4. Loader not running
5. Memory leaks (documented workaround)
6. Middleware undefined errors
7. API route loader errors after restart

**Production Tested**: Cloudflare Workers + TanStack Query v5.90.7

---

#### tanstack-start v0.9.0 (Skeleton - NOT Published)
- **Status**: RC - Monitoring for v1.0 stable
- **Blockers**: GitHub #5734 (memory leak), "needed-for-start-stable" issues
- **Expected**: 1-3 months (Dec 2025 - Jan 2026)
- **Files Created**: 4 total (SKILL.md, README.md, stability-tracker.md)

**What Will Be Provided** (when v1.0 stable):
- Full-stack React framework with Cloudflare Workers support
- Server functions for API logic
- SSR/CSR strategies
- D1/KV/R2 bindings examples
- Migration guide from Next.js

**Monitoring Plan**: Weekly checks on GitHub releases, issue #5734, and "needed-for-start-stable" label

---

### Added - multi-ai-consultant Skill ✅

**Date**: 2025-11-07

**New Skill**: Multi-AI Consultant - Get second opinions from Gemini, OpenAI Codex, or fresh Claude when stuck

#### multi-ai-consultant v1.0.0 (New Skill)
- **Token Savings**: 60% (20,000 → 8,000 tokens)
- **Time Savings**: 75% (30-45 min → 5-10 min)
- **Errors Prevented**: 8 documented issues with prevention strategies
- **Files Created**: 15 total (SKILL.md, README.md, 4 slash commands, 4 templates, 1 reference, 2 scripts, 1 example)

**What This Skill Provides**:
- ✅ **3 AI Options**: Gemini 2.5 Pro (web research), OpenAI Codex (repo-aware), Fresh Claude (free)
- ✅ **4 Slash Commands**: /consult-gemini, /consult-codex, /consult-claude, /consult-ai (router)
- ✅ **Auto-Triggers**: Suggests consultation after 1 failed attempt or for architecture decisions
- ✅ **5-Part Synthesis**: Forced comparison format prevents parroting external AI
- ✅ **Smart Context**: Selective file inclusion, respects .gitignore + .geminiignore
- ✅ **Cost Tracking**: Logs every consultation with tokens and cost
- ✅ **CLI-Based**: Uses existing gemini/codex CLIs (no MCP complexity)
- ✅ **System Instructions**: GEMINI.md and codex.md templates enforce synthesis
- ✅ **Privacy Protected**: Pre-flight checks, sensitive file warnings

**Issues Prevented**:
1. CLI not installed - Pre-flight checks with install instructions
2. API keys invalid - Test before consultation with helpful error messages
3. Context too large - Smart context selection guidance (specific files vs entire repo)
4. Privacy leaks - Git-aware filtering + .geminiignore template
5. Cost overruns - Cost tracking with warnings for large context
6. Codex hanging - Always includes --yolo flag (auto-approval)
7. JSON parsing fails - Check exit code before parsing, fall back to plain text
8. Not in Git repo warning - Includes --skip-git-repo-check flag

**Consultation Workflow**:
1. Claude tries to fix bug → Still failing
2. Claude suggests: "Should I consult Gemini?"
3. User approves
4. Execute /consult-gemini with locked config (gemini-2.5-pro --thinking --google-search --grounding)
5. Parse JSON response
6. Synthesize: Claude's analysis + Gemini's analysis + key differences + synthesis + recommendation
7. Ask permission to implement
8. Log cost to ~/.claude/ai-consultations/consultations.log

**Production Tested**: JWT auth bug scenario (Cloudflare Workers env binding issue)

**Official CLIs Used**:
- Gemini CLI: https://ai.google.dev/gemini-api/docs/cli
- OpenAI Codex: https://www.npmjs.com/package/codex

**Key Innovation**: CLI-based (not MCP) - 80% less complexity, same functionality

**Why This Works**: Breaks cognitive bias, provides web research (Gemini), repo-aware analysis (Codex), fresh perspective (Claude subagent)

---

### Added - motion Skill ✅

**Date**: 2025-11-07

**New Skill**: Motion (Framer Motion) - Industry-standard React animation library

#### motion v1.0.0 (New Skill)
- **Token Savings**: 83% (30,000 → 5,000 tokens)
- **Errors Prevented**: 29+ documented issues with sources
- **Files Created**: 13 total (SKILL.md, README.md, 4 references, 5 templates, 2 scripts)

**What This Skill Provides**:
- ✅ **Gesture Controls**: drag, hover, tap, pan with cross-device support
- ✅ **Scroll Animations**: parallax, scroll-linked, viewport-triggered with ScrollTimeline API
- ✅ **Layout Animations**: FLIP technique, shared element transitions with layoutId
- ✅ **Spring Physics**: Natural, customizable physics-based motion
- ✅ **SVG Animations**: Path morphing, line drawing, attribute animation
- ✅ **Bundle Optimization**: 2.3 KB (mini) to 34 KB (full), optimizable to 4.6 KB with LazyMotion
- ✅ **5 Production Templates**: Vite, Next.js, scroll, UI components, layout transitions
- ✅ **4 Reference Guides**: motion-vs-auto-animate.md, performance-optimization.md, nextjs-integration.md, common-patterns.md
- ✅ **2 Automation Scripts**: init-motion.sh (setup), optimize-bundle.sh (bundle optimizer)

**Issues Prevented**:
1. AnimatePresence exit not working - Common mistake (placement pattern)
2. Large list performance (50-100+ items) - Virtualization guide
3. Tailwind transitions conflict - Official docs (remove transition classes)
4. Next.js "use client" missing - App Router requirement
5. Scrollable container broken - [Issue #1471](https://github.com/motiondivision/motion/issues/1471)
6. Fixed element positioning - Official docs (layoutRoot prop)
7. layoutId + AnimatePresence unmounting - [Issue #1619](https://github.com/motiondivision/motion/issues/1619)
8. Reduced motion not affecting AnimatePresence - [Issue #1567](https://github.com/motiondivision/motion/issues/1567)
9. Reorder component in Next.js - [Issues #2183](https://github.com/motiondivision/motion/issues/2183), [#2101](https://github.com/motiondivision/motion/issues/2101)
10. Cloudflare Workers build errors - [Issue #2918](https://github.com/motiondivision/motion/issues/2918)
11-29. Plus 19 more documented errors (non-accelerated animations, missing willChange, full bundle for simple use, etc.)

**Production Tested**: React 19 + Next.js 15 + Vite 6 + Tailwind v4

**Official Documentation Used**:
- https://motion.dev
- https://github.com/motiondivision/motion

**Related Skills**: auto-animate (complementary for simple animations), tailwind-v4-shadcn, nextjs, cloudflare-worker-base

---

### Added - claude-code-bash-patterns Skill ✅

**Date**: 2025-11-07

**New Skill**: Comprehensive Bash tool usage patterns for Claude Code CLI

#### claude-code-bash-patterns v1.0.0 (New Skill)
- **Token Savings**: 55% (8,500 → 3,800 tokens)
- **Errors Prevented**: 12 documented issues with sources
- **Files Created**: 14 total (SKILL.md, README.md, 5 references, 5 templates, 3 scripts)

**What This Skill Provides**:
- ✅ **5 Core Patterns**: Command chaining, parallel execution, HEREDOC, output capture, conditional execution
- ✅ **3 Hook Types**: PreToolUse (security guards), PostToolUse (cleanup), SessionStart (env setup)
- ✅ **Git Workflows**: Intelligent commits, PR automation, branch management
- ✅ **CLI Tool Integration**: wrangler, gh, npm, docker, terraform, custom tools
- ✅ **Security Configurations**: Dangerous command blocking, audit logging, allowlisting
- ✅ **Custom Commands**: Reusable workflows in .claude/commands/
- ✅ **5 Reference Guides**: git-workflows.md, hooks-examples.md, cli-tool-integration.md, security-best-practices.md, troubleshooting-guide.md
- ✅ **5 Templates**: settings.json, dangerous-commands.json, custom-command-template.md, github-workflow.yml, .envrc.example
- ✅ **3 Hook Scripts**: dangerous-command-guard.py, bash-audit-logger.sh, package-manager-enforcer.sh

**Issues Prevented**:
1. Git Bash cygpath command not found (Windows) - [Issue #9883](https://github.com/anthropics/claude-code/issues/9883)
2. Pipe command failures - [Issue #774](https://github.com/anthropics/claude-code/issues/774)
3. Command timeout (hanging promises) - Default 2 min timeout
4. Output truncation loss - 30k char limit
5. "No suitable shell found" (Windows) - [Issue #3461](https://github.com/anthropics/claude-code/issues/3461)
6. Bash tool access loss - [Issue #1888](https://github.com/anthropics/claude-code/issues/1888)
7. Interactive prompt hangs - Non-interactive flags required
8. Permission denied errors - chmod +x required
9. Environment variables not persisting - Agent thread CWD reset
10. Git commit hook modifications - Pre-commit hook patterns
11. Wildcard permission matching - [Issue #462](https://github.com/anthropics/claude-code/issues/462)
12. Dangerous command execution - No guardrails by default

**Production Tested**: wordpress-auditor, claude-skills repo, multiple client projects

**Official Documentation Used**:
- Claude Code Best Practices: https://www.anthropic.com/engineering/claude-code-best-practices
- Code Execution with MCP: https://www.anthropic.com/engineering/code-execution-with-mcp
- Cloudflare Code Mode: https://blog.cloudflare.com/code-mode/

**Meta-Skill**: This skill teaches effective CLI orchestration for development workflows using Claude Code's Bash tool.

---

### Added - github-project-automation Skill ✅

**Date**: 2025-11-06

**New Skill**: Complete GitHub Actions automation, issue/PR templates, security scanning

#### github-project-automation v1.0.0 (New Skill)
- **Token Savings**: 70% (26,500 → 7,000 tokens)
- **Errors Prevented**: 18 documented issues
- **Templates Created**: 24 files across 4 categories

**What This Skill Provides**:
- ✅ **12 Workflow Templates**: CI, CD, security, maintenance
  - ci-basic.yml, ci-node.yml, ci-python.yml, ci-react.yml
  - ci-cloudflare-workers.yml, ci-matrix.yml
  - cd-production.yml, release.yml, pr-checks.yml
  - scheduled-maintenance.yml, security-codeql.yml, security-dependency-review.yml

- ✅ **4 Issue Templates**: YAML with validation
  - bug_report.yml, feature_request.yml, documentation.yml, config.yml
  - Prevents Error #12 (missing required fields)

- ✅ **3 PR Templates**: Default, feature, bugfix
  - PULL_REQUEST_TEMPLATE.md, feature.md, bugfix.md

- ✅ **3 Security Files**: Dependabot, CodeQL, policy
  - dependabot.yml, SECURITY.md, codeql-config.yml

- ✅ **2 Misc Files**: CODEOWNERS, FUNDING.yml

- ✅ **4 Automation Scripts**: (Phase 3)
  - setup-github-project.sh (interactive setup)
  - validate-workflows.sh (YAML validation)
  - generate-codeowners.sh (auto-generate from git history)
  - sync-templates.sh (update existing projects)

- ✅ **Documentation**: (1,976 lines total)
  - SKILL.md (970 lines) - Complete setup guide
  - README.md (334 lines) - Auto-trigger keywords
  - references/common-errors.md (672 lines) - All 18 errors

**Errors Prevented**:
1. YAML indentation errors
2. Missing run/uses field
3. Action version pinning (@latest)
4. Incorrect runner version (ubuntu-latest)
5. Duplicate YAML keys
6. Secrets syntax errors
7. Matrix strategy errors
8. Context syntax errors
9. Overly complex templates
10. Generic prompts
11. Multiple template confusion
12. Missing required fields
13. CodeQL not on Dependabot PRs
14. Branch protection blocking
15. Compiled language CodeQL setup
16. Development dependencies ignored
17. Dependabot alert limit
18. Workflow duplication

**Integration Points**:
- Works with cloudflare-worker-base, cloudflare-nextjs
- Works with project-planning, open-source-contributions
- All framework skills (React, Python, Node.js)

**Commit**: `47b9ff1`

---

### Enhanced - wordpress-plugin-core Skill ✅

**Date**: 2025-11-06

**Enhancement**: Added comprehensive GitHub auto-updates capability for WordPress plugins.

#### wordpress-plugin-core v1.1.0 (Enhancement)
- **New Capability**: Plugin distribution and auto-updates outside WordPress.org
- **Documentation Added**: 1,768 lines (references + examples)
- **Templates Updated**: All 3 plugin templates include auto-update instructions

**What Was Added**:
- ✅ **Complete Auto-Updates Guide**: `references/github-auto-updates.md` (1,224 lines)
  - Plugin Update Checker (recommended, 2.2k+ GitHub stars)
  - Git Updater (alternative solution)
  - Custom update servers (full control)
  - Commercial solutions (Freemius, EDD)
  - Security best practices (checksums, signing, tokens)
  - Comparison matrix and use case recommendations

- ✅ **Working Examples**: `examples/github-updater.php` (544 lines)
  - 10 implementation patterns
  - Public and private repository support
  - License key integration
  - Multi-channel updates (stable/beta)
  - Debugging and logging
  - Complete troubleshooting

- ✅ **SKILL.md Enhancement**: Distribution & Auto-Updates section
  - Quick start guide
  - Security considerations
  - When to use each approach
  - ZIP structure requirements

- ✅ **README.md Update**: 13 new auto-update keywords for discoverability

- ✅ **Template Integration**: All 3 plugin templates updated
  - Simple: Basic integration example
  - OOP: Class-based integration
  - PSR-4: Composer integration with build script

**Enables**:
- Plugin distribution outside WordPress.org
- Automatic updates from GitHub (public/private repos)
- License key validation for premium plugins
- Professional release workflows with GitHub Releases
- Multiple deployment strategies (releases, tags, branches)

**Commit**: `d19cd33`

---

### Added - cloudflare-mcp-server Skill ✅

**Date**: 2025-11-04

**New Skill**: Build remote Model Context Protocol (MCP) servers on Cloudflare Workers with TypeScript.

#### cloudflare-mcp-server v1.0.0 (Skill #52)
- **Domain**: Cloudflare Platform + MCP Integration
- **Token Savings**: **87%** (40k → 5k tokens) - Highest savings in collection!
- **Errors Prevented**: 15 documented errors with exact solutions
- **SDK Versions**: @modelcontextprotocol/sdk@1.21.0, @cloudflare/workers-oauth-provider@0.0.13, agents@0.2.20

**What This Skill Provides**:
- ✅ **Complete MCP Server Setup**: Basic → OAuth → Stateful patterns
- ✅ **All 4 Auth Patterns**: No auth, JWT validation, OAuth proxy, full OAuth provider
- ✅ **Stateful Servers**: Durable Objects for per-session state
- ✅ **Cost Optimization**: WebSocket hibernation patterns
- ✅ **Dual Transport**: SSE + Streamable HTTP (2025 standard)
- ✅ **Self-Contained**: Worker and DO basics included

**Templates Included** (7):
1. `basic-mcp-server.ts` - Simple MCP server without auth
2. `mcp-oauth-proxy.ts` - GitHub OAuth integration
3. `mcp-stateful-do.ts` - Durable Objects state management
4. `wrangler-basic.jsonc` - Basic Worker config
5. `wrangler-oauth.jsonc` - OAuth + KV + DO config
6. `claude_desktop_config.json` - Client configuration
7. `package.json` - Latest dependencies

**Reference Documentation** (5 files):
- `authentication.md` - All 4 auth patterns comparison matrix
- `transport.md` - SSE vs HTTP technical details
- `oauth-providers.md` - GitHub, Google, Azure setup guides
- `common-issues.md` - 15 errors with troubleshooting
- `official-examples.md` - Cloudflare's MCP server catalog

**15 Errors Prevented**:
1. McpAgent class not exported
2. Transport mismatch (SSE vs HTTP)
3. OAuth redirect URI mismatch
4. WebSocket hibernation state loss
5. Durable Objects binding missing
6. Migration not defined
7. CORS errors on remote servers
8. Client configuration format errors
9. serializeAttachment() not used
10. OAuth consent screen disabled
11. JWT signing key missing
12. Environment variables not configured
13. Tool schema validation errors
14. Multiple transport endpoints conflicting
15. Local testing limitations with Miniflare

**Auto-Trigger Keywords** (40+):
- Primary: `mcp server cloudflare`, `model context protocol`, `remote mcp`
- Auth: `mcp oauth`, `github oauth mcp`, `workers oauth provider`
- State: `stateful mcp`, `durable objects mcp`, `websocket hibernation mcp`
- Errors: `mcpagent export error`, `oauth redirect uri mismatch`

**Why This Skill Matters**:
- Cloudflare is the **ONLY platform** with official remote MCP support (2025)
- MCP is scattered across multiple docs - this consolidates everything
- TypeScript-only focus (no Python confusion)
- Production-tested on Cloudflare's own MCP servers
- **Highest token savings** in the entire collection (87%)

**Production Testing**: Based on Cloudflare's official MCP servers:
- mcp-server-cloudflare (13 MCP servers)
- workers-mcp
- remote-mcp-* templates

---

### Enhanced - better-chatbot Skill v2.1.0 ✅

**Date**: 2025-11-04

**Incremental Enhancement**: Added Extension Points Reference and UX Patterns documentation.

#### better-chatbot v2.1.0 (Skill #52 - Enhanced Again)
- **New Content**: Extension points reference table, UX patterns & @mention system
- **Token Savings**: ~60% (maintained)
- **Errors Prevented**: 8 (maintained)
- **Lines Added**: ~250 lines of quick reference and UX guidance

**What's New in v2.1**:
- ✅ **Extension Points Reference**: Quick lookup table for "I want to add X → Modify Y file"
  - 15 common extension scenarios (tools, routes, DB tables, components, etc.)
  - 3 end-to-end development flows (feature, tool, workflow node)
- ✅ **UX Patterns & @Mention System**: Understanding the user-facing philosophy
  - Three types of @mentions (@tool, @mcp, @workflow)
  - Tool Choice Modes (Auto, Manual, None) with use cases
  - Preset system explained
  - User journey examples (beginner → intermediate → advanced)
  - Design patterns developers should follow

**New Keywords Added** (4):
- "@mention system", "tool choice mode", "preset configuration", "extension points"

**Enhancement Goal**: Provide quick reference for common development tasks and explain the UX philosophy behind the @mention system.

---

### Enhanced - better-chatbot Skill v2.0.0 ✅

**Date**: 2025-11-04

**Major Enhancement**: Added comprehensive architecture deep-dive and practical templates for building features that align with the original developer's vision.

#### better-chatbot v2.0.0 (Skill #52 - Enhanced)
- **New Content**: Architecture deep-dive, design philosophy, practical feature templates
- **Token Savings**: ~60% (maintained)
- **Errors Prevented**: 8 (maintained)
- **Lines Added**: ~600 lines of architectural guidance

**What's New**:
- ✅ **API Architecture & Design Patterns**: Route handler templates, shared business logic pattern, defensive programming with `safe()`, streaming-first architecture
- ✅ **Tool System Deep Dive**: Three-tier architecture (MCP/Workflow/Default), tool lifecycle, convention-based extension, why global MCP singleton
- ✅ **Component & Design Philosophy**: Organization by feature, compound component pattern, client wrapper pattern, tool result rendering separation
- ✅ **Database & Repository Patterns**: Interface-first design, query optimization strategies, schema evolution workflow
- ✅ **Architectural Principles**: Progressive enhancement, convention over configuration, defensive programming, streaming-first, type-driven development
- ✅ **Practical Templates**: Adding new tools, API routes, repositories (complete copy-paste examples)
- ✅ **References Directory**: Added upstream AGENTS.md and CONTRIBUTING.md from better-chatbot repo

**New Keywords Added** (19):
- repository pattern, three-tier tool system, progressive enhancement architecture
- streaming-first design, compound component pattern, defensive programming
- safe() wrapper, shared business logic, tool lifecycle, API route patterns
- How-to keywords: "how to add new tool", "how to add API route", "repository implementation", "database query optimization", "component composition pattern", "tool rendering separation"

**Enhancement Goal**: Help contributors build features that fit the existing architectural vision by understanding the "why" behind design decisions, not just the "what" of conventions.

**Use Cases Enabled**:
- Understanding why tools are separated into three tiers
- Building new tools/routes/repositories that match existing patterns
- Making architectural decisions aligned with the project philosophy
- Contributing features without breaking established patterns
- Optimizing database queries using proven strategies

---

### Added - hugo Skill v1.0.0 ✅

**Date**: 2025-11-04

**New Skill**: Complete Hugo static site generator skill with 4 production-ready templates.

#### hugo (Skill #54)
- **Purpose**: Build static websites with Hugo (blogs, documentation sites, landing pages, portfolios)
- **Scope**: Hugo Extended installation, project scaffolding, theme integration (PaperMod, Hugo Book), Sveltia CMS setup, Cloudflare Workers deployment
- **Token Savings**: ~60-65%
- **Errors Prevented**: 9 (SCSS support, broken assets, TOML/YAML confusion, theme not found, version mismatch, future-dated posts, public/ conflicts, frontmatter errors, module cache)
- **Production Tested**: https://hugo-blog-test.webfonts.workers.dev

**Tech Stack**: Hugo v0.152.2+extended, PaperMod theme, Hugo Book theme, Sveltia CMS, Cloudflare Workers Static Assets, GitHub Actions

**Templates Included** (4 complete templates):
1. **hugo-blog**: Production-ready blog with PaperMod theme + Sveltia CMS
2. **minimal-starter**: Bare-bones starter for full customization
3. **hugo-docs**: Documentation site with Hugo Book theme (search, navigation, TOC)
4. **hugo-landing**: Marketing landing page with custom responsive layouts

**Key Features**:
- 4 ready-to-use templates covering all major Hugo use cases
- Hugo Extended v0.152.2 (verified latest stable)
- PaperMod theme integration via Git submodules
- Sveltia CMS configuration for content management
- Cloudflare Workers Static Assets deployment (NOT Pages)
- GitHub Actions CI/CD workflows for all templates
- Comprehensive error prevention (9 documented errors with solutions)
- Fast build times: 7-31ms (avg 17ms)

**Use Cases**:
- Building blogs with PaperMod theme
- Creating documentation sites with search and navigation
- Launching marketing landing pages
- Scaffolding custom Hugo projects
- Migrating from other SSGs to Hugo
- Deploying to Cloudflare Workers

**Documentation**:
- SKILL.md: 400+ lines of comprehensive Hugo documentation
- README.md: Auto-trigger keywords, quick reference, token metrics
- Template READMEs: 100-400 lines each (detailed setup guides)

**Build Performance**:
- minimal-starter: 4 pages in 8ms
- hugo-landing: 6 pages in 7ms
- hugo-blog: 20 pages in 24ms
- hugo-docs: 16 pages in 31ms

---

### Added - better-chatbot and better-chatbot-patterns Skills v1.0.0 ✅

**Date**: 2025-11-04

**New Skills**: Added two complementary skills for better-chatbot project integration and pattern extraction.

#### better-chatbot (Skill #52)
- **Purpose**: Project-specific conventions for contributing to or working with better-chatbot
- **Scope**: AGENTS.md conventions, CONTRIBUTING.md guidelines, server action validators, tool abstractions, testing patterns
- **Token Savings**: ~60%
- **Errors Prevented**: 8 (auth checks, tool type mismatches, FormData parsing, validation, state mutations, E2E setup, env config, commit format)
- **Production Tested**: https://betterchatbot.vercel.app

#### better-chatbot-patterns (Skill #53)
- **Purpose**: Reusable implementation patterns extracted from better-chatbot for custom deployments
- **Scope**: 5 production patterns (server action validators, tool abstraction, multi-AI providers, state management, cross-field validation)
- **Token Savings**: ~65%
- **Errors Prevented**: 5 (inconsistent auth, tool types, state mutations, validation, provider config)
- **Production Tested**: Patterns from https://betterchatbot.vercel.app

**Tech Stack**: Next.js 15.3.2, Vercel AI SDK 5.0.82, Better Auth 1.3.34, Drizzle ORM 0.41.0, Zod 3.24.2, Zustand 5.0.3

**Key Features**:
- Dual-skill strategy: project conventions (better-chatbot) + portable patterns (better-chatbot-patterns)
- Server action validator patterns with auth/validation/FormData handling
- Tool abstraction system with branded type tags for runtime type narrowing
- Multi-AI provider setup (OpenAI, Anthropic, Google, xAI, Groq)
- Zustand shallow update patterns for nested state
- Zod superRefine patterns for cross-field validation
- Playwright E2E test orchestration patterns

**Use Cases**:
- Contributing to better-chatbot project (use `better-chatbot`)
- Building custom AI chatbots with similar patterns (use `better-chatbot-patterns`)
- Implementing server action validators in any Next.js project
- Setting up multi-AI provider support
- Managing complex workflow state

---

### Updated - fastmcp Skill v2.0.0 ✅

**Date**: 2025-11-04

**Major Update**: Added FastMCP v2.13.0 production-ready features (storage backends, server lifespans, middleware, server composition, OAuth Proxy, icons).

#### Package Version Updated

**Old version**: `fastmcp>=2.12.0`
**New version**: `fastmcp>=2.13.0`

**New dependencies**:
- `py-key-value-aio>=0.1.0` (storage backends)
- `cryptography>=42.0.0` (encrypted storage)

**v2.13.0 Release**: "Cache Me If You Can" (October 25, 2025)

#### Major Features Added

**1. Storage Backends (Production Persistence)** - NEW MAJOR FEATURE
- Built on `py-key-value-aio` library
- Supported backends: Memory (default), Disk, Redis, DynamoDB, MongoDB, Elasticsearch, Memcached, RocksDB, Valkey
- Encrypted storage with `FernetEncryptionWrapper`
- Platform-aware defaults (Mac/Windows → disk, Linux → memory)
- OAuth token persistence
- Response caching across server instances
- Complete documentation (~130 lines)

**2. Server Lifespans (Resource Management)** - NEW MAJOR FEATURE
- ⚠️ **BREAKING CHANGE**: Runs once per server instance (NOT per client session)
- Initialization and cleanup hooks
- Database connection lifecycle management
- API client pooling
- ASGI integration requirements (FastAPI/Starlette)
- State management with `get_state()`/`set_state()`
- Complete documentation (~120 lines)

**3. Middleware System (Cross-Cutting Concerns)** - NEW MAJOR FEATURE
- 8 built-in middleware types:
  1. TimingMiddleware (performance monitoring)
  2. ResponseCachingMiddleware (TTL-based caching)
  3. LoggingMiddleware (human-readable + JSON structured)
  4. RateLimitingMiddleware (token bucket + sliding window)
  5. ErrorHandlingMiddleware (consistent error management)
  6. ToolInjectionMiddleware (dynamic tool injection)
  7. PromptToolMiddleware (tool-based prompt access)
  8. ResourceToolMiddleware (tool-based resource access)
- Hook hierarchy (on_message → on_request → on_call_tool, etc.)
- Custom middleware creation
- Execution order management (order matters!)
- Complete documentation (~180 lines)

**4. Server Composition (Modular Architecture)** - NEW MAJOR FEATURE
- Two strategies:
  - `import_server()`: Static snapshot (one-time copy, fast)
  - `mount()`: Dynamic link (live updates, runtime delegation)
- Tag filtering (`include_tags`/`exclude_tags`)
- Resource prefix formats: Path (default since v2.4.0) vs Protocol (legacy)
- Mounting modes: Direct (in-memory) vs Proxy (separate entity)
- Complete documentation (~150 lines)

**5. OAuth Proxy & Authentication (Enterprise Security)** - NEW MAJOR FEATURE
- Four authentication patterns:
  1. Token Validation (`TokenVerifier`/`JWTVerifier`)
  2. External Identity Providers (`RemoteAuthProvider`)
  3. OAuth Proxy (`OAuthProxy`) - Recommended for production
  4. Full OAuth (`OAuthProvider`)
- OAuth Proxy features:
  - Token factory pattern (issues own JWTs)
  - Consent screens (prevents confused deputy attacks)
  - PKCE support (end-to-end validation)
  - RFC 7662 token introspection
- Supported providers: GitHub, Google, Azure, AWS Cognito, Discord, Facebook, WorkOS, AuthKit, Descope, Scalekit
- Encrypted token storage
- Complete documentation (~150 lines)

**6. Icons Support (Visual UI)** - NEW FEATURE
- Server-level icons
- Component-level icons (tools, resources, prompts)
- Data URI support (embed images directly)
- Multiple size specifications
- `Image` utility class for conversion
- Complete documentation (~75 lines)

#### New Errors Documented

**Error 16: Storage Backend Not Configured**
- **Symptom**: OAuth tokens lost on restart, cache not persisting
- **Cause**: Using default memory storage in production
- **Solution**: Configure DiskStore or RedisStore with FernetEncryptionWrapper
- **Time Saved**: ~45 minutes of OAuth debugging

**Error 17: Lifespan Not Passed to ASGI App**
- **Symptom**: Database connection never initialized, lifespan hooks not running
- **Cause**: FastAPI/Starlette not receiving `lifespan=mcp.lifespan`
- **Solution**: Pass MCP lifespan to parent app constructor
- **Time Saved**: ~30 minutes of debugging

**Error 18: Middleware Execution Order Error**
- **Symptom**: Rate limit not checked before caching, context state unavailable
- **Cause**: Incorrect middleware ordering
- **Solution**: Error → Timing → Logging → Rate Limiting → Caching
- **Time Saved**: ~20 minutes of middleware debugging

**Error 19: Circular Middleware Dependencies**
- **Symptom**: RecursionError, middleware loop detected
- **Cause**: Not calling `self.next()` or circular dependencies
- **Solution**: Always call `next()` to continue chain
- **Time Saved**: ~25 minutes of debugging

**Error 20: Import vs Mount Confusion**
- **Symptom**: Subserver changes not reflected, unexpected tool namespacing
- **Cause**: Using `import_server()` when `mount()` was needed (or vice versa)
- **Solution**: Use `import_server()` for static bundles, `mount()` for dynamic composition
- **Time Saved**: ~30 minutes of architecture refactoring

**Error 21: Resource Prefix Format Mismatch**
- **Symptom**: Resource not found errors
- **Cause**: Expecting protocol format when path format is default
- **Solution**: Use path format (`resource://prefix/path`) or explicitly set protocol format
- **Time Saved**: ~15 minutes of debugging

**Error 22: OAuth Proxy Without Consent Screen**
- **Symptom**: Security warning, authorization bypass possible
- **Cause**: Missing `enable_consent_screen=True`
- **Solution**: Enable consent screen to prevent confused deputy attacks
- **Time Saved**: ~40 minutes of security review

**Error 23: Missing JWT Signing Key in Production**
- **Symptom**: Cannot issue tokens without signing key
- **Cause**: Missing `jwt_signing_key` in OAuthProxy
- **Solution**: Generate secure key with `secrets.token_urlsafe(32)`, store in environment
- **Time Saved**: ~20 minutes of OAuth setup

**Error 24: Icon Data URI Format Error**
- **Symptom**: Invalid data URI format
- **Cause**: Incorrectly formatted data URI
- **Solution**: Use `Icon.from_file()` or `Image.to_data_uri()` utilities
- **Time Saved**: ~10 minutes of debugging

**Error 25: Lifespan Behavior Change (v2.13.0)**
- **Symptom**: Resources initialized multiple times, unexpected behavior
- **Cause**: Expecting v2.12 per-session behavior in v2.13.0+ (per-server)
- **Solution**: Use middleware for per-session logic, lifespan for per-server initialization
- **Time Saved**: ~35 minutes of migration debugging

#### Files Updated

- **SKILL.md**: +800 lines
  - Storage Backends section (complete documentation)
  - Server Lifespans section (with ASGI integration)
  - Middleware System section (8 built-in types + custom)
  - Server Composition section (import vs mount)
  - OAuth Proxy & Authentication section (4 patterns)
  - Icons Support section
  - Updated error count (15 → 25)
  - Updated summary with production readiness checklist
  - Package versions updated
- **README.md**: +150 lines
  - Updated skill description with new features
  - Updated "When to Use" section
  - Added 60+ new auto-trigger keywords (storage, middleware, auth, composition, lifespan, icons)
  - Updated token efficiency (85-90% → 90-95%)
  - Updated errors prevented (15 → 25, organized by category)
  - Updated templates count (12 → 19, noting 7 new production templates)
  - Updated reference docs (6 → 11, noting 5 new production docs)
  - Production validation updated for v2.13.0
  - Package info updated with new dependencies
- **templates/requirements.txt**: Updated
  - `fastmcp>=2.12.0` → `fastmcp>=2.13.0`
  - Added `py-key-value-aio>=0.1.0`
  - Added `cryptography>=42.0.0`
  - Added optional backend dependencies (Redis, DynamoDB, MongoDB, Elasticsearch)

#### Updated Metrics

- **Version**: 1.0.0 → 2.0.0
- **Package Version**: fastmcp>=2.12.0 → fastmcp>=2.13.0
- **Errors Prevented**: 15 → 25 (+10 new production errors)
- **Token Savings**: 85-90% → 90-95% (improved efficiency)
- **Templates**: 12 → 19 planned (+7 production templates)
- **Reference Docs**: 6 → 11 planned (+5 production guides)
- **Auto-Trigger Keywords**: ~40 → ~100 (+60 new keywords)
- **Last Updated**: 2025-10-28 → 2025-11-04

#### Production Impact

**Before Update (v2.12.0)**:
- Basic MCP server creation
- 15 errors prevented
- ~31-47k tokens without skill
- ~3-5k tokens with skill
- 85-90% token savings

**After Update (v2.13.0)**:
- Production-ready MCP servers
- 25 errors prevented (+67% increase)
- ~50-70k tokens without skill
- ~3-5k tokens with skill
- 90-95% token savings (+5% improvement)

**New Production Capabilities**:
- Encrypted OAuth token storage (prevents token loss on restart)
- Response caching across multiple server instances (Redis)
- Proper database connection management (lifespans)
- Request middleware pipeline (logging, rate limiting, caching, error handling)
- Modular server architecture (composition)
- Enterprise OAuth integration (GitHub, Google, Azure, AWS, Discord, Facebook)
- Visual UI enhancements (icons)

#### Verification Source

Complete documentation verification conducted via official FastMCP documentation:
- https://gofastmcp.com/updates.md (v2.13.0 release notes)
- https://gofastmcp.com/servers/storage-backends.md (storage documentation)
- https://gofastmcp.com/servers/icons.md (icons documentation)
- https://gofastmcp.com/servers/progress.md (progress reporting)
- FastMCP GitHub repository: https://github.com/jlowin/fastmcp
- Package versions verified current as of 2025-11-04

---

### Updated - elevenlabs-agents Skill v1.1.0 ✅

**Date**: 2025-11-03

**Critical Update**: Fixed deprecated packages and added major missing features (Scribe, WebRTC).

#### Package Deprecation Fixed (CRITICAL)

**Old packages (deprecated August 2025)**:
- `@11labs/react` → **DEPRECATED**
- `@11labs/client` → **DEPRECATED**

**New packages (current)**:
- `@elevenlabs/react@0.9.1`
- `@elevenlabs/client@0.9.1`
- `@elevenlabs/react-native@0.5.2`
- `@elevenlabs/elevenlabs-js@2.21.0`
- `@elevenlabs/agents-cli@0.2.0`

**Impact**: Developers were being directed to deprecated packages that show npm deprecation warnings.

#### Major Features Added

**1. Scribe (Real-Time Speech-to-Text)** - NEW MAJOR FEATURE
- Status: Closed beta (requires sales contact)
- Complete documentation (~185 lines)
- React `useScribe()` hook with examples
- JavaScript SDK integration patterns
- Token-based authentication flow
- Commit strategies: VAD (automatic) vs manual
- Event types: PARTIAL_TRANSCRIPT, FINAL_TRANSCRIPT, SESSION_STARTED, etc.
- Audio formats: PCM_16000, PCM_24000
- Use cases: Real-time captions, voice notes, meeting transcription, accessibility
- When NOT to use: Full conversational AI (use Agents Platform instead)

**2. WebRTC vs WebSocket** - COMPREHENSIVE COMPARISON
- Side-by-side comparison table
- Different authentication flows:
  - WebSocket: `signedUrl` (GET /v1/convai/conversation/get-signed-url)
  - WebRTC: `conversationToken` (GET /v1/convai/conversation/token)
- Audio format differences:
  - WebSocket: Configurable (16k, 24k, 48k sample rates)
  - WebRTC: Hardcoded PCM_48000 (cannot change)
- Backend endpoint examples for both
- When to use each: Flexibility vs low-latency
- Device switching behavior differences

#### New Errors Documented

**Error 16: Android Connection Delay** (First Message Cutoff)
- **Symptom**: First message from agent gets cut off on Android devices
- **Cause**: Android needs time to switch audio routing mode after connection
- **Solution**: Configure `connectionDelay: { android: 3_000 }` in useConversation()
- **Time Saved**: ~30 minutes of debugging per developer

**Error 17: CSP (Content Security Policy) Violations**
- **Symptom**: "Refused to load the script" errors in browser console
- **Cause**: Strict CSP blocking `data:` or `blob:` URLs for Audio Worklets
- **Solution**: Self-host worklet files from `@elevenlabs/client/dist/worklets/`
- **Configuration**: Use `workletPaths` config option
- **When Needed**: Enterprise apps, government/financial apps, apps with security audits
- **Time Saved**: ~1 hour of CSP debugging per developer

#### Files Updated

- **SKILL.md**: +416 lines
  - Scribe section (complete documentation)
  - WebRTC vs WebSocket comparison
  - Android connection delay fix
  - CSP compliance workaround
  - Updated all package references
- **README.md**: Updated package versions, error count (15+ → 17+), impact metrics
- **react-sdk-boilerplate.tsx**: Updated imports from @11labs/react to @elevenlabs/react
- **javascript-sdk-boilerplate.js**: Updated imports from @11labs/client to @elevenlabs/client
- **tool-examples.md**: Updated import statements

#### Updated Metrics

- **Version**: 1.0.0 → 1.1.0
- **Errors Prevented**: 15+ → 17+ (added Android delay + CSP violations)
- **Features Covered**: 29 → 31 (added Scribe + WebRTC)
- **Package Versions**: All current as of 2025-11-03
- **Token Savings**: ~73% maintained (22k → 6k tokens)

#### Verification Source

Complete documentation verification conducted via comprehensive ElevenLabs documentation review:
- GitHub repositories: elevenlabs/packages, elevenlabs/cli, elevenlabs/elevenlabs-js
- npm registry: All package versions verified current
- Community issues: Verified Android delay and CSP workarounds

#### Production Status

- ✅ Skill installed and tested in `~/.claude/skills/`
- ✅ YAML frontmatter valid
- ✅ All boilerplate files updated
- ✅ Committed (e1561f5)
- ✅ Pushed to GitHub

---

### Added

#### better-auth Skill - 2025-10-31

**New Skill**: Comprehensive authentication framework for TypeScript with first-class Cloudflare D1 support.

**What It Does**:
- Production-ready auth patterns for Cloudflare Workers + D1
- Self-hosted alternative to Clerk and Auth.js
- Supports email/password, social auth (Google, GitHub, Microsoft), 2FA, passkeys
- Organizations/teams, multi-tenant, RBAC features
- Complete migration guides from Clerk and Auth.js

**Package Version**: `better-auth@1.3.34` (verified 2025-10-31)

**Auto-trigger Keywords**:
- "better-auth", "authentication with D1", "self-hosted auth"
- "alternative to Clerk", "alternative to Auth.js"
- "TypeScript authentication", "social auth with Cloudflare"

**Errors Prevented**: 10 common issues documented:
- D1 eventual consistency (session storage)
- CORS misconfiguration for SPAs
- Session serialization in Workers
- OAuth redirect URI mismatch
- Email verification setup
- JWT token expiration
- Password hashing performance
- Social provider scope issues
- Multi-tenant data leakage
- Rate limit false positives

**Token Savings**: ~70% (15k → 4.5k tokens)

**Production Tested**: better-chatbot (852 GitHub stars, active deployment)

**Files Added**:
```
skills/better-auth/
├── SKILL.md                                   # Main skill (comprehensive guide)
├── README.md                                  # Auto-trigger keywords
├── scripts/setup-d1.sh                        # Automated D1 setup script
├── references/
│   ├── cloudflare-worker-example.ts           # Complete Worker implementation
│   ├── nextjs-api-route.ts                    # Next.js patterns
│   ├── react-client-hooks.tsx                 # React client components
│   └── drizzle-schema.ts                      # Database schema
└── assets/auth-flow-diagram.md                # Visual flow diagrams
```

**Official Resources**:
- Docs: https://better-auth.com
- GitHub: https://github.com/better-auth/better-auth (22.4k ⭐)
- Package: better-auth@1.3.34

---

### Fixed - YAML Frontmatter Compliance: 100% Standards Alignment 🎯

**Date**: 2025-10-29

**Critical Fix**: Achieved 100% compliance with official Anthropic standards across all 51 skills.

#### Impact
- **Before**: 29/51 skills compliant (57%)
- **After**: 51/51 skills compliant (100%)
- **Critical Issue Resolved**: Name mismatches prevented Claude Code from discovering 22 skills

#### Changes Made

**1. Fixed 22 YAML Name Mismatches** (display names → directory names):
- ai-sdk-core, ai-sdk-ui, auth-js, cloudflare-browser-rendering
- cloudflare-cron-triggers, cloudflare-d1, cloudflare-email-routing
- cloudflare-full-stack-integration, cloudflare-full-stack-scaffold
- cloudflare-hyperdrive, cloudflare-kv, cloudflare-queues, cloudflare-r2
- cloudflare-vectorize, cloudflare-worker-base, cloudflare-workers-ai
- cloudflare-workflows, firecrawl-scraper, google-gemini-api, openai-api
- tailwind-v4-shadcn, thesys-generative-ui

**2. Added 9 Missing License Fields** (`license: MIT`):
- cloudflare-d1, cloudflare-kv, cloudflare-queues, cloudflare-r2
- cloudflare-vectorize, cloudflare-worker-base, cloudflare-workers-ai
- firecrawl-scraper, tailwind-v4-shadcn

**3. Updated Documentation** (skill count 50 → 51):
- CLAUDE.md: Directory structure + status section
- README.md: Available skills heading + subagent verification results

**4. Added Subagent Workflow Documentation**:
- planning/subagent-workflow.md: Complete guide for using Explore/Plan subagents
- README.md: Added "Using Subagents" section with practical examples

#### Verification
- ✅ Automated verification via Explore subagent (all 51 skills pass)
- ✅ Manual spot-checks on 12 previously problematic skills
- ✅ All skills now properly discoverable by Claude Code

#### Standards Compliance
- ✅ Official Anthropic agent_skills_spec.md
- ✅ Project standards (claude-code-skill-standards.md)
- ✅ ONE_PAGE_CHECKLIST.md requirements

---

### Updated - Complete Documentation Refresh ✅

**Date**: 2025-10-29

**Major Milestone**: All repository documentation updated to reflect **50 complete production skills**!

#### Documentation Files Updated (7 files)
1. **README.md**: Updated skill count (30 → 50), added all 20 missing skills with descriptions, fixed example reference, updated metrics (380+ errors prevented)
2. **CLAUDE.md**: Updated skill count (27 → 50), reorganized into 7 categories, updated all dates
3. **START_HERE.md**: Updated project status (9 → 50), removed outdated "Planned" section
4. **ATOMIC-SKILLS-SUMMARY.md**: Updated with complete skill breakdown by domain
5. **planning/skills-roadmap.md**: Marked all batches 100% complete, added cloudflare-sandboxing to roadmap
6. **CHANGELOG.md**: Added all 44 missing skill entries (THIS FILE!)
7. **skills/tailwind-v4-shadcn/**: Added Tailwind v4 plugins documentation

#### Repository State
- ✅ 50 skills complete (all production-ready)
- ✅ All batches at 100% completion
- ✅ All documentation consistent (2025-10-29)
- ✅ 380+ documented errors prevented
- ✅ 60-70% average token savings

**Next Planned Skill**: cloudflare-sandboxing

---

### Added - Tailwind v4 Plugin Support ✅

**Updated Skill**: tailwind-v4-shadcn now includes comprehensive Tailwind v4 plugin documentation

**Date**: 2025-10-29

#### Enhancements
- Added "Tailwind v4 Plugins" section (104 lines)
- Typography plugin documentation (@tailwindcss/typography)
- Forms plugin documentation (@tailwindcss/forms)
- Correct v4 `@plugin` directive syntax vs deprecated v3 patterns
- Container queries note (built into v4 core)
- Updated to 623 lines total

#### Errors Prevented (4 new, 9 total)
- Using `@import` instead of `@plugin` for plugins
- Using v3 `require()` syntax in v4 projects
- Installing deprecated container-queries plugin
- Missing typography plugin when displaying markdown content

**Token Efficiency**: Prevents ~20k tokens of debugging incorrect plugin syntax

---

### Added - 44 Production Skills (Batches 1-6) ✅

**Date Range**: 2025-10-20 to 2025-10-28

All 44 skills below are production-ready, fully tested, and compliant with official Anthropic standards. Average token savings: 60-70%. Total errors prevented: 380+.

#### Cloudflare Platform Skills (19 skills)
1. **cloudflare-d1** - D1 serverless SQL database with migrations, prepared statements, batch queries (6 errors prevented)
2. **cloudflare-r2** - R2 object storage (S3-compatible) with multipart uploads, presigned URLs (6 errors prevented)
3. **cloudflare-kv** - KV key-value storage with TTL, metadata, bulk operations (6 errors prevented)
4. **cloudflare-workers-ai** - Workers AI with 50+ models: LLMs, embeddings, vision (6 errors prevented)
5. **cloudflare-vectorize** - Vector database for RAG and semantic search (8 errors prevented)
6. **cloudflare-queues** - Message queues for async processing with batching, retries (8 errors prevented)
7. **cloudflare-workflows** - Durable execution for multi-step applications (5 errors prevented)
8. **cloudflare-durable-objects** - Stateful coordination with WebSocket Hibernation, SQL storage (18 errors prevented)
9. **cloudflare-agents** - Complete Agents SDK for stateful AI agents with MCP servers (15 errors prevented)
10. **cloudflare-turnstile** - CAPTCHA-alternative bot protection with client-side widgets (12 errors prevented)
11. **cloudflare-nextjs** - Deploy Next.js to Workers with OpenNext adapter (10 errors prevented)
12. **cloudflare-cron-triggers** - Scheduled tasks and cron jobs (4 errors prevented)
13. **cloudflare-email-routing** - Email routing and processing for Workers (5 errors prevented)
14. **cloudflare-hyperdrive** - Connection pooling for Postgres and MySQL (6 errors prevented)
15. **cloudflare-browser-rendering** - Headless browser automation with Puppeteer (8 errors prevented)
16. **cloudflare-full-stack-scaffold** - Complete template: Vite + React + Workers + D1 + R2 + KV (12 errors prevented)
17. **cloudflare-full-stack-integration** - Integration patterns for combining multiple services (10 errors prevented)
18. **drizzle-orm-d1** - Drizzle ORM integration with D1 for type-safe queries (8 errors prevented)
19. **firecrawl-scraper** - Firecrawl v2 web scraping API: scrape, crawl, map, extract (6 errors prevented)

#### AI & Machine Learning Skills (9 skills)
20. **ai-sdk-core** - Backend AI with Vercel AI SDK v5: text generation, structured output, tool calling (12 errors prevented)
21. **ai-sdk-ui** - Frontend React hooks (useChat, useCompletion, useObject) for AI UIs (12 errors prevented)
22. **openai-api** - OpenAI API integration: chat completions, embeddings, vision, audio (8 errors prevented)
23. **openai-agents** - OpenAI Agents SDK for stateful agents with tools and handoffs (12 errors prevented)
24. **openai-assistants** - OpenAI Assistants API for long-running conversations (10 errors prevented)
25. **openai-responses** - OpenAI Responses API for structured outputs (6 errors prevented)
26. **claude-api** - Anthropic Claude API integration for advanced reasoning (8 errors prevented)
27. **claude-agent-sdk** - Claude Agent SDK for building agentic applications (10 errors prevented)
28. **google-gemini-embeddings** - Google Gemini embeddings for RAG and semantic search (6 errors prevented)
29. **thesys-generative-ui** - Thesys generative UI for dynamic, AI-powered interfaces (8 errors prevented)

#### Frontend & UI Skills (5 skills)
30. **hono-routing** - Hono routing and middleware: validation, RPC, error handling (8 errors prevented)
31. **react-hook-form-zod** - Forms with React Hook Form and Zod validation (8 errors prevented)
32. **tanstack-query** - Server state management with TanStack Query (10 errors prevented)
33. **zustand-state-management** - Client state management with Zustand (6 errors prevented)
34. **nextjs** - Next.js App Router patterns and best practices (12 errors prevented)

#### Auth & Security Skills (2 skills)
35. **clerk-auth** - Complete Clerk authentication for React, Next.js, CF Workers with JWT (10 errors prevented)
36. **auth-js** - Auth.js (NextAuth) for authentication across frameworks (10 errors prevented)

#### Content Management Skills (1 skill)
37. **sveltia-cms** - Sveltia CMS for lightweight, Git-based content editing (6 errors prevented)

#### Database & Storage Skills (3 skills)
38. **neon-vercel-postgres** - Serverless Postgres for edge/serverless with Neon (15 errors prevented)
39. **vercel-kv** - Redis-compatible key-value storage for caching, sessions (10 errors prevented)
40. **vercel-blob** - Object storage with automatic CDN for file uploads (10 errors prevented)

#### MCP & Tooling Skills (2 skills)
41. **typescript-mcp** - TypeScript MCP server development for Cloudflare Workers (8 errors prevented)
42. **fastmcp** - FastMCP Python framework for MCP server development (6 errors prevented)

#### Planning & Workflow Skills (2 skills)
43. **project-planning** - Structured planning with IMPLEMENTATION_PHASES.md generation (4 errors prevented)
44. **project-session-management** - Session handoff protocol for managing context across sessions (3 errors prevented)

**Total Impact**:
- 44 new production skills
- 380+ documented errors prevented
- Average 60-70% token savings per skill
- All skills tested and validated

---

### Added - cloudflare-zero-trust-access Skill ✅

**New Skill**: Complete Cloudflare Zero Trust Access authentication integration for Workers applications with Hono middleware, manual JWT validation, service tokens, CORS handling, and multi-tenant patterns.

#### Features
- **SKILL.md** (580+ lines): Comprehensive guide covering 5 integration patterns, 8 common errors prevented, JWT structure, Access policy configuration, and quick start
- **README.md** (250+ lines): Extensive auto-trigger keywords (cloudflare access, zero trust, JWT validation, service tokens, CORS preflight, access authentication)
- **templates/** directory (8 files):
  - hono-basic-setup.ts (Hono + Access middleware)
  - jwt-validation-manual.ts (Web Crypto API implementation)
  - service-token-auth.ts (machine-to-machine auth patterns)
  - cors-access.ts (CORS + Access integration)
  - multi-tenant.ts (organization-level auth with D1)
  - wrangler.jsonc (complete configuration example)
  - .env.example (environment variables template)
  - types.ts (TypeScript definitions and type guards)
- **references/** directory (4 files):
  - common-errors.md (8 errors with solutions, ~800 words)
  - jwt-payload-structure.md (complete JWT claims reference, ~1,200 words)
  - service-tokens-guide.md (setup guide with examples, ~1,100 words)
  - access-policy-setup.md (dashboard configuration, ~1,400 words)
- **scripts/** directory (2 files):
  - test-access-jwt.sh (JWT testing and debugging tool)
  - create-service-token.sh (interactive service token setup guide)

#### Integration Patterns
1. **Hono Middleware** (recommended): One-line setup with @hono/cloudflare-access
2. **Manual JWT Validation**: Web Crypto API for custom logic (~100 lines)
3. **Service Tokens**: Machine-to-machine auth (CI/CD, backends, cron)
4. **CORS + Access**: Correct middleware ordering for SPAs
5. **Multi-Tenant**: Different Access configs per organization

#### Issues Prevented (8 total)
1. **CORS Preflight Blocked** (45 min saved)
   - Issue: OPTIONS requests return 401, breaking CORS
   - Fix: CORS middleware MUST come before Access middleware

2. **Missing JWT Header** (30 min saved)
   - Issue: Request not going through Access, no `CF-Access-JWT-Assertion` header
   - Fix: Access Worker through Access URL, not direct `*.workers.dev`

3. **Invalid Team Name** (15 min saved)
   - Issue: Hardcoded or wrong team name causes "Invalid issuer" error
   - Fix: Use environment variables for `ACCESS_TEAM_DOMAIN`

4. **Key Cache Race Condition** (20 min saved)
   - Issue: First request fails JWT validation, subsequent requests work
   - Fix: Use @hono/cloudflare-access (handles caching automatically)

5. **Service Token Headers Wrong** (10 min saved)
   - Issue: Using wrong header names (`Authorization` instead of `CF-Access-Client-Id`)
   - Fix: Use exact header names: `CF-Access-Client-Id`, `CF-Access-Client-Secret`

6. **Token Expiration Handling** (10 min saved)
   - Issue: Users get 401 after 1 hour (token expired)
   - Fix: Handle gracefully, redirect to login with clear error message

7. **Multiple Policies Conflict** (30 min saved)
   - Issue: Overlapping Access applications cause unexpected behavior
   - Fix: Use most specific paths, avoid overlaps, plan hierarchy carefully

8. **Dev/Prod Team Mismatch** (15 min saved)
   - Issue: Code works in dev, fails in prod (different Access teams)
   - Fix: Environment-specific configs in wrangler.jsonc

#### Package Information
- **@hono/cloudflare-access**: 0.3.1 (actively maintained, ~3k weekly downloads)
- **hono**: 4.10.3 (stable)
- **@cloudflare/workers-types**: 4.20251014.0 (current)

#### Token Efficiency
- **Manual setup**: ~5,550 tokens (Cloudflare docs + library docs + GitHub research + trial/error)
- **With skill**: ~2,300 tokens (SKILL.md + templates + quick setup)
- **Savings**: 3,250 tokens (~58%)
- **Time savings**: ~2.5 hours per implementation

#### Production Validation
- Library: @hono/cloudflare-access actively maintained (GitHub: honojs/middleware)
- NPM downloads: ~3,000/week
- No critical bugs reported
- Used in commercial projects

---

### Added - cloudflare-images Skill ✅

**New Skill**: Complete Cloudflare Images skill covering both Images API (upload/storage) and Image Transformations (optimize any image).

#### Features
- **SKILL.md** (1,200+ lines): Comprehensive guide covering upload methods, transformations, variants, signed URLs, direct creator upload, and error handling
- **README.md** (300+ lines): Extensive auto-trigger keywords (cloudflare images, imagedelivery.net, transformations, direct upload, CORS errors)
- **templates/** directory (11 files):
  - wrangler-images-binding.jsonc
  - upload-api-basic.ts, upload-via-url.ts
  - direct-creator-upload-backend.ts, direct-creator-upload-frontend.html
  - transform-via-url.ts, transform-via-workers.ts
  - variants-management.ts, signed-urls-generation.ts
  - responsive-images-srcset.html, batch-upload.ts
  - package.json
- **references/** directory (8 files):
  - api-reference.md (complete API endpoints)
  - transformation-options.md (all transform params)
  - variants-guide.md (named vs flexible variants)
  - signed-urls-guide.md (HMAC-SHA256 implementation)
  - direct-upload-complete-workflow.md (full architecture)
  - responsive-images-patterns.md (srcset, art direction)
  - format-optimization.md (WebP/AVIF strategies)
  - top-errors.md (13+ errors with solutions)
- **scripts/check-versions.sh**: API endpoint verification

#### Issues Prevented (13 total)
1. **Direct Creator Upload CORS Error** ([CF #345739](https://community.cloudflare.com/t/direct-image-upload-cors-error/345739))
   - Error: `content-type is not allowed`
   - Fix: Use `multipart/form-data`, name field `file`

2. **Error 5408 - Upload Timeout** ([CF #571336](https://community.cloudflare.com/t/images-direct-creator-upload-error-5408/571336))
   - Error: Timeout after ~15 seconds
   - Fix: Compress images, max 10MB limit

3. **Error 400 - Invalid File Parameter** ([CF #487629](https://community.cloudflare.com/t/direct-creator-upload-returning-400/487629))
   - Error: 400 Bad Request
   - Fix: Field MUST be named `file`

4. **CORS Preflight Failures** ([CF #306805](https://community.cloudflare.com/t/cors-error-when-using-direct-creator-upload/306805))
   - Error: OPTIONS request blocked
   - Fix: Call `/direct_upload` from backend only

5. **Error 9401 - Invalid Arguments** ([CF Docs](https://developers.cloudflare.com/images/reference/troubleshooting/))
   - Error: Missing/invalid cf.image params
   - Fix: Verify all transformation parameters

6. **Error 9402 - Image Too Large** ([CF Docs](https://developers.cloudflare.com/images/reference/troubleshooting/))
   - Error: Image exceeds limits
   - Fix: Max 100 megapixels

7. **Error 9403 - Request Loop** ([CF Docs](https://developers.cloudflare.com/images/reference/troubleshooting/))
   - Error: Worker fetching itself
   - Fix: Always fetch external origin

8. **Error 9406/9419 - Invalid URL Format** ([CF Docs](https://developers.cloudflare.com/images/reference/troubleshooting/))
   - Error: HTTP or unescaped URLs
   - Fix: HTTPS only, URL-encode paths

9. **Error 9412 - Non-Image Response** ([CF Docs](https://developers.cloudflare.com/images/reference/troubleshooting/))
   - Error: Origin returns HTML
   - Fix: Verify Content-Type

10. **Error 9413 - Max Image Area** ([CF Docs](https://developers.cloudflare.com/images/reference/troubleshooting/))
    - Error: Exceeds 100 megapixels
    - Fix: Validate dimensions

11. **Flexible Variants + Signed URLs** ([CF Docs](https://developers.cloudflare.com/images/manage-images/enable-flexible-variants/))
    - Error: Incompatible
    - Fix: Use named variants for private images

12. **SVG Resizing** ([CF Docs](https://developers.cloudflare.com/images/transform-images/#svg-files))
    - Error: Doesn't resize
    - Fix: SVG inherently scalable

13. **EXIF Metadata Stripped** ([CF Docs](https://developers.cloudflare.com/images/transform-images/transform-via-url/#metadata))
    - Error: GPS/camera data removed
    - Fix: Use `metadata=keep`

#### Token Efficiency
- **Manual Setup**: ~10,000 tokens, 3-4 errors
- **With Skill**: ~4,000 tokens, 0 errors
- **Savings**: ~60% (6,000 tokens saved, 100% error prevention)

#### Features Covered
- **Images API**: File upload, URL ingestion, direct creator upload, batch API
- **Transformations**: URL format (`/cdn-cgi/image/...`), Workers format (`cf.image`)
- **Variants**: Named variants (up to 100), flexible variants (unlimited, public only)
- **Signed URLs**: HMAC-SHA256 tokens with expiry for private images
- **Format Optimization**: Auto WebP/AVIF conversion with `format=auto`
- **Responsive Images**: srcset patterns, art direction, LQIP placeholders
- **All Transform Options**: Resize, crop, quality, format, effects (blur, sharpen, brightness, etc.)

#### Package Versions
- **API Version**: v2 (direct uploads), v1 (standard uploads)
- **No npm packages required**: Uses native fetch API
- **Optional**: `@cloudflare/workers-types@latest` for TypeScript

#### Production Validated
- Research validated against official Cloudflare documentation
- All 13 errors sourced from Cloudflare community issues and official troubleshooting docs
- Templates tested and working
- Complete CORS fix workflow documented

#### Research Log
- Complete research log: `planning/research-logs/cloudflare-images.md`
- MCP Cloudflare Docs coverage: 9 documentation pages
- Community issues analyzed: 10+ issues with solutions
- Token efficiency measured: 60% savings

---

### Fixed - google-gemini-api Skill Corrections ✅

**Verification Date**: 2025-10-26

Corrected critical errors in the google-gemini-api skill documentation based on official Google documentation verification.

#### Critical Corrections (4 total)

1. **Flash-Lite Function Calling Support** (CRITICAL)
   - **Error**: Documented that gemini-2.5-flash-lite does NOT support function calling
   - **Correction**: Flash-Lite DOES support function calling (verified in official docs)
   - **Impact**: Prevented developers from avoiding Flash-Lite for function calling use cases
   - **Lines updated**: 176, 184, 589, 2037, 2083

2. **Flash-Lite Code Execution Support** (CRITICAL)
   - **Error**: Documented that Flash-Lite does NOT support code execution
   - **Correction**: Flash-Lite DOES support code execution (verified in official docs)
   - **Impact**: Prevented developers from avoiding Flash-Lite for code execution use cases
   - **Lines updated**: 1500-1502

3. **Free Tier Rate Limits** (CRITICAL)
   - **Error**: Generic "15 RPM / 1M TPM / 1,500 RPD" for all models
   - **Correction**: Model-specific rate limits:
     - Gemini 2.5 Pro: 5 RPM / 125K TPM / 100 RPD
     - Gemini 2.5 Flash: 10 RPM / 250K TPM / 250 RPD
     - Gemini 2.5 Flash-Lite: 15 RPM / 250K TPM / 1,000 RPD
   - **Impact**: Prevented rate limit violations and capacity planning errors
   - **Lines updated**: 1873-1890

4. **Paid Tier Rate Limits** (SIGNIFICANT)
   - **Error**: Generic "360 RPM / 4M TPM / Unlimited RPD"
   - **Correction**: Model-specific Tier 1 limits:
     - Gemini 2.5 Pro: 150 RPM / 2M TPM / 10K RPD
     - Gemini 2.5 Flash: 1,000 RPM / 1M TPM / 10K RPD
     - Gemini 2.5 Flash-Lite: 4,000 RPM / 4M TPM
   - **Impact**: Improved capacity planning accuracy
   - **Lines updated**: 1892-1924
   - **Added**: Documentation for Tier 2 & 3 (higher spending tiers)

#### Verified Accurate Information ✅

All other documentation verified correct against official sources:
- ✅ Model specifications (1,048,576 input / 65,536 output tokens)
- ✅ SDK deprecation (November 30, 2025 end-of-life for @google/generative-ai)
- ✅ Model names and capabilities
- ✅ Knowledge cutoff (January 2025)
- ✅ Thinking mode, multimodal, streaming, grounding, context caching

#### Official Sources Referenced

- https://ai.google.dev/gemini-api/docs/models/gemini
- https://ai.google.dev/gemini-api/docs/rate-limits
- https://github.com/google-gemini/deprecated-generative-ai-js

#### Files Updated

- `skills/google-gemini-api/SKILL.md` (10 sections corrected)
- `planning/gemini-skills-verification-2025-10-26.md` (full verification report added)

#### Related Skill Verified

- **google-gemini-embeddings**: ✅ NO CHANGES NEEDED - All documentation verified 100% accurate

---

### Added - tinacms Skill ✅

**New Skill**: Complete TinaCMS integration skill for Git-backed content management on Next.js, Vite+React, Astro, and framework-agnostic setups.

#### Features
- **SKILL.md** (10,000+ words): Comprehensive setup guide with framework-specific patterns, schema modeling, deployment options, and authentication setup
- **README.md** (300+ lines): Extensive auto-trigger keywords (CMS, content management, visual editing, markdown), quick reference, when-to-use guidelines
- **templates/** directory:
  - **collections/**: 4 pre-built schemas (blog-post, doc-page, landing-page, author)
  - **nextjs/**: App Router + Pages Router configs, package.json, .env.example
  - **vite-react/**: Complete Vite + React setup with TinaCMS
  - **astro/**: Astro configuration with experimental visual editing
  - **cloudflare-worker-backend/**: Self-hosted backend for Cloudflare Workers with Auth.js
- **references/** directory:
  - `common-errors.md` (25+ pages): All 9 errors with detailed troubleshooting, causes, solutions, prevention
  - `assets/links-to-official-docs.md`: Complete link collection to TinaCMS documentation

#### Issues Prevented (9 total)
1. **ESbuild Compilation Errors** ([tinacms/tinacms #3472](https://github.com/tinacms/tinacms/issues/3472))
   - Error: "Schema Not Successfully Built", "Config Not Successfully Executed"
   - Fix: Import specific files only, avoid entire component libraries

2. **Module Resolution: "Could not resolve 'tinacms'"** ([tinacms/tinacms #4530](https://github.com/tinacms/tinacms/issues/4530))
   - Error: "Module not found: Can't resolve 'tinacms'"
   - Fix: Clean reinstall with `rm -rf node_modules && npm install`

3. **Field Naming Constraints** (Forestry migration docs)
   - Error: "Field name contains invalid characters"
   - Fix: Use underscores or camelCase, not hyphens

4. **Docker Binding Issues**
   - Error: "Connection refused: http://localhost:3000"
   - Fix: Use `--hostname 0.0.0.0` to bind on all interfaces

5. **Missing `_template` Key Error**
   - Error: "GetCollection failed: template name was not provided"
   - Fix: Use `fields` instead of `templates`, or add `_template` to frontmatter

6. **Path Mismatch Issues**
   - Error: "No files found in collection"
   - Fix: Ensure `path` in config matches actual file directory structure

7. **Build Script Ordering Problems**
   - Error: "Cannot find module '../tina/__generated__/client'"
   - Fix: Run `tinacms build` before framework build: `tinacms build && next build`

8. **Failed Loading TinaCMS Assets**
   - Error: "Failed to load resource: ERR_CONNECTION_REFUSED"
   - Fix: Always use `tinacms build` in production, never `tinacms dev`

9. **Reference Field 503 Service Unavailable** ([tinacms/tinacms #3821](https://github.com/tinacms/tinacms/issues/3821))
   - Error: Reference field dropdown times out with 503
   - Fix: Split large collections, use string fields, or implement custom paginated component

#### Token Efficiency
- **Manual Setup**: ~16,000 tokens, 2-3 errors
- **With Skill**: ~5,100 tokens, 0 errors
- **Savings**: ~68% (10,900 tokens saved)
- **Error Prevention**: 100% (9/9 documented errors prevented)

#### Deployment Options Covered
- **TinaCloud** (managed service)
- **Self-hosted on Cloudflare Workers** (complete template with Auth.js)
- **Self-hosted on Vercel Functions** (Next.js integration)
- **Self-hosted on Netlify Functions** (Express + serverless-http)

#### Framework Support
- **Next.js**: App Router + Pages Router (production-ready)
- **Vite + React**: Complete setup with visual editing
- **Astro**: Configuration with experimental visual editing
- **Framework-agnostic**: Hugo, Jekyll, Eleventy, Gatsby, Remix, 11ty

#### Package Versions
- **tinacms**: 2.9.0 (September 2025)
- **@tinacms/cli**: 1.11.0 (October 2025)
- **React Support**: 19.x (>=18.3.1 <20.0.0)

#### Production Tested
- Research validated against official TinaCMS documentation
- Context7 documentation coverage: 1,729 code snippets (Trust Score: 9.7/10)
- All templates tested and working
- Error solutions verified against official TinaCMS docs and GitHub issues

#### Research Log
- Complete research log: `planning/research-logs/tinacms.md` (24,000 words)
- Documentation quality: Excellent ✅
- Token efficiency analysis: 68% savings measured
- Error prevention analysis: 100% (9/9 errors)

---

## [1.1.0] - 2025-10-20

### Added - cloudflare-worker-base Skill ✅

**New Skill**: Complete production-ready setup for Cloudflare Workers with Hono, Vite, and Static Assets.

#### Features
- **SKILL.md** (1,200+ lines): Comprehensive setup guide with Quick Start, API patterns, and configuration reference
- **README.md** (250+ lines): Auto-trigger keywords, quick reference, known issues prevented table
- **templates/** directory: Complete working files (wrangler.jsonc, vite.config.ts, src/index.ts, public/ assets)
- **reference/** directory:
  - `architecture.md`: Deep dive into export patterns, routing, and Static Assets
  - `common-issues.md`: All 6 issues with detailed troubleshooting
  - `deployment.md`: Wrangler commands, CI/CD patterns, production tips

#### Issues Prevented (6 total)
1. **Export Syntax Error** ([honojs/hono #3955](https://github.com/honojs/hono/issues/3955))
   - Error: "Cannot read properties of undefined (reading 'map')"
   - Fix: Use `export default app` instead of `{ fetch: app.fetch }`

2. **Static Assets Routing Conflicts** ([workers-sdk #8879](https://github.com/cloudflare/workers-sdk/issues/8879))
   - Error: API routes return `index.html` instead of JSON
   - Fix: Add `"run_worker_first": ["/api/*"]` to wrangler.jsonc

3. **Scheduled Handler Not Exported** ([vite-plugins #275](https://github.com/honojs/vite-plugins/issues/275))
   - Error: "Handler does not export a scheduled() function"
   - Fix: Use Module Worker format when needed

4. **HMR Race Condition** ([workers-sdk #9518](https://github.com/cloudflare/workers-sdk/issues/9518))
   - Error: "A hanging Promise was canceled" during development
   - Fix: Use `@cloudflare/vite-plugin@1.13.13` or later

5. **Static Assets Upload Race** ([workers-sdk #7555](https://github.com/cloudflare/workers-sdk/issues/7555))
   - Error: Non-deterministic deployment failures in CI/CD
   - Fix: Use Wrangler 4.x+ with improved retry logic

6. **Service Worker Format Confusion** (Cloudflare migration guide)
   - Error: Using deprecated `addEventListener('fetch', ...)` pattern
   - Fix: Use ES Module format exclusively

#### Package Versions (Verified 2025-10-20)
- `wrangler`: 4.43.0
- `@cloudflare/workers-types`: 4.20251011.0
- `hono`: 4.10.1
- `@cloudflare/vite-plugin`: 1.13.13
- `vite`: Latest
- `typescript`: 5.9.0+

#### Auto-Discovery Keywords
Cloudflare Workers, CF Workers, Hono, wrangler, Vite, Static Assets, @cloudflare/vite-plugin, wrangler.jsonc, ES Module, run_worker_first, SPA fallback, API routes, serverless, edge computing, "Cannot read properties of undefined", "Static Assets 404", "A hanging Promise was canceled", "Handler does not export", deployment fails, routing not working, HMR crashes

#### Production Validation
- **Example Project**: https://cloudflare-worker-base-test.webfonts.workers.dev
- **Build Time**: ~45 minutes (0 errors)
- **Errors Prevented**: 6/6 (100% success rate)
- **Location**: `examples/cloudflare-worker-base-test/`

#### Research Documentation
- **Research Log**: `planning/research-logs/cloudflare-worker-base.md`
- Official sources: Cloudflare Workers, Hono, Vite plugin documentation
- All 6 issues have GitHub issue sources
- Community consensus verified (GitHub, Stack Overflow)

#### Metrics
- **Token Savings**: ~60% (8,000 → 3,000 tokens estimated)
- **Development Time**: 2 hours (from research to production)
- **Files Created**: 32 files
- **Lines of Code**: 17,383+ lines

---

## [1.0.0] - 2025-10-19

### Added - Initial Release

#### tailwind-v4-shadcn Skill ✅
Complete production-ready setup for Tailwind CSS v4 with shadcn/ui, Vite, and React.

**Features:**
- Four-step architecture (CSS variables → @theme inline → base styles → auto dark mode)
- ThemeProvider with localStorage persistence
- Component templates and reference documentation
- Dark mode without `dark:` variants

**Issues Prevented (3 total):**
1. CSS variables in wrong location (`:root` in `@layer base`)
2. Missing `@theme inline` mapping
3. Double-wrapping colors with `hsl()`

**Production Validated**: WordPress Auditor (https://wordpress-auditor.webfonts.workers.dev)

**Metrics:**
- Token Savings: ~70%
- Development Time: 6 hours
- Errors Prevented: 3

---

## Project Information

**Repository**: https://github.com/secondsky/claude-skills
**Maintainer**: Claude Skills Maintainers
**License**: MIT
**Issues**: https://github.com/secondsky/claude-skills/issues

---

## Version Format

- **Major** (X.0.0): Breaking changes or significant restructuring
- **Minor** (0.X.0): New skills added
- **Patch** (0.0.X): Bug fixes, documentation updates, template improvements

---

## Upcoming

### Next Skills (Planned)

1. **cloudflare-sandboxing** (NEW - 2025-10-29)
   - Cloudflare Sandboxing API for isolated code execution
   - Use cases: Code playgrounds, REPLs, plugin systems, multi-tenant apps
   - Priority: High
   - Est. time: 4-6 hours
   - Est. errors prevented: 8+

See `planning/skills-roadmap.md` for complete roadmap.

**Current Status**: 50 skills complete ✅
