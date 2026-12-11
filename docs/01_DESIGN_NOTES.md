# Design Notes — Combat RPG 2.5D

## 1. Document Purpose

This document records the design philosophy, gameplay rules, build identities, UX/UI specifications, and combat design decisions for the project.

Official formulas are maintained in `03_FORMULAS.md`. Implementation structure is documented in `07_ARCHITECTURE.md`. Implementation and testing status are tracked in `04_PROGRESS.md`, while bug records and verification logs reside in `05_BUG_LOG.md`.

Each design decision is assigned one of the following statuses:

- **Agreed:** Design rules approved for implementation.
- **Experimental:** Designs or approaches that still require testing.
- **Undecided:** Requires further design evaluation.
- **Cancelled:** Deprecated and no longer used, with rationale recorded.
- **Deferred:** Not a current priority, but eligible for future re-evaluation.

A design decision's status does not automatically indicate that its implementation is complete or verified.

## 2. Design Philosophy

### 2.1 Distinct Build Identities

STR and RES are designed to produce distinct combat outcomes rather than scaling all capabilities uniformly.

- **Power:** Emphasizes damage output.
- **Balanced:** Emphasizes versatility.
- **Speed:** Emphasizes Clash Force.

These identities must be preserved as M2, Charged M2, enemy archetypes, and new weapons are introduced.

### 2.2 Separation of Gameplay Logic and Visual Feedback

Damage and clash outcomes are determined exclusively by gameplay systems. Visual effects (VFX) communicate those outcomes to the player.

Changes to colors, flashes, shockwaves, or other visual effects must never inadvertently alter combat results.

Shockwaves are triggered by combat events, but their visual animations are never the authoritative source for determining damage or clash resolution.

### 2.3 Test-Driven Balancing

Mathematical calculations verify consistency and predict outcomes, but calculations alone cannot guarantee that mechanics feel fair in practice.

Every significant change must be tested under controlled conditions. Avoid modifying formulas, timings, and VFX simultaneously when isolating the root cause of an issue.

Balance decisions must account for empirical test results, build identity, cross-mechanic interactions, player strategic freedom, and fairness principles.

### 2.4 Performance as a Design Constraint

An AMD Radeon R7 (circa 2013–2015 generation) serves as the reference hardware target. This baseline is a development guide rather than a finalized minimum specification.

Visual effects and combat systems must be scoped according to gameplay requirements and performance profiling.

No particle count, VFX complexity, or target count is assumed safe without appropriate runtime profiling.

### 2.5 Traceable Design Decisions

New decisions do not silently overwrite prior ones. Rule revisions must record the previous state, updated decision, rationale, and downstream impact on related systems.

Design notes must maintain a clear distinction between unimplemented concepts, active code implementations, and verified test outcomes.

### 2.6 Player Freedom and Fairness

**Status: Agreed as a core design philosophy.**

The game grants players freedom to shape their playstyle through build variations, attribute distributions, and tactical use of combat mechanics.

Core principles:

- Players are not locked into a single optimal build or strategy.
- Preset builds act as recommendations rather than restrictions.
- Hybrid builds and manual attribute tuning are fully supported.
- Quick Build Selection enables adaptive mid-session strategies.
- Emergent strategies are not automatically classified as exploits simply because they were unanticipated.
- Strategies requiring deeper system mastery and complex decision-making may yield advantages so long as they operate within system rules.

Fairness does not require every build to perform identically across all scenarios; each build should retain distinct strengths and weaknesses.

However, advantages must never stem from system inconsistencies, calculation errors, or resource gains obtained without intended trade-offs.

Player strategies are evaluated across three categories:

1. **Intended Strategy:** Strategies explicitly designed into the combat loop.
2. **Emergent Strategy:** Strategies arising from mechanic interactions that remain consistent with system rules and fairness principles.
3. **Exploit:** Unintended abuse of system behavior to gain undesigned advantages.

Final evaluations weigh player agency, rule consistency, combat outcomes, and multi-scenario testing.

## 3. Combat Systems

### 3.1 M1 — Primary Attack

