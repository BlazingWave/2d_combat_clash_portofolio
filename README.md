# Combat RPG 2.5D

![Godot Engine](https://img.shields.io/badge/Godot-4.7.1-blue?style=for-the-badge&logo=godot-engine)
![Language](https://img.shields.io/badge/Language-GDScript-green?style=for-the-badge)
![Status](https://img.shields.io/badge/Status-Prototype-orange?style=for-the-badge)

A 2.5D Combat RPG prototype built in Godot 4. This project focuses on a deep, math-driven combat system featuring dynamic clashes, stat distributions, and pseudo-3D visual feedback.

## 🎮 Gameplay & UI Demo

*Click the image below to watch the combat and UI demonstration.*

[![Combat RPG 2.5D Demo](https://img.youtube.com/vi/6_4mx1Y3qyw/maxresdefault.jpg)](https://youtu.be/6_4mx1Y3qyw)

### 📸 Screenshots

![Combat UI Screenshot](assets/screenshots/test_image.png)

## ✨ Key Features

- **Dynamic Stat Distribution (V2):** A fully interactive UI panel allowing real-time allocation of STR, RES, and STA. Features an "Anchor-Only" mode, a "Free Mode" that bypasses constraints, and live effective stat calculations.
- **Advanced Clash System:** A two-way weapon collision system where hitboxes clash. Includes Multi-Clash, Near-Clash Swing Slowdown (dramatic visual deceleration on narrow wins), and Clash Force deductions.
- **Complex Combat Mechanics:** M1 combo attacks (4 patterns), M2 secondary attacks, and Charged M2 with risk-reward scaling.
- **Splash Damage & Shockwave VFX:** Area-of-effect damage upon weapon impacts or ground impacts, complete with a pooling system for ring shockwaves.
- **Pseudo-3D Visuals:** 
  - *Directional Card Flip:* A 2.5D character rotation effect using scale manipulation.
  - *Weapon Skew & Foreshortening:* Applying dynamic skew and scale to weapons during swings to simulate depth (Z-axis movement).
- **Stamina V1 System:** Stamina consumption, regeneration, and penalties applied to damage and speed when exhausted.

## 🛠️ Technical Highlights

- **Data-Driven Design:** Heavily utilizes Godot `Resource` files (`WeaponData`, `AttackPattern`, `StatDistribution`) for easy tuning and balancing without touching code.
- **Modular Architecture:** Separates pure logic (Core) from node-based gameplay. Utilizes 5 pure static helpers (`ClashResolver`, `ComboSelector`, `SwingTweenBuilder`, `TargetFilter`) to keep the `AttackController` lean.
- **Layered Stat Calculation:** Robust handling of base stats, distribution multipliers, buff multipliers (dormant), and stamina penalties.
- **Performance:** Implements object pooling for VFX, lag safety mechanisms, and optimized physics queries.

## 📂 Project Structure

The project is organized into distinct layers:
- `docs/`: Comprehensive technical documentation, math formulas, and architecture notes.
- `Scripts/CORE/`: Pure math and data resources.
- `Scripts/GAMEPLAY/`: Node-based scripts (Combat, UI, Entities).
- `SCENE/`: Godot `.tscn` files for UI, VFX, and gameplay.

## 🚀 How to Run

1. Clone this repository.
2. Open the project using **Godot Engine v4.7.1** (Compatibility Renderer recommended).
3. Press `F5` to run the main scene.
4. Press `C` or `Esc` to toggle the Stat Distribution Panel.

## 📖 Documentation

Detailed documentation is available in the [`docs/`](./docs) folder:
- [System Architecture](./docs/07_ARCHITECTURE.md)
- [Combat Formulas](./docs/03_FORMULAS.md)
- [Technical Notes](./docs/02_TECHNICAL_NOTES.md)
- [Feature Status](./docs/04_PROGRESS.md)

---
*Developed by Maharda Hadizsaka*