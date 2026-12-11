# Final Formulas — Combat RPG 2.5D

**Status:** Final (for current experimentation)
**Last Updated:** 07/12/2026
**Base Reference:** base_attack_force = 30

---

## TABLE OF CONTENTS

1. Stat Rate
2. Damage Formula (M1)
3. Clash Force Formula (M1)
4. Recovery Formula (M1)
5. Attack Speed Formula (M1)
6. Slide Formula
7. Angle Revert Formula
8. Momentum Formula
9. Stamina Formula (V1, Final)
10. M2 Formula (Secondary Attack)
11. Charged M2 Formula
12. Multi-Clash Formula (M2)
13. Splash Damage Formula (M2)
14. Shockwave VFX Formula
15. Direct Hit & Multi-Hit Falloff Formula (M1, V4)
16. Near-Clash Swing Slowdown Formula
17. Stat Distribution Formula V1 (Anchor-Only)
18. Pseudo-3D Visual Formula (Weapon)
19. Technical Constraints
20. Quick Reference

---

## 1. Stat Rate

### 1.1 Definition

```text
STRRate (sigma) = max(STR% / 50, 0.05)
RESRate (rho)   = max(RES% / 50, 0.05)

```

### 1.2 Mapping

| Percentage | Rate | Notes |
| --- | --- | --- |
| 25% | 0.50 | Half of neutral |
| 50% | 1.00 | Neutral (baseline) |
| 100% | 2.00 | Twice neutral |
| 0% | 0.05 | Minimum floor (prevents zero) |

### 1.3 Notes

* Percentages are used in RAW form (not normalized)
* Total distribution is not forced to 100%
* Lower bound of 0.05 is a technical safety floor, not a balance rule
* No upper bound

---

## 2. Damage Formula (M1)

### 2.1 Formula

```text
RES_DAMAGE_WEIGHT = 0.5
RESDamageFactor = 1 + RES_DAMAGE_WEIGHT × (rho - 1)
FinalDamage = base_attack_force × sigma × RESDamageFactor

```

### 2.2 Results (base 30)

| Build | STR | RES | sigma | rho | RESDamageFactor | Damage |
| --- | --- | --- | --- | --- | --- | --- |
| Power | 100% | 25% | 2.0 | 0.5 | 0.75 | 45.0 |
| Balanced | 50% | 50% | 1.0 | 1.0 | 1.00 | 30.0 |
| Speed | 25% | 100% | 0.5 | 2.0 | 1.50 | 22.5 |

### 2.3 Notes

* STR is the primary damage multiplier
* RES is a secondary multiplier (weight 0.5)
* Damage is NOT multiplied by the full RES rate
* Damage Output and Momentum are separate concepts

---

## 3. Clash Force Formula (M1)

### 3.1 Formula

```text
ClashMultiplier = rho × (0.5 + 0.5 × sigma)
ClashForce = base_attack_force × ClashMultiplier

```

### 3.2 Results (base 30)

| Build | STR | RES | sigma | rho | ClashMultiplier | ClashForce |
| --- | --- | --- | --- | --- | --- | --- |
| Power | 100% | 25% | 2.0 | 0.5 | 0.75 | 22.5 |
| Balanced | 50% | 50% | 1.0 | 1.0 | 1.00 | 30.0 |
| Speed | 25% | 100% | 0.5 | 2.0 | 1.50 | 45.0 |

### 3.3 Symmetry with Damage

| Build | Damage | Clash | Ratio |
| --- | --- | --- | --- |
| Power | 45.0 | 22.5 | 0.50× |
| Balanced | 30.0 | 30.0 | 1.00× |
| Speed | 22.5 | 45.0 | 2.00× |

Exact symmetry: Power favors damage output, while Speed favors clash force.

### 3.4 Notes

* ClashForce is SEPARATE from normal damage
* RES is dominant (1.0× rho)
* STR has half weight (0.5× sigma)
* ClashForce does NOT replace normal damage

---

## 4. Recovery Formula (M1)

### 4.1 Formula

```text
RecoveryDuration = base_recovery / sigma

```

### 4.2 Results (base_recovery = 1.0)

| Build | STR | sigma | RecoveryDuration |
| --- | --- | --- | --- |
| Power | 100% | 2.0 | 0.50s |
| Balanced | 50% | 1.0 | 1.00s |
| Speed | 25% | 0.5 | 2.00s |

### 4.3 Notes

* Higher STR yields faster recovery
* Lower STR yields slower recovery
* NOT affected by RES
* NOT affected by attack speed

---

## 5. Attack Speed Formula (M1)

### 5.1 Formula

```text
AttackSpeed = base_attack_speed × rho

```