**Status:** Core system implemented.

- **Input:** Left click.
- Combos consist of four attack patterns: `P1`, `P2`, `P3`, and `P4`.
- Each strike uses pattern-specific parameters and core combat formulas.
- Incorporates damage output, attack speed, recovery, and Clash Force.
- Losing a clash triggers an angle revert on the weapon swing.
- Clash VFX provides flash feedback.
- The M1 system serves as the baseline reference for evaluating and developing other attack mechanics.

Implementation details and testing progress are tracked in `04_PROGRESS.md` and `07_ARCHITECTURE.md`.

### 3.2 Damage and Clash Force Formulas

Established M1 baseline formulas:

- `sigma = max(STR% / 50, 0.05)`
- `rho = max(RES% / 50, 0.05)`
- `RES_DAMAGE_WEIGHT = 0.5`
- `RESDamageFactor = 1 + 0.5 × (rho - 1)`
- `Damage Output = base_attack_force × sigma × RESDamageFactor`
- `Recovery = base_recovery / sigma`
- `AttackSpeed = base_attack_speed × rho`
- `ClashMultiplier = rho × (0.5 + 0.5 × sigma)`
- `ClashForce = base_attack_force × ClashMultiplier`

For M1, wind-up and swing durations use defined pattern splits scaled by `AttackSpeed`. Actual durations follow pattern parameters and current runtime implementation.

Core formulas must not be altered silently when introducing new features; any modification requires documented rationale, build impact analysis, and updates to the formula specification.

Complete formulas, variable definitions, and worked examples are documented in `03_FORMULAS.md`.

### 3.3 M2 — Secondary Attack

**Status:** Implemented and integrated with the combat system; detailed verification follows ongoing test logs.

- **Input:** Right click.
- Uses a single attack pattern with no combo chain.
- Configured via dedicated M2 parameters isolated from M1 parameters.
- Supports tap attacks and serves as the foundation for Charged M2.
- Integrated with clashes, Multi-Clash, Splash Damage, Ground Impact, and Shockwave VFX.
- M1 and M2 interactions adhere to the combat state machine and transition rules.

M2 design parameters:

- `m2_base_attack_multiplier = 1.5`
- `m2_base_attack_speed_multiplier = 0.8`
- `m2_base_recovery_multiplier = 1.5`
- `m2_base_clash_multiplier = 2.0`

Stamina V1 currently implements M1/M2 stamina consumption and HUD integration. Stamina integration with movement, blocking, and dodging is not yet implemented, and parameters outside the V1 scope should not be treated as active without verification (see `00_OVERVIEW.md` §7.1).

Final parameters, durations, and test statuses follow the technical specifications and progress documentation. M2 values must remain isolated from M1 parameters so they do not alter the M1 baseline.

### 3.4 Charged M2

**Status:** Implemented; balance, edge cases, and clash interactions remain subject to ongoing testing.

#### 3.4.1 Input and States

- A brief right-click tap executes a standard M2 attack.
- Holding right click initiates the Charged M2 flow.
- Attack states progress through wind-up, charge, release, swing, and recovery.
- Charge percentage scales over hold duration.
- Players may release the attack prior to reaching full charge.
- Reaching `100%` charge does not trigger an automatic release.
- Once at `100%`, charge holds at maximum capacity while the input remains pressed.
- The attack releases when the player lets go of the input.

Charge accumulation begins once wind-up completes. Exact state transitions follow the active state machine implementation.

#### 3.4.2 Charge Parameters

Configured charge parameters:

- `m2_charge_time = 3.0`
- `m2_max_charge_bonus_multiplier = 2.5`

`m2_charge_time` defines the duration required to reach `100%` charge after wind-up completes. Full charge is held until release.

#### 3.4.3 Charge Formula

Charge scaling uses linear interpolation:

`charge_multiplier = 1 + (2.5 - 1) × charge_fraction`

Where `charge_fraction` is clamped within `[0, 1]`.

With a maximum multiplier of `2.5×`:

