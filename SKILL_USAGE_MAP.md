# Skill usage map

The master prompt remains the primary specification. These installed skills are supporting references only; they do not grant permission to change scope, disable checks, or invent test results.

| Master phase | Relevant installed skill(s) | How it is used |
| --- | --- | --- |
| 1 — Environment and foundation | `godot-gdscript`, `godot-3d-essentials` | Check Godot version/renderer settings, typed GDScript conventions, and basic 3D scene requirements. Environment facts come from actual tool checks. |
| 2 — Architecture and greybox | `godot-3d-essentials`, `godot-ui-control` | Build a current camera/light/environment and a real playable scene; use Control-based menu structure. |
| 3 — Vehicle physics and drifting | `godot-physics`, `godot-gdscript` | Choose one physics architecture, configure collision layers/masks and rays, keep fixed-step calculations separate from rendering. Drift tuning is project-specific and must be tested. |
| 4 — Touch controls and mobile UI | `godot-ui-control` | Use anchored Controls, simultaneous input handling, readable HUD/menu layout, and focus-safe pause flow. |
| 5 — Vehicle models and materials | `godot-3d-essentials` | Use procedural meshes/materials, correct transforms, and original asset documentation; no external model license is assumed. |
| 6 — Track, environment, lighting | `godot-3d-essentials`, `godot-physics` | Add a drivable circuit, collision boundaries, sky/sun/ambient lighting, and reusable geometry. |
| 7 — Graphics and cinematic effects | `godot-3d-essentials` | Use Compatibility-renderer-safe smoke, skid marks, chase camera, and quality fallbacks; renderer capabilities are checked rather than assumed. |
| 8 — Scoring, audio, garage | `godot-gdscript` | Connect real vehicle state to scoring/audio/garage; use typed, testable GDScript. |
| 9 — Save and reliability | `godot-gdscript`, `godot-ui-control` | Use Godot user data, defensive parsing, explicit pause/back/focus behavior, and safe scene transitions. |
| 10 — Mobile performance | `godot-3d-essentials`, `godot-gdscript-headless-testing` | Apply real preset settings and measure-first profiling where tooling permits; do not label desktop/headless numbers as Android performance. |
| 11 — QA and bug fixing | `godot-gdscript-headless-testing`, `godot-gdscript`, `godot-physics` | Use a SceneTree runner with failure counts/exit codes, import checks, smoke-log scans, and focused regression tests. |
| 12 — Android APK export | `godot-export` | Follow matching Godot 4.8 templates, Android SDK/JDK requirements, arm64-v8a, and secret-free debug export workflow. Actual build result is reported separately. |
| 13 — Release audit | All applicable skills | Re-run available checks, audit assets/secrets/docs, and distinguish verified results from external blockers. |

`find-skills` is used only for skill discovery/installation workflow; it does not provide Godot or Android engineering knowledge.
