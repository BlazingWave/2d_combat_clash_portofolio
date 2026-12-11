# Troubleshooting & Edge Cases — Combat RPG 2.5D

**Status:** Active
**Last Updated:** 07/12/2026

Note: This log documents known issues, root causes, resolutions, and verification status.
Status values: Resolved / Deferred / Open.

---

## Quick Summary

| # | Issue | Date | Status |
|---|---|---|---|
| 1 | Double-scaling on VFX | 14/10/2026 | Resolved |
| 2 | Wrong revert direction on Patterns 2 & 4 | 14/10/2026 | Resolved |
| 3 | VFX does not follow hitbox rotation | 14/10/2026 | Resolved |
| 4 | VFX does not follow hitbox flip | 14/10/2026 | Resolved |
| 5 | VFX does not follow hitbox scale | 14/10/2026 | Resolved |
| 6 | VFX spawns at hitbox base/origin | 14/10/2026 | Resolved |
| 7 | Duplicate `StatBar` class name | 14/10/2026 | Resolved |
| 8 | `CollisionShape2D.Position = (0,0)` -> VFX at base | 14/10/2026 | Resolved (via `_get_hitbox_contact_point`) |
| 9 | Shake on `WeaponPivot` vs. `WeaponHolder` | 16/10/2026 | Resolved (shake on `WeaponPivot.position`) |
| 10 | Ground not detected by M2 | 17/10/2026 | Resolved |
| 11 | Shockwave visual feels delayed when winning a clash | 17/10/2026 | Resolved |
| 12 | Dummy attacks idle Player (no Clash) | 20/10/2026 | Resolved (by design) |
| 13 | Player takes damage when winning a Clash | 20/10/2026 | Resolved |
| 14 | Dummy does not revert when losing a Clash | 20/10/2026 | Resolved |
| 15 | Tie Clash treated as a win (not intended by design) | 21/10/2026 | Open (Pending code implementation) |
| 16 | Inconsistent Direct Body Hit (M1) | 21/10/2026 | Resolved (V4) |
| 17 | Clash triggered by Body contact (instead of weapon) | 21/10/2026 | Resolved (V4) |
| 18 | Deferred damage after Clash not applied to Body | 21/10/2026 | Resolved (V4) |
| 19 | Syntax error: `_m2_swing_slide_time: float = ...` | 22/10/2026 | Resolved |
| 20 | Stamina pulse not visible (Glow occluded by Fill) | 04/11/2026 | Resolved (child order: Fill behind, Glow in front) |
| 21 | 100% stamina layout only fills 70% width | 04/11/2026 | Resolved (`fill_x=0`, `fill_w=stamina_w × pos_percent`) |
| 22 | Yellow color darkens when stamina is positive | 04/11/2026 | Resolved (constant `fill_color = stamina_base_color`) |
| 23 | Pulse frequency increases each consumption cycle | 04/11/2026 | Resolved (separate `_stamina_pulse_phase` + reset) |
| 24 | Negative zone not proportional to max stamina | 04/11/2026 | Resolved (proportional `get_stamina_min()`) |
| 25 | M2 triggers Clash against idle targets (draining Clash Power) | 15/11/2026 | Resolved (`_is_swinging()` check) |
| 26 | Dummy drains player stamina when attacking | 18/11/2026 | Resolved (Per-entity `PlayerStats`) |
| 27 | `AttackController` `_ready()`: `_resolve_ownership()` indentation + duplicate warning/`_register_clash_lookup()` | 21/11/2026 | Resolved |
| 28 | UI Panel: Slider desync when input is rejected | 07/12/2026 | Resolved (Dynamic min/max + refresh) |
| 29 | UI Panel: False warning on Anchor row | 07/12/2026 | Resolved (`stat != anchor` check) |
| 30 | UI Panel: Warning icon `⚠` causes slider to narrow/jump | 07/12/2026 | Resolved (Switch `visible` to `modulate.a`) |
| 31 | UI Panel: Input box desync in Auto Free Mode (`base != 50`) | 07/12/2026 | Resolved (`percent / base_val` formula) |
| 32 | UI Manager: Pressing `C` while typing closes panel | 07/12/2026 | Resolved (Switch `_input` to `_unhandled_input`) |
| 33 | Warning Overlay stacks repeatedly | 07/12/2026 | Resolved (3-second cooldown) |
| 34 | `@onready` node paths become null when nodes are moved | 07/12/2026 | Resolved (Switch to `@export`) |

---

## Issue Details (Newest First)

### 21/11/2026 — `AttackController` `_ready()` (#27)