- `0%` charge yields a `1.0×` multiplier.
- `50%` charge yields a `1.75×` multiplier.
- `100%` charge yields a `2.5×` multiplier.

Charge formulas remain separate from M1 baseline formulas.

#### 3.4.4 Multiplier Application

Multiplier application rules:

- M2 damage applies the M2 base attack multiplier to baseline damage output.
- Charged M2 applies `charge_multiplier` to M2 damage output.
- M2 Clash Force applies the M2 base clash multiplier to baseline Clash Force.
- Charged M2 applies `charge_multiplier` to M2 Clash Force.
- M2 attack speed and recovery use dedicated M2 multipliers.

Actual calculations follow the verified formulas in `03_FORMULAS.md`. M1 baseline formulas remain unaffected by M2 and Charged M2 multipliers.

Final values must be evaluated against build identities, attack durations, recovery windows, and potential over-scaling.

### 3.5 Charge UI and Feedback

Planned and implemented Charge UI elements include:

- Charge percentage display anchored near `WeaponPivot`.
- Progressive visual feedback during charging.
- Distinct visual feedback upon reaching `100%` charge.
- Shake effect applied to `WeaponPivot`.
- UI reset and state transitions on release or interruption.

Implementation status per element is tracked in `04_PROGRESS.md`. Animation details, shake intensity, and final polish remain subject to visual and technical review.

### 3.6 Splash Damage, Ground Impact, and Shockwave Effect

**Status:** Splash Damage, Ground Impact, and Shockwave VFX are implemented and verified in runtime logs across tested scenarios.

Splash Damage and Shockwaves operate as interconnected combat systems with distinct responsibilities:

- **Direct Hit:** Direct damage dealt to the primary contacted target.
- **Splash Damage:** Secondary area damage dealt to valid nearby targets around the impact center.
- **Ground Impact:** Attack response triggered upon colliding with Ground geometry.
- **Shockwave VFX:** Visual feedback rendered as an expanding, fading ring.

#### 3.6.1 Current Implementation

- `AttackController.gd` orchestrates the state machines for M1, M2, Charge, Clash, and Splash.
- `ShockwaveVfx.gd` manages the expanding and fading ring animation.
- Shockwaves utilize object pooling (`ShockwaveVfxPool.gd`).
- Scale and alpha animations are purely visual and do not modify collision shapes.
- Splash targets are queried using a circular `PhysicsShapeQueryParameters2D`.
- Spatial queries inherit the Hitbox Collision Mask.

Structural details and test coverage are maintained in `07_ARCHITECTURE.md`, `04_PROGRESS.md`, and `05_BUG_LOG.md`.

#### 3.6.2 Splash Trigger Rules

Splash damage is evaluated upon completion of an M2 swing, including when the attack:

- Strikes an enemy.
- Strikes Ground geometry.
- Enters a clash.

Processing remains subject to damage cancellation guards, remaining Clash Force, target validity, and exclusion filters.

Visual shockwave triggers are decoupled from damage resolution; a shockwave may spawn even when nearby targets are excluded from taking damage.

#### 3.6.3 Duplicate Damage Prevention

Target filtering uses three tracking collections:

- `_hit_targets` to prevent repeated hits within a single attack instance.
- `_m2_direct_hit_targets` to exclude targets that already received a Direct Hit from Splash Damage.
- `_m2_clash_targets` to exclude targets involved in a clash from Splash Damage.

Targets that take a Direct Hit or participate in a clash must not receive Splash Damage from the same M2 instance.

Filter consistency must be verified across Multi-Clash sequences, tightly clustered targets, Ground Impacts, and Lag Safety triggers.

#### 3.6.4 Splash Damage Source and Budget

Configured parameter:

`m2_splash_damage_percent = 0.5`

Splash Damage uses a wave budget system split across Shockwave A and Shockwave B, capping total splash budget at `50%` of M2 Full Damage.

The system does not apply linear distance falloff.

Budget allocation rules, per-wave contributions, and clash interactions follow `03_FORMULAS.md`. These parameters apply strictly to M2 and do not alter M1 mechanics.

#### 3.6.5 Damage Falloff