### 5.2 Results (base_attack_speed = 1.0)

| Build | RES | rho | AttackSpeed |
| --- | --- | --- | --- |
| Power | 25% | 0.5 | 0.50× |
| Balanced | 50% | 1.0 | 1.00× |
| Speed | 100% | 2.0 | 2.00× |

### 5.3 Effect on Duration

```text
WindupDuration = (pattern.duration / 2) / AttackSpeed
SwingDuration = (pattern.duration / 2) / AttackSpeed

```

### 5.4 Notes

* Higher RES yields higher attack speed
* Does NOT affect slide distance
* Affects DURATION only

---

## 6. Slide Formula

### 6.1 Formula

```text
SlideDuration = base_slide_duration / AttackSpeed

```

### 6.2 Notes

* Slide offsets remain FIXED (unchanged by RES)
* Only DURATION changes
* RES accelerates or decelerates movement rather than extending or shortening travel distance

---

## 7. Angle Revert Formula

### 7.1 Formula

```text
progress = absf(angle_stop - start_angle)
new_progress = progress × (1 - CLASH_REVERT_RATIO)
angle_final = start_angle + direction × new_progress

CLASH_REVERT_RATIO = 0.5
CLASH_REVERT_DURATION = 0.2

```

### 7.2 M1 Examples (ratio 0.5)

| Pattern | start | stop | progress | new_progress | final |
| --- | --- | --- | --- | --- | --- |
| P1 | -80° | +50° | 130° | 65° | -15° |
| P2 | +80° | -50° | 130° | 65° | +15° |
| P3 | -130° | +50° | 180° | 90° | -40° |
| P4 | +130° | -50° | 180° | 90° | +40° |

### 7.3 M2 Examples (ratio 0.5, start -150°)

| stop | progress | new_progress | final |
| --- | --- | --- | --- |
| -6.2° | 143.8° | 71.9° | -78.1° |
| 20.0° | 170.0° | 85.0° | -65.0° |

### 7.4 Notes

* Progress-based, NOT an absolute angle
* Always REVERSES (toward `start_angle`)
* Consistent across all patterns (M1 and M2)
* Guard: ratio is clamped to `[0, 1]`

### 7.5 Refactor: `ClashResolver.get_revert_angle()`

This formula is implemented as a **pure function** in `ClashResolver.get_revert_angle(angle_stop, start_angle, direction, revert_ratio)`. Behavior matches the pre-refactor implementation and is invoked from `AttackController._get_clash_revert_angle()`, which now acts solely as a delegate.

---

## 8. Momentum Formula

### 8.1 Formula

```text
MomentumMultiplier = rho

```

### 8.2 Notes

* Value is prepared only
* NOT yet consumed by any gameplay system
* Separate from damage
* Intended for future systems (Clash, Knockback)

---

## 9. Stamina Formula (V1, Final)

### 9.1 Capacity

* `stamina_max = 100.0` (default `@export` in `PlayerStats`)
* `stamina_min = -stamina_max × stamina_negative_zone_ratio`
* Default: `-30` (ratio `0.30`)
* Experimental: `-50` (ratio `0.50`), `-100` (ratio `1.0`)



### 9.2 Consumption

* `S_after = S_current - Action_Cost`
* Action is permitted when `S_after >= stamina_min`
* Costs: M1 = `base_stamina_cost` (default `10.0`), M2 = `m2_stamina_cost` (default `20.0`)

### 9.3 Penalty

* `StaminaMultiplier = 1.0` (when `S >= 0`)
* `StaminaMultiplier = stamina_penalty_multiplier` (default `0.8`, when `S < 0`)
* `Effective_STR = Base_STR × StaminaMultiplier`
* `Effective_RES = Base_RES × StaminaMultiplier`
* Penalty affects: damage, clash force, attack speed, and recovery.

### 9.4 Regeneration

* `Regen_Rate = (stamina_regen_percent_per_second / 100) × stamina_max`
* `New_Stamina = min(stamina_max, S_current + Regen_Rate × delta)`
* Regeneration continues while stamina is in the negative zone.

### 9.5 Notes

* `stamina_negative_zone_ratio` resides in `PlayerStats` (not `stat_bar.gd`).
* The HUD reads `get_stamina_min()` from the source.
* Script defaults: ratio `0.30`, penalty `0.8`, M1 cost `10.0`.

### 9.6 Stat Distribution V1 Layer Note

The stamina penalty (`get_stamina_multiplier()`) is evaluated within the **effective layer** alongside Stat Distribution V1:

```text
effective_percent = base_percent × dist_mult × buff_mult × stamina_penalty

```

