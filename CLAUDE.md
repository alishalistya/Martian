# CLAUDE.md

Guidance for Claude Code (claude.ai/code) working in this repository.

## Response style
- Be concise in all responses.

## Comment style
- One short line saying what a function or type is for. No multi-paragraph headers, no prose rationale blocks in code.

## Commands

Build (ARKit needs a real device; the AR session will not run on a Mac/generic simulator):

```
xcodebuild -project Martian.xcodeproj -scheme Martian -destination 'generic/platform=iOS Simulator' build
```

There is no test target — do not invent `xcodebuild test` invocations.

## Architecture

Martian opens on a title screen, then runs a multi-phase *mission*: `story` → `calibration` (place the robot) → `assembly` → `howItWorks` → `endStory`. Every phase is built out.

It follows RealityKit's ECS model: entities carry components, and **all per-frame behavior lives in `System`s, never in the view model**. State flows one way: `ARSession` → components/systems → `ARSceneReadings` → `MissionViewModel` → SwiftUI. When adding AR behavior, prefer a new component + system over new view-model state.

### Layers

- **`Root/ContentView`** — app-level router only: a `@State hasStarted` picks `TitleScreen` or `MissionView`. Deliberately not persisted (a Play button implies a title screen every launch) and deliberately not a `MissionPhase` (the mission is replayable; `resetCalibration()` re-enters it). It also measures the window once with `.measureViewport()`.
- **`MissionView`** (`Features/Mission/View`) — host view. Owns the `MissionViewModel`, the AR stage, the HUD chrome (`ToolboxBar`, `AssembleHereBadge` and the "Let's see how it works!" button, nothing else — there is no recalibrate button, so `resetCalibration()` is reachable only from `ARSessionController.onInterruptionEnded`), and the screen's animations. The two scene-tracked pieces are drawn here rather than in `AssemblyOverlay` because both are positioned from `BoardHintReading`, and they are drawn differently for the same reason: the badge is artwork and goes full-bleed, while the button is something to tap, so it is positioned inside a safe-area-respecting `GeometryReader` that takes the layer's own origin off the window-space point and clamps the result clear of the edges. Phase UI is one file per phase in `View/Phases`, each taking an `onContinue` wired to `advanceMissionPhase`. `RobotVisionOverlay` outranks the phase switch: while `isRobotVisionActive` it replaces `phaseContent` entirely and hides the toolbox.
- **`ARViewContainer`** (`Shared/Container`) — `UIViewRepresentable` around `ARView`. Owns no AR logic: hands the view to `MissionViewModel.startAR(in:)`, forwards taps to `handleWorldTap(at:)` without dispatching on them, and keeps `updateUIView` empty.
- **`Shared/ECS`** — components, systems, `ARSceneReadings`, `SceneQuery`. See the reference below.
- **`MissionViewModel`** (`Features/Mission/ViewModel`, `@Observable`) — the state machine and nothing more. Runs nothing per frame, touches no entity, delegates every AR operation to its three controllers.
- **`Features/Mission/Scene`** — the three `@MainActor` controllers plus `PartOutlineLibrary`.
- **`EntityFactory`** (`Factory/EntityFactory.swift`) — protocol abstracting entity creation so the scene controller isn't coupled to geometry/asset code. Entities come back already tagged with their component, so the app layer never names a system. `MartianEntityFactory` is the only implementation, injected via `MissionViewModel.init`.
- **`Factory/Entity`** — the actual builders. **Geometry only, no per-state appearance.**
- **`Shared/DesignSystem`** — tokens, modifiers, `Viewport`.

### Naming convention
AR phases contribute an `*Overlay` drawn over the camera; the narrative bookends are full `*Screen`s with their own background.

### The AR stage mounts once

`ARViewContainer` is mounted for `missionPhase.usesAR` only — the contiguous `calibration → assembly → howItWorks` group. Because the condition holds across all three and the view keeps its place in the tree, `makeUIView` runs once, so the `ARSession`, its scene and the placed robot survive those transitions. **This is the property the whole structure exists to protect: a phase must never own its own `ARViewContainer`.** Mounting lazily also defers the camera permission prompt to the end of the story rather than launch; `dismantleUIView` pauses the session when the group is left. HUD chrome is gated the same way.

## State conventions

The rule: user-driven sub-state is **stored**, scene-driven sub-state is **derived**. Advance stored state only through its intent-named method.