- **Issue:** Two problems were identified during a review of `_ready()`:
  1. `_resolve_ownership()` was indented by two tabs (inside `if weapon_pivot != null:`), whereas it should be at one tab (unconditional).
  2. The warning block `if _own_faction == &"":` and `_register_clash_lookup()` were duplicated verbatim (twice).
- **Cause:** Merge artifact from integrating two change blocks.
- **Impact:**
  1. In the `weapon_pivot == null` edge case, `_resolve_ownership()` did not run, causing `_resolve_player_stats_from_owner()` to fail and skipping `player_stats` auto-resolution (a latent regression of Bug #26 for dummies with a child `PlayerStats`).
  2. `_register_clash_lookup()` was idempotent and did not crash, but the warning printed twice alongside a redundant call.
- **Solution:** Unindented `_resolve_ownership()` to one tab and deduplicated the warning block and `_register_clash_lookup()` to a single call, keeping `_print_hitbox_layers()` at the end.
- **Status:** Resolved (Runtime Verified 21/11/2026).

---

### 18/11/2026 — Dummy Drains Player Stamina When Attacking (#26)

- **Issue:**
  - When the dummy attacked, the player's stamina decreased instead of the dummy's stamina.
  - Player stamina was drained by dummy attacks.
- **Cause:**
  - `AttackController` used a single `@export var player_stats: PlayerStats` reference.
  - Only one `PlayerStats` instance existed in the scene (owned by the player), and the dummy shared that reference.
- **Solution:**
  - Gave each entity (player and dummy) its own child `PlayerStats` node with an independent `stat_distribution`.
  - Added `_resolve_player_stats_from_owner()` in `AttackController` to auto-resolve `player_stats` from the owner's child `PlayerStats` when not manually assigned.
  - Invoked `_resolve_player_stats_from_owner()` in `_ready()` after `_resolve_ownership()`.
- **Status:** Resolved (Runtime Verified 18/11/2026).

---

### 15/11/2026 — M2 Triggers Clash Against Idle Targets (#25)

- **Issue:**
  - Attacking an idle target with M2 still processed `CLASH CHECK`, reduced `clash_current`, and spawned Clash VFX.
  - Attacking multiple idle enemies at once with M2 caused the player's Clash Power to be depleted by non-swinging targets.
- **Cause:**
  - `_try_hit_m2()` only checked `target.has_method("get_clash_force")`. Because `TargetDummy` and enemies exposed that method, they were always treated as clash-ready opponents regardless of whether they were actively swinging.
- **Solution:**
  - Added a `target_controller._is_swinging()` check before resolving a Clash.
  - When the target is not swinging, M2 treats it as a standard body and deals a pure Direct Hit (`full damage × current clash_percent`) without reducing `clash_current`.
- **Status:** Resolved (Runtime Verified 15/11/2026).

---

### 04/11/2026 — Negative Zone Not Proportional to Max Stamina (#24)

- **Issue:** The negative stamina zone was not proportional to maximum stamina.
- **Cause:** Not detailed further in the source log.
- **Solution:** Used a proportional `get_stamina_min()` calculation.
- **Status:** Resolved.

---

### 04/11/2026 — Pulse Frequency Increases Each Consumption Cycle (#23)

- **Issue:** Pulse frequency increased with each stamina consumption cycle.
- **Cause:** Not detailed further in the source log.
- **Solution:** Used a separate `_stamina_pulse_phase` and reset it when entering the negative zone.
- **Status:** Resolved.

---

### 04/11/2026 — Yellow Color Darkens When Stamina Is Positive (#22)

- **Issue:** The yellow bar color darkened while stamina was positive.
- **Cause:** Not detailed further in the source log.
- **Solution:** Kept `fill_color = stamina_base_color` constant.
- **Status:** Resolved.

---

### 04/11/2026 — 100% Stamina Layout Only Fills 70% Width (#21)

- **Issue:** At 100% stamina, the bar only filled 70% of its width (from `x=30%` to `x=100%`).
- **Cause:** `fill_x` was set to `neg_zone_w` (30%) and `fill_w` to `pos_zone_w × pos_percent` (70%), instead of `fill_x = 0` and `fill_w = stamina_w × pos_percent` (100%).
- **Solution:** Updated the positive branch in `_update_visual()`:
  ```gdscript
  fill_x = 0.0
  fill_w = stamina_w * _get_stamina_positive_percent()

```

* **Status:** Resolved (100% width layout).

---

### 04/11/2026 — Stamina Pulse Not Visible (Glow Occluded by Fill) (#20)

* **Issue:** The stamina pulse (flashing in the negative zone) was not visible even when frequency was increased to 8–10 Hz.
* **Cause:** `StaminaGlow` was placed at child index 0 (behind) and `StaminaFill` at index 1 (in front), causing the opaque `StaminaFill` to cover `StaminaGlow`.
* **Solution:** Swapped the child order so `StaminaFill` is at index 0 (behind) and `StaminaGlow` is at index 1 (in front), making the pulse visible.
* **Note:** Scene tree ordering issue rather than a code bug; `@onready` paths do not depend on child index.
* **Status:** Resolved (child order reversed).

---

### 04/11/2026 — Syntax Error in `_start_m2()` (#19)

* **Issue:** Error: `Line 1010: Expected end of statement after expression, found ":" instead.`
* **Cause:** Inside `_start_m2()`, a line contained a type annotation on an existing variable assignment:
```gdscript
_m2_swing_slide_time: float = ...

```


* **Solution:** Replaced it with a plain assignment without a type annotation:
```gdscript
_m2_swing_slide_time = _safe_duration(pattern.swing_slide_duration / attack_speed)

```


* **Status:** Resolved.

---

### 21/10/2026 — Inconsistent Direct Body Hit (M1) (#16)

* **Issue:**
* `BODY HIT` occasionally appeared when the player attacked an idle dummy.
* At other times it did not trigger, and damage was only applied during a Clash.


* **Cause:**
* `_is_hitbox_overlapping_body()` relied on `get_overlapping_bodies()`, which only returns physics bodies overlapping the Hitbox on that frame.
* When the Hitbox only overlapped an opposing Hitbox (`Area2D`) rather than the target's Body, it returned `false`, preventing Direct Body Hits from triggering.


* **Solution (V4):**
* Split `_poll_hitbox()` into two paths:
* `_try_hit_area(area)` -> Clash (Hitbox vs. Hitbox).
* `_try_hit_body(body)` -> Direct Hit (Hitbox vs. Body).


* Removed the distance fallback (unnecessary once Direct Hit is strictly body-overlap based).
* Configured collision layers and masks:
* Player Hitbox: Layer 3, Mask `[1, 2, 4]`.
* Dummy Hitbox: Layer 4, Mask `[1, 2, 3]`.
* Body: Layer 1.




* **Status:** Resolved (Fixed, V4).

---

### 21/10/2026 — Clash Triggered by Body Contact (Instead of Weapon) (#17)

* **Issue:** The player could lose a Clash simply because their blade touched a swinging dummy's body, even when their weapons did not make contact.
* **Cause:** `_try_hit()` evaluated Clashes for every overlapping target (body or area) without distinguishing Hitbox-to-Hitbox contact from Hitbox-to-Body contact.
* **Solution (V4):**
* Called `_try_hit_area(area)` only for `Area2D` overlaps.
* Called `_try_hit_body(body)` only for Body overlaps.
* Restricted Clashes to `_try_hit_area()` and Direct Hits to `_try_hit_body()`.


* **Status:** Resolved (Fixed, V4).

---

### 21/10/2026 — Deferred Damage After Clash Not Applied to Body (#18)

* **Issue:**
* Winning a Clash dealt no damage to the dummy.
* Damage only applied if the player attacked again outside of the Clash.


* **Cause:** Post-clash-win damage was dispatched immediately via `_register_hit()` inside `_try_hit()` rather than waiting for Body contact, causing the damage to be lost if the Body was not yet touched.
* **Solution (V4):**
* Stored deferred damage in `_clash_pending[target_id]` upon winning a Clash.
* Updated `_try_hit_body()` to consume `_clash_pending` damage when present, or fall back to `Full Damage × falloff`.
* Cleared unapplied damage via `_forfeit_pending_hits()` if the Body is not contacted before the swing ends.


* **Status:** Resolved (Fixed, V4).

---

### 21/10/2026 — Tie Clash Treated as a Win (Not Intended by Design) (#15)

* **Issue:** When Player Clash Force equaled Dummy Clash Force (a tie), the player was treated as the winner and dealt damage.
* **Cause:** The condition `player_lost = my_clash < target_clash` evaluated ties as "not lost" (a win).
* **Solution:** The design decision is finalized as Tie = Loss (halt swing, no Direct Hit, still process Splash), awaiting code implementation. Earlier design options considered were:
* Option A: Tie = loss (0 damage, angle revert).
* Option B: Tie = win (full damage).
* Option C: Tie = 50% damage.


* **Status:** Open (awaiting code implementation).

---

### 20/10/2026 — Dummy Does Not Revert When Losing a Clash (#14)

* **Issue:** When the player won a Clash, the dummy did not always revert its weapon swing.
* **Cause:** The dummy did not always process its own Clash independently (due to `area_entered` signal or `_hitbox_active` timing), and the winning player did not notify the dummy of the loss.
* **Solution:**
* Invoked `target_controller.notify_clash_lost()` from the winning attacker.
* Triggered `_on_clash_lost()` (angle revert + red VFX) inside `notify_clash_lost()` on the dummy.
* Removed the `is_attacking` guard from `_on_clash_lost()` so revert always executes.


* **Status:** Resolved (Fixed).

---

### 20/10/2026 — Player Takes Damage When Winning a Clash (#13)

* **Issue:** When the player won a Clash, the dummy still dealt damage to the player, resulting in mutual damage.
* **Cause:** Player and dummy resolved Clashes independently. After the player won and reduced their Clash Force, the dummy evaluated the Clash using its own Clash Force and treated itself as the winner, causing both sides to deal damage.
* **Solution:**
* Added `_clash_resolved_targets` (`Dictionary`) to track already-resolved Clash pairs.
* Resolved each Clash pair once from whichever side detected the overlap first, sampling both clash values beforehand and applying the outcome symmetrically regardless of evaluation order.


* **Status:** Resolved (Fixed).

---

### 20/10/2026 — Dummy Attacks Idle Player (No Clash) (#12)

* **Issue:** When the player was idle and the dummy attacked, the player took damage without a Clash occurring.
* **Cause:** `clash_when_idle = false` on the player prevented idle participation in Clashes, so the dummy's attack hit the player directly via `_try_hit_body(Player)`.
* **Solution:** No code change required; this behavior matches the intended design.
* **Status:** Not a bug — by design.

---

### 17/10/2026 — Shockwave Visual Feels Delayed When Winning a Clash (#11)

* **Issue:** On a Clash win, the orange burst (Body) appeared as soon as the swing finished, followed by an ~0.15s delay before the blue burst (Contact) appeared.
* **Cause:** `SHOCKWAVE_VISUAL_DELAY = 0.15` in `AttackController.gd` used `get_tree().create_timer()` to delay spawning Shockwave A.
* **Solution:** Set `SHOCKWAVE_VISUAL_DELAY` to `0.0` (or a smaller value such as `0.05`).
* **Status:** Resolved (Fixed).

---

### 17/10/2026 — Ground Not Detected by M2 (#10)

* **Issue:** Attacking the floor (`Ground`) with M2 produced no Ground Impact or Shockwave.
* **Cause:** The `Ground` node did not have a Collision Layer matching the Hitbox mask and was not added to the `ground` group.
* **Solution:**
* Opened `CombatTest` scene and selected the `Ground` node.
* Set Collision Layer to Layer 2 in the Inspector.
* Added the lowercase `ground` group under the `Node > Groups` tab and saved the scene.


* **Status:** Resolved (Fixed).

---

### 14–16/10/2026 — Early VFX & State Issues (Archive)

| # | Issue | Solution | Status |
| --- | --- | --- | --- |
| 1 | Double-scaling on VFX | Apply scale on `Visual` child rather than root | Resolved |
| 2 | Wrong revert direction on Patterns 2 & 4 | Use progress-based calculation instead of absolute angle | Resolved |
| 3 | VFX does not follow hitbox rotation | Pass full `global_transform` | Resolved |
| 4 | VFX does not follow hitbox flip | Include global scale in transform | Resolved |
| 5 | VFX does not follow hitbox scale | Apply scale multiplier on `Visual` child | Resolved |
| 6 | VFX spawns at hitbox base/origin | Use `CollisionShape2D.global_position` | Resolved |
| 7 | Duplicate `StatBar` class name | Rename or remove `stat_bar_old.gd` | Resolved |
| 8 | `CollisionShape2D.Position = (0,0)` -> VFX at base | Use `_get_hitbox_contact_point()` | Resolved |
| 9 | Shake on `WeaponPivot` vs. `WeaponHolder` | Apply shake on `WeaponPivot.position` | Resolved |

---

## Notes

Remaining open and planned items:

* Tie Clash: Design decision is final (Tie = Loss); code update pending.
* Multi-Weapon (Boss): Not yet implemented.
* Precision Contact Point: Deferred (VFX currently spawns at shape center).
* Particles: Not yet implemented.
* Extended Stamina (Block/Dodge cost): Not yet implemented.
* Knockback: Not yet implemented.
* Block/Dodge/Parry: Not yet implemented.
* Enemy AI (State Machine): Not yet implemented.
* 2.5D (Skew, Scale): Not yet implemented.
* Progression System: Not yet implemented.