**Design Decision — Agreed:** Splash Damage remains flat across the entire radius in the current version.

Valid targets inside the splash radius receive damage based on wave budget allocation rather than linear distance attenuation from the impact center.

The previously considered linear falloff formula is unused:

`D(r) = D_max × max(0, 1 − r/R)`

This equation was an early candidate only and is not part of the active specification.

**Design Decision — Deferred:** Distance-based Damage Falloff may be revisited if playtesting shows Splash Damage is overly effective at maximum range. It is not a current priority.

#### 3.6.6 Charged M2 Clash Rules

The table below defines clash outcomes and follow-up behavior for Charged M2:

| Condition | Clashed Target | Other Targets in Splash Area | Attack Continuation |
|---|---|---|---|
| Player loses | Takes no damage | Splash cancelled when remaining clash rules abort processing | Clash halts |
| Tie clash | Takes no Direct Hit (`remaining clash = 0`) | Splash still processes per A/B budget rules and target filters | Clash halts; no follow-up slash |
| Player wins | Takes Direct Hit per damage and remaining clash rules; excluded from Splash | Eligible for Splash per wave budget | Slash may continue via Multi-Clash with reduced remaining clash |
| Ground (`INF`) | Ground always wins and triggers Ground Impact | Follows active Splash rules, including Shockwave B budget | Clash halts with `remaining clash = 0` |

**Design Decision — Agreed:** A Tie Clash halts the swing like a loss rather than granting a player win.

Tie Clash rules:

- No Direct Hit is dealt to the clashed target because remaining clash equals `0`.
- No follow-up slash continues to subsequent targets.
- Splash Damage still processes according to A/B wave budget and target filter rules.
- Shockwave VFX may still spawn.

Any discrepancy between this finalized design rule and legacy comparison logic (where ties were previously treated as wins) is tracked for code alignment and verification.

When the player wins a clash, the clashed target is excluded from Splash Damage while the slash can continue into subsequent targets with damage scaled by remaining Clash Force.

#### 3.6.7 Shockwave and Clash VFX Positioning

- Shockwaves spawn centered on the Hitbox `CollisionShape2D`.
- Clash VFX spawns at `CollisionShape2D.global_position`.
- These positions represent the hitbox center rather than a calculated geometric intersection point between blades.

**Design Decision — Deferred:** Clash VFX remains anchored to the Hitbox center for the current version.

Exact contact-point detection requires additional physics queries and is deferred unless visual testing indicates that center-anchored VFX harms combat readability.

Visual shockwave radii must align with gameplay splash radii, though visual animations never determine hit detection.

#### 3.6.8 Lag Safety

The Lag Safety system throttles clash and Splash processing when `delta > 0.05`. Under frame-drop conditions, the system truncates remaining Splash waves and halts clash evaluation after the 3rd clash.

This behavior is an intentional performance safeguard in the current implementation.

Consequently, not all targets are guaranteed to receive damage when frame-rate throttling engages, which should be accounted for when evaluating combat consistency under heavy load.

#### 3.6.9 Testing and Validation Scenarios

Key test scenarios:

1. M2 striking three `TargetDummy` instances in a single swing sequence.
2. Ground Impact triggering Splash Damage and Shockwave VFX without errors.
3. Charged M2 released at `100%` charge against multiple grouped targets.
4. Clash loss, tie, and win outcomes adhering to Direct Hit, Splash, and continuation rules.
5. Targets receiving a Direct Hit never receiving Splash Damage from the same attack.
6. Clashed targets properly excluded from Splash Damage.
7. Lag Safety gracefully throttling processing during frame drops without unintended side effects.
8. Shockwave visual radii matching gameplay splash damage areas.
9. Performance profiling on reference hardware.

Test results must be backed by runtime verification logs rather than code inspection alone.

## 4. Build Identities

### 4.1 Power

**Objective:** High damage output.

The intended trade-off is lower performance in clash contests. Testing must ensure high raw damage does not invalidate other archetypes.

### 4.2 Balanced

**Objective:** Balanced combination of damage output and Clash Force.

