# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Response style
- Be concise in all responses.

## Commands

Build (requires a real iPhone/iPad simulator with ARKit support; the AR session will not run on a Mac/generic simulator):

```
xcodebuild -project Martian.xcodeproj -scheme Martian -destination 'generic/platform=iOS Simulator' build
```

There is no test target in this project — do not invent `xcodebuild test` invocations.

Open in Xcode: `open Martian.xcodeproj`. Product bundle ID is `com.shemjosh.Martian`, deployment target iOS 26.5, Swift 5.0.

## Architecture

Martian is a single-screen ARKit/RealityKit app (`CalibrationView`) that guides a user through scanning a surface and placing a 3D robot on it. It follows RealityKit's own ECS model: entities carry components that describe them, and all per-frame behavior lives in `System`s rather than in the view model. Flow:

1. **`ARViewContainer`** (`Shared/Container`) is a `UIViewRepresentable` wrapping `ARView`. It owns no AR logic itself — it hands the `ARView` to `CalibrationViewModel.configureSession(for:)` on creation, wires a tap gesture and `ARCoachingOverlayView` to the view model, and never pushes SwiftUI state back into the `ARView` (`updateUIView` is intentionally empty) to avoid feedback loops. State flows one-way: `ARSession` → components/systems → `CalibrationViewModel` → SwiftUI.
2. **`Shared/ECS`** is the ECS layer and holds all per-frame AR behavior:
   - **Components** (`Shared/ECS/Components`): `ARPlacementSessionComponent` sits on a single world-origin anchor and carries the session-wide inputs systems need (a weak `ARView` for raycasting, `isCoachingActive`, `isPlacementEnabled`, and the shared `PlacementState`); `ReticleComponent` tags the placement marker and holds its current/last-painted validity; `RobotComponent` tags a placed robot so it can be found by `EntityQuery` instead of by stored anchor references.
   - **Systems** (`Shared/ECS/Systems`): `ReticleRaycastSystem` raycasts from the screen center each frame, parks the reticle on the hit (horizontal = placeable, vertical = tracked but rejected, miss = hidden), and publishes a `ReticleReading`; `ReticleAppearanceSystem` runs `.after` it and repaints the marker only when validity actually changed, keeping raycast logic free of any knowledge of how the marker looks.
   - **`PlacementState`** (`Shared/ECS/PlacementState.swift`) is the `@Observable` bridge systems write to and SwiftUI reads — the scene stays the source of truth, this is just its projection.
   - **`ARECSRegistry.registerAll()`** registers every component and system and must run before any scene exists; `MartianApp.init` calls it.
3. **`CalibrationViewModel`** (`Features/Calibration/ViewModel`, `@Observable`) owns the `ARSession` (as `ARSessionDelegate`), builds the scene the systems operate on, tracks plane detection, and places the robot on tap. It runs nothing per frame. `phase` is *derived*, not stored, so it can't drift from the scene. `CalibrationPhase` (`Models/CalibrationModel.swift`) models the screen's state machine: `initializing` → `searchingForSurface` → `aiming` → `placed`. Tunable constants (plane thresholds, reticle geometry, robot target height) live in `CalibrationConfig` in the same file.
4. **`EntityFactory`** (`Factory/EntityFactory.swift`) is a protocol abstracting creation of RealityKit entities (robot, reticle) so the view model isn't coupled to concrete geometry/asset code. Entities come back already tagged with the component their systems query for, so the app layer never has to know which systems exist. `PlaceholderEntityFactory` is the current (and only) implementation, injected via `CalibrationViewModel.init`.
5. **`Shared/Entity`** contains the actual `Entity` builders: `RobotEntity` loads `Robot.usdz` from `Resources/3D Object` (falling back to a placeholder box on load failure), normalizes its scale/pivot to `CalibrationConfig.robotTargetHeight`, and attaches `RobotComponent`; `ReticleEntity` procedurally builds a ring/dash/dot placement marker, attaches `ReticleComponent`, and exposes `updateAppearance(of:isPlacementAllowed:)` for `ReticleAppearanceSystem` to call; `AssemblyOverlayBoxEntity` is a placeholder for a not-yet-wired future step (see commented-out `makeAssemblyOverlayBox` in `EntityFactory`/`PlaceholderEntityFactory`/`CalibrationViewModel`).

When adding AR behavior, prefer a new component + system over new state and per-frame work in the view model.
6. **`Shared/DesignSystem`** (`DesignTokens`, `ViewModifier.swift`) is a shared design-token system (spacing, color, typography, motion) and glass-morphism view modifiers (`glassStatusBorder`, `glassCapsuleBackground`, `glassCircleBackground`, `badgeStyle`, etc.) used across `CalibrationView` and `BackpackHUDView`. Prefer these tokens/modifiers over hardcoded SwiftUI styling when touching UI.
7. **`Features/Backpack/BackpackHUDView`** is a screen-space (not AR-world-space) HUD button showing a collected-component count and opening an inventory sheet; it's currently fed a static count from `CalibrationViewModel.collectedComponentCount`, which nothing yet increments.

`Features/Parts` exists as an empty directory (a prior `PartDetail.swift` view was removed) — expect it to be repopulated as the "collect parts" flow is built out.
