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

Martian opens on a title screen, then runs a multi-phase *mission*: `story` → `calibration` (place the robot) → `assembly` → `howItWorks` → `endStory`. Only `calibration` is built out today; the rest render `PhasePlaceholder` scaffolding. It follows RealityKit's own ECS model: entities carry components that describe them, and all per-frame behavior lives in `System`s rather than in the view model. Structure:

00. **`Root/ContentView`** is the app-level router and nothing else: a plain `@State private var hasStarted` picks between `TitleScreen` (`Features/Title`) and `MissionView`. The state is **not** persisted — the title screen shows on every launch, which is what a Play button implies; don't "fix" this into `@AppStorage`. The title is also deliberately not a `MissionPhase`: the mission is replayable and `resetCalibration()` re-enters it, whereas the title sits in front of the whole thing.
0. **`MissionView`** (`Features/Mission/View`) is the host view. `Root/ContentView` presents it. It owns the `MissionViewModel`, the AR stage, the HUD chrome (`BackpackButton` + `RecalibrateButton`), `.statusBarHidden()` and the screen's animations. Phase-specific UI is *only* what it switches on — one file per phase in `Features/Mission/View/Phases`, each taking an `onContinue` closure wired to `advanceMissionPhase` (except `CalibrationOverlay`, whose phase ends when the robot lands, and `EndStoryScreen`, which is terminal). The naming encodes the split: the AR phases contribute an `*Overlay` drawn over the camera, the narrative bookends are full `*Screen`s with their own background.

   **The AR stage is mounted for `missionPhase.usesAR` only**, i.e. the contiguous `calibration → assembly → howItWorks` group. Because that condition holds across all three and `ARViewContainer` keeps its place in the tree, `makeUIView` runs once — the `ARSession`, its scene and the placed robot survive those transitions, which is the property this whole structure exists to protect. A phase must never own its own `ARViewContainer`. Mounting it lazily also means the camera permission prompt fires when the story ends and scanning begins, not at launch; `ARViewContainer.dismantleUIView` pauses the session when the group is left. The HUD chrome is gated the same way — it has nothing to act on during the narrative.
1. **`ARViewContainer`** (`Shared/Container`) is a `UIViewRepresentable` wrapping `ARView`. It owns no AR logic itself — it hands the `ARView` to `MissionViewModel.configureSession(for:)` on creation, wires a tap gesture and `ARCoachingOverlayView` to the view model, and never pushes SwiftUI state back into the `ARView` (`updateUIView` is intentionally empty) to avoid feedback loops. State flows one-way: `ARSession` → components/systems → `MissionViewModel` → SwiftUI.
2. **`Shared/ECS`** is the ECS layer and holds all per-frame AR behavior:
   - **Components** (`Shared/ECS/Components`): `ARPlacementSessionComponent` sits on a single world-origin anchor and carries the session-wide inputs systems need (a weak `ARView` for raycasting, `isCoachingActive`, `isPlacementEnabled`, and the shared `PlacementState`); `ReticleComponent` tags the placement marker and holds its current/last-painted validity; `RobotComponent` tags a placed robot so it can be found by `EntityQuery` instead of by stored anchor references.
   - **Systems** (`Shared/ECS/Systems`): `ReticleRaycastSystem` raycasts from the screen center each frame, parks the reticle on the hit (horizontal = placeable, vertical = tracked but rejected, miss = hidden), and publishes a `ReticleReading`; `ReticleAppearanceSystem` runs `.after` it and repaints the marker only when validity actually changed, keeping raycast logic free of any knowledge of how the marker looks. All visual state belongs to the system, not the factory — the marker's colors live in `ReticleAppearanceSystem`.
   - **`PlacementState`** (`Shared/ECS/PlacementState.swift`) is the `@Observable` bridge systems write to and SwiftUI reads — the scene stays the source of truth, this is just its projection.
   - **`ARECSRegistry.registerAll()`** registers every component and system and must run before any scene exists; `MartianApp.init` calls it.
