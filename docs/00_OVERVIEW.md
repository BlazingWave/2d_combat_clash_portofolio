# Combat RPG 2.5D — Overview

## 1. Project Description

Combat RPG 2.5D is a Godot-based combat game project focused on a battle system featuring distinct build archetypes, attack variations, Clash Force, recovery, and configurable weapon progression.

Development is carried out iteratively with priority given to:

- Consistent and verifiable combat formulas.
- Clear build identity through differences between STR and RES.
- Modular and extensible attack systems.
- Interactions between attacks, clashes, splash damage, and ground impact.
- Informative visual effects without unnecessary complexity.
- Viable performance on reference hardware.
- Testing and balancing before mechanics are finalized.

This overview provides a high-level summary of the project. Detailed gameplay rules, formulas, architecture, progress, and issue tracking are maintained in dedicated documentation.

## 2. Project Information

- **Genre:** Combat RPG; subgenre scope and RPG features remain open to expansion.
- **Perspective:** 2.5D.
- **Engine:** Godot 4.7.1.
- **Implementation Language:** GDScript.
- **Renderer:** Compatibility.
- **Reference Hardware:** AMD Radeon R7 (circa 2013–2015 generation).
- **Technical Priorities:** Compatibility, modularity, and performance.
- **Project Status:** The combat prototype covers core attack systems as well as several advanced combat mechanics.

Reference hardware does not guarantee performance or establish final minimum specifications. Actual performance must still be validated on target hardware.

### Project Roles & Responsibilities

- **Game Designer & Balancer:** Designs mechanics, gameplay rules, build identities, conceptual balance, player agency, and game feel.
- **Technical Reviewer:** Audits logic and mathematics, performs technical reviews, debugging, and formula validation, and reports progress and test outcomes based on evidence.
- **Lead GDScript Developer:** Implements and refines core GDScript systems and code structure in alignment with agreed designs.
- **Research Assistant:** Conducts reference research, documentation lookup, and supporting information gathering from external sources.
- **Documentation Sync Specialist:** Updates local Markdown documentation in accordance with approved change instructions.
- **Project Lead / Final Decision Maker:** Coordinates task delegation, sets priorities, and makes final decisions on design direction and change acceptance.

## 3. Core Vision

Build a combat system that offers strategic choices through differences in STR and RES, attack variety, Clash Force, recovery, charge mechanics, and weapon characteristics.

Each build is intended to have strengths and trade-offs. High ratings in a single aspect should not automatically make a build optimal in every situation.

Core development principles:

1. Mechanics must have clear rules.
2. Damage and Clash Force must be analyzable independently.
3. Formulas and implementations must be inspectable.
4. Visual effects must reinforce player understanding rather than replace gameplay rules.
5. Balance changes must account for both mathematical calculations and in-game testing.
6. New systems must be introduced without making the architecture harder to maintain.

## 4. Core Loop

### Combat Core Loop Design

1. The player equips a build and weapon.
2. The player selects an M1, M2, or Charged M2 attack suited to the situation.
3. Attacks interact with targets through damage, clashes, or area effects.
4. Interaction outcomes are shaped by stats, attack power, charge level, and combat rules.
5. The player observes combat outcomes and adapts their strategy.
6. Mechanics are evaluated through testing, result logging, and iterative balancing.

This core loop focuses on combat. Exploration, quests, loot, progression, and other RPG systems are not yet part of the final core loop.

## 5. Build Identities

### Power

- **Focus:** High damage output.
- **Trade-off:** Relatively lower Clash Force in sample builds.
- **Design Goal:** Apply pressure through damage.

### Balanced

- **Focus:** Balance between damage output and Clash Force.
- **Trade-off:** Does not specialize to an extreme in either aspect.
- **Design Goal:** Serve as a versatile option.

### Speed

- **Focus:** High Clash Force.
- **Trade-off:** Relatively lower damage output in sample builds.
- **Design Goal:** Gain an advantage in clash interactions.

These identities reflect current formulas and sample builds. Final behavior still requires gameplay evaluation, including interactions with M2, Charged M2, and area damage in more complex encounters.

### 5.1 Attribute Distribution System — V2

**Status: Agreed — V2 (implemented and tested in Godot).**

Stat Distribution V2 manages STR, RES, and STA distribution across two modes: Normal Mode and Free Mode. The system is designed per entity so both the Player and Enemies can use independent distribution configurations.

**Base Distribution:**
- Default STR/RES/STA: 50/50/50.
- Default Distribution Multiplier: `1.0×` per attribute.

**Normal Mode:**
- Uses one Anchor, one Secondary, and one Tertiary attribute.
- The Product Constraint applies strictly to Distribution Multipliers:

  `str_dist_mult × res_dist_mult × sta_dist_mult = 1.0`

- Multiplier range: `0.5×–2.0×`.
- Anchor Switch uses Keep Value: changing the Anchor does not alter existing multiplier values.
- Anchor Adjust uses Reset Secondary: changing the Anchor resets the Secondary and splits the two non-anchor attributes evenly.
- Secondary is implicit, referring to the non-anchor attribute most recently adjusted via slider or text input box.