| State | Kind | Advanced by |
| --- | --- | --- |
| `missionPhase` (`Models/MissionModel.swift`) | stored | `advanceMissionPhase()` — also gates the scene; `allowsPlacement` is true for `calibration` alone |
| `storyPage` | stored | `advanceStory()`, calls `advanceMissionPhase()` off the last page |
| `calibrationPhase` (`Models/CalibrationModel.swift`) | **derived** | scene: `initializing` → `searchingForSurface` → `aiming` → `placed` |
| `greetingPage` | stored | `advanceGreeting()`, same shape as `advanceStory()` |
| `isRobotVisionActive` | stored | `enterRobotVision()` / `exitRobotVision()` |
| `assemblyStage` (`Models/AssemblyModel.swift`) | stored | `beginRepair`, `beginPartHunt`, `selectPart`, `collectActivePart`, `cancelCapture` |
| `assembledParts` | stored | `attemptAssemble(_:at:)` |
| `pendingAsides` (`AssemblyAside`) | stored | `attemptAssemble(_:at:)` queues them / `dismissAside()` takes the front one off |
| `isInspectingSensor` | **derived** | `assembledParts` + `pendingAsides`; acted on by `syncSensorInspection()` |
| `howItWorksStage` (`Models/HowItWorksModel.swift`) | stored | `lockSurface`, `enterExplain`, `resetHowItWorks` |
| `lockedRGB` | stored | the lock tap — freezing the sample *is* the point of the phase |
| `partGaze`, `partCapture`, `boardHint`, `liveRGB` | **derived** | `ARSceneReadings` |

Each stage setter funnels into a private `set…Stage(_:from:)` that refuses transitions not starting from the expected stage, and is the single point where the stage gates its system (`PartHuntComponent`, `isColorAimingEnabled`).

Two subtleties:

- **Calibration ends by leaving the robot's vision, not by placing the robot.** `placeRobot()` sets `isRobotPlaced`, freezes plane tracking and calls `setPlacementEnabled(false)` so the reticle leaves the scene and a second tap cannot re-place. The robot then introduces itself over `GreetingScript`'s pages; the last card has no Next button by design — its copy asks the user to tap the robot. `exitRobotVision()` calls `advanceGreeting()`, which no-ops outside calibration. **That line is a placeholder for a flow the user has not specified — it exists so the mission stays walkable, and is meant to be moved, not built on.**
- **The robot is tappable in every AR phase but How It Works**, from the moment it lands. The explainer is the exception: a tap there is the colour lock and nothing else, so `handleWorldTap(at:)` skips the robot check while `missionPhase == .howItWorks`. While the visor is up, `handleWorldTap(at:)` returns immediately and the Back button is the only way out.

Narrative copy lives one script per file and is edited there alone: `StoryScript`, `GreetingScript`, `AssemblyScript`, `ExplainStepLibrary`. Tunable constants live one concern per file in `Models/Config` (`RobotConfig`, `RobotVisionConfig`, `ReticleConfig`, `BoardConfig`, `PartConfig`, `ColorSensorConfig`), with `CalibrationConfig` beside `CalibrationPhase`. Put a new constant in the file that names its subject rather than growing a catch-all.

## ECS reference

`ARECSRegistry.registerAll()` registers everything and must run before any scene exists; `MartianApp.init` calls it.

**Components** (`Shared/ECS/Components`) — the session-wide ones all sit on the single world-origin anchor:

- `ARPlacementSessionComponent` — weak `ARView`, `isCoachingActive`, `isPlacementEnabled`, shared `ARSceneReadings`.
- `PartHuntComponent` — weak `ARView`, readings, `isEnabled` (true only for `searchingForParts`).
- `PartCaptureComponent` — weak `ARView`, readings, weak target part, dwell `progress`.
- `BoardHintComponent` — weak `ARView`, readings, the board's assembly anchor as weak `target`, `isEnabled`.

Entity-tagging components: `ReticleComponent` (current/last-painted validity), `RobotComponent` (carries `viewerRightAxis` captured on landing), `BoardComponent`, `PartComponent` (`PartKind`, `baseHeight`, highlight state, bob phase), `AssembledPartComponent`, `BayerFilterComponent` (`resting` transform), `TapPromptComponent` (`isEnabled`, plus the `lift`/`side` fractions placing the marker beside its entity), `ExplainStepComponent`, `ExplainStepVisibilityComponent`, `ZoomableComponent`, `RotatableComponent`.

**Systems** (`Shared/ECS/Systems`):