The stamina penalty scales STR and RES only (not STA). See §17 for the full layer chain.


## 10. M2 Formula (Secondary Attack)

### 10.1 Input

- M2 (tap): Right click
- M2 has no combo chain (single pattern only)

### 10.2 Formula

```text
M2_AttackSpeed = M1_AttackSpeed × m2_base_attack_speed_multiplier
M2_Windup = (pattern.duration / 2) / M2_AttackSpeed
M2_Swing = (pattern.duration / 2) / M2_AttackSpeed
M2_Recovery = M1_Recovery × m2_base_recovery_multiplier
M2_Damage = M1_Damage × m2_base_attack_multiplier
M2_ClashForce = M1_ClashForce × m2_base_clash_multiplier

```

### 10.3 Parameters (from colossal_sword.tres)

| Parameter | Value |
| --- | --- |
| m2_base_attack_multiplier | 1.5 |
| m2_base_attack_speed_multiplier | 0.8 |
| m2_base_recovery_multiplier | 1.5 |
| m2_base_clash_multiplier | 2.0 |

### 10.4 Results (Balanced, M1 damage 30, clash 30, speed 0.700, recovery 0.800s)

| Metric | M1 | M2 | Ratio |
| --- | --- | --- | --- |
| Damage | 30.0 | 45.0 | 1.5× |
| Clash | 30.0 | 60.0 | 2.0× |
| Attack Speed | 0.700 | 0.560 | 0.8× |
| Windup | 0.321s | 0.625s | 1.95× |
| Swing | 0.321s | 0.625s | 1.95× |
| Recovery | 0.800s | 1.200s | 1.5× |
| Total Cycle | 1.442s | 2.450s | 1.70× |

### 10.5 Notes

* M2 damage = 1.5× M1
* M2 clash = 2.0× M1
* M2 speed = 0.8× M1 (slower)
* M2 recovery = 1.5× M1 (longer)
* Trade-off: higher output, slower execution

AI Dummy Notes (as of 30/10/2026):

* The formulas above apply to Player M1/M2 (4-pattern cycle).
* **AI Dummy uses only the first 2 patterns** from its weapon's pattern set, selected at random per attack, with no cycle loop.
* For the Dummy, `M1_Damage` equals the damage of the selected pattern (pattern 1 or 2) rather than a 4-pattern cycle.

---

## 11. Charged M2 Formula

### 11.1 Input

* Charged M2 (hold): Hold right click
* Charge scales from 0% to 100% over `m2_charge_time`
* Charge can be released at any point
* No overcharge or automatic release

### 11.2 Charge Formula

```text
charge_fraction = charge_percentage / 100
charge_multiplier = 1 + (m2_max_charge_bonus_multiplier - 1) × charge_fraction

```

### 11.3 Charged Formula

```text
ChargedM2_Damage = M2_Damage × charge_multiplier
ChargedM2_ClashForce = M2_ClashForce × charge_multiplier

```

### 11.4 Parameters (from colossal_sword.tres)

| Parameter | Value |
| --- | --- |
| m2_charge_time | 3.0s |
| m2_max_charge_bonus_multiplier | 2.5 |

### 11.5 Results (Balanced, M2 damage 45, clash 60)

| Charge | Charge Mult | Damage | Clash |
| --- | --- | --- | --- |
| 0% | 1.000 | 45.00 | 60.00 |
| 14% | 1.216 | 54.74 | 72.99 |
| 50% | 1.750 | 78.75 | 105.00 |
| 100% | 2.500 | 112.50 | 150.00 |

### 11.6 Results per Build (100% Charge)

| Build | M1 Damage | M1 Clash | Charged M2 Damage | Charged M2 Clash |
| --- | --- | --- | --- | --- |
| Power | 45.0 | 22.5 | 168.75 | 112.5 |
| Balanced | 30.0 | 30.0 | 112.5 | 150.0 |
| Speed | 22.5 | 45.0 | 84.375 | 225.0 |

### 11.7 Notes

* Charged M2 damage = 2.5× M2 = 3.75× M1 (Balanced)
* Charged M2 clash = 2.5× M2 = 5.0× M1 (Balanced)
* Charge time = 3.0 seconds (risk exposure)
* Trade-off: high risk, high reward

---

## 12. Multi-Clash Formula (M2)

M2 and Charged M2 can collide with multiple targets during a single swing. Clash Force decreases each time a target that wins the clash is hit.

### 12.1 Formula

```text
clash_current = M2_ClashForce (at swing start)

For each clashed target:
player_lost = clash_current < target_clash
clash_percent = clash_current / M2_ClashForce (clamped to 0..1)

If player_lost:
	target receives no direct hit, remaining clash = 0, M2 halts
Else:
	clash_after = max(clash_current - target_clash, 0)
	DirectHit_Damage = M2_Damage × clash_percent

```