**Free Mode:**
- Allows all three Distribution Multipliers to be configured independently.
- Independent multiplier range: `0.02×–10.0×` per attribute.
- Product Constraint does not apply.
- Percentage Input Box accepts a range of `1%–500%`.
- Switching Normal → Free preserves current multiplier values.
- Switching Free → Normal resets distribution to 50/50/50 with `1.0×` multipliers and default Anchor `STR`.

**Auto Free Mode:**
- If the Base Distribution in the Inspector is not 50/50/50, Free Mode is enabled automatically.
- The Free Mode toggle is locked while the Base Distribution uses non-default values.

**UI Panel and Interaction:**
- The panel provides Sliders, Text Input Boxes, Anchor Radio Buttons, and a Bypass Checkbox.
- Radio Buttons select the Anchor in Normal Mode.
- The Bypass Checkbox enables Free Mode when the toggle is not locked by Auto Free Mode.
- The panel opens or closes using the `C` or `Esc` key.
- The Stat HUD is automatically hidden while the UI Panel is open and restored when closed.

**Warning Overlay:**
- Red indicator and warning thresholds remain fixed at `25%–100%`.
- A warning popup appears when the player attempts to push a slider below `25%` or above `100%`.
- The Warning Overlay has a 3-second cooldown.

**UI Architecture:**
- Uses a `CanvasLayer` named `UILayer`.
- UI state and visibility are managed through `ui_manager.gd`.

Effective Stat remains subject to Base Distribution, Distribution Multiplier, Buff Multiplier, and Stamina Penalty layers.

Buff Multipliers and Stamina Penalty sit outside the Distribution Multiplier Product Constraint. Stamina Penalty affects STR and RES, while STA is not penalized by stamina depletion. Buff Multipliers remain dormant.

Formula details and technical rules are documented in `01_DESIGN_NOTES.md`, `02_TECHNICAL_NOTES.md`, and `03_FORMULAS.md`.

## 6. Combat Systems

### 6.1 M1 — Primary Attack

- **Input:** Left click.
- Features four attack patterns (`P1–P4`).
- Uses damage, attack speed, recovery, and Clash Force calculations.
- Includes clash and angle revert mechanics.
- Clash VFX provides flash feedback with object pooling.

**Status:** Core system implemented. Progress and validation details are tracked in `04_PROGRESS.md`.

### 6.2 M2 — Secondary Attack

- **Input:** Right click (tap).
- Executes a single attack with no combo chain.
- Uses multipliers configurable via the weapon resource.
- Serves as a heavier attack option compared to M1.

**Status:** Implemented. Behavior, timing, and balance validation remain subject to ongoing testing.

### 6.3 Charged M2

- Players can hold right click to charge the attack.
- Charging begins after wind-up completes under current design rules.
- Charge progresses from `0%` to `100%`.
- Players can release the attack at any point after charging starts.
- Charge remains capped at `100%` while the button is held.
- The attack does not auto-release upon reaching `100%`.
- Charge duration and multipliers are configured via the weapon resource.

**Status:** Implemented. Behavior under interruption and final balance still require further verification where not yet covered by testing.

Multiplier, timing, and clash interaction details are covered in `01_DESIGN_NOTES.md` and the formula documentation.

### 6.4 Multi-Clash

Multi-Clash allows an attack to interact with multiple targets through sequential clashes.

- Clash outcomes affect remaining attack power.
- Clashes can determine whether an attack continues to subsequent targets.
- Damage and Clash Force remain distinct from remaining attack power after a clash.
- Win, loss, and tie rules must align with design decisions.

**Status:** Implemented. Validation of all clash conditions and interactions with splash damage remains ongoing.

### 6.5 Splash Damage

Splash Damage deals area damage around an attack impact point.

Based on current implementation notes:

- Targets within the splash radius are queried using a circular spatial query.
- Splash damage applies a flat value within the radius with no distance falloff.
- Targets that already took a Direct Hit or participated in a clash can be excluded according to the applied rules.
- The system uses a total splash budget capped at 50% of M2 Full Damage.
- Splash processing includes termination and exclusion guards.

**Status:** Implemented. Damage distribution, target filtering, and budget caps require testing to verify there is no duplicate damage or unintended behavior.

### 6.6 Ground Impact and Shockwave VFX

Ground Impact occurs when an attack meets ground contact conditions.

Shockwave VFX provides visual feedback tied to these combat events.

Based on implementation notes:

- Shockwaves are rendered as expanding and fading rings.
- Visual animation is managed by `ShockwaveVfx.gd`.
- The system uses object pooling.
- Shockwaves are driven by combat events rather than acting as standalone decorations.
- VFX positioning uses the `CollisionShape2D` hitbox center rather than an exact contact point.
- On Ground Impact, nearby targets receive Splash Damage according to the applied Shockwave B rules.

**Status:** Implemented. VFX placement precision and damage consistency still require validation.

### 6.7 Interaction Rules Requiring Attention

Several combat edge cases require careful verification:

- Player wins clash: remaining attack power affects Direct Hit output and potential attack continuation.
- Player loses clash: the clashed target takes no Direct Hit from that attack; splash cancellation follows applicable rules.
- Tie clash: design rules require the clash to halt like a loss—with no Direct Hit and no swing continuation—while still processing Splash Damage under budget and target filter rules.
- Ground Impact: follows defined ground impact rules and splash allocation.
- Lag Safety: can restrict follow-up processing when frame drops or lag spikes are detected.

**Note:** Tie clash behavior is a finalized design rule, though its actual implementation must be verified to ensure ties are not treated as player wins.

## 7. System Status and Validation

The summary below reflects project notes and reports rather than a direct inspection of the latest project state.

### 7.1 Implemented per Notes

- Damage and Clash Force formulas.
- M1 with four attack patterns.
- Angle Revert.
- Flash Clash VFX.
- VFX Pooling.
- Health Bar HUD.
- `TargetDummy` with HP and Clash Force.
- Debug Timestamps.
- M2 and Charged M2.
- Multi-Clash.
- Splash Damage.
- Ground Impact.
- Shockwave VFX.
- Stamina V1 (Logic + HUD) — **Completed (04/11/2026)**.
  - Stamina V1 scope is currently limited to M1/M2 stamina consumption and the HUD. Movement, block, and dodge stamina integration are not yet included in Stamina V1 completion.

Inclusion in this list indicates reported implementation, not that every edge case has been fully tested or finalized.

### 7.2 Pending or Requiring Further Verification

- Aligning tie clash code implementation with the finalized design rule.
- Testing damage distribution across multiple targets.
- Verifying against duplicate damage.
- Testing Splash Damage budget limits.
- Validating Multi-Clash interactions with Splash Damage.
- Validating Lag Safety and its impact on combat outcomes.
- Refining Shockwave VFX positioning if needed.
- Full player HP system.
- Enemy attack system.
- 2.5D skew, scale, and flip systems.
- Multi-weapon boss support.
- Knockback.
- Performance optimization on reference hardware.

This list does not imply that none of these items exist in the codebase; final status depends on the latest implementation and test reports.

## 8. High-Level Roadmap

### Stage 1 — Core Combat

Ensure M1, formulas, clashes, angle revert, and basic visual feedback operate consistently.

**Status:** Implemented; validation ongoing.

### Stage 2 — M2, Charged M2, and Multi-Clash

Ensure inputs, charging, multipliers, timing, and clash interactions match design rules.

**Status:** Implemented per reports; behavior testing and balancing still needed.

### Stage 3 — Splash Damage, Ground Impact, and Shockwave

Validate splash distribution, budget limits, target exclusions, clash conditions, and links between combat events and VFX.

**Status:** Implemented per reports; validation and tuning still needed.

### Stage 4 — Damage and Enemy Systems

Implement and test player HP, enemy attacks, damage reception, and two-way combat rules.

### Stage 5 — Weapon and Boss Systems

Expand weapon configurations, multi-weapon setups, and cross-attack interactions per design requirements.

### Stage 6 — 2.5D and Additional Feedback

Implement or refine skew, scale, flip, visual alignment, knockback, and extra visual feedback as needed.

### Stage 7 — Validation and Optimization

Test full combat scenarios across multiple targets, full charges, clash chains, Ground Impact, and lag conditions.

Testing should cover formula consistency, damage results, control responsiveness, timing, stability, and performance on reference hardware.

This roadmap represents priority ordering rather than a fixed schedule and may shift based on implementation and test results.

## 9. Balancing and Validation Principles

- Do not alter core M1 formulas without explicit approval.
- Evaluate Damage Output separately from Clash Force.
- Test varied STR and RES builds rather than a single setup.
- Compare M1, M2 tap, and Charged M2.
- Record wind-up, swing, charge, and recovery timings.
- Test clash wins, losses, and ties.
- Test multi-target attack interactions.
- Check for potential duplicate damage and proper target exclusions.
- Do not judge a build overpowered from math alone.
- Distinguish between calculated results, test results, and design hypotheses.

Official formulas and balancing decisions are documented in `03_FORMULAS.md` and `01_DESIGN_NOTES.md`.

## 10. Documentation References

- `00_OVERVIEW.md` — Project summary, vision, high-level status, and roadmap.
- `01_DESIGN_NOTES.md` — Gameplay rules, design decisions, balancing, and UX/UI.
- `02_TECHNICAL_NOTES.md` — Technical verification, logic, and mathematics.
- `03_FORMULAS.md` — Agreed official formulas.
- `04_PROGRESS.md` — Implementation progress and test results.
- `05_BUG_LOG.md` — Bugs, reproduction steps, debugging, and fix status.
- `WORKFLOW_AND_METHODOLOGY.md` — Development workflow and methodology.
- `07_ARCHITECTURE.md` — Technical structure and system architecture.

### Documentation Maintenance Rules

The overview is updated when meaningful changes occur in project status, development direction, core systems, or the roadmap.

Implementation details, formulas, and test logs do not need to be duplicated in full in the overview. The document should remain concise, consistent, and serve as an entry point to the latest state of the project.