# Martian

An ARKit/RealityKit iOS app that teaches how a colour sensor works. A crashed robot
lands in your room, you scan a surface and place it, hunt down the parts that scattered
on impact, and then look through its broken colour sensor while it explains itself.

## Requirements

- Xcode with iOS 26.5 SDK
- A physical iPhone/iPad with ARKit support (the AR session will not run on a Mac or generic simulator)
- Landscape orientation — the app does not support portrait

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

## The mission

The app opens on a title screen, then runs one multi-phase mission:

1. **`story`** — the opening narrative, one page per tap.
2. **`calibration`** — scan a flat surface, tap to place the robot, then hear it out.
   Tapping the robot at any point shows the world through its colour-blind sensor,
   drained to black and white behind a visor.
3. **`assembly`** — set the workbench down beside it, then hunt the scattered parts and
   line each one up with its outline to collect it.
4. **`howItWorks`** — aim at a colour, lock it, and step through the five-step explanation
   of how a Bayer filter turns light into an RGB reading.
5. **`endStory`** — the closing beat, still scaffolding.

## Architecture

Martian follows RealityKit's ECS model: entities carry components describing them, and
all per-frame behaviour lives in `System`s rather than in the view model.

- **`Root/ContentView`** — the app-level router between the title screen and the mission,
  and the one place the window is measured for the layout scale.
- **`Features/Mission/View`** — `MissionView` hosts the AR stage and the HUD; one file per
  phase under `Phases/`. The AR stage is mounted for the AR phases as a group, so the
  session and the placed robot survive their transitions.
- **`ARViewContainer`** — `UIViewRepresentable` wrapping `ARView`; hands the view to
  `MissionViewModel` and never pushes SwiftUI state back into it.
- **`Shared/ECS`** — the components and systems that own all per-frame AR behaviour
  (raycasting the reticle, hunting and capturing parts, sampling colour, driving the
  explainer's steps). `ARSceneReadings` is the `@Observable` bridge from the scene to
  SwiftUI.
- **`Features/Mission/ViewModel/MissionViewModel`** — the mission's state machine. It holds
  the phases, exposes what the overlays render, and delegates every AR operation to the
  controllers it owns; it runs nothing per frame.
- **`Features/Mission/Scene`** — `ARSessionController` (the `ARSession`),
  `MissionSceneController` (the scene and its entities) and `ColorSensorSceneController`
  (the How It Works explainer).
- **`Factory/`** — `EntityFactory` and the concrete `Entity` builders, which build geometry
  only; appearance and animation belong to the systems.
- **`Shared/DesignSystem`** — design tokens, the `Palette`/`Typography` vocabulary, the
  shared components (`CapsuleActionButton`, `PillButton`, `DialogueBox`), and `Viewport`,
  which publishes the single layout scale every view sizes itself against.
- **`Features/Toolbox`** — the on-screen inventory, filled as parts are collected.

3D content lives in one local Swift package, `Martian/MartianContent`, holding a single
Reality Composer Pro project.

`CLAUDE.md` carries the detailed conventions and the reasoning behind them; read it before
changing the AR layer.

## Project Info

- Bundle ID: `com.shemjosh.Martian`
- Deployment target: iOS 26.5