- `ReticleRaycastSystem` — raycasts from screen centre, parks the reticle (horizontal = placeable, vertical = tracked but rejected, miss = hidden), publishes `ReticleReading`.
- `ReticleAppearanceSystem` — `.after` it; repaints only when validity changed, so raycast logic knows nothing about how the marker looks.
- `PartHuntSystem` — publishes the nearest part (on screen first, then least turn) as `PartGazeReading` with a signed `yawDelta`; flags parts highlighted individually.
- `PartCaptureSystem` — projects the target's bounds onto the screen and publishes `PartCaptureReading`: distance, `fillRatio` against `PartConfig.captureFrameSize(in:)`, centre offset, and a dwell `progress` that fills on a match and drains faster on a break.
- `PartAppearanceSystem` — `.after` the hunt; owns the idle bob (around `PartComponent.baseHeight`, never absolute) and highlight scale.
- `BoardHintSystem` — projects the board's assembly anchor to screen space as `BoardHintReading`.
- `TapPromptSystem` — projects the spot beside the one enabled `TapPromptComponent` entity as `TapPromptReading`, so `TapPromptRipple` can pulse there; the scene keeps the position, the animation is the view's.
- `ColorSampleSystem` — reads the camera frame while `isColorAimingEnabled` and publishes `readings.colorSample`. Deliberately a system rather than an `ARSessionDelegate` callback, so sampling runs on the main actor at frame rate without anyone retaining an `ARFrame` (holding ARKit's buffers starves its pool).
- `ZoomSystem` / `RotationSystem` — push component state onto transforms, so gesture handlers only ever write components.
- `ExplainStepVisibilitySystem` — enables/disables every `ExplainStepVisibilityComponent` against the one `ExplainStepComponent`, so a step's props need no bookkeeping in the controller.

**All visual state belongs to the system, not the factory** — the marker's colours in `ReticleAppearanceSystem`, the part's bob and highlight in `PartAppearanceSystem`. The board is the exception and needs no system: it is placed once and never changes state; likewise the sensor assembled on it, since a part only ever appears once.

**`ARSceneReadings`** is the `@Observable` bridge systems write and SwiftUI reads — the scene stays the source of truth, this is its projection. It carries `reticle`, `partGaze`, `partCapture`, `boardHint`, `colorSample`.

**`SceneQuery.swift`** holds the shared lookups — `Scene.firstComponent(_:)`, `Scene.entities(with:)`, `Scene.removeEntities(with:includingAnchor:)`, `Entity.updateComponent(_:_:)`, `Entity.ancestor(with:)`, `Entity.descendant(with:matching:)`. Reach for these instead of writing another `EntityQuery` loop. The last walks children directly rather than querying the scene, because pieces of the assembled sensor start out **disabled** and a scene query skips disabled entities entirely.

## Scene controllers

- **`ARSessionController`** — owns the `ARSession` as its delegate: configuration, running, coaching state, usable-plane count (`CalibrationConfig.minimumPlaneExtent`). Delegate methods are `nonisolated` and hop to the main actor once. `isTrackingPlanes` freezes the count once the robot is down; `onInterruptionEnded` is how a recovered session asks for recalibration.
  - **The configuration is deliberately lean, because ARKit's own work is the app's largest CPU cost.** There is no `sceneReconstruction` — nothing consumes a mesh here (no `sceneUnderstanding` options, and every raycast is `.estimatedPlane`, which ARKit estimates for itself), so enabling it bought continuous depth fusion for nothing. Don't switch it back on without a feature that reads the mesh.
  - `setPlaneDetectionEnabled(_:)` is the other half of that: plane detection runs only where the reticle raycasts, and the configuration is held as a stored property so the gate can re-run it **without options** — tracking, the world map and every placed anchor survive, and only ARKit's own plane anchors go, which nothing in the mission holds. `MissionViewModel.syncPlaneDetection()` is the single switch point, open while the robot is not yet placed **or** How It Works is aiming. That second clause is load-bearing rather than cautious: `lockSurface()` reads `readings.reticle.surfaceTransform`, so the explainer genuinely needs the raycast to land, and it aims at walls where estimation is weakest. Assembly, the longest phase, carries neither cost.
  - The plane count is kept as a `Set<UUID>` updated from **the anchors each delegate call was handed**, not by re-walking `frame.anchors`. These callbacks are hot, and reading `session.currentFrame` in one retains an `ARFrame` per call — the same buffer-starving trap `currentPixelBuffer` warns about. Anchors are reduced to plain values before the main-actor hop, so none crosses actors.
- **`MissionSceneController`** — owns everything in the scene: the world anchor and its session-wide components, the shared readings, and the entities. `attach(to:…)`, the `set…Enabled` gates, `placeRobot()`/`placeBoard()`/`scatterParts(_:)`/`removePart(_:)`/`clear()`, `setCaptureTarget(_:)`, `assemblePart(_:)`/`showBayerFilter()`/`floatSensorCore()`/`settleSensorCore()`, and the `part(at:)`/`isRobot(at:)`/`isBoard(at:)` hit tests. It also owns and fills `PartOutlineLibrary`. **The only file that both queries entities and does placement math.**
  - `setColorAimingEnabled(_:)` puts a fresh reticle back in the scene and takes it out again, since placing the robot removed the original.
  - `setSensorInspectionEnabled(_:)` floats the finished sensor off the board and hands it to a pinch and a drag, which write `ZoomableComponent`/`RotatableComponent` on the assembly root. The recognisers go on only *after* the lift's animation has run: their systems write the transform every frame, which would otherwise cancel the lift mid-flight. It also retargets `BoardHintComponent` from the board's anchor to the sensor itself, so the Finish button follows what it is finishing.
  - `setRobotVision(_:)` is the one gate touching no component: it installs `RobotVisionEffect` on the `ARView` for the mode it is handed, and removes it for `nil`. `clear()` passes `nil` so a reset can never leave the world grey.
- **`ColorSensorSceneController`** — owns the How It Works scene alone: the `ARAnchor` and sensor on the locked surface, the pinch/pan recognisers it installs and removes in `clear()`, the `BayerFilterAnimation` timeline scene, and `applyExplainStep(_:)` — the single entry point for "show step N" (restore baseline, swap the step group, hand off to per-step factories). Deliberately separate from `MissionSceneController` because nothing it owns outlives the phase.

**The board is neither hunted nor probed for.** `placeBoard()` sets it down at the robot's own height, one `BoardConfig.sideOffset` along `RobotComponent.viewerRightAxis`, squared up so its width runs along that axis. There is deliberately **no surface detection** — an earlier version demanded a real `ARPlaneAnchor` and the board would routinely never appear, because ARKit had not mapped that patch of floor. The robot is already standing on something, so the spot beside it is good enough by construction. `placeBoard()` also stands the sensor up on the board's `ANCHOR_Assembly` empty (falling back to the board origin), through a frame cancelling that anchor's inherited scale and the table's authored −90° X correction — measured **against the board's root, not the world**, because the board is mid-reveal at the time and a world measurement would read a scale of 0.01.

`Shared/AR` holds the shared geometry helpers: `WorldGeometry.swift` (`horizontalDirection(from:to:)`, `rightAxis(facing:)`, `yawRotation(towards:)`, `Transform.horizontalForward` / `yawDelta(to:)` / `hasInFront(_:)`), plus `ColorSampling.sampleCenterRGB(_:)` (averages an 11×11 centre patch of the YCbCr buffer) and `SurfaceSnapshot.makeSnapshotTexture(from:orientation:)`. That last takes an orientation because ARKit always hands over a landscape-right buffer; turn the crop upright first or the snapshot under the sensor comes out rotated.

`RobotVisionEffect.swift` is what the robot's half-built sensor makes of the world, and is a render concern rather than an ECS one: it installs `ARView.renderCallbacks.postProcess` and filters camera feed and entities together. Reach for it rather than SwiftUI's `.grayscale` or `CALayer.filters`, both of which silently no-op on a Metal-backed `ARView`. Three load-bearing details: the `CIContext` is built once at install and captured by the closure (the callback runs off the main actor, and rebuilding per frame stalls the pipeline); the source image needs `.oriented(.downMirrored)` because `CIImage(mtlTexture:)` reads bottom-up; and anything the filter must remember between frames — the frozen snapshot, the grain's drift — lives in one small class the closure captures, since the render thread is the only thing that touches it.

**What it draws is `RobotVisionMode` (`Models/RobotVisionMode.swift`), derived from `assembledParts` and nothing else.** A missing base or photodiode freezes the picture on the frame the visor opened, a missing LED array lays heavy grain over it, missing header pins pixellate and posterize it to 8-bit; those four are a priority order, worst first, because only one can be drawn. The base leads it because nothing on the board is connected to anything without it — every other part could be down and the sensor would still read nothing, so the picture must never come out clear while it is missing. Colour is separate and rides along with any of them, one channel per filter chip: `ColorChannels` opens `.red`, `.green` or `.blue` as that chip lands, so a single red chip paints the room red and red plus green reads yellow. No chip is grey, all three is the world as it is, and the clear chip is the brightness path — it carries no colour of its own, but it is what reads total light, so while it is missing `isDim` takes `RobotVisionConfig.dimExposure` stops off the picture, after the channels, and a lone red chip reads as dark red rather than an unlit red. A mode with `.all`, no defect and the clear chip down is `isIntact` and installs no callback at all — the sensor being whole is the moment the phase is working towards. The mode and its channels are `nonisolated` (the project defaults to `MainActor` isolation) because the render thread reads them; only the `init(assembledParts:)` that touches `PartKind` is `@MainActor`. Tune the filters in `RobotVisionConfig`. Outside `.assembly` the robot is simply `.colorBlind`: the greeting is written around not seeing colour, and the defect ladder only reads once parts are landing.

## Entity builders

`RobotEntity` (`robot_shem`), `BoardEntity` (`Workspace_table`), `ReticleEntity` (procedural ring/dash/dot, untinted, `appliedPlacementAllowed: nil` so the system paints it on its first pass) and `PartEntity` (the prim(s) a `PartKind` names — header pins A and B are one hunted unit and name two) all load through `MartianScene.loadPrim(_:)` for the load-or-fallback path.

**The one rule that is silent when broken: wrap the asset in a root entity, then measure and normalise in the *root's* space, applying scale and pivot to the child.** That is what `Entity.scaleToHeight/scaleToWidth/scaleToLongestExtent/seatOnGround/centerPivot` (`Factory/Entity/EntityNormalization.swift`) do — always pass the wrapping root. These prims carry baked rotations and scales (the table is authored Z-up with a −90° X correction; the robot has a −90° Y and a ×3), so measuring in the asset's own space reads the wrong axes, and overwriting its scale discards its unit correction — multiply instead. Leaving the root at identity is what makes `placeRobot()`'s `robot.position = .zero` harmless.

**`RobotEntity`, `BoardEntity` and `PartEntity` must keep `generateCollisionShapes(recursive:)`** — without it `ARView.entity(at:)` returns nothing and the robot, board and parts become untappable, which for the robot means its greeting cannot advance. Reticle child meshes are named from `ReticleComponent.Part`, the only thing its factory and system share.

Parts are deliberately **not** at true scale: the real components are millimetres across and would be invisible in AR, so all eight are normalised to the same hunt size — which also means one overlay frame size works for all of them.

**`SensorAssemblyEntity`** is the exception to normalising piece by piece. Each hunted prim's transform in the shared scene *is* where it belongs in the finished sensor (which is why the scene's own `Color_Sensor__Completed_` is switched off, the eight prims standing in for it), so it loads them in one pass, keeps those transforms, and normalises the group as a whole to `BoardConfig.assemblySize`. Every piece starts disabled; `assemblePart(_:)` switches one on and drops it the last of the way in.

