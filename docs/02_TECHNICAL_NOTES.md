# Technical Notes — Combat RPG 2.5D

**Project:** Combat RPG 2.5D
**Engine:** Godot 4.7.1
**Target Hardware:** AMD Radeon R7 (Compatibility renderer)
**Status:** Development
**Last Updated:** 07/12/2026

---

## 1. System Overview

| System | Status | Primary Files |
|---|---|---|
| Damage Formula (M1) | Completed | CombatCalculator.gd |
| Clash Force Formula (M1) | Completed | CombatCalculator.gd |
| Recovery Formula (M1) | Completed | CombatCalculator.gd |
| Attack Speed Formula (M1) | Completed | CombatCalculator.gd |
| M2 Formula | Completed | AttackController.gd |
| Charged M2 Formula | Completed | AttackController.gd |
| Angle Revert | Completed | AttackController.gd |
| M1 Combo (4 Patterns) | Completed | AttackController.gd |
| M2 (Right Click) | Completed | AttackController.gd |
| Charged M2 | Completed | AttackController.gd |
| Clash VFX (Flash) | Completed | clash_vfx.gd, clash_vfx_pool.gd |
| VFX Pooling | Completed | clash_vfx_pool.gd |
| M2 Charge Indicator | Completed | M2ChargeIndicator.gd |
| M2 Shake | Completed | AttackController.gd |
| HUD Health Bar | Completed | stat_bar.gd |
| HUD Stamina Bar (Placeholder) | Completed | stat_bar.gd |
| TargetDummy Clash Force | Completed | TargetDummy.gd |
| Debug Timestamps | Completed | AttackController.gd |
| Splash Damage (M2) | Completed | AttackController.gd |
| Multi-Clash (M2) | Completed | AttackController.gd |
| Shockwave VFX | Completed | ShockwaveVfx.gd, ShockwaveVfxPool.gd |
| Ground Impact | Completed | AttackController.gd |
| Lag Safety | Completed | AttackController.gd |
| Two-Way Clash | Completed | AttackController.gd |
| Direct Body Hit (M1) | Completed | AttackController.gd |
| Multi-Hit Falloff (M1) | Completed | AttackController.gd |
| AI Dummy | Completed | TargetDummy.gd, AttackController.gd |
| Faction (Anti-Friendly Fire) | Completed | AttackController.gd |
| Clash Metadata Lookup | Completed | AttackController.gd |
| Near-Clash Swing Slowdown (M1 + M2) | Completed (Experimental) | AttackController.gd |
| Clash Resolver (helper) | Completed | helper_dependency/clash_resolver.gd |
| Combo Selector (helper) | Completed | helper_dependency/combo_selector.gd |
| Swing Tween Builder (helper) | Completed | helper_dependency/swing_tween_builder.gd |
| Target Filter (helper) | Completed | helper_dependency/target_filter.gd |
| perform_attack / _start_m2 Extraction | Completed | AttackController.gd |
| Stamina System V1 (logic + HUD) | Completed | PlayerStats.gd, stat_bar.gd |
| Proportional Negative Zone | Completed | PlayerStats.gd, stat_bar.gd |
| Stat Distribution V1 (Anchor-Only, API) | Completed | PlayerStats.gd, StatDistribution.gd |
| Per-Entity Dummy PlayerStats (auto-resolve) | Completed | AttackController.gd |
| StatModifierConfig Legacy Cleanup | Completed | PlayerStats.gd |
| Stat Distribution V2 (API + UI Panel) | Completed | PlayerStats.gd, StatDistributionPanel.gd |
| Stat HUD (Phase 1 Read-Only) | Completed | stat_hud.gd |
| Warning Overlay (3s Cooldown) | Completed | warning_overlay.gd |

---

## 2. System Architecture

### 2.1 Combat Flow (M1) — V4

Player Input (Left Click)
↓
AttackController.perform_attack()
↓
Tween: Windup -> Swing -> Recovery
↓
Hitbox active during Swing
↓
_poll_hitbox() every frame
↓
├── Area overlap? -> _try_hit_area() -> Clash (if both swinging)
└── Body overlap? -> _try_hit_body() -> Direct Hit

Clash won:
  Store remaining clash value as pending damage (_clash_pending)
  Apply Near-Clash Slowdown (if enabled and margin is narrow)
  Wait for target body contact -> _try_hit_body() -> apply damage
  If body is not contacted before swing finishes -> pending damage is forfeited

Clash lost:
  Stop swing, revert angle, pending damage is forfeited
  (Near-Clash Slowdown is NOT executed — winner only)

### 2.1a Internal Flow of perform_attack() (Post-Extraction)

perform_attack()
├── _perform_attack_validate()               -> initial guard
├── _perform_attack_reset_state(instance_id) -> reset M1 state
├── _perform_attack_compute_angles(pattern)  -> start/end angle + revert state
├── _perform_attack_compute_timings(pattern) -> duration, slide, recovery
├── _perform_attack_log_start(...)           -> log Attack step / slide / ATTACK INSTANCE
└── _perform_attack_build_tween(...)         -> Windup tween + SwingTweenBuilder

All sub-functions are private and are not accessed externally outside `AttackController`.

### 2.2 M2 Flow (Right Click)

Right Click (Tap)
↓
AttackController._start_m2()
↓
Tween: M2_WINDUP -> M2_SWING -> M2_RECOVERY
↓
Hitbox active during M2_SWING
↓
_try_hit_m2() -> Multi-Clash + Direct Hit + _queue_m2_splash()
  Each time a Clash is won vs non-ground target -> _apply_near_clash_slowdown(ratio)
↓
_physics_process -> _start_m2_splash() (Splash + Shockwave A/B)