3. **`MissionViewModel`** (`Features/Mission/ViewModel`, `@Observable`) owns the `ARSession` (as `ARSessionDelegate`) for the whole mission, builds the scene the systems operate on, tracks plane detection, and places the robot on tap. It runs nothing per frame. It holds two different kinds of phase, and the difference matters:
   - `missionPhase` (`MissionPhase` in `Models/MissionModel.swift`) is the top-level flow and is **stored**, because narrative phases advance on user action, not on scene state. Advance it only through `advanceMissionPhase()`, which also calls `syncPlacementEnabled()` — `MissionPhase.allowsPlacement` is true for `calibration` alone, so the reticle and tap-to-place stay off during the story/assembly/explainer phases. The one self-advance is `placeRobotAtReticle()`: the robot landing ends calibration. `resetCalibration()` returns to `.calibration`, never to `.story`.
   - `phase` (`CalibrationPhase` in `Models/CalibrationModel.swift`) is sub-state *within* calibration and stays **derived**, so it can't drift from the scene: `initializing` → `searchingForSurface` → `aiming` → `placed`. Tunable constants (plane thresholds, reticle geometry, robot target height) live in `CalibrationConfig` alongside it.
4. **`EntityFactory`** (`Factory/EntityFactory.swift`) is a protocol abstracting creation of RealityKit entities (robot, reticle) so the view model isn't coupled to concrete geometry/asset code. Entities come back already tagged with the component their systems query for, so the app layer never has to know which systems exist. It also owns `startIdleAnimation(on:)`, called after the robot is in the scene — the view model never names a concrete entity type. `PlaceholderEntityFactory` is the current (and only) implementation, injected via `MissionViewModel.init`.
5. **`Factory/Entity`** contains the actual `Entity` builders, and they build **geometry only** — no per-state appearance: `RobotEntity` loads `Robot.usdz` from `Resources/3D Object` (falling back to a placeholder box on load failure), normalizes its scale/pivot to `CalibrationConfig.robotTargetHeight`, and attaches `RobotComponent`; `ReticleEntity` procedurally builds a ring/dash/dot placement marker with untinted materials and attaches `ReticleComponent` with `appliedPlacementAllowed: nil`, so `ReticleAppearanceSystem` paints it on its first pass. Child meshes are named from `ReticleComponent.Part`, which is the only thing the factory and the system share — neither layer imports the other.

When adding AR behavior, prefer a new component + system over new state and per-frame work in the view model.
6. **`Shared/DesignSystem`** (`DesignTokens`, `ViewModifier.swift`) is a shared design-token system (spacing, color, typography, motion) and glass-morphism view modifiers (`glassStatusBorder`, `glassCapsuleBackground`, `glassCircleBackground`, `badgeStyle`, etc.) used across `MissionView`, the phase overlays and `BackpackButton`. Prefer these tokens/modifiers over hardcoded SwiftUI styling when touching UI.
7. **`Features/Backpack/BackpackButton`** is a screen-space (not AR-world-space) button showing a collected-component count and opening an inventory sheet; it's currently fed a static count from `MissionViewModel.collectedComponentCount`, which nothing yet increments.

Four of the five phases are unbuilt: `StoryScreen`, `AssemblyOverlay`, `HowItWorksOverlay` and `EndStoryScreen` all render `PhasePlaceholder`, which draws a title and a tap-to-continue target wired to the phase's `onContinue`. That scaffolding exists purely so the mission is walkable on device — delete each usage as the real phase lands, and delete `PhasePlaceholder.swift` when nothing references it. `MissionViewModel.isAssemblyOverlayBoxPlaced` / `collectedComponentCount` are tracked but nothing increments them. Fill these in under `Features/Mission/View/Phases` plus components/systems in `Shared/ECS` — not as separate screens with their own AR views.

## Testing on device

ARKit does not run on the simulator, so the AR phases require a real iPhone/iPad. One `#if DEBUG` launch argument (Xcode scheme → Run → Arguments) exists so you don't have to tap through the narrative every deploy:

- `-startPhase calibration` — `MissionPhase.debugOverride` seeds `MissionViewModel.init(startingPhase:)`, landing you straight in the phase you name (any `MissionPhase` case name, case-insensitive). Release builds always start at `story`.

It skips mission phases only, so you still tap Play on the title screen first. That's intentional — the title screen is not worth a debug bypass.