The Bayer filter is the exception to the exception: four chips are hunted separately but the finished sensor carries **one** filter, so `showBayerFilter()` switches the chips off and reveals it once all four land. Its prim keeps its authored parent chain — everything else pruned, the scene root wrapped in a frame cancelling its own transform — because that is what keeps the root's animation library reachable and the authored `BayerFilter` timeline bound. That chain sits inside a second frame that sizes and seats it on `TCS3200_Die`, measured from RealityKit's bounds: the authored pose is written against the completed-sensor prim, in a frame the hunted parts are not in, so copying its numbers puts the filter in the wrong place at a tenth of the right size. Fitting the outer frame rather than the filter is what lets the authored timeline still play as drawn. Tune with `BoardConfig.bayerFilterCoverage` / `bayerFilterLift`.

`floatSensorCore(in:)` is what the robot's aside is drawn over: it lifts the photodiode group and the filter's fitting frame off the board by `BoardConfig.sensorCoreFloatHeight` — divided out of the assembly's normalising scale, the way the drop-in is — and plays the authored `BayerFilter` timeline so the filter separates exactly as drawn. Nothing settles on a timer: the pair hangs there until `settleSensorCore(in:)` brings it back down by the same lift and returns the filter to `BayerFilterComponent.resting`.

How It Works adds its own builders — `SensorEntity`, `LightPathEntity`, `LightRayAssetEntity`, `LightWaveStepEntity`, `RGBWaveEntity`, `BayerFilterStepEntity` + `BayerStepAnimator`, `Step4StepEntity`, `StepTimelineEntity`, `SurfaceSnapshotEntity`, `RingMaterialFactory`. These predate the `loadPrim` convention and pull whole scenes rather than single prims (they need timelines and step groups), so they call `Entity(named:in: martianContentBundle)` directly. They are also the one place in the factory layer carrying animation, because the explainer's motion is authored in Reality Composer Pro rather than computed per frame; `ExplainStepVisibilitySystem` still owns which of it is on screen.