### 12.2 Notes

* Ground is treated as having `INF` Clash Force (always wins against the player).
* Colliding with Ground sets remaining clash to 0 and triggers Ground Impact.
* **[Idle vs. Swing Logic]**: Clash Force is evaluated and deducted only when the target is in the `SWING` phase (hitbox active). If the target is `IDLE`, M2 does not trigger a Clash and instead deals a pure Direct Hit (full damage × current `clash_percent`) without reducing `clash_current`.

### 12.3 Refactor: `ClashResolver.get_ratio()`

Calculation of `ratio = losing_clash / winning_clash` is implemented as a **pure function** in `ClashResolver.get_ratio(player_clash, target_clash, player_lost)`. Behavior matches the pre-refactor implementation and is invoked from `AttackController._get_clash_ratio()`, which now acts solely as a delegate.

---

## 13. Splash Damage Formula (M2)

Occurs after M2 Swing completes (or upon losing a Clash). This damage affects targets around the contact point, EXCLUDING targets that already took a Direct Hit or participated in a Clash.

### 13.1 Formula

```text
Splash_Dmax = M2_Damage × m2_splash_damage_percent
Splash_Radius = lerp(m2_base_splash_radius, m2_max_splash_radius, charge_fraction)

Allocation ratio (based on clashed targets):
ratio = min(clash_loser, clash_winner) / max(clash_loser, clash_winner)

If Ground:
	shockwave A = 0, shockwave B = 1
If Player Lost:
	shockwave A = 1, shockwave B = 0
If Player Won:
	shockwave A = ratio, shockwave B = 1 - ratio

```

### 13.2 Wave Budgets

* **1 Clash**: Wave A = `ratio_A × Splash_Dmax`, Wave B = `ratio_B × Splash_Dmax`.
* **≥ 2 Clashes**: The first clash consumes the `ratio_clash1` budget, and the remaining `(1 - ratio_clash1)` budget is allocated to the second clash. Any subsequent clashes are ignored.
* **Lag Stop**: If frame rate drops, only the first Clash wave is processed.

### 13.3 Notes

* Splash damage is applied immediately (without waiting for VFX).
* Splash radius is evaluated from the weapon contact point (for Clash A) or target position (for Clash B).

---

## 14. Shockwave VFX Formula

Visual effects (VFX) for Splash Damage. Color and scale follow the Clash outcome.

### 14.1 Visual Split

* **Shockwave A (Weapon Contact)**: White. Spawns immediately on Loss, or after `SHOCKWAVE_VISUAL_DELAY` on Win.
* **Shockwave B (Target/Ground Body)**: Orange. Spawns immediately.

### 14.2 Animation

```text
Progress (p) = 0.0 to 1.0 (over m2_shockwave_duration)
Scale = target_scale × (1 - (1 - p)^m2_shockwave_expand_speed)
Alpha = (1 - p)^m2_shockwave_fade_speed
target_scale = Splash_Radius / (texture_width / 2)

```

### 14.3 Notes

* Shockwaves use pooling (`ShockwaveVfxPool`).
* If the pool is exhausted, the VFX is skipped while damage is still applied.

---

## 15. Direct Hit & Multi-Hit Falloff Formula (M1, V4)

Applies to **M1** when the Hitbox contacts a target **Body** (rather than an opposing Hitbox). Damage is **deferred** until Body contact occurs.

### 15.1 Direct Hit Without Clash

```text
Damage = Full Damage × falloff_current
falloff_next = falloff_current × BODY_HIT_FALLOFF  (0.9)

```

* Full Damage = Final Attack Force (from `CombatCalculator`).
* Falloff resets to `1.0` on each new Attack Pattern.
* A target Body that has already received a Direct Hit cannot receive another Direct Hit during the same swing.

### 15.2 Direct Hit After Winning a Clash

```text
Clash_Percent = remaining_clash / initial_clash
Damage = Full Damage × Clash_Percent
falloff is NOT reduced (FALLOFF_ON_CLASH_WIN_HIT = false)

```

* Remaining clash = `my_clash - target_clash` (clamped to `0..my_clash`).
* Damage is **deferred** until target Body contact occurs.
* If the Body is not contacted before the swing finishes, the damage is forfeited.

### 15.3 Forfeited Pending Damage

```text
If swing finishes / Clash is lost / body is not contacted:
	all _clash_pending entries are cleared (damage forfeited)

```

### 15.4 Examples (Full Damage 56.25)