The intended trade-off is avoiding the extreme peaks of Power or Speed while remaining adaptable across encounters.

### 4.3 Speed

**Objective:** High Clash Force.

The intended trade-off is comparatively lower direct damage output.

Build identities serve as design targets rather than deterministic match outcomes. M2, Charged M2, Multi-Clash, and Splash Damage must be tuned to preserve meaningful distinctions between builds.

## 5. Balancing Principles

1. Modify one variable group at a time whenever possible.
2. Cross-check mathematical predictions against in-game runtime results.
3. Test multiple `STR`/`RES` combinations rather than a single preset.
4. Test M2 across tap, partial charge, and full charge states.
5. Evaluate damage output and Clash Force independently.
6. Track attack duration, recovery, and charge time separately.
7. Avoid stacking multiple multipliers with overlapping roles.
8. Avoid declaring a build overpowered or underpowered outside of controlled test contexts.
9. Preserve M1 formulas as the baseline unless changes are approved and documented.
10. Record parameter adjustments along with rationale and system impact.
11. Evaluate Splash Damage by total wave budget and target count rather than single-target damage alone.
12. Evaluate Lag Safety based on both frame-time stability and combat outcome consistency.
13. Never alter falloff, VFX positioning, and clash rules simultaneously while diagnosing an issue.

### 5.1 Stat Distribution V2 — Normal Mode, Free Mode, and Layered Stat Calculation

**Status: Agreed — V2 (implemented and verified in Godot).**

Stat Distribution V2 governs `STR`, `RES`, and `STA` allocation through three Distribution Multipliers, supporting a constrained **Normal Mode** and an unconstrained **Free Mode**.

**1. Base Distribution and Product Constraint**

- Default Base Distribution: `STR/RES/STA = 50/50/50`.
- Default Distribution Multipliers: `1.0×` for `STR`, `RES`, and `STA`.
- The Product Constraint of `1.0` applies strictly to Distribution Multipliers in Normal Mode:

  `str_dist_mult × res_dist_mult × sta_dist_mult = 1.0`

- The constraint does not apply to Base Stats or to the product of Base Stats and Distribution Multipliers.
- Normal Mode restricts multipliers to `[0.5×, 2.0×]`.
- Free Mode removes the Product Constraint and allows independent multipliers within `[0.02×, 10.0×]`.

**2. Normal Mode — Anchor, Secondary, and Tertiary**

Normal Mode assigns one Anchor, one Secondary, and one Tertiary attribute:

- **Anchor** is selected via Radio Buttons in the UI Panel.
- **Anchor Switch (Keep Value):** Switching the Anchor preserves current multiplier values.
- **Anchor Adjust (Reset Secondary):** Adjusting the Anchor value resets the Secondary and distributes the remaining two non-anchor stats equally.
- **Secondary** is implicit, defined as the non-anchor stat most recently adjusted via slider or text input box.
- Clicking a stat row does not manually lock Secondary selection.
- The remaining non-anchor stat acts as **Tertiary** and recalculates automatically to preserve the Product Constraint.

Tertiary calculation:

`tertiary_mult = 1.0 / (anchor_mult × secondary_mult)`

Secondary bounds ensure Tertiary remains within `[0.5, 2.0]`:

`Secondary_Min = max(0.5, 0.5 / Anchor_Mult)`

`Secondary_Max = min(2.0, 1.0 / (Anchor_Mult × 0.5))`

**3. Free Mode**

Free Mode allows independent adjustment of all three Distribution Multipliers:

- Adjusting `STR`, `RES`, or `STA` does not affect the other attributes.
- Each multiplier ranges from `0.02×` to `10.0×`.
- Free Mode percentage input boxes accept values from `1%` to `500%`.
- The `STR × RES × STA = 1.0` Product Constraint is bypassed.
- Free Mode is toggled via the Bypass Checkbox unless locked by Auto Free Mode.
- Switching **Normal → Free** preserves current multipliers (Keep Multiplier).
- Switching **Free → Normal** resets distribution to `50/50/50` (`1.0×` multipliers) with `STR` as the default Anchor.

