# Development Workflow & Methodology

This project was developed using a **Multi-Disciplinary Iterative Pipeline**. To ensure high code quality, mathematical accuracy, and maintainable documentation, the development process was divided into four distinct phases.

## 1. System Design & Balancing (Conceptual Phase)
Before writing any code, mechanics were designed conceptually. This phase focused on:
- Defining player identities (Power, Balanced, Speed).
- Establishing core gameplay loops and combat pacing.
- Creating initial parameter guidelines for weapons and attack patterns.

## 2. Mathematical Verification & Logic Auditing (Validation Phase)
Combat systems require strict mathematical consistency. In this phase, formulas were audited before implementation:
- **Edge Case Analysis:** Ensuring no division-by-zero errors or negative damage outputs.
- **Curve Evaluation:** Verifying that stat scalings (e.g., Damage vs. Clash Force) provide the intended trade-offs.
- **State Machine Verification:** Checking state transitions (e.g., Windup -> Swing -> Recovery) for interrupt safety and clash consistency.

## 3. Implementation & Refactoring (Engineering Phase)
All systems were implemented in Godot 4 using GDScript, adhering to SOLID principles:
- **Test-Driven Iteration:** Mechanics were tested in isolated scenes (using `TargetDummy`) before integration.
- **Modular Refactoring:** Large scripts (e.g., `AttackController`) were continuously broken down. Pure logic was extracted into static helper classes (`ClashResolver`, `ComboSelector`) to keep the node-based controller lean and readable.
- **UI Architecture:** Separating backend logic (`PlayerStats`) from frontend presentation (`StatDistributionPanel`), ensuring the UI only reads data and sends commands without owning the state.

## 4. Documentation & Telemetry (Maintenance Phase)
- **Living Documentation:** All changes in architecture, math formulas, and edge cases were logged immediately.
- **Debug Telemetry:** Custom debug flags (`[VIS]`, `STAMINA CONSUME`, `NEAR-CLASH SLOWDOWN`) were implemented to monitor runtime behavior in the Godot console, allowing for rapid bug isolation.