| Scenario | clash_current | falloff_current | Damage |
| --- | --- | --- | --- |
| No Clash, hit #1 | 56.25 | 1.000 | 56.25 |
| No Clash, hit #2 | 56.25 | 0.900 | 50.625 |
| No Clash, hit #3 | 56.25 | 0.810 | 45.5625 |
| Clash Win (56.25 vs 30) | remaining 26.25 | 1.000 | 26.25 |
| Clash Tie (Treated as Loss) | remaining 0.00 | 1.000 | 0.00 |

### 15.5 Notes

* Deferred damage is stored in `_clash_pending` (Dictionary: `target_id -> damage`).
* Clashes occur only on **Hitbox-to-Hitbox** overlap (`_try_hit_area`).
* Direct Hits occur only on **Hitbox-to-Body** overlap (`_try_hit_body`).
* `FALLOFF_ON_CLASH_WIN_HIT = false`: hits following a Clash win are not multiplied by falloff and do not consume falloff steps.

---

## 16. Near-Clash Swing Slowdown Formula

Applies to **M1 and M2**. Active **only for the Clash winner** on narrow margins. Purpose: visually decelerate the swing motion by **trimming remaining swing angle** and **remaining slide**, without extending total swing duration.

### 16.1 Slowdown Ratio

```text
ratio = clamp(losing_clash / winning_clash, 0.0, 1.0)

```

* Winning clash = `winning_clash`, losing clash = `losing_clash`.
* `ratio` near `1.0` -> narrow win (strong slowdown).
* `ratio` near `0.0` -> decisive win (no slowdown).
* In M2: `ratio = _get_clash_ratio(...)` computed per clash (no separate formula). Slowdown is invoked only when `not player_lost and not is_ground`.

### 16.2 Reduction Factor (Ease-In)

```text
normalized = clamp(ratio / 0.99, 0.0, 1.0)
factor     = pow(normalized, curve_power)

```

* `0.99` is an internal normalization threshold (not an Inspector parameter).
* `curve_power = 2.0` (default) -> quadratic ease-in.
* `curve_power = 3.0` -> cubic (sharper curve).

### 16.3 Trimming Remaining Swing Angle

```text
angle_red       = max_angle_reduction × factor
remaining_angle = current_end_angle - current_rotation
min_angle       = min(min_remaining_angle, absf(remaining_angle))
new_remaining   = max(absf(remaining_angle × (1 - angle_red)), min_angle) × sign(remaining_angle)
new_end_angle   = current_rotation + new_remaining

```

* `max_angle_reduction = 0.30` (default) -> maximum 30% reduction.
* `min_remaining_angle = 10.0` (default) -> minimum remaining angle to prevent stalled swings.
* `new_end_angle` never exceeds the original `current_end_angle` (since `min_angle ≤ |remaining_angle|`).

### 16.4 Trimming Remaining Slide

```text
slide_red        = max_slide_reduction × factor
current_slide    = weapon_holder.position - holder_base_position
remaining_slide  = swing_slide_target - current_slide
new_target_slide = current_slide + remaining_slide × (1 - slide_red)

```

* `max_slide_reduction = 0.30` (default) -> maximum 30% slide reduction.
* Remaining slide is trimmed proportionally to the remaining travel distance.

### 16.5 Unchanged Total Duration

```text
remaining_time   = (_swing_end_msec - now_msec) / 1000.0
slide_time_left  = (_swing_slide_end_msec - now_msec) / 1000.0

```

* The old swing tween is killed and recreated: `rotation_degrees -> new_end_angle` over `remaining_time`.
* The slide tween is recreated: `position -> new_target_slide` over `slide_time_left`.
* Tween chain: **swing -> _on_swing_ended -> recovery -> _on_attack_finished** (matching `perform_attack`).

### 16.6 Guards (Skipped When)

* `slowdown_enabled == false`
* `weapon_pivot == null` or `weapon_holder == null`
* `not is_attacking` or `not _hitbox_active`
* `_attack_phase != "SWING"` and `!= "M2_SWING"`
* `_clash_lost_instance == _attack_instance_id` (Clash lost)
* `factor <= 0.0`
* `remaining_time <= 0.001`
* `is_zero_approx(remaining_angle)`

### 16.7 Unmodified Systems

* Damage (direct hit, splash, ground impact).
* Clash Force.
* `_clash_pending` (deferred M1 damage).
* `_m2_clash_records` (M2 splash).
* Angle Revert (Clash loss path).

### 16.8 Results Table (default: max_angle_reduction=0.30, max_slide_reduction=0.30, curve_power=2.0)