## Phase UI

- **`TitleScreen`** (`Features/Title`) — a `VideoBackgroundView` (`title.mp4` into `title_loop.mp4`) under `.loopingSound("title_bgm")`, with a play disc fading in after a beat. The wordmark is in the clip, so the screen draws no title text.
- **`StoryScreen`** — black full-bleed, one centred line of `Typography.story`, tap anywhere to continue. Takes a `line` and an `onContinue`; holds no view model.
- **`CalibrationOverlay`** — ends when the robot's greeting does, so it takes no `onContinue`.
- **`AssemblyOverlay`** — switches on `assemblyStage`, and hands the whole screen to `PartCaptureOverlay` for `capturingPart`. `.intro` and `.boardPlaced` are drawn in the `Palette` vocabulary rather than the banner-and-capsule layout the later stages share, because they read as the robot talking: a `DialogueBox` carrying `AssemblyScript.intro` with a trailing "Let's fix it!" `PillButton`, then the Workboard card with a "Continue" that starts the hunt. `AssemblyStage` carries no instruction copy at all: the later stages show only their controls — the parts counter and turn hint while hunting, the toolbox once parts are in, and the shared `GestureTipsBar` once the finished sensor is up. The phase ends on the sensor being whole rather than on the last part being picked up, but it does **not** end from this file: the toolbox goes away on `isAssemblyComplete` and the "Let's see how it works!" button is drawn by `MissionView`, tracked to where the sensor floats. **`currentAside` outranks the stage switch** the way `RobotVisionOverlay` outranks the phase one: the aside's `DialogueBox` replaces the stage's controls, and `MissionViewModel` hides the toolbox, closes `isAssemblyEnabled` and returns early from `handleWorldTap(at:)` while it is up, so the hunt cannot run behind the card. The one tap that still gets through is a tap on the robot while the front card `awaitsRobotTap`, which is how `.checkVision` is answered.
- **`HowItWorksOverlay`** — takes only plain values and closures. Switches on `howItWorksStage`: the aiming hint, then `DialogueBox` + `RGBValueOverlay` once locked, then `StepBubble` and the chevron pair while explaining. The RGB card deliberately returns only on the last step, after the values have been explained. The tap that locks the colour goes through the shared `ARViewContainer` gesture like every other tap in the app.
- **`RobotVisionOverlay`** (`View/Components`, not `Phases` — it belongs to no phase) — the visor over whatever `RobotVisionEffect` is making of the camera: even-odd mask, gradient bezel, sensor notch and three-dot plates, `accentDefault` side brackets, a `PillButton` "Back". Traced from Figma by eye, so its proportions are fractions of the window rather than authored points; its three greys are private to the file.
- **`EndStoryScreen`** — terminal, so it owns no controls: `ending.mp4` into `ending_loop.mp4` under `ending_bgm.mp3`. Drawn exactly like `TitleScreen`, because the two bookends are the same screen with different assets.