Right Click (Hold)
↓
AttackController._start_m2()
↓
Tween: M2_WINDUP
↓
_on_m2_windup_finished() -> check button state
├── Still held -> M2_CHARGE (charge increases, shake, label)
└── Already released -> M2_SWING (standard M2)
↓
M2_SWING -> M2_RECOVERY

### 2.2a Internal Flow of _start_m2() (Post-Extraction)

_start_m2()
├── _start_m2_validate()               -> initial guard
├── _start_m2_reset_state(instance_id) -> reset M2 state
├── _start_m2_compute_angles(pattern)  -> start/end angle + revert state
├── _start_m2_compute_timings(pattern) -> M2 duration, M2 slide
├── _start_m2_log_start(...)           -> log M2 START
└── _start_m2_build_tween(...)         -> M2 windup tween + finished -> _on_m2_windup_finished

### 2.3 Clash VFX Flow

Clash occurs
↓
_vfx_triggered_this_instance?
├── Already triggered -> skip
└── Not yet triggered -> spawn VFX
	↓
	_get_hitbox_contact_point()
	↓
	clash_vfx_pool.spawn(transform, color)
	↓
	VFX active, scale + alpha animation
	↓
	Completed -> _return_vfx() to pool

### 2.4 Splash & Shockwave Flow (M2)

M2 Clash / Ground Impact occurs
↓
_m2_clash_records (stores target_id, ratio, ratio_a, ratio_b, contact, body_pos)
↓
Swing finishes / Clash Lost -> _queue_m2_splash()
↓
Next _physics_process -> _start_m2_splash()
├── Build waves: _build_splash_waves()
├── Spawn visual: _spawn_shockwave() / delayed timer (if delay > 0)
├── Collect targets: _calculate_splash_targets() (CircleShape2D query)
├── Filter: not clash target, not direct hit, has take_damage()
└── Apply damage: _apply_splash_damage()

### 2.5 Clash Metadata Lookup Flow

_ready():
  _resolve_ownership() -> find root with group "player"/"enemy"
  _register_clash_lookup():
	root.set_meta("attack_controller", self)
	hitbox.set_meta("attack_controller", self)

_poll_hitbox():
  for area in overlapping_areas:
	other = area.get_meta("attack_controller")
	if other != null: _try_hit_area(area)

### 2.6 AttackController State Machine

IDLE
↓ (M1 input)
WINDUP -> SWING (hitbox ON) -> RECOVERY -> IDLE

IDLE
↓ (M2 tap input)
M2_WINDUP -> M2_SWING -> M2_RECOVERY -> IDLE

IDLE
↓ (M2 hold input)
M2_WINDUP -> M2_CHARGE (charge increases)
↓ (release)
M2_SWING -> M2_RECOVERY -> IDLE

If Clash is lost:
SWING/M2_SWING -> (clash lost) -> RECOVERY (with angle revert + M2 splash)

If Clash is won (M1):
  Damage is stored in _clash_pending, awaiting body contact
  If body is not contacted before swing finishes -> forfeited
  Remaining swing angle and slide are trimmed (total duration unchanged) -> swing appears to slow down

### 2.7 Near-Clash Swing Slowdown Flow

Clash won (M1 or M2), non-ground target
↓
ratio = losing_clash / winning_clash (0..1)
↓
_apply_near_clash_slowdown(ratio)
├── Guard: slowdown_enabled == true
├── Guard: _attack_phase == "SWING" or "M2_SWING" (not near end of swing)
├── Guard: not a Clash loss (slowdown applies to winner only)
├── factor = _get_reduction_factor(ratio)  (ease-in: pow(clamp(ratio/0.99,0,1), curve_power))
├── angle_red = max_angle_reduction * factor
├── slide_red = max_slide_reduction * factor
├── remaining_time = (_swing_end_msec - now) / 1000
├── new_remaining = max(|remaining_angle| * (1 - angle_red), min(min_remaining_angle, |remaining_angle|)) * sign
├── new_end_angle = current_rotation + new_remaining
├── Kill old swing tween, create new tween:
│     swing (new_end_angle, remaining_time)
│     -> _on_swing_ended (recovery)
│     -> recovery -> _on_attack_finished
└── Slide: trim remaining distance proportionally, re-tween with remaining slide time

Total swing duration REMAINS UNCHANGED (`remaining_time`); only angular travel and slide distance are trimmed.

### 2.8 Refactor Architecture: Helper Dependencies

AttackController.gd (Node, orchestrator)
│
├── ClashResolver (RefCounted, static)      -> clash_resolver.gd
│   resolve(own_clash, opponent_clash) -> {lost, draw, ratio}
│   get_revert_angle(angle_stop, start_angle, direction, revert_ratio)
│   get_ratio(player_clash, target_clash, player_lost)
│
├── ComboSelector (RefCounted, static)      -> combo_selector.gd
│   select(combo_patterns, random_slots) -> Array[AttackPattern]
│
├── SwingTweenBuilder (RefCounted, static)  -> swing_tween_builder.gd
│   chain_swing_and_recovery(tween, pivot, end_angle, swing_time, recovery_time, on_swing_ended, on_finished)
│   chain_revert_and_recovery(tween, pivot, angle_stop, angle_final, revert_duration, recovery_time, on_finished)
│
└── TargetFilter (RefCounted, static)       -> target_filter.gd
	is_self(target, hitbox)
	is_friendly(target, own_faction)
	is_ground(target, ground_group)

Design Principles:
- Helpers are pure functions. They hold no state and do not access nodes outside passed parameters.
- Helpers are NOT added to the scene tree; they are exposed via global `class_name`.
- `AttackController` remains the orchestrator. Helpers do not invoke one another.

---