| ratio | normalized | factor | angle_red | slide_red | Effect |
| --- | --- | --- | --- | --- | --- |
| 0.99 | 1.000 | 1.000 | 0.300 | 0.300 | Very slow (max) |
| 0.95 | 0.960 | 0.921 | 0.276 | 0.276 | Very slow |
| 0.75 | 0.758 | 0.574 | 0.172 | 0.172 | Slow |
| 0.50 | 0.505 | 0.255 | 0.077 | 0.077 | Slightly slow |
| 0.25 | 0.253 | 0.064 | 0.019 | 0.019 | Near normal |
| 0.00 | 0.000 | 0.000 | 0.000 | 0.000 | Normal (inactive) |

### 16.9 Runtime Example (from Verification Logs)

Player clash 34.65 vs. Dummy clash 30.00:

```text
ratio    = 30.00 / 34.65 = 0.866
factor   = pow(0.866 / 0.99, 2.0) = 0.765

```

**With script default `max_angle_reduction = 0.30` (and `max_slide_reduction = 0.30`):**

```text
angle_red = 0.30 × 0.765 = 0.2295 (22.95%)
slide_red = 0.30 × 0.765 = 0.2295 (22.95%)
rotation -11.9° -> end 30.8° (trimmed ~53.5% of remaining angle)  <- measurable visual effect
remaining time 0.157s (total swing duration unchanged)

```

**With tuning test `max_angle_reduction = 0.7` (and `max_slide_reduction = 0.7`):**

```text
angle_red = 0.7 × 0.765 = 0.5355 (53.55%)
slide_red = 0.7 × 0.765 = 0.5355 (53.55%)
rotation -11.9° -> end ~8.0° (more aggressive trim)
remaining time 0.157s (total swing duration unchanged)

```

**Notes:**

* **Script defaults are not changed to 0.7.** `0.7` is an example Inspector tuning configuration, **not a final value**.
* Both configurations are valid for exploratory tuning rather than universal balance.
* The runtime log below was captured with the **0.30 default** (not 0.7).

```text
Log (default 0.30):
	CLASH WIN  | player | instance 1 | clash 34.65 -> 4.65 (13%) | damage deferred 4.65
NEAR-CLASH SLOWDOWN | player | instance 1 | ratio 0.866 | factor 0.765 | angle -53.5% | slide -53.5% | rotation -11.9 -> end 30.8 | remaining time 0.157s

```

### 16.10 Notes

* Slowdown applies to the Clash winner only (not on loss or tie without remainder).
* Total swing duration remains unchanged; only angular travel and slide distance are trimmed.
* Trade-off: hitbox does not reach the full `end_angle` (reduced visual sweep and reach).
* 1-frame delay when killing the Tween (safe in Godot with no observed visual defects).
* Parameters are configured in the Inspector (`@export_group("Near-Clash Slowdown")`).
* M2 & Ground: slowdown is **not** triggered for clashes against Ground.

### 16.11 Refactor: `SwingTweenBuilder` for Tween Rebuild

Tween rebuilding in `_apply_near_clash_slowdown()` uses `SwingTweenBuilder.chain_swing_and_recovery()`. The mechanism remains identical: kill the previous Tween and build `swing (new_end_angle, remaining_time) -> _on_swing_ended -> recovery -> _on_attack_finished` on the new Tween, matching pre-refactor runtime behavior.

---

## 17. Stat Distribution Formula V1 (Anchor-Only)

Stat distribution layer modifying inputs to the Damage, Clash, Recovery, and Attack Speed formulas (§1–§16), applied before `CombatCalculator` reads percentages.

### 17.1 Constraint

```text
STR_mult × RES_mult × STA_mult = 1.0

```

* Applies to **Distribution Multipliers** (`_str_mult`, `_res_mult`, `_sta_mult`), NOT to Base Stat × Distribution Multiplier.
* Per-multiplier range: `[0.5, 2.0]` (equivalent to 25%–100%).
* Outside the constraint: Buff Multipliers (`_buff_*_mult`), stamina penalty, and Base Stat.

### 17.2 Compensation Formula (Anchor)

```text
compensation = sqrt(1.0 / anchor_value)

```

* `anchor_value ∈ [0.5, 2.0]` — value preserved for the anchor stat.
* Both non-anchor stats = `compensation`.
* Example: anchor STR = 2.0 -> RES = STA = √(1/2.0) ≈ 0.7071.
* Anchor switch: new anchor jumps to `2.0×`, and the other two stats recompute.

### 17.3 Layer Chain (Effective Stat)

```text
effective_percent = base_percent × dist_mult × buff_mult × stamina_penalty

```

