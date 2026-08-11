# Martian

A single-screen ARKit/RealityKit iOS app that guides a user through scanning a surface and placing a 3D robot on it.

## Requirements

- Xcode with iOS 26.5 SDK
- A physical iPhone/iPad with ARKit support (the AR session will not run on a Mac or generic simulator)
- Swift 5.0

## Getting Started

Open the project in Xcode:

```bash
open Martian.xcodeproj
```

Build from the command line:

```bash
xcodebuild -project Martian.xcodeproj -scheme Martian -destination 'generic/platform=iOS Simulator' build
```

There is no test target in this project.

## Architecture

Martian follows RealityKit's ECS model: entities carry components describing them, and all per-frame behavior lives in `System`s rather than in the view model.

- **`ARViewContainer`** — `UIViewRepresentable` wrapping `ARView`; hands the view to `CalibrationViewModel` and never pushes SwiftUI state back into it.
- **`Shared/ECS`** — components (`ARPlacementSessionComponent`, `ReticleComponent`, `RobotComponent`) and systems (`ReticleRaycastSystem`, `ReticleAppearanceSystem`) that own all per-frame AR behavior. `PlacementState` is the `@Observable` bridge between the scene and SwiftUI.
- **`CalibrationViewModel`** — owns the `ARSession`, builds the scene, and derives `CalibrationPhase` (`initializing` → `searchingForSurface` → `aiming` → `placed`) from scene state rather than storing it.
- **`EntityFactory` / `Shared/Entity`** — creates the robot and reticle entities (`RobotEntity`, `ReticleEntity`), pre-tagged with the components their systems query for.
- **`Shared/DesignSystem`** — shared design tokens and glass-morphism view modifiers used across the app's UI.
- **`Features/Backpack`** — screen-space HUD showing a collected-component count.

## Project Info

- Bundle ID: `com.shemjosh.Martian`
- Deployment target: iOS 26.5