## 3. Files & Responsibilities

### 3.1 CombatCalculator.gd (RefCounted)

Responsibility: Combat formulas (pure math, stateless).

Functions:
- get_stat_rate(percent)
- get_str_damage_modifier(dist)
- get_res_damage_factor(dist)
- get_resilience_speed_modifier(dist)
- get_momentum_multiplier(dist)
- get_str_recovery_modifier(dist)
- calculate_attack_force(weapon, dist)
- calculate_attack_speed(weapon, dist)
- calculate_recovery_duration(weapon, dist)
- calculate_clash_force(weapon, dist)
- _finite_or(value, fallback)

`get_stamina_capacity()` and `map_share()` were removed as dead code (outputs were unused in combat), and the `config: StatModifierConfig` parameter was removed from all signatures.

### 3.2 AttackController.gd (Node)

Responsibility: Attack control (M1 + M2), tweens, hitboxes, clashes, VFX, charge, Splash Damage, Multi-Clash, Shockwave integration, Ground Impact, AI support, Faction checks, Direct Hit, Multi-Hit Falloff, and Near-Clash Swing Slowdown.

**Orchestrator.** Invokes four helpers (`ClashResolver`, `ComboSelector`, `SwingTweenBuilder`, `TargetFilter`). Helpers are pure and stateless.

M1 Functions (entry):
- perform_attack() — orchestrates 6 sub-functions; stamina is consumed after validation and prior to setting `is_attacking = true`.
- _start_new_combo()
- _prepare_combo() -> delegates to `ComboSelector`

M1 Functions (private sub-functions, verified against `attack_controller.gd` v10):
- `_perform_attack_validate()` — line 410
- `_perform_attack_reset_state(_instance_id)` — line 431
- `_perform_attack_compute_angles(current_pattern)` — line 469
- `_perform_attack_compute_timings(current_pattern)` — line 492
- `_perform_attack_log_start(_current_pattern, timings)` — line 530
- `_perform_attack_build_tween(instance_id, _current_pattern, angles, timings)` — line 569

M2 Functions (entry):
- _start_m2() — orchestrates 6 sub-functions; checks `can_afford` without deducting stamina.
- _on_m2_windup_finished(instance_id)
- _update_m2_charge(delta)
- _update_m2_shake(delta)
- _on_m2_release()
- _start_m2_swing(instance_id) — deducts stamina once when the swing begins (for both tap and charged M2).
- _reset_weapon_pivot_position()
- is_m2_charging()
- get_m2_charge_percentage()
- _get_m2_attack_speed()
- _get_m2_recovery_duration()
- _get_m2_charge_time()
- _get_charge_multiplier(fraction)

M2 Functions (private sub-functions, verified against `attack_controller.gd` v10):
- `_start_m2_validate()` — line 2164
- `_start_m2_reset_state(_instance_id)` — line 2180
- `_start_m2_compute_angles(pattern)` — line 2210
- `_start_m2_compute_timings(pattern)` — line 2225
- `_start_m2_log_start(instance_id, timings)` — line 2254
- `_start_m2_build_tween(instance_id, angles, timings)` — line 2270

**Note:** `_start_m2_splash()` (line 1880) and `_start_m2_swing()` (line 2373) are **NOT** part of the 12 extracted sub-functions; both are existing pre-refactor M2 functions for splash and swing execution.

Clash / VFX Functions:
- _spawn_clash_vfx(player_clash, target_clash)
- _get_clash_revert_angle(angle_stop) -> delegates to `ClashResolver`
- _get_clash_vfx_color(player_clash, target_clash)
- _get_hitbox_contact_point()

Slide Functions:
- _start_holder_slide(target_offset, duration, label)
- _kill_slide_tween()
- _reset_holder_to_base()

Safety Functions:
- _safe_duration(value)
- _sanitize_vector(value)
- _safe_force(value)
- _safe_multiplier(value)
- _finite_or(value, fallback)

Stamina Functions (V1):
- _can_afford_stamina(cost, label) -> bool  (returns `true` if `player_stats == null`)
- _try_consume_stamina(cost) -> bool        (returns `true` if `player_stats == null`)

M2 / Splash Functions:
- _try_hit_m2(target)
- _reset_m2_clash_state()
- _get_clash_percent(clash_value)
- _get_clash_ratio(player_clash, target_clash, player_lost) -> delegates to `ClashResolver`
- _check_m2_lag(delta)
- _queue_m2_splash(instance_id)
- _build_splash_waves()
- _start_m2_splash()
- _calculate_splash_targets(center, radius)
- _apply_splash_damage(target, damage)
- _spawn_shockwave(center, is_wave_a)
- _track_clash_target(target)
- _track_direct_hit_target(target)
- _track_splash_target(target, damage)

V4 Direct Hit Functions (M1):
- _get_m1_clash_fraction()
- _reset_m1_clash_state()
- _forfeit_pending_hits()
- _spawn_body_hit_vfx()

Near-Clash Slowdown Functions:
- _get_reduction_factor(reduction_percent) -> float
	Ease-in curve: `pow(clamp(reduction_percent / 0.99, 0, 1), curve_power)`
- _apply_near_clash_slowdown(reduction_percent) -> void
	Trims remaining swing angle and remaining slide. Kills the active swing tween and creates a new tween (`remaining_time`).
	Only runs during `SWING` / `M2_SWING` phases, not when Clash is lost.
	Invoked from:
	  - `_receive_clash_outcome()` (M1, after `_store_clash_win`)
	  - `_try_hit_m2()`          (M2, after direct hit, only if won and not ground)