* `base_percent`: Character base stat (`StatDistribution`, default 50/50/50).
* `dist_mult`: Distribution multiplier (`_str/res/sta_mult`), product = 1.0.
* `buff_mult`: Buff multiplier (`_buff_*_mult`), default 1.0, dormant in V1.
* `stamina_penalty`: `get_stamina_multiplier()` (applies to STR and RES only; STA is unaffected).

Effect on `CombatCalculator`: `rate = effective_percent / 50` (consistent with §1).
`CombatCalculator` is unchanged and receives percentages from the caller.

### 17.4 Startup Behavior (Player)

```text
PlayerStats._ready():
  reset_distribution()  ->  _str_mult = _res_mult = _sta_mult = 1.0
  effective = base (50/50/50)

```

The `anchor` field (`anchor = "STR"`) is retained but not auto-applied on startup. Users activate anchor adjustments via `set_anchor()` / `set_anchor_value()`.

### 17.5 Notes

* Anchor switching jumps the selected anchor to `2.0×` rather than preserving the previous value.
* Product constraint is verified via `assert()` in debug builds.
* `StatDistribution` validation uses `is_product_valid()` (replacing `is_total_valid()`).
* Documented default base stat: 50/50/50. Tuning test values (e.g., 80/80/50) are not defaults.
* V1 scope: anchor-only (single anchor). No-Anchor and multi-anchor modes are deferred.

### 17.6 Stat Distribution Formula V2 (UI Panel & Free Mode)

**Status:** Final UX & Implemented (07/12/2026).

* **Normal Mode (Secondary Adjustment):**
* `Tertiary_Mult = 1.0 / (Anchor_Mult × Secondary_Mult)`
* `Secondary_Min = max(0.5, 0.5 / Anchor_Mult)`
* `Secondary_Max = min(2.0, 2.0 / Anchor_Mult)`


* **Free Mode:**
* Three independent multipliers, bypassing the `1.0` product constraint.
* UI box range: `[1%, 500%]` (`0.02x` to `10.0x` multiplier).


* **Auto Free Mode:**
* If Inspector base values != 50/50/50, Free Mode is enabled automatically.


* **Anchor Switch (V2):** Preserves the current value (instead of jumping to `2.0x`).
* **Anchor Adjust (V2):** Resets secondary multipliers (the remaining two stats auto-compute equally).

---

## 18. Pseudo-3D Visual Formula (Weapon)

Visual transformations are applied to `WeaponVisualPivot` (parent of `Sprite2D`) and do not affect `Hitbox` (`Area2D`).

### 18.1 Core Principle (Foreshortening)

To create an illusion of depth without stretching the object, **single-axis foreshortening** is used: one axis stays at `1.0` scale while the other compresses (`< 1.0`).

* Skew (Shear): $x' = x + \tan(\theta) \cdot y$
* Skew is injected in **radians** (converted from degrees in `AttackController`).

### 18.2 Axis-Swap (3D Rotation Illusion)

An illusion of Z-axis depth rotation is produced by **swapping the compressed axis** between Windup and Swing phases.

* **Preset A (Reaching Slash):**
* Windup: Skew +15°, Scale `(1.0, 0.7)` (Y axis compressed).
* Swing: Skew -15°, Scale `(0.7, 1.0)` (X axis compressed).


* **Preset B (Winding Slash):**
* Windup: Skew -15°, Scale `(0.7, 1.0)`.
* Swing: Skew +15°, Scale `(1.0, 0.7)`.



### 18.3 Why End Angle Remains Consistent

Weapon rotation is driven by `WeaponPivot.rotation_degrees` (the swing Tween). Skew and Scale transformations are applied only to `WeaponVisualPivot`. Because these nodes are separate, `end_angle` is unaffected by visual deformation.

## 19. Technical Constraints

| Parameter | Constraint | Rationale |
| --- | --- | --- |
| MIN_STAT_RATE | 0.05 | Prevents division by zero |
| MIN_ATTACK_SPEED | 0.05 | Prevents division by zero |
| RES_DAMAGE_WEIGHT | < 1.053 | Prevents negative damage |
| RES | < 600% | Prevents swing duration < 1 frame |
| Stat percentage | >= 0 | Prevents negative stat values |
| m2_charge_time | >= 0.01 | Prevents division by zero |
| BODY_HIT_FALLOFF | 0.9 | -10% damage per subsequent body hit |
| max_angle_reduction | 0.0..1.0 | Caps angle reduction at 100% |
| max_slide_reduction | 0.0..1.0 | Caps slide reduction at 100% |
| min_remaining_angle | 0.0..180.0 | Prevents swing stall or overshooting end angle |
| curve_power | 1.0..4.0 | Keeps ease-in curve well-behaved |
| remaining_time | > 0.001s | Skips slowdown when <= 0.001s |
| ratio | 0.0..1.0 | Clamped; values outside range are invalid |
| stamina_negative_zone_ratio | 0.0..1.0 | Negative zone proportion |
| get_stamina_min() | -stamina_max × ratio | Proportional |
| skew_deg | -80.0..80.0 | Prevents extreme shear (clamped in `_set_visual_pattern`) |
| scale | >= 0.05 | Prevents degenerate scale (replaced with `Vector2.ONE` if < 0.05) |

