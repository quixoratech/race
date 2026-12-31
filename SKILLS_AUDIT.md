# Skills audit — OVERDRIVE: DRIFT DISTRICT

Audit date: 2026-12-30 (UTC). Project scope: `/home/user/race`.

## Environment and method

- Actual agent: Arena.ai Agent Mode, **not Claude Code**. No claim is made that a Claude Code skill is active in this session.
- Node.js `v22.22.3`; npm/npx `10.9.8`; Skills CLI `1.13.1` (meets Node >= 22.20.0).
- `npx skills find Godot --no-telemetry` returned `SKILLS_SEARCH_FAILED: Search request failed`. GitHub public repository search/API was used as a read-only fallback.
- Downloaded skill text was treated as untrusted. Candidate source, license, maintenance metadata, instructions, and installed files were inspected. No install scripts from candidate skill repositories were run.
- The Skills CLI reported `SKILLS_AUDIT_SKIPPED` because GitHub did not confirm public status, commonly due to rate limiting. This was not bypassed. Manual source review was performed instead; the remote skills.sh audit remains unavailable.

## Installed and verified

| Skill | Publisher / source | Purpose | Verification |
| --- | --- | --- | --- |
| `find-skills` | Vercel Labs, `vercel-labs/skills`, commit `d39719a60cc463f507bec94c362b15b2bdd08a4e` | Discover and install agent skills | Installed at `.claude/skills/find-skills/SKILL.md`; listed by `npx skills list`; lockfile present |
| `godot-gdscript` | `gamedev-skills/awesome-gamedev-agent-skills`, Apache-2.0, commit `cee2f348184fea7f908ff898177fc9294eca00ae` | Typed Godot 4 GDScript, lifecycle, compile checks | Installed copy matches reviewed source; listed and lockfile present |
| `godot-physics` | Same repository/commit | Godot 4 2D/3D bodies, collision masks, rays, Jolt notes | Installed copy matches reviewed source; listed and lockfile present |
| `godot-3d-essentials` | Same repository/commit | 3D cameras, lights, environment, materials, scene checks | Installed copy matches reviewed source; listed and lockfile present |
| `godot-ui-control` | Same repository/commit | Godot Control layout, themes, focus, responsive UI | Installed copy matches reviewed source; listed and lockfile present |
| `godot-gdscript-headless-testing` | Same repository/commit | SceneTree test runner and meaningful exit codes | Installed copy matches reviewed source; listed and lockfile present |
| `godot-export` | Same repository/commit | Godot export presets, CLI export, Android build notes | Installed copy matches reviewed source; listed and lockfile present |

All seven are project-scoped Claude Code copies. `skills-lock.json` records their source commits and hashes. The current Arena session can read these files manually, but they are not represented as automatically loaded Claude Code skills.

## Discovered but rejected

- **Full `gamedev-skills` catalog / router**: rejected because installing all 83 skills would violate the focused-scope requirement and add unrelated engines and workflows.
- **`jame581/GodotPrompter`**: rejected as a duplicate, much larger plugin framework with unrelated mobile IAP, ads, signing, and agent-installation surface. Selected focused skills provide the needed guidance without that surface.
- **`Innerdialogue/godot-agent-skills`**: rejected because its installer replaces destination skill folders, its README says host/Godot testing is not yet tested, and it duplicates the selected collection with less installation history.
- **Generic web-game, Unity, Unreal, paid Scenario, and credential-dependent candidates**: rejected as unrelated to a Godot 4 Android project or incompatible with the offline/no-paid-service requirement.
- **Search results without a verified relevant skill**: not installed; no fake Godot substitute was created.

## Activation limitation

A new Claude Code session is required if these project skills are to be loaded by Claude Code. Arena.ai Agent Mode does not confirm automatic activation. The master prompt therefore treats the installed `SKILL.md` files as supporting references, not as instructions that override the user's specification or system safety rules.
