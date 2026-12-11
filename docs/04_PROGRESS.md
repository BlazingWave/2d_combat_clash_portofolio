# Feature Status & Roadmap — Combat RPG 2.5D

**Status:** Development

---

## Completed Features

### Formulas (Core)
- [x] M1 Damage Formula (`CombatCalculator.gd`)
- [x] M1 Clash Force Formula (`CombatCalculator.gd`)
- [x] M1 Recovery Formula (`CombatCalculator.gd`)
- [x] M1 Attack Speed Formula (`CombatCalculator.gd`)
- [x] Slide Formula (`AttackController.gd`)
- [x] M1 Angle Revert Formula (`AttackController.gd`)
- [x] Momentum Formula (`CombatCalculator.gd`)
- [x] M2 Formula (`AttackController.gd`)
- [x] Charged M2 Formula (`AttackController.gd`)
- [x] Charge Multiplier Formula (`AttackController.gd`)
- [x] Multi-Clash Formula (`AttackController.gd`)
- [x] Splash Damage Formula (`AttackController.gd`)
- [x] Shockwave VFX Formula (`ShockwaveVfx.gd`, `ShockwaveVfxPool.gd`)
- [x] M1 Direct Hit Formula (`AttackController.gd`)
- [x] M1 Multi-Hit Falloff Formula (`AttackController.gd`)
- [x] Near-Clash Swing Slowdown Formula (M1 + M2) (`AttackController.gd`)

### Combat (Gameplay)
- [x] M1 (Left Click) — 4-pattern combo (`AttackController.gd`)
- [x] M2 (Right Click) — Tap (`AttackController.gd`)
- [x] Charged M2 (Hold Right Click) (`AttackController.gd`)
- [x] Clash System (M1 + M2) (`AttackController.gd`)
- [x] Two-Way Clash (Hitbox vs. Hitbox) (`AttackController.gd`)
- [x] Angle Revert (M1 + M2) (`AttackController.gd`)
- [x] Interrupt Safety (`AttackController.gd`)
- [x] `WeaponHolder` Slide (`AttackController.gd`)
- [x] M1 Combo (Guaranteed + Random) (`AttackController.gd`)
- [x] Multi-Clash & Direct Hit (M2) (`AttackController.gd`)
- [x] Ground Impact (M2) (`AttackController.gd`)
- [x] Direct Body Hit (M1, V4) (`AttackController.gd`)
- [x] Deferred Damage After Clash (V4) (`AttackController.gd`)
- [x] AI Dummy (`request_attack`) (`TargetDummy.gd`, `AttackController.gd`)
- [x] Near-Clash Swing Slowdown (Experimental) (`AttackController.gd`)
- [x] M2 vs. Idle Enemy Clash Fix (Direct Hit) (`AttackController.gd`)

### Visual Effects (VFX)
- [x] Clash VFX (Flash) (`clash_vfx.gd`, `clash_vfx_pool.gd`)
- [x] Clash VFX Pooling (`clash_vfx_pool.gd`)
- [x] Ratio-Based VFX Color (`AttackController.gd`)
- [x] M2 Charge Indicator (% Label) (`M2ChargeIndicator.gd`)
- [x] M2 Shake (`WeaponPivot.position`) (`AttackController.gd`)
- [x] Shockwave A/B Visuals (Split Damage) (`ShockwaveVfx.gd`)
- [x] Shockwave Pooling (`ShockwaveVfxPool.gd`)
- [x] 2.5D Directional Card Flip (`turn_enabled = true`, `turn_duration = 0.2`, `flip_spacing_deg = 20.0`, 20° skip angle across `cos(80°)` to `cos(100°)` on `CharacterVisual` without scaling `PhysicsBody`)
- [x] Pseudo-3D Weapon Visuals (Skew + Scale) (`attack_controller.gd`, `swing_tween_builder.gd`)

### HUD
- [x] Health Bar HUD (`stat_bar.gd`)
- [x] Stamina Bar HUD (Functional, proportional negative zone layout and pulse) (`stat_bar.gd`)
- [x] Low-Health Pulse HUD (`stat_bar.gd`)

### Entities
- [x] `TargetDummy` (HP + Clash Force) (`TargetDummy.gd`)
- [x] `TargetDummy` (HP Reset) (`TargetDummy.gd`)
- [x] `PlayerHealth` (HP + `take_damage`) (`PlayerHealth.gd`)
- [x] Faction System (Anti-Friendly Fire) (`AttackController.gd`)
- [x] Clash Metadata Lookup (`AttackController.gd`)