### 19.1 Refactor Constraints

| Parameter | Constraint | Rationale |
| --- | --- | --- |
| RefCounted helpers | static only | Must remain stateless pure functions |
| Helpers in scene tree | no | Exposed via global `class_name` |
| Helper-to-helper calls | no | Prevents circular dependencies |
| AttackController | remains orchestrator | Helpers do not replace the controller |

---

## 20. Quick Reference

### 20.1 Rates

| Percentage | Rate |
| --- | --- |
| 25% | 0.50 |
| 50% | 1.00 |
| 100% | 2.00 |

### 20.2 M1 Damage (base 30)

| Build | Damage |
| --- | --- |
| Power | 45.0 |
| Balanced | 30.0 |
| Speed | 22.5 |

### 20.3 M1 Clash (base 30)

| Build | Clash |
| --- | --- |
| Power | 22.5 |
| Balanced | 30.0 |
| Speed | 45.0 |

### 20.4 M1 Recovery (base 1.0)

| Build | Recovery |
| --- | --- |
| Power | 0.50s |
| Balanced | 1.00s |
| Speed | 2.00s |

### 20.5 M1 Attack Speed (base 1.0)

| Build | Attack Speed |
| --- | --- |
| Power | 0.50× |
| Balanced | 1.00× |
| Speed | 2.00× |

### 20.6 M2 Tap (Balanced)

| Metric | Value |
| --- | --- |
| Damage | 45.00 |
| Clash | 60.00 |
| Attack Speed | 0.560 |
| Recovery | 1.200s |

### 20.7 Charged M2 (Balanced, 100% Charge)

| Metric | Value |
| --- | --- |
| Damage | 112.50 |
| Clash | 150.00 |
| Charge Time | 3.0s |

### 20.8 M1 Direct Hit (V4)

| Scenario | Damage |
| --- | --- |
| No Clash, hit #1 | Full Damage × 1.000 |
| No Clash, hit #2 | Full Damage × 0.900 |
| No Clash, hit #3 | Full Damage × 0.810 |
| Clash Win | Full Damage × (remaining clash / initial clash) |

### 20.9 Near-Clash Slowdown (default: 0.30 / 0.30 / 10° / 2.0)

| ratio | factor | angle/slide red | Result |
| --- | --- | --- | --- |
| 0.99 | 1.000 | 0.300 | Very slow |
| 0.95 | 0.921 | 0.276 | Very slow |
| 0.75 | 0.574 | 0.172 | Slow |
| 0.50 | 0.255 | 0.077 | Slightly slow |
| 0.25 | 0.064 | 0.019 | Near normal |
| 0.00 | 0.000 | 0.000 | Normal |

### 20.10 Refactored Helpers (extracted formulas)

| Formula | Helper | Function |
| --- | --- | --- |
| Clash resolution (win/loss/tie/ratio) | `ClashResolver.resolve()` | Extracted in Stage 1 |
| Angle Revert | `ClashResolver.get_revert_angle()` | Extracted in Stage 1 |
| M2 Clash Ratio | `ClashResolver.get_ratio()` | Extracted in Stage 1 |
| M1 Combo sequence selection | `ComboSelector.select()` | Extracted in Stage 2 |
| Swing + recovery Tween chain | `SwingTweenBuilder.chain_swing_and_recovery()` | Extracted in Stage 3 |
| Revert + recovery Tween chain | `SwingTweenBuilder.chain_revert_and_recovery()` | Extracted in Stage 3 |
| Self/faction/ground filter | `TargetFilter.is_self/friendly/ground()` | Extracted in Stage 4 |
| `perform_attack()` / `_start_m2()` internals | 12 private sub-functions | Extracted in Stage 5 |

All formulas above match the pre-refactor implementation. Refactoring did not change output values; only code structure was reorganized.

### 20.11 Stamina V1

| Zone | Min | M1 Consumption (test cost 20) |
| --- | --- | --- |
| 30% | -30 | 1x (-20), 2nd DENIED |
| 50% | -50 | 2x (-40), 3rd DENIED |
| 60% | -60 | 3x (-60), 4th DENIED |