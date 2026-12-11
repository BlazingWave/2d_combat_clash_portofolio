# Architecture — Combat RPG 2.5D

**Status:** Active
**Last Updated:** 07/12/2026

---

## 1. Documentation Structure (`res://ABOUT MY GAME/`)

This directory contains internal project documentation, design decisions, and technical specifications maintained across key development milestones.

| File | Scope | Primary Function |
|---|---|---|
| `00_OVERVIEW.md` | Project Scope | Project summary, vision, and objectives. |
| `01_DESIGN_NOTES.md` | Game Design | Mechanics design, gameplay behavior, and balance notes. |
| `02_TECHNICAL_NOTES.md` | Technical Architecture | System architecture, state machines, and script details. |
| `03_FORMULAS.md` | Combat Math | Official mathematical formulas (Damage, Clash, etc.). |
| `04_PROGRESS.md` | Feature Tracking | Feature status (Completed / Pending / In Testing). |
| `05_BUG_LOG.md` | Issue Tracking | Bug records, root causes, and resolutions. |
| `07_ARCHITECTURE.md` | Project Layout | Repository directory layout and script dependencies. |

---

## 2. Project Structure (`res://`)

The directory tree below defines where assets, resources, scenes, and scripts are organized.

```text
res://
|-- assets/
|-- resources/
|   `-- WEAPON/
|
|-- SCENE/
|   |-- UI/
|   |   |-- StatDistributionPanel.tscn
|   |   |-- StatHud.tscn
|   |   `-- WarningOverlay.tscn
|   |-- VFX/
|   |   |-- clash_vfx.tscn
|   |   |-- clash_vfx_pool.tscn
|   |   |-- M2ChargeIndicator.tscn
|   |   |-- shockwave_vfx.tscn
|   |   `-- shockwave_vfx_pool.tscn
|   `-- (other gameplay scenes)
|
`-- Scripts/
    |-- CORE/
    |   `-- Combat/
    |       |-- attack_pattern.gd
    |       |-- combat_calculator.gd
    |       |-- stat_distribution.gd
    |       `-- weapon_data.gd
    |
    `-- GAMEPLAY/
        |-- Camera/
        |-- Combat/             # Core combat logic
        |   |-- attack_controller.gd
        |   `-- helper_dependency/
        |       |-- clash_resolver.gd
        |       |-- combo_selector.gd
        |       |-- swing_tween_builder.gd
        |       `-- target_filter.gd
        |   `-- VFX/            # Combat visual effects
        |       |-- clash_vfx.gd
        |       |-- clash_vfx_pool.gd
        |       |-- M2ChargeIndicator.gd
        |       |-- shockwave_vfx.gd
        |       `-- shockwave_vfx_pool.gd
|
        |-- Entities/           # TargetDummy, Enemies
        |-- PLAYER/             # Player movement & visuals
        |-- Stats/              # PlayerStats.gd, (Later EnemyStats)
        |-- UI/                 # UI System
        |   |-- Player/         # PlayerHealth.gd
        |   |-- stat_bar.gd     # Health & Stamina HUD
        |   |-- stat_hud.gd     # HUD Stat (STR/RES/STA)
        |   |-- stat_distribution_panel.gd
        |   |-- ui_manager.gd
        |   `-- warning_overlay.gd
        `-- WORLD/

```

### Structure Notes (as of 22/11/2026)

* **`helper_dependency/`** — Four pure (`RefCounted`, static) helpers from the 5-stage refactor. `swing_tween_builder.gd` accepts optional visual parameters (`skew`, `scale`) for Pseudo-3D effects.
* **`player_stats.gd`** — Manages V1 Stamina (state, regeneration, consumption, penalty) and V1 Stat Distribution (`anchor` field, `_str/res/sta_mult`, dormant `_buff_*_mult`, `distribution_changed` signal, `print_stat_debug`). `_ready()` calls `reset_distribution()` so entities start balanced at `50/50/50`. The `modifier_config` field was removed during legacy cleanup (21–22/11/2026). Formula wrappers (`get_attack_force/speed/recovery/momentum/clash`) forward `distribution` directly to `CombatCalculator`.
* **`stat_distribution.gd`** — Pure base data resource defaulting to `50/50/50`. Validated via `is_product_valid()` (replacing `is_total_valid()`). The `STR_mult × RES_mult × STA_mult = 1.0` constraint applies to Distribution Multipliers rather than Base Stat × Distribution Multiplier.
* **`stat_bar.gd`** — Health and stamina HUD bar with a proportional negative zone. `stamina_source` is resolved per entity (dummies reference their own child `PlayerStats`).
* **`attack_controller.gd`** — Handles M1/M2 stamina consumption, `weapon_visual_pivot` isolation for Pseudo-3D visuals, `[VIS]` debug output, and M2 Clash fixes (checking idle vs. swinging targets). `_resolve_player_stats_from_owner()` (added 18/11/2026) auto-resolves `player_stats` from the owner's child `PlayerStats` if not manually assigned, invoked in `_ready()` after `_resolve_ownership()`.
* **`attack_pattern.gd`** — Added Pseudo-3D visual fields (`windup_skew`, `windup_scale`, `swing_skew`, `swing_scale`).
* **Per-Entity `PlayerStats` (18/11/2026)** — Each entity (player, dummy) has its own child `PlayerStats` node with an isolated `stat_distribution` instance, resolving cross-entity stamina drain (Bug #26).

### Structure Notes (as of 07/12/2026)

* **`Stats/` Directory**: Houses `player_stats.gd` (and future `enemy_stats.gd`), separated from `Combat/` so stats remain accessible to other systems (such as Inventory or Dialogue).
* **`Combat/VFX/` Directory**: Isolates visual effect scripts from core combat logic.
* **Legacy Cleanup**: The `resources/Stat Modifier/` directory was removed after replacing the preset modifier system with Stat Distribution V2.
* **UI Architecture**: Uses a centralized `CanvasLayer` (`UILayer`) and `ui_manager.gd` to coordinate menu and HUD visibility.