**4. UI Panel and Input Behavior**

The UI Panel provides distribution controls for all three attributes:

- Sliders for adjusting Distribution Multipliers.
- Text input boxes for direct numeric entry.
- Radio Buttons for selecting the Normal Mode Anchor.
- Bypass Checkbox for toggling Free Mode.
- Text input uses draft typing: in-progress edits do not immediately move sliders.
- Pressing `Enter` or losing focus (`Blur`) commits valid input.
- Committing an empty input via `Enter` or `Blur` cancels the draft and restores the last applied value.
- Invalid input reverts to the last applied value.
- The panel toggles open/closed via `C` or `Esc`.
- The Stat HUD automatically hides while the UI Panel is open and reappears when closed.

**5. Auto Free Mode**

- If the Inspector Base Distribution differs from `50/50/50` (e.g., `80/80/50`), Free Mode activates automatically.
- The Free Mode toggle remains enabled and locked while a non-default Base Distribution is active.
- Non-default Base Distributions do not violate the Product Constraint, as the constraint applies only to Distribution Multipliers in Normal Mode.

**6. Warning Overlay and Percentage Thresholds**

- Visual warning thresholds remain fixed at `25%–100%`.
- Attempting to push a slider past `25%` or `100%` triggers the Warning Overlay.
- The Warning Overlay enforces a 3-second cooldown between popup triggers.
- The `25%–100%` warning bounds remain static rather than scaling dynamically with header values.

**7. UI Panel Architecture**

- The UI Panel is hosted on a `CanvasLayer` named `UILayer`.
- Visibility and panel transitions are coordinated by `ui_manager.gd`.

**8. Layered Stat Calculation**

Effective stats are evaluated through a four-layer multiplicative chain:

`effective_percent = base_percent × dist_mult × buff_mult × stamina_penalty`

- **Stamina Penalty** operates as an independent layer outside the Distribution Multiplier Product Constraint, scaling `STR` and `RES` while leaving `STA` unaffected.
- **Buff Multipliers** also sit outside the Product Constraint, allowing effective stats to scale beyond base distribution limits (e.g., a `1.5×` buff yields `75/75/75` effective stats from a `50/50/50` baseline).

**9. Buff System Status**

- Buff Multipliers are currently dormant (`1.0×` default).
- Multiplier variables are integrated into the calculation pipeline for upcoming buff mechanics.
- Buff application systems and setter APIs remain outside the active scope.

**10. Separation of Additive Combat Stats**

Additive combat modifiers (e.g., `+10 ATK` or flat attack speed bonuses) are separate attributes and do not participate in the `STR/RES/STA` distribution system or its Product Constraint.

**11. Base Sanity Validation**

Base Distributions are not required to satisfy a product of `1.0`. Non-default Base Distributions are valid configurations that automatically engage Auto Free Mode rather than triggering hard validation errors.

**12. Per-Entity Reusability**

Stat Distribution is instantiated per entity so both the Player and Enemies can operate with distinct stat profiles and multipliers without shared global state.

## 6. UX/UI Design

Combat UI aims to make attack states and combat outcomes immediately readable without coupling visual feedback to gameplay calculations.

### 6.1 Implemented Elements

- Health Bar HUD (`stat_bar.gd`).
- Stamina Bar HUD with proportional negative zone (`stat_bar.gd`).
- Flash Clash VFX (`clash_vfx.gd`).
- Debug Timestamp logging.
- M2 Charge percentage indicator (`M2ChargeIndicator.gd`).
- Expanding/fading ring Shockwave VFX (`ShockwaveVfx.gd`).
- Stat Distribution UI Panel and Stat HUD (`stat_distribution_panel.gd`, `stat_hud.gd`).

### 6.2 Visual Feedback Principles

- Clash VFX communicates clash resolution.
- Shockwave VFX communicates M2 Splash or Ground Impact events.
- Visual overlap with a shockwave ring does not guarantee damage application.
- Targets excluded from Splash Damage remain unharmed even when positioned inside the visual shockwave radius.
- Visual animations must never modify collision shapes or combat formulas.

