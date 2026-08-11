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

Martian is a single-screen ARKit/RealityKit app (`CalibrationView`) that guides a user through scanning a surface and placing a 3D robot on it. Flow:

1. **`ARViewContainer`** (`Shared/Container`) is a `UIViewRepresentable` wrapping `ARView`. It owns no AR logic itself — it hands the `ARView` to `CalibrationViewModel.configureSession(for:)` on creation, wires a tap gesture and `ARCoachingOverlayView` to the view model, and never pushes SwiftUI state back into the `ARView` (`updateUIView` is intentionally empty) to avoid feedback loops. State flows one-way: `ARSession` → `CalibrationViewModel` → SwiftUI.
2. **`CalibrationViewModel`** (`Features/Calibration/ViewModel`, `@Observable`) is the center of the app: it runs the `ARSession` (as `ARSessionDelegate`), tracks plane detection, drives a reticle via a continuous raycast against the screen center each frame, and places the robot entity on tap once the reticle is on a valid horizontal surface. `CalibrationPhase` (`Models/CalibrationModel.swift`) models the screen's state machine: `initializing` → `searchingForSurface` → `aiming` → `placed`. Tunable constants (plane thresholds, reticle geometry, robot target height) live in `CalibrationConfig` in the same file.
3. **`EntityFactory`** (`Factory/EntityFactory.swift`) is a protocol abstracting creation of RealityKit entities (robot, reticle) so the view model isn't coupled to concrete geometry/asset code. `PlaceholderEntityFactory` is the current (and only) implementation, injected via `CalibrationViewModel.init`.
4. **`Shared/Entity`** contains the actual `Entity` builders: `RobotEntity` loads `Robot.usdz` from `Resources/3D Object` (falling back to a placeholder box on load failure) and normalizes its scale/pivot to `CalibrationConfig.robotTargetHeight`; `ReticleEntity` procedurally builds a ring/dash/dot placement marker and recolors it (white = placeable, red = not) based on raycast surface alignment; `AssemblyOverlayBoxEntity` is a placeholder for a not-yet-wired future step (see commented-out `makeAssemblyOverlayBox` in `EntityFactory`/`PlaceholderEntityFactory`/`CalibrationViewModel`).
5. **`Shared/DesignSystem`** (`DesignTokens`, `ViewModifier.swift`) is a shared design-token system (spacing, color, typography, motion) and glass-morphism view modifiers (`glassStatusBorder`, `glassCapsuleBackground`, `glassCircleBackground`, `badgeStyle`, etc.) used across `CalibrationView` and `BackpackHUDView`. Prefer these tokens/modifiers over hardcoded SwiftUI styling when touching UI.
6. **`Features/Backpack/BackpackHUDView`** is a screen-space (not AR-world-space) HUD button showing a collected-component count and opening an inventory sheet; it's currently fed a static count from `CalibrationViewModel.collectedComponentCount`, which nothing yet increments.

`Features/Parts` exists as an empty directory (a prior `PartDetail.swift` view was removed) — expect it to be repopulated as the "collect parts" flow is built out.