AI / Faction Functions:
- request_attack()
- _resolve_ownership()
- _resolve_player_stats_from_owner()  (auto-resolves `player_stats` from the owner's child `PlayerStats`)
- get_owner_node()
- _register_clash_lookup()
- _get_controller_from_meta(node)
- _is_friendly(target)
- _get_damage_receiver(target)
- _owner_name()
- _print_hitbox_layers()
- _bits_to_layers(bits)

**Per-Entity PlayerStats:**
Each entity (player, dummy) owns its own `PlayerStats` child node. `_ready()` calls `_resolve_player_stats_from_owner()` after `_resolve_ownership()`: if `player_stats` is not manually wired in the Inspector, the system auto-resolves it from the owner's child `PlayerStats`. This isolates stamina and stat distribution across entities (resolving Bug #26). See §3.2e for the `PlayerStats` API.

### 3.2a helper_dependency/clash_resolver.gd (RefCounted)

Responsibility: Clash resolution (pure math, stateless).

Functions (all static):
- resolve(own_clash, opponent_clash) -> {lost, draw, ratio}
- get_revert_angle(angle_stop, start_angle, direction, revert_ratio) -> float
- get_ratio(player_clash, target_clash, player_lost) -> float

### 3.2b helper_dependency/combo_selector.gd (RefCounted)

Responsibility: M1 combo sequence selection (pure, stateless).

Functions (all static):
- select(combo_patterns, random_slots) -> Array[AttackPattern]

### 3.2c helper_dependency/swing_tween_builder.gd (RefCounted)

Responsibility: Builds chained swing + recovery tweens onto a provided `Tween` instance (does not instantiate a new `Tween`).

Functions (all static):
- chain_swing_and_recovery(tween, pivot, end_angle, swing_time, recovery_time, on_swing_ended, on_finished) -> void
- chain_revert_and_recovery(tween, pivot, angle_stop, angle_final, revert_duration, recovery_time, on_finished) -> void

### 3.2d helper_dependency/target_filter.gd (RefCounted)

Responsibility: Target filtering (self, faction, ground). Pure and stateless.

Functions (all static):
- is_self(target, hitbox) -> bool
- is_friendly(target, own_faction) -> bool
- is_ground(target, ground_group) -> bool

### 3.2e PlayerStats.gd (Node)

Responsibility: Holds stat distribution and V1 stamina (state, regeneration, consumption, penalty).

**Stamina V1 API:**
- get_stamina_current() -> float
- get_stamina_max() -> float
- get_stamina_min() -> float  (= `-get_stamina_max() * stamina_negative_zone_ratio`)
- can_afford_stamina(cost) -> bool
- try_consume_stamina(cost) -> bool
- get_stamina_multiplier() -> float  (1.0 if >= 0, `stamina_penalty_multiplier` if < 0)
- get_effective_str() / get_effective_res() -> float

**Signal:**
- stamina_changed(current: float, max_value: float)

**Penalty via effective distribution:**
- _get_effective_distribution() -> StatDistribution
  - Without penalty (stamina >= 0): returns the original `stat_distribution`.
  - With penalty (stamina < 0): returns a copy with STR/RES multiplied by the multiplier.

**Note:** `stamina_negative_zone_ratio` resides in `PlayerStats` (not `stat_bar.gd`). The HUD reads `get_stamina_min()` from the source.

**Stat Distribution V1 API:**
- set_anchor(new_anchor: String) -> void  ("STR" | "RES" | "STA", jumps to 2.0×)
- set_anchor_value(value: float) -> void  (clamps 0.5–2.0, recomputes the other two stats)
- reset_distribution() -> void  (resets all to 1.0)
- get_base_distribution() -> StatDistribution
- get_dist_multipliers() -> Dictionary  ({str, res, sta})
- get_effective_percentages() -> Dictionary  (base × dist × buff × penalty, in percent)
- get_effective_distribution() -> StatDistribution  (for `CombatCalculator`)
- print_stat_debug(weapon: WeaponData = null) -> void  (full per-layer debug output)

**Stat Distribution V1 State:**
- `anchor: String` (Inspector, default "STR")
- `_str_mult`, `_res_mult`, `_sta_mult` (computed from anchor, product = 1.0)
- `_buff_str_mult`, `_buff_res_mult`, `_buff_sta_mult` (dormant 1.0, prepared for future buffs, outside the constraint)

**Additional Signal:**
- distribution_changed()  (emitted when `_*_mult` changes)

**Effective Layer Chain (order):**
`base_percent × dist_mult × buff_mult × stamina_penalty = effective_percent`

**Note:** `_get_effective_distribution()` is extended to include `_*_mult` and `_buff_*_mult`.
Fast path: when all multipliers are neutral (mult = 1.0, buff = 1.0, penalty = 1.0), `stat_distribution` is returned directly without duplication.

`@export var modifier_config: StatModifierConfig` was removed from `PlayerStats`. Formula wrappers (`get_attack_force/speed/recovery/momentum/clash`) now forward `distribution` directly to `CombatCalculator` without a `config` parameter, and `get_stamina_capacity()` was removed.

Additional APIs implemented to support the UI panel: set_secondary_value(), set_free_mode(), set_multipliers_raw(), and an updated set_anchor() behavior (which preserves the current value).

**Constraint scope:** `STR_mult × RES_mult × STA_mult = 1.0` applies to **Distribution Multiplier** only (not Base Stat × Distribution Multiplier). Buff multipliers sit outside this constraint.

### 3.2f Stat Distribution V2 API (in PlayerStats.gd)
- set_secondary_value(stat, value): Configures a non-anchor stat within dynamic bounds.
- set_free_mode(enabled): Enables free mode (bypasses the product constraint).
- set_multipliers_raw(s, r, t): Sets raw multipliers (0.02 - 10.0).
- is_free_mode() / is_auto_free_mode(): Checks mode status.
- Auto Free Mode in `_ready()`: If base distribution != 50/50/50, sets `_free_mode` and `_auto_free_mode` to `true`.

### 3.2g Additional UI Modules (Phase 2)
- stat_hud.gd: Read-only corner HUD (STR, RES, STA) synchronized with `distribution_changed` and `stamina_changed`.
- stat_distribution_panel.gd: Interactive panel (Slider, LineEdit, Anchor radio controls). Handles input, base × mult conversion, red slider highlights, and a 3-second warning cooldown.
- warning_overlay.gd: Modal warning popup. Frees the node with `queue_free()` when the OK button is pressed.
- ui_manager.gd: Toggles visibility between `StatDistributionPanel` and `StatHud` using the `C` or `Esc` key (via `_unhandled_input`).

### 3.3 clash_vfx.gd (Node2D)

Responsibility: Single VFX instance.

Scene Structure:
ClashVfx (Node2D) — script
└── Visual (Node2D) — scale + modulate animation
	└── Sprite2D — texture

Functions:
- play(world_transform, color)
- _finish()
- _set_inactive()

### 3.4 clash_vfx_pool.gd (Node2D)

Responsibility: Pre-loaded VFX pool.

Functions:
- spawn(world_transform, color)
- _return_vfx(vfx)

### 3.5 ShockwaveVfx.gd (Node2D)

Responsibility: Single ring shockwave VFX instance.

Scene Structure:
ShockwaveVfx (Node2D) — script
└── Visual (Node2D) — scale + modulate animation
	└── Sprite2D — texture

Functions:
- play(world_position, radius, color, duration, expand_speed, fade_speed)
- _apply_progress(progress)
- _finish()
- _set_inactive()

### 3.6 ShockwaveVfxPool.gd (Node2D)

Responsibility: Pre-loaded shockwave VFX pool.

Functions:
- spawn(world_position, radius, color, duration, expand_speed, fade_speed)
- get_available_count()
- _return_vfx(vfx)

### 3.7 stat_bar.gd (Node2D)

Responsibility: HUD bar (health + stamina).

**Scene Structure (render order, back to front):**

StatBar (Node2D) — script
├── Border (ColorRect)
├── Divider (ColorRect)
├── HealthSection (Node2D)
│ ├── HealthBackground (ColorRect) ← back layer
│ ├── HealthFill (ColorRect) ← middle layer
│ └── HealthGlow (ColorRect) ← front layer (pulse overlay)
└── StaminaSection (Node2D)
├── StaminaFill (ColorRect) ← back layer
└── StaminaGlow (ColorRect) ← front layer (pulse overlay)


**Note:** Higher child index renders further forward. Glow elements must sit at the highest index within their section so the pulse overlay remains visible. `@onready` paths do not depend on child index order.

**Stamina V1:**
- Positive layout: fills from `x=0`, width = `stamina_w × pos_percent`.
- Negative layout: fills from `x=0`, width = `neg_zone_w × neg_percent`.
- `neg_zone_w = stamina_w × (|min| / max)` — read from `PlayerStats.get_stamina_min()`.
- Pulse: uses a separate `_stamina_pulse_phase`, reset upon entering the negative zone.

### 3.8 TargetDummy.gd (StaticBody2D)

Responsibility: Testing dummy (AI, HP, Clash Force).

Functions:
- take_damage(amount, instance_id, pattern_index)
- get_clash_force()
- _reset_after_defeat()
- _physics_process(delta) — AI: visual flip, distance check, `request_attack()`

Notes:
- The dummy uses `attack_controller.request_attack()` to attack (AI).
- `clash_when_idle = true` on the dummy so it participates in Clashes when attacked.

Additional Notes (as of 30/10/2026):
- **AI Dummy uses only the first 2 attack patterns** from its weapon's `attack_patterns`, selected at **random** per attack (`step` is always 1).
- **Consecutive pattern cycling is not yet implemented**, unlike the Player (which cycles 1→2→3→4→1→...).
- `Attack Patterns: 4` in logs is the pattern count in `WeaponData`, **not** an indication that the dummy uses all 4.
- Intended by design for lightweight testing (the dummy does not require long combos). Can be upgraded later if AI closer to the Player is needed.

### 3.9 M2ChargeIndicator.gd (Control)

Responsibility: M2 charge percentage indicator (e.g., `"50%"` label).

Scene Structure:
M2ChargeIndicator (Control) — script
└── Label — must be named `"Label"`

Functions:
- _ready() — configures `z_index`, `mouse_filter`, and alignment
- _process(delta) — updates label while charging

Notes:
- Position: `weapon_pivot.global_position + m2_label_offset`
- Label does not rotate with the parent so text remains legible
- Color sourced from `weapon_data.m2_label_color`
- Font size sourced from `weapon_data.m2_label_font_size`
- Visible only during the `M2_CHARGE` state

---

## 4. Data Structures

### 4.1 StatDistribution.gd (Resource)

```gdscript
@export var str_percent: float = 40.0
@export var resilience_percent: float = 40.0
@export var stamina_percent: float = 20.0

```

### 4.2 WeaponData.gd (Resource)

M1 Fields:

```gdscript
@export var weapon_name: String = ""
@export var attack_patterns: Array[AttackPattern] = []
@export var base_attack_force: float = 10.0
@export var base_attack_speed: float = 1.0
@export var base_stamina_cost: float = 10.0
@export var base_recovery: float = 0.10
@export var weight: float = 1.0

```

M2 Fields:

```gdscript
@export_group("M2 - Attack Pattern")
@export var m2_attack_patterns: Array[AttackPattern] = []

@export_group("M2 - Multiplier")
@export var m2_base_attack_multiplier: float = 1.0
@export var m2_base_attack_speed_multiplier: float = 1.0
@export var m2_base_recovery_multiplier: float = 1.0
@export var m2_base_clash_multiplier: float = 1.0

@export_group("M2 - Charge")
@export var m2_charge_time: float = 2.0
@export var m2_max_charge_bonus_multiplier: float = 2.5

@export_group("M2 - Shake")
@export var m2_shake_enabled: bool = true
@export var m2_shake_max_amplitude: float = 3.0
@export var m2_shake_frequency: float = 8.0

@export_group("M2 - Label")
@export var m2_label_offset: Vector2 = Vector2(0, -20)
@export var m2_label_color: Color = Color.WHITE
@export var m2_label_font_size: int = 16

@export_group("M2 - Stamina")
@export var m2_stamina_cost: float = 20.0

```

Splash & Shockwave Fields:

```gdscript
@export_group("M2 - Splash")
@export var m2_base_splash_radius: float = 200.0
@export var m2_max_splash_radius: float = 200.0
@export var m2_splash_damage_percent: float = 0.5

@export_group("M2 - Shockwave Visual")
@export var m2_shockwave_duration: float = 0.3
@export var m2_shockwave_expand_speed: float = 2.0
@export var m2_shockwave_fade_speed: float = 2.0

```

### 4.3 AttackPattern.gd (Resource)

```gdscript
@export var start_angle: float = -60.0
@export var end_angle: float = 60.0
@export var duration: float = 0.3
@export var direction: AttackDirection = AttackDirection.FORWARD
@export var start_delay: float = 0.0

# Slide
@export var windup_slide_offset: Vector2 = Vector2.ZERO
@export var windup_slide_duration: float = 0.0
@export var swing_slide_offset: Vector2 = Vector2.ZERO
@export var swing_slide_duration: float = 0.0

```

### 4.4 Active M2 Configuration (colossal_sword.tres)

| Parameter | Value |
| --- | --- |
| m2_base_attack_multiplier | 1.5 |
| m2_base_attack_speed_multiplier | 0.8 |
| m2_base_recovery_multiplier | 1.5 |
| m2_base_clash_multiplier | 2.0 |
| m2_charge_time | 3.0 |
| m2_max_charge_bonus_multiplier | 2.5 |
| m2_shake_max_amplitude | 2.0 |
| m2_shake_frequency | 10.0 |
| m2_label_color | Blue |
| m2_label_font_size | 20 |

### 4.5 AttackController Constants (V4)

| Constant | Value | Purpose |
| --- | --- | --- |
| CLASH_REVERT_RATIO | 0.5 | Portion of swing progress reversed on loss |
| CLASH_REVERT_DURATION | 0.2 | Revert animation duration |
| LAG_DELTA_THRESHOLD | 0.05 | Physics delta threshold treated as lag (~20 FPS) |
| GROUND_GROUP | "ground" | Ground node group name |
| SPLASH_MAX_RESULTS | 32 | Maximum splash query results |
| SHOCKWAVE_COLOR_A | White | Weapon contact shockwave color |
| SHOCKWAVE_COLOR_B | Orange | Body/ground shockwave color |
| SHOCKWAVE_VISUAL_DELAY | 0 | Visual delay for shockwave A on win |
| FACTION_GROUPS | ["player", "enemy"] | Faction group names |
| META_CONTROLLER | "attack_controller" | Metadata lookup key |
| BODY_HIT_FALLOFF | 0.9 | Per-body-hit falloff (-10%) |
| BODY_HIT_VFX_COLOR | Yellow | Body hit VFX color |
| FALLOFF_ON_CLASH_WIN_HIT | false | Whether post-clash-win hits apply falloff |

### 4.6 Near-Clash Slowdown Parameters (Inspector)

```gdscript
@export_group("Near-Clash Slowdown")
@export var slowdown_enabled: bool = false
@export_range(0.0, 1.0, 0.01) var max_angle_reduction: float = 0.30
@export_range(0.0, 1.0, 0.01) var max_slide_reduction: float = 0.30
@export_range(0.0, 180.0, 1.0) var min_remaining_angle: float = 10.0
@export_range(1.0, 4.0, 0.1) var curve_power: float = 2.0

```

| Parameter | Script Default | Purpose |
| --- | --- | --- |
| slowdown_enabled | false | Enables or disables the feature |
| max_angle_reduction | 0.30 | Maximum remaining angle reduction (30%) |
| max_slide_reduction | 0.30 | Maximum remaining slide reduction (30%) |
| min_remaining_angle | 10.0 | Minimum remaining angle (degrees) to prevent stalled swings |
| curve_power | 2.0 | Ease-in curve exponent (2 = quadratic, 3 = cubic) |

**Script Default vs. Runtime Notes:**

* **Script defaults** (in `@export`): `max_angle_reduction = 0.30`, `max_slide_reduction = 0.30`, `min_remaining_angle = 10.0`, `curve_power = 2.0`.
* **Inspector values** at runtime **may be adjusted** for tuning experiments (e.g., `0.7 / 0.7 / 10° / 2.0`). This project is built for exploratory iteration rather than universal balancing.
* **Script defaults are not overwritten to 0.7.** `0.7` represents an experimental configuration example rather than a final value.
* Balance parameters remain experimental and subject to iteration.

Runtime state variables (not Inspector properties):

* `_current_end_angle`   : swing end angle for this instance (set in `perform_attack` / `_start_m2`)
* `_swing_end_msec`      : swing deadline timestamp (set when swing starts)
* `_swing_slide_target`  : target offset for swing slide
* `_swing_slide_end_msec`: slide deadline timestamp

### 4.7 Near-Clash Slowdown Integration Notes

* Invoked in `_receive_clash_outcome()` (M1) AFTER `_store_clash_win`, with `ratio = clampf(opponent_clash / own_clash, 0, 1)`.
* Invoked in `_try_hit_m2()` (M2) after a direct hit, ONLY when `not player_lost and not is_ground`.
* Ground impacts and Clash losses do not trigger slowdown.
* Slowdown does not modify damage, clash values, splash, `_clash_pending`, or `_m2_clash_records`.
* The active swing tween is killed and recreated with `remaining_time` (total swing duration unchanged).
* The slide tween is also recreated using the remaining slide time (`_swing_slide_end_msec`).

**Flexibility Notes:**

* Inspector parameters `slowdown_enabled`, `max_angle_reduction`, `max_slide_reduction`, `min_remaining_angle`, and `curve_power` can be modified freely in the Inspector for testing.
* `@export` defaults in the script remain unchanged unless explicitly decided otherwise.
* Slowdown is **disabled** by default (`slowdown_enabled = false`) and must be enabled to observe its effect.

### 4.8 Stamina V1 Parameters (PlayerStats)

```gdscript
@export_group("Stamina")
@export var stamina_max: float = 100.0
@export_range(0.0, 100.0, 0.5) var stamina_regen_percent_per_second: float = 10.0
@export_range(0.1, 1.0, 0.05) var stamina_penalty_multiplier: float = 0.8
@export var debug_print_stamina: bool = true
@export_range(0.0, 1.0, 0.001) var stamina_negative_zone_ratio: float = 0.30

```

| Parameter | Script Default | Purpose |
| --- | --- | --- |
| stamina_max | 100.0 | Maximum stamina capacity |
| stamina_regen_percent_per_second | 10.0 | Regeneration rate per second (% of max) |
| stamina_penalty_multiplier | 0.8 | STR/RES multiplier when stamina < 0 |
| stamina_negative_zone_ratio | 0.30 | Negative zone proportion (0.30 = min -30, 0.50 = min -50) |

**Script Default vs. Runtime Notes:**

* Script defaults: `stamina_negative_zone_ratio = 0.30`, `stamina_penalty_multiplier = 0.8`.
* Runtime test values: may be adjusted in the Inspector (e.g., 0.50, 0.70). **Not final values.**
* **Proportional zone:** `get_stamina_min() = -get_stamina_max() * stamina_negative_zone_ratio`.
* **HUD:** `stat_bar.gd` reads `_stamina_min` from the source with a proportional layout (`|min| / max`).

### 4.9 Stamina HUD Parameters (stat_bar.gd)

```gdscript
@export_group("Stamina Negative Zone")
@export var stamina_negative_pulse_enabled: bool = true
@export var stamina_negative_pulse_base_frequency: float = 0.5
@export var stamina_negative_pulse_max_frequency: float = 3.0
@export_range(0.0, 1.0, 0.01) var stamina_negative_pulse_amplitude: float = 1.0

```

**Note:** `stamina_negative_zone_ratio` is **not** stored in `stat_bar.gd`; it is read from `PlayerStats.get_stamina_min()`.

### 4.10 Stat Distribution V1 Parameters (PlayerStats)

```gdscript
@export_group("Stat Distribution V1")
@export var anchor: String = "STR"

```

| Parameter | Script Default | Purpose |
| --- | --- | --- |
| anchor | "STR" | Stat designated as anchor (valid values: "STR" / "RES" / "STA") |

**Runtime state (not Inspector properties):**

* `_str_mult`, `_res_mult`, `_sta_mult` : float, product = 1.0, updated via `set_anchor()` / `set_anchor_value()` / `reset_distribution()`
* `_buff_str_mult`, `_buff_res_mult`, `_buff_sta_mult` : float, default 1.0, dormant (no active writer yet)

**Compensation formula:**

```text
compensation = sqrt(1.0 / anchor_value)
anchor_value range: 0.5 .. 2.0

```

**`set_anchor()` behavior:**
Selecting a new anchor jumps it to `2.0×` and recomputes the other two stats to `√(1/2.0) ≈ 0.7071`, without retaining the previous anchor's value.

**`_ready()` behavior:**
Entities start balanced: `reset_distribution()` is called in `_ready()`, setting all multipliers to `1.0`. The `anchor` field retains its value (default `"STR"`) but is not auto-applied until user interaction (via `set_anchor()` / `set_anchor_value()`).

**Script Default vs. Runtime Notes:**

* Default base `StatDistribution`: 50/50/50 (superseding the earlier 40/40/20).
* Runtime test values (e.g., player 80/80/50, dummy 70/70/50) are experimental configurations; documented defaults remain 50/50/50.

**V1 Scope:**

* Anchor-only (single anchor) — Included
* Full API (set/get/debug) — Included
* In-game slider UI — Separate task
* No-Anchor mode — Deferred
* Multi-anchor — Disallowed
* Preset system — Deferred

---

## 6. Technical Constraints

| Parameter | Constraint | Rationale |
| --- | --- | --- |
| MIN_STAT_RATE | 0.05 | Prevents division by zero |
| MIN_ATTACK_SPEED | 0.05 | Prevents division by zero |
| RES_DAMAGE_WEIGHT | < 1.053 | Prevents negative damage |
| RES | < 600% | Prevents swing duration < 1 physics frame |
| Stat percentage | >= 0 | Prevents negative stat values |
| m2_charge_time | >= 0.01 | Prevents division by zero |
| max_angle_reduction | 0..1 | Caps angle reduction at 100% |
| max_slide_reduction | 0..1 | Caps slide reduction at 100% |
| min_remaining_angle | 0..180 | Prevents swing stall or overshooting end angle |
| curve_power | 1..4 | Keeps ease-in curve well-behaved |
| remaining_time | > 0.001 | Skips slowdown safely when <= 0.001s |
| stamina_negative_zone_ratio | 0.0..1.0 | Negative zone proportion |
| get_stamina_min() | -stamina_max * ratio | Proportional rather than hardcoded |

## 7. Debug Tools

### 7.1 Debug Flags

| Flag | Purpose |
| --- | --- |
| debug_print_stats | Prints stat debug output |
| debug_print_hits | Prints hit, clash, body hit, and near-clash slowdown logs |
| debug_print_time | Prints timestamps (ms) |
| debug_contact_point | Prints contact point debug info |
| debug_print_damage | Prints damage logs (`TargetDummy`) |
| debug_print_clash | Prints clash logs (`TargetDummy`) |

### 7.2 Debug Interrupt

* Action: `debug_interrupt` (in Input Map)
* Function: Tests interrupt safety (`K` key).

## 8. Known Issues

| # | Issue | Severity | Status |
| --- | --- | --- | --- |
| 1 | VFX spawns at origin (`CollisionShape2D` at `(0,0)`) | Medium | Resolved (via `_get_hitbox_contact_point`) |
| 2 | Accurate contact point | Medium | Resolved (via `_get_hitbox_contact_point`) |
| 3 | Multi-weapon (boss) | High | Open |
| 4 | Player HP + damage system | High | Completed (`PlayerHealth.gd`) |
| 5 | Tie Clash (Decision: Tie = Loss; code implementation pending) | Low | Pending implementation |
| 6 | Near-Clash Slowdown: hitbox does not reach full `end_angle` | Low | Trade-off by design |
| 7 | Near-Clash Slowdown: 1-frame delay when killing Tween | Low | By design (safe in Godot) |

## 9. Quick Reference

### 9.1 Stat Rates

```text
STR 25% -> sigma 0.5
STR 50% -> sigma 1.0
STR 100% -> sigma 2.0

```

### 9.2 M1 Damage (base 30)

```text
Power: 45.0
Balanced: 30.0
Speed: 22.5

```

### 9.3 M1 Clash (base 30)

```text
Power: 22.5
Balanced: 30.0
Speed: 45.0

```

### 9.4 M2 Tap (Balanced)

```text
Damage: 45.00
Clash: 60.00
Attack Speed: 0.560
Recovery: 1.200s

```

### 9.5 Charged M2 (Balanced, 100% Charge)

```text
Damage: 112.50
Clash: 150.00
Charge Time: 3.0s

```

### 9.6 VFX Colors

```text
Win: Yellow #FFD700
Loss 0.8+: Bright Orange #FFA500
Loss 0.5-0.8: Red-Orange #FF6600
Loss 0.1-0.5: Red #FF0000
Loss < 0.1: Dark Red #8B0000
Tie: White #FFFFFF
Body Hit: Yellow #FFD700

```

### 9.7 Shockwave Colors

```text
- A (Weapon Contact): White #FFFFFF
- B (Body/Ground): Orange #FFA500

```

### 9.8 V4 Summary Flow

```text
Clash occurs only when Hitbox meets Hitbox.
Direct Hit is based strictly on Body overlap.
Clash Win: damage is deferred until Body contact.
No Body contact: pending damage is forfeited.
No Clash: Full Damage × falloff, deferred until Body contact.

```

### 9.9 Near-Clash Slowdown — Numerical Example (from runtime logs)

```text
Player clash 34.65 vs Dummy clash 30.00 -> ratio = 30.00 / 34.65 = 0.866
factor = pow(0.866 / 0.99, 2.0) = 0.765
angle_red = 0.30 * 0.765 = 0.2295
slide_red = 0.30 * 0.765 = 0.2295
rotation -11.9 -> end 30.8 (trimmed ~53.5% of remaining travel)
remaining time 0.157s (total swing duration unchanged)

Ratio 0.99 -> factor ~1.0 -> trims ~30% -> very slow swing
Ratio 0.75 -> factor ~0.574 -> trims ~17%
Ratio 0.50 -> factor ~0.255 -> trims ~7.7%
Ratio 0.25 -> factor ~0.064 -> trims ~1.9%
Ratio 0.00 -> factor 0 -> no slowdown

```

### 9.10 5-Stage Refactor — Status

| Stage | Scope | File | Risk | Status |
| --- | --- | --- | --- | --- |
| 1 | ClashResolver | helper_dependency/clash_resolver.gd | Low | Passed static + runtime |
| 2 | ComboSelector | helper_dependency/combo_selector.gd | Low | Passed static + runtime |
| 3 | SwingTweenBuilder | helper_dependency/swing_tween_builder.gd | Medium | Passed static + runtime |
| 4 | TargetFilter | helper_dependency/target_filter.gd | Low | Passed static + runtime |
| 5 | perform_attack / _start_m2 Extraction | AttackController.gd | Low | Passed static + runtime |

**Principles:**

* Helpers are `RefCounted`, static, and pure; they hold no state and are not added to the scene tree.
* `AttackController` remains the orchestrator.
* Near-Clash Slowdown V4 behavior is unchanged.
* Runtime logs match baseline v9.
* Callback chain remains intact (`HITBOX OFF` appears after `NEAR-CLASH SLOWDOWN`).

### 9.11 helper_dependency/ Layout

```text
res://Scripts/GAMEPLAY/Combat/helper_dependency/
├── clash_resolver.gd (~40 lines)
├── combo_selector.gd (~100 lines)
├── swing_tween_builder.gd (~50 lines)
└── target_filter.gd (~35 lines)

```

All helpers are registered via global `class_name` and require no `preload` or `@export`.