### 6.3 Future UX/UI Enhancements

- Enhanced visual feedback at `100%` charge.
- Clearer differentiation between damage and clash feedback.
- Evaluation of Clash VFX contact-point accuracy.
- Optional supplemental particle effects if warranted by playtesting.

Exact contact-point VFX positioning and extra particle layers remain secondary priorities unless playtesting reveals readability gaps.

### 6.4 2.5D Directional Card Flip

**Status: Agreed and completed (verified in playtesting, 12/11/2026).**

The 2.5D Directional Card Flip provides a visual transition when the Player changes facing direction (`A → D` or `D → A`), simulating a 2D card rotating 180° around its vertical axis via horizontal scale compression and expansion.

**Final Inspector and Default Script Parameters:**

- `turn_enabled = true`
- `turn_duration = 0.2` seconds.
- `flip_spacing_deg = 20.0` degrees.

**Skip Angle Method:**

- Rotation skips directly across the `90°` perpendicular angle so horizontal scale never reaches `0`.
- Visual scale compresses down to `cos(80°)` and resumes from `cos(100°)`.
- A `20°` skip window prevents zero-scale rendering artifacts in Godot while preserving a smooth pseudo-3D turn illusion.

**Transform Target:**

- Applied exclusively to `CharacterVisual`.
- `PhysicsBody` is never scaled, keeping collision bounds constant throughout the turn animation.

**Playtest Verification:**

- Smooth visual rotation with no physics errors or zero-width hitboxes.

**Scope Boundary:**

- Applies strictly to character facing flips. Skew and pseudo-3D weapon depth transforms during attack patterns are handled as a separate system (§6.5).

### 6.5 Pseudo-3D Weapon Visual Presets

**Status: Agreed in design and verified in runtime playtesting.**

Pseudo-3D Weapon Visuals combine **Skew + Scale** transforms on `weapon_visual_pivot` to convey Z-axis depth during weapon swings without stretching the sprite.

This system operates independently from the character's 2.5D Directional Card Flip (§6.4).

#### A. Preset A — Reaching Slash

**Visual Intent:** Extends forward toward the camera (`Z+`), then slashes away (`Z−`).

**Pattern Mapping:** `P1` and `P3` (right-side patterns).

**Wind-up:**
- Skew: `+15°`
- Scale: `(1.0, 0.7)`
- Depth direction: `Z+` (toward camera).

**Swing:**
- Skew: `−15°`
- Scale: `(0.7, 1.0)`
- Depth direction: `Z−` (away from camera).

#### B. Preset B — Winding Slash

**Visual Intent:** Draws back away from the camera (`Z−`), then slashes forward (`Z+`).

**Pattern Mapping:** `P2` and `P4` (left-side patterns).

**Wind-up:**
- Skew: `−15°`
- Scale: `(0.7, 1.0)`
- Depth direction: `Z−` (away from camera).

**Swing:**
- Skew: `+15°`
- Scale: `(1.0, 0.7)`
- Depth direction: `Z+` (toward camera).

#### C. Visual Design Principles

1. **Pure Skew without Scale — Rejected:** Produces a flat rhombus distortion without convincing depth foreshortening.
2. **Asymmetric Stretch Scaling — Rejected:** Scaling such as `(1.2, 0.8)` stretches the weapon sprite rather than foreshortening it.
3. **Single-Axis Foreshortening + Axis Swap — Accepted:** Compressing one axis (`0.7`) while holding the orthogonal axis at `1.0`, then swapping the compressed axis between Wind-up and Swing (`Y → X` or `X → Y`), creates a clean Z-axis rotation illusion.
4. **Decoupled Character Flip and Weapon Pseudo-3D:** Character flips use horizontal `Scale.x` compression via Skip Angle without Skew so the character remains upright, while weapons combine Skew and Scale to articulate multi-angle 3D swing arcs.
5. **Accepted Visual Trade-off:** Foreshortening visually compresses the weapon by `30%` along one axis during swings while keeping the gameplay `Hitbox` dimensions completely unchanged.