### Debugging & Telemetry
- [x] Debug Timestamps (`AttackController.gd`, `TargetDummy.gd`)
- [x] Contact Point Debug (`AttackController.gd`)
- [x] Debug Flags (Stats, Hits, Time) (`AttackController.gd`)
- [x] Splash Lag Safety (`AttackController.gd`)
- [x] `CLASH CHECK` / `BODY HIT` / `PENDING HANGUS` Logs (`AttackController.gd`)
- [x] `NEAR-CLASH SLOWDOWN` Logs (M1 + M2) (`AttackController.gd`)
- [x] `[VIS]` Debug Print (Pseudo-3D State) (`AttackController.gd`)

### Data Structures
- [x] `WeaponData` (M1 + M2 + Splash fields) (`WeaponData.gd`)
- [x] `AttackPattern` (Slide fields) (`AttackPattern.gd`)
- [x] `StatDistribution` (`StatDistribution.gd`)

### Architecture Refactoring (Helper Extraction)
- [x] `ClashResolver` (pure, static helper) (`helper_dependency/clash_resolver.gd`)
- [x] `ComboSelector` (pure, static helper) (`helper_dependency/combo_selector.gd`)
- [x] `SwingTweenBuilder` (pure, static helper) (`helper_dependency/swing_tween_builder.gd`)
- [x] `TargetFilter` (pure, static helper) (`helper_dependency/target_filter.gd`)
- [x] `perform_attack` / `_start_m2` Extraction into private sub-functions (`AttackController.gd`)

### Stat Distribution V1 & V2
- [x] Stat Distribution V1 API (Anchor-Only, multipliers, product constraint, signals) (`PlayerStats.gd`, `StatDistribution.gd`)
- [x] Per-Entity Dummy `PlayerStats` (auto-resolve from owner) (`AttackController.gd`)
- [x] Legacy `StatModifierConfig` Cleanup (`PlayerStats.gd`, `CombatCalculator.gd`, `AttackController.gd`, `player.tscn`)
- [x] Stat Distribution V2 API & UI Panel (`PlayerStats.gd`, `StatDistributionPanel.gd`)
- [x] Stat HUD (Phase 1 Read-Only) (`stat_hud.gd`)
- [x] Warning Overlay (3s Cooldown) (`warning_overlay.gd`)

---

## Pending & Deferred Features

### Medium Priority (Polish)
- [ ] Particles (`CPUParticles2D`) — planned after shockwaves
- [ ] Precision Contact Point — deferred (VFX currently spawns at shape center; requires shape geometry math for exact contact points)
- [ ] 2.5D Perspective Visuals (Skew, Scale)
- [ ] Multi-Weapon Boss — boss entity with two or more weapons

### Low Priority (Extended Features)
- [ ] Knockback — depends on Momentum
- [ ] Tie Clash Resolution (Code Implementation) — currently results in `0` damage
- [ ] Defense / Endurance — conceptual
- [ ] Block / Dodge / Parry — conceptual
- [ ] Enemy AI State Machine — basic attack trigger (`request_attack`) is in place
- [ ] Ally AI (Shared Foundation) — player support AI
- [ ] Progression System — conceptual
- [ ] Dummy 4-Pattern Consecutive Cycle Loop — currently selects from 2 patterns at random per attack

---

## Roadmap

### Phase 1: Stamina System
- [x] Stamina drain on attack
- [x] Stamina regeneration
- [x] Player HUD integration
- [ ] Block/Dodge stamina cost

### Phase 2: Enemy AI
- [ ] State machine (Idle, Chase, Attack, Recover)
- [ ] Multiple dummies (AI group)
- [ ] Patrol / vision range

### Phase 3: 2.5D
- [x] 2.5D design (skew, scale)
- [x] `CharacterBody2D` testing
- [x] Flip implementation
- [x] Visual verification

### Phase 4: Multi-Weapon
- [ ] Multi-weapon design
- [ ] Boss implementation with 2+ weapons
- [ ] Multi-weapon clash testing

### Phase 5: Extended Features
- [ ] Particles
- [ ] Knockback
- [ ] Block/Dodge/Parry
- [ ] Progression
- [ ] Tie Clash design decision

### Phase 6: Further Refactoring (Optional)
- [x] `ClashResolver` (Stage 1)
- [x] `ComboSelector` (Stage 2)
- [x] `SwingTweenBuilder` (Stage 3)
- [x] `TargetFilter` (Stage 4)
- [x] `perform_attack` / `_start_m2` Extraction (Stage 5)
- [ ] Additional modular cleanup as needed to keep `AttackController.gd` lean

### Phase 7: Stat Distribution UI
- [x] Anchor radio buttons (`STR` / `RES` / `STA`)
- [x] Anchor value slider (`0.5–2.0×`)
- [x] Live effective stat display
- [x] Reset button
- [x] Automatic refresh via `distribution_changed` signal
- [x] Warning Overlay with 3s cooldown
- [x] UI Manager integration (`C` key toggle)