**`VideoBackgroundView`** (`Shared/Container`) splices its two clips — intro once, then the loop repeated for half an hour — into **one** `AVMutableComposition` played by a single `AVPlayer`. That is the whole point of it: swapping items or players mid-playback leaves the layer with nothing to draw and flashes black, and `AVPlayerLooper` plus a cross-fade does not avoid it. Two details bite on a rewrite: an `AVAssetTrack` holds its asset **weakly**, so the source `AVURLAsset`s must be retained (they are, in `sources`) or every `insertTimeRange` fails with a bare `-11800`; and the composition ends eventually, so `didPlayToEndTime` seeks to `loopStart` rather than zero, skipping the intro. **`.loopingSound(_:)`** (`Shared/Audio`) is an `AVAudioPlayer` with `numberOfLoops = -1` that starts and fades with the view, on `.playback` — it plays past the silent switch and therefore pauses the user's own audio.

## The parts hunt

Three halves, the first two alternating one lap per part until every `PartKind` is in `collectedParts`.

1. **Finding** — `beginPartHunt()` scatters every missing part at once, fanned around the user's shoulder (`PartConfig.spawn…`). `PartTurnHintView` points the way only after `PartConfig.hintDelay`, deliberately delayed so the hunt is a hunt before it becomes a waypoint.
2. **Capturing** — tapping a part hands it to `PartCaptureSystem`; `PartCaptureOverlay` draws that part's `PartSilhouette` at screen centre. The user walks up until the part fills the outline; the border fills as the dwell does. Tolerances (`captureFillRange`, `captureCenterTolerance(in:)`, `captureDistance`) are deliberately loose — the step is "get close and roughly line it up", not an alignment puzzle, and rotation is not checked at all. `MissionView` watches `isCaptureComplete` and calls `collectActivePart()`.
3. **Assembling** — runs *across* the last two stages rather than as one of them: a collected part can go on the board the moment it is collected. `isAssemblyEnabled` opens the toolbox's drag, `attemptAssemble(_:at:)` is the one way in (it refuses anything uncollected, already assembled, or dropped off the board), and `syncBoardHint()` keeps `AssembleHereBadge` on only while a part is in hand and none has landed. Every drop interrupts the loop, and the cards are queued rather than exclusive — `pendingAsides` is a list because one drop can raise several. The fourth chip merges all four into the filter through `showBayerFilter()` and queues `.bayerFilter`; whichever of the photodiode and the filter lands second queues `.sensorCore`, so the robot names the pair they make. Only those two kinds of drop are tested for the second, or a later part landing would show the card again. Each card's scene work runs as it reaches the front rather than as it is queued — `.sensorCore` calls `floatSensorCore()` there — so the pair lifts under the card that talks about it, and Continue settles it and hands over to the next card, if any.

   **The last drop's last card is what ends the phase.** `isInspectingSensor` is derived — the phase is assembly, every part is assembled, and no aside is up — and `syncSensorInspection()` is the single point that acts on it: the toolbox goes (nothing left to carry), the whole sensor floats off the board for the user to pinch and turn over, the gesture tips are asked for once, and `syncBoardHint()` brings the projected point back for the "Let's see how it works!" button, which is the only way into How It Works. It is derived rather than an `AssemblyStage` case because it is exactly `assembledParts` and `pendingAsides` read together, and a stage would have to be kept in step with both.

   **`.checkVision` is queued last on every drop**, after whatever the robot had to say about the part itself, and it is the one aside with no Continue button: it asks to be looked through, the robot pulses (the same `TapPromptComponent` the greeting's last page uses, so `wantsTapPrompt` now covers both), and `exitRobotVision()` dismisses the card instead of advancing the greeting. That is what makes each drop legible — the sensor's picture changes with every part, and the card is what sends the user back in to see it.

**The capture frame is a fraction of the viewport's short edge, not a point count**, so it fits any device: `PartCaptureSystem` sizes it from `arView.bounds`, `PartCaptureOverlay` from `\.viewportSize`. Those are the same box — keep both reading one `PartConfig` helper or capture silently mis-calibrates.

Silhouettes are the parts' own shapes, traced from their meshes. `MeshSilhouette` (`Shared/AR`) collects triangles under an entity, flattens along the bounding box's *thinnest* axis, rasterises to a coverage grid, marches squares, stitches closed contours and simplifies with Douglas–Peucker; the result is unit-space `[[CGPoint]]` with aspect preserved, so concavities and holes survive. Only `triangles(of:)` touches the entity and is `@MainActor`; the rest is `nonisolated` so `PartOutlineLibrary` can run it off the main actor. That library is the `@Observable` cache the scene controller fills as it scatters, published via `.environment(…)` in `MissionView`; `PartSilhouette` is a `Shape` over those contours, read via `@Environment` by both the capture overlay and the toolbox, falling back to a rounded rect while a part is still being traced. A `#if DEBUG` "Skip the hunt" button in `AssemblyOverlay` leaves the remaining parts behind so the rest of the mission stays reachable on device.

**The AR camera cannot be flown** — in `cameraMode == .ar` the camera pose *is* the device pose, and `.nonAR` would drop the video feed. So things come to the viewer instead: `playBoardFocus()` glides the board to arm's length, turns it one way and back the way a held object is shown, then settles it onto the table (`isBoardIntroPlaying` holds the UI back meanwhile; timings in `BoardConfig`). `ColorSensorSceneController.setZoom` does the same for the sensor. Reach for that trick, not a virtual camera, whenever something needs a closer look.

**`ToolboxBar`** (`Features/Toolbox`) is the screen-space inventory: one slot per `PartKind` pinned to the bottom, each holding that part's dashed `outlineImageName` until it is found and cross-fading to its full-colour `collectedImageName` after. An assembled part **keeps** its colour and gets a checkmark on the slot's top-trailing corner: the slot is the record of what has been found, and the check is what says where it went. Colour is `isCollected` alone; only `canDrag` reads `isAssembled`, so a landed part cannot be carried out again. Gated on `showsToolbox` (`assemblyStage >= .searchingForParts`, minus the robot's asides) so it stays off screen rather than sitting there empty. Its drag is a `DragGesture` in the `.global` space — the same box `ARView.bounds` and `\.viewportSize` describe, so the hit test lines up. Two load-bearing slot details: the artwork is cross-faded rather than swapped, so the drag needs `.contentShape(Rectangle())` on the slot's own area; and the slot carries `.zIndex(isDragging ? 1 : 0)`, or the dragged part draws behind the slots to its right.

## Design system

`Shared/DesignSystem` (`DesignTokens`, `ViewModifier.swift`) holds spacing/color/typography/motion tokens and the glass-morphism modifiers (`glassStatusBorder`, `glassCapsuleBackground`, `glassCircleBackground`, `primaryActionCapsuleBackground`, `badgeStyle`). Prefer these over hardcoded styling. `CapsuleActionButton` is the one capsule button in this vocabulary (`.glass` / `.primary`) — add a case rather than a fifth private button struct. `InstructionBanner` (`View/Components`) is the shared bottom-of-screen guidance line.

**There is a second vocabulary, and it is a known duplication rather than an accident.** `Palette` (hex colors, `accentDefault` green) and `Typography` (the `SudoVar` custom font) came in with How It Works and are what `HowItWorksOverlay`, `DialogueBox`, `StepBubble`, `RGBValueOverlay`, `PageSlider` and `ToolboxBar` are drawn in. New UI in that phase follows `Palette`/`Typography`; everything else stays on `DesignTokens`. Its button is `PillButton` — `.primary` (`backgroundLight` under black) or `.secondary` (`backgroundOverlay` under white), both from a Figma spec: 30×17 padding, 34pt corner radius, `Typography.caption` bold, `.glassEffect(.clear.interactive())`. It takes an optional `trailingSymbol` for chevrons — extend that rather than wrapping it in an `HStack`. `DialogueBox` renders its copy through `LocalizedStringKey`, so a script can emphasise a term with markdown (`*color sensor*`) instead of the box growing a second text parameter. Reach for whichever button matches the surrounding vocabulary; collapsing the two is worth doing, but as a deliberate follow-up, not halfway. The custom font is why `Martian/Info.plist` exists (`UIAppFonts` → `SudoVariable.ttf`) and why the target sets `INFOPLIST_FILE` and lists `Info.plist` in the synchronized folder's `membershipExceptions`.

**`Viewport.swift`** is how the vocabulary survives a change of device: a landscape iPhone and a landscape iPad differ by more than 2×, and the `Palette`/`Typography` UI was drawn against a large iPad. `ContentView` publishes `\.viewportSize` (the whole window, safe areas included — the box `ARView.bounds` reports) and `\.layoutScale`, a clamped multiplier keyed off the window's **short edge** against an 820pt reference, so a rotation and a smaller device read alike. Wrap point values at the point of use — `scale(40)`, `scale.stroke(2)` (never thinner than a hairline), `Typography.caption(scale)`. Keep the design's own numbers written as authored; **don't pre-scale a value and pass it down, or it gets scaled twice**. Nothing below `ContentView` should measure the device for itself. Layout a scale factor can't fix belongs to size classes instead: `HowItWorksOverlay` moves the RGB card and insets the step panel when `verticalSizeClass == .compact`; `DialogueBox` shrinks its avatar when `horizontalSizeClass == .compact`.

**Interactive controls must stay inside the safe area; only artwork may bleed under it.** The app is landscape-only, so on iPhone the Dynamic Island sits along a *long* edge and swallows anything near the leading or trailing edge — easy to miss on a large iPad, where the insets are small. Split the layers rather than dropping `.ignoresSafeArea()`: `RobotVisionOverlay` applies it to the visor artwork alone and draws its Back button in a sibling layer that respects the insets. `AssembleHereBadge` is full-bleed because it is positioned from `BoardHintReading.point`, projected into `ARView.bounds` — inside the safe area it would sit off by the insets — and that is only allowed because it is artwork with nothing to tap.

## RealityKit content package

All 3D content lives in **one** local Swift package, `Martian/MartianContent`, holding a single Reality Composer Pro project. Its `Robot` scene carries the robot, the workspace table and the color-sensor components together. `martianContentBundle` is its `Bundle.module` accessor.

**The module is named `MartianContent`, not `Martian`** — the app target is itself named `Martian`, and a module cannot import another module of its own name.

`Factory/Entity/MartianScene.swift` is the one place scene and prim names are written down: `Robot`, `robot_shem`, `Workspace_table`, the eight hunted parts (`Led_Lights`, `HeaderPin1`, `HeaderPin2`, `RangkaColor`, `Photodiode`, `FilterChip_Red/Green/Blue/Clear`, which `PartKind` maps onto, the two header pins as one `headerPins` case), plus `ANCHOR_Assembly`, `Bayer_Filter`, the `BayerFilter` timeline, `TCS3200_Die`, and `Light` — a stray Blender point light inside the filter's asset, pruned out rather than dragged into the AR scene. A rename in Reality Composer Pro should be a one-line change there, not a hunt through the builders.

`MartianScene` loads two ways, and which one a caller gets is a memory decision. `loadPrims(_:)`/`loadPrim(_:)` **clone** their prims out of a template loaded once and never handed out; `loadScene()` reads the asset afresh, and `detach(_:from:)` lifts named prims out of whatever scene it is given, keeping their transforms. **Prims taken out of one scene together still line up with one another**, because the scene is the frame their transforms are written in — the property the sensor assembly is built on, and one a clone keeps, since `clone(recursive:)` copies the same local transform `removeFromParent()` leaves behind, along with the components (`AnimationLibraryComponent` among them, which is how the robot's idle survives).

**The template exists because this used to re-read the asset once per prim** — eleven full loads of `Robot` across a mission, one for each scattered part on top of the robot and the board. It is never mutated, so a cloning caller sees exactly the intact scene a fresh load would have given it. **A caller that prunes what it loads must therefore keep using `loadScene()`**: `SensorAssemblyEntity` is the one that does, because it needs what is left behind for the Bayer filter and strips the rest, and putting the shared template through that would empty it for everyone else.

How It Works loads a second scene from the same package, `BayerFilterAnimation`, whose five `Step<N>Components` groups and `Step2`/`Step4` timelines drive the explainer, plus the `Color Sensor [Completed]` usdz. It arrived from a separate `HowITWorks` package in `~/Downloads`; it now lives in `MartianContent`. **Do not reintroduce that reference — a package path outside `Martian/` builds only on the machine that added it.** Stale `HowITWorks` paths in `Package.realitycomposerpro/ProjectData/main.json` are the editor's own bookkeeping and are harmless.

Editing the package has three steps that are easy to half-do, with quiet failure modes: the target name in `Package.swift` must match its `Sources/<name>/` directory; its product must be linked into the target's `packageProductDependencies` and Frameworks phase; **and** its folder name must appear in the `membershipExceptions` of the `Martian` folder's `PBXFileSystemSynchronizedBuildFileExceptionSet`. Miss the last and the synchronized group compiles the package's sources into the app target as well as the package.

**Never hand-edit `project.pbxproj` while Xcode is open.** Xcode holds the project in memory and flushes its stale copy back over the change — and when its cached package resolution no longer matches the file, it strips *all* product linkage rather than reverting the edit, taking unrelated packages down with it. Quit Xcode, edit, verify with `xcodebuild`, reopen.

## Testing on device

ARKit does not run on the simulator, so the AR phases require a real iPhone/iPad. One `#if DEBUG` launch argument (Xcode scheme → Run → Arguments) exists so you don't tap through the narrative every deploy:

- `-startPhase calibration` — `MissionPhase.debugOverride` seeds `MissionViewModel.init(startingPhase:)`, landing in the phase you name (any case name, case-insensitive). Release builds always start at `story`.

It skips mission phases only, so you still tap Play first — intentional, the title screen is not worth a bypass.

## Orientation

The app is **landscape-only** on both iPhone and iPad (`INFOPLIST_KEY_UISupportedInterfaceOrientations_*` list `LandscapeLeft LandscapeRight` and nothing else). The How It Works UI — a wide dialogue card beside a portrait avatar, an RGB panel alongside — has nowhere to go in portrait. Re-enabling it is a build-setting change, but the phase overlays would need real portrait layouts to go with it, so don't add the key back on its own. Everything else about fitting the screen is handled by `\.layoutScale` and the size classes, not by orientation.