#### D. Design Configuration Notes

- Preset Skew and Scale values serve as configurable per-pattern design targets.
- `Reaching Slash` (`P1`/`P3`) and `Winding Slash` (`P2`/`P4`) represent the standard combo mapping, though individual `AttackPattern` resources may override these values as needed.

## 7. Future Roadmap & Evaluation

### 7.1 Implemented Systems

- M1 with four attack patterns (`P1–P4`).
- M2 tap and Charged M2.
- Multi-Clash, Splash Damage, and Ground Impact.
- Shockwave VFX with object pooling.
- Stamina V1 (M1/M2 consumption, regeneration, negative zone penalty, and HUD).
- Stat Distribution V2 (Normal Mode, Free Mode, UI Panel, and HUD).
- 2.5D Directional Card Flip and Pseudo-3D Weapon Visuals.
- Centralized combat state orchestration in `AttackController.gd`.

### 7.2 Upcoming Development & Evaluation Areas

- Multi-Clash stress testing across multiple `TargetDummy` entities.
- Code alignment and verification for Tie Clash rules.
- Splash Damage A/B wave budget tuning and Lag Safety profiling under frame drops.
- Reference hardware performance benchmarking.
- Expanded NPC AI architecture for enemies and allies:
  - **AI Archetypes:**
    - *Rusher / Instinctive:* Prioritizes fast reactions and aggressive pressure with predictable patterns.
    - *Tactician / Scripted:* Emphasizes structured positioning, formations, and conditional triggers, with less adaptability outside scripted scenarios.
    - *Observer / Adaptive:* Prioritizes observation and information gathering before committing to counter-responses.
  - **Battle IQ & Adaptation:** Separating baseline decision quality (*Battle IQ*) from mid-fight behavioral learning (*Adaptation*).
  - **Shared AI Foundation:** Unified decision framework supporting both hostile Enemy AI (countering player habits) and supportive Ally AI (assisting player positioning and combos).
- Multi-weapon boss encounters.
- Stamina integration for movement, blocking, and dodging.
- Momentum-driven Knockback mechanics.

## 8. Decision Documentation Standards

Major design decisions are recorded with:

- Decision date and problem statement.
- Options considered, chosen solution, and rationale.
- Downstream impact on adjacent systems.
- Status (`Agreed`, `Experimental`, `Undecided`, `Deferred`, or `Cancelled`) and test verification evidence.

New decisions append to historical records rather than silently overwriting previous specifications. Whenever code behavior diverges from an agreed design rule, the discrepancy is logged in `05_BUG_LOG.md` and resolved through the standard development workflow.

## 9. Open Design Decisions

### 9.1 Splash Damage Falloff

**Status:** Deferred.

Splash Damage remains flat within its radius for the current version. Distance falloff will only be introduced if playtesting demonstrates balance issues at maximum splash range.

### 9.2 Clash VFX Positioning

**Status:** Deferred.

Clash VFX remains anchored to the Hitbox center. Exact weapon-intersection contact queries are deferred unless visual testing identifies readability issues.

### 9.3 Tie Clash Resolution

**Status:** Agreed in design; pending code update.

- No Direct Hit is dealt (`remaining clash = 0`).
- The clash halts with no follow-up slash.
- Splash Damage still processes per A/B wave budget and target filter rules.
- Shockwave VFX may still spawn.

## 10. Validation Terminology

Status labels used across project documentation are defined as follows:

- **Agreed:** Design specification approved for the project.
- **Experimental:** Prototype mechanic undergoing active tuning and testing.
- **Implemented:** Feature code is written and integrated, pending full edge-case verification.
- **Verified:** Behavior confirmed through runtime logs and structured test scenarios.
- **Unknown:** Required test evidence is not yet available.
- **Deferred:** Intentionally postponed in favor of higher-priority tasks.

Core M1 baseline formulas remain locked against unapproved changes; any updates to damage formulas, multipliers, or clash rules require explicit sign-off and synchronized updates across `03_FORMULAS.md`.