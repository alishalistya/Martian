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

Behind a title screen, Martian runs a multi-phase *mission*: `story` → `calibration` (place the robot) → `assembly` → `howItWorks` → `endStory`. Every phase is built out.

RealityKit's ECS model, and **all per-frame behavior lives in `System`s, never in the view model**. State flows one way: `ARSession` → components/systems → `ARSceneReadings` → `MissionViewModel` → SwiftUI. Prefer a new component + system over new view-model state.

### Layers

- **`Root/ContentView`** — router: `hasStarted` picks `TitleScreen` or `MissionView`. Not persisted, and not a `MissionPhase` (the mission is replayable). Measures the window once with `.measureViewport()`.
- **`MissionView`** (`Features/Mission/View`) — owns the `MissionViewModel`, the AR stage, the HUD chrome and the animations. Chrome is `ToolboxBar`, `AssembleHereBadge` and the "Let's see how it works!" button, nothing else — there is no recalibrate button, so `resetCalibration()` comes only from `ARSessionController.onInterruptionEnded`. Both `BoardHintReading`-positioned pieces are drawn here rather than in `AssemblyOverlay`: badge full-bleed as artwork, button inside a safe-area `GeometryReader` that offsets by the layer's origin and clamps clear of the edges. Phase UI is one file per phase in `View/Phases`, each taking an `onContinue` wired to `advanceMissionPhase`. `RobotVisionOverlay` outranks the phase switch: while `isRobotVisionActive` it replaces `phaseContent` and hides the toolbox.
- **`ARViewContainer`** (`Shared/Container`) — `UIViewRepresentable` with no AR logic: hands the view to `startAR(in:)`, forwards taps to `handleWorldTap(at:)` without dispatching on them, keeps `updateUIView` empty.
- **`Shared/ECS`** — components, systems, `ARSceneReadings`, `SceneQuery`.
- **`MissionViewModel`** (`Features/Mission/ViewModel`, `@Observable`) — state machine only: nothing per frame, no entity touched, every AR operation delegated to the three controllers.
- **`Features/Mission/Scene`** — those `@MainActor` controllers plus `PartOutlineLibrary`.
- **`EntityFactory`** — protocol keeping controllers off asset code; entities come back already tagged, so the app layer never names a system. `MartianEntityFactory` is the only implementation, injected via `MissionViewModel.init`.
- **`Factory/Entity`** — the builders. **Geometry only, no per-state appearance.**
- **`Shared/DesignSystem`** — tokens, modifiers, `Viewport`.

Naming: AR phases contribute an `*Overlay` over the camera; the narrative bookends are full `*Screen`s with their own background.

### The AR stage mounts once

`ARViewContainer` mounts for `missionPhase.usesAR` only — the contiguous `calibration → assembly → howItWorks` group. The condition holds across all three and the view keeps its place in the tree, so `makeUIView` runs once and the session, its scene and the placed robot survive those transitions. **This is the property the whole structure exists to protect: a phase must never own its own `ARViewContainer`.** Lazy mounting also defers the camera prompt to the end of the story; `dismantleUIView` pauses the session on leaving. HUD chrome is gated the same way.

## State conventions

User-driven sub-state is **stored**, scene-driven sub-state is **derived**. Advance stored state only through its intent-named method.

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
| `howItWorksStage` (`Models/HowItWorksModel.swift`) | stored | `lockSurface`, `enterExplain`, `attachSensor`, `resetHowItWorks` |
| `lockedRGB` | stored | the lock tap — freezing the sample *is* the point of the phase |
| `partGaze`, `partCapture`, `boardHint`, `liveRGB` | **derived** | `ARSceneReadings` |

Each stage setter funnels into a private `set…Stage(_:from:)` that refuses transitions from an unexpected stage, and is the single point gating that stage's system (`PartHuntComponent`, `isColorAimingEnabled`).

- **Calibration ends by leaving the robot's vision, not by placing the robot.** `placeRobot()` sets `isRobotPlaced`, freezes plane tracking and calls `setPlacementEnabled(false)`, so the reticle leaves and a second tap cannot re-place. The robot then greets over `GreetingScript`; its last card has no Next button by design — the copy asks for a tap on the robot. `exitRobotVision()` calls `advanceGreeting()`, which no-ops outside calibration: **a placeholder for an unspecified flow, meant to be moved rather than built on.**
- **The robot is tappable in every AR phase but How It Works**, where a tap is the colour lock and nothing else, so `handleWorldTap(at:)` skips the robot check there. While the visor is up it returns immediately and Back is the only way out.

Copy lives one script per file and is edited there alone: `StoryScript`, `GreetingScript`, `AssemblyScript`, `ExplainStepLibrary`. Constants live one concern per file in `Models/Config` (`RobotConfig`, `RobotVisionConfig`, `ReticleConfig`, `BoardConfig`, `PartConfig`, `ColorSensorConfig`), with `CalibrationConfig` beside `CalibrationPhase`. Put a new constant in the file naming its subject, never a catch-all.

## ECS reference

`ARECSRegistry.registerAll()` must run before any scene exists; `MartianApp.init` calls it.

Session-wide components (`Shared/ECS/Components`) all sit on the single world-origin anchor, each with a weak `ARView` and the shared readings: `ARPlacementSessionComponent` (`isCoachingActive`, `isPlacementEnabled`), `PartHuntComponent` (`isEnabled`, true only for `searchingForParts`), `PartCaptureComponent` (weak target, dwell `progress`), `BoardHintComponent` (weak `target`, `isEnabled`).

Entity tags: `ReticleComponent` (current/last-painted validity), `RobotComponent` (`viewerRightAxis`, captured on landing), `BoardComponent`, `PartComponent` (`PartKind`, `baseHeight`, highlight, bob phase), `AssembledPartComponent`, `BayerFilterComponent` (`resting`), `TapPromptComponent` (`isEnabled` plus `lift`/`side` fractions placing the marker beside its entity), `ExplainStepComponent`, `ExplainStepVisibilityComponent`, `ZoomableComponent`, `RotatableComponent`.

Systems (`Shared/ECS/Systems`):

- `ReticleRaycastSystem` — raycasts screen centre and parks the reticle (horizontal = placeable, vertical = tracked but rejected, miss = hidden); publishes `ReticleReading`. While `acceptsAnyAlignment` (How It Works aiming alone) it runs **one** `.any` query instead — an `.estimatedPlane` horizontal query answers on a wall too, so probing horizontal-first never sees one — takes the hit whatever its alignment, and rerolls a wall's arbitrary roll upright, so the marker and the sensor placed from the same reading both stand up. That reticle alone carries `isOnVerticalSurface`, which `ReticleAppearanceSystem` paints double-sided (an estimated wall normal can point either way) and a touch more opaque; the robot's reticle rejects walls and is unchanged.
- `ReticleAppearanceSystem` — `.after` it; repaints only on a validity change, so raycast logic knows nothing about appearance.
- `PartHuntSystem` — publishes the nearest part (on screen first, then least turn) as `PartGazeReading` with a signed `yawDelta`; flags highlights individually.
- `PartCaptureSystem` — projects the target's bounds and publishes distance, `fillRatio` against `PartConfig.captureFrameSize(in:)`, centre offset, and a dwell `progress` that fills on a match and drains faster on a break.
- `PartAppearanceSystem` — `.after` the hunt; idle bob around `PartComponent.baseHeight` (never absolute) and highlight scale.
- `BoardHintSystem` — projects the board's assembly anchor as `BoardHintReading`.
- `TapPromptSystem` — projects the spot beside the one enabled `TapPromptComponent` for `TapPromptRipple`; the scene owns the position, the view owns the animation.
- `ColorSampleSystem` — samples the camera frame while `isColorAimingEnabled`. A system rather than an `ARSessionDelegate` callback so it runs on the main actor at frame rate without retaining an `ARFrame` (holding ARKit's buffers starves its pool).
- `ZoomSystem` / `RotationSystem` — push component state onto transforms, so gesture handlers only write components.
- `ExplainStepVisibilitySystem` — toggles every `ExplainStepVisibilityComponent` against the one `ExplainStepComponent`, so a step's props need no bookkeeping in the controller.

**All visual state belongs to the system, not the factory.** The board is the exception needing no system — placed once, never changes state — likewise the sensor assembled on it.

`ARSceneReadings` is the `@Observable` projection systems write and SwiftUI reads; the scene stays the source of truth. It carries `reticle`, `partGaze`, `partCapture`, `boardHint`, `colorSample`.

`SceneQuery.swift` holds the shared lookups — `Scene.firstComponent(_:)`, `entities(with:)`, `removeEntities(with:includingAnchor:)`, `Entity.updateComponent(_:_:)`, `ancestor(with:)`, `descendant(with:matching:)`. Use these rather than writing another `EntityQuery` loop. The last walks children directly because assembled-sensor pieces start out **disabled** and a scene query skips disabled entities entirely.

## Scene controllers

- **`ARSessionController`** — the `ARSession` and its delegate: configuration, running, coaching state, usable-plane count (`CalibrationConfig.minimumPlaneExtent`). Delegate methods are `nonisolated` and hop to the main actor once. `isTrackingPlanes` freezes the count once the robot is down; `onInterruptionEnded` is how a recovered session asks for recalibration.
- **`MissionSceneController`** — the world anchor and its session components, the shared readings, every entity, `PartOutlineLibrary`. `attach(to:…)`, the `set…Enabled` gates, `placeRobot()`/`placeBoard()`/`scatterParts(_:)`/`removePart(_:)`/`clear()`, `setCaptureTarget(_:)`, `assemblePart(_:)`/`showBayerFilter()`/`floatSensorCore()`/`settleSensorCore()`, `removeBoard()`/`playRobotAssembly()`, and the `part(at:)`/`isRobot(at:)`/`isBoard(at:)` hit tests. **The only file that both queries entities and does placement math.**
- **`ColorSensorSceneController`** — the How It Works scene alone: the `ARAnchor` and sensor on the locked surface, the pinch/pan recognisers it removes in `clear()`, the `BayerFilterAnimation` timeline scene, and `applyExplainStep(_:)`, the single entry point for "show step N". Separate because nothing it owns outlives the phase.

Rules:

- **Keep the configuration lean — ARKit's own work is the app's largest CPU cost.** No `sceneReconstruction`: nothing reads a mesh (every raycast is `.estimatedPlane`). Don't re-enable it without a feature that reads the mesh.
- `setPlaneDetectionEnabled(_:)` re-runs the stored configuration **without options**, so tracking, the world map and placed anchors survive and only ARKit's plane anchors go. `syncPlaneDetection()` is the single switch point, open while the robot is unplaced **or** How It Works is aiming — `lockSurface()` reads `readings.reticle.surfaceTransform` and aims at walls, so it genuinely needs the raycast. Assembly, the longest phase, carries neither cost.
- Track planes as a `Set<UUID>` from **the anchors each delegate call is handed**, never by re-walking `frame.anchors`: reading `session.currentFrame` in a hot callback retains an `ARFrame` per call. Reduce anchors to plain values before the main-actor hop.
- `setColorAimingEnabled(_:)` adds a fresh reticle and takes it out again, since placing the robot removed the original.
- `setSensorInspectionEnabled(_:)` floats the finished sensor off the board, then attaches the pinch and drag that write `ZoomableComponent`/`RotatableComponent` — **only after the lift's animation has run**, or their per-frame transform writes cancel the lift mid-flight. It also retargets `BoardHintComponent` to the sensor, so the Finish button follows what it is finishing.
- `setRobotVision(_:)` installs `RobotVisionEffect` for the mode handed in and removes it for `nil`, touching no component. `clear()` passes `nil` so a reset can never leave the world grey.
- `removeBoard()`/`playRobotAssembly()` are the last beat: the board leaves whole (the sensor is its descendant), then the robot **glides to the viewer** before `RobotEntity.playSensorAttach(on:)` runs — the locked colour is rarely near where the robot landed, so playing in place plays it off screen. Same trick as `playBoardFocus()`; the turn is a yaw rather than `faceCamera(_:yawOffset:)` so the move animates it. **Play the attach on the authored `robot_assemble` prim, not the placed robot** — retargeted onto `robot_shem` it drives a hierarchy with no sensor in it. The swap keeps the robot's root (`RobotComponent` and its world transform stay put) and happens *after* the glide, so the clip's opening frame isn't held.
- **The board is neither hunted nor probed for.** `placeBoard()` sets it at the robot's own height, one `BoardConfig.sideOffset` along `RobotComponent.viewerRightAxis`, width along that axis. **No surface detection** — requiring a real `ARPlaneAnchor` meant the board routinely never appeared, and the robot already stands on something. It also stands the sensor on the board's `ANCHOR_Assembly` (falling back to the board origin) through a frame cancelling that anchor's inherited scale and the table's authored −90° X correction, measured **against the board's root, not the world**: the board is mid-reveal, and a world measurement reads a scale of 0.01.

`Shared/AR` holds the shared helpers: `WorldGeometry.swift` (`horizontalDirection(from:to:)`, `rightAxis(facing:)`, `yawRotation(towards:)`, `Transform.horizontalForward`/`yawDelta(to:)`/`hasInFront(_:)`), `ColorSampling.sampleCenterRGB(_:)` (averages an 11×11 centre patch of the YCbCr buffer), and `SurfaceSnapshot.makeSnapshotTexture(from:orientation:)` — orientation is required because ARKit always hands over a landscape-right buffer; turn the crop upright or the snapshot comes out rotated.

`RobotVisionEffect.swift` is a render concern, not an ECS one: it installs `ARView.renderCallbacks.postProcess` and filters camera feed and entities together. Use it rather than SwiftUI's `.grayscale` or `CALayer.filters`, which silently no-op on a Metal-backed `ARView`. Three details: build the `CIContext` once at install and let the closure capture it (the callback runs off the main actor; rebuilding per frame stalls the pipeline); the source image needs `.oriented(.downMirrored)` because `CIImage(mtlTexture:)` reads bottom-up; and per-frame memory — frozen snapshot, grain drift — lives in one small class the closure captures, since the render thread alone touches it.

**What it draws is `RobotVisionMode` (`Models/RobotVisionMode.swift`), derived from `assembledParts` and nothing else** — a defect ladder, worst first, since only one can be drawn: a missing base freezes the picture on the frame the visor opened (it leads because nothing is connected without it, so the picture must never look clear while it is missing), a missing photodiode also freezes, a missing LED array grains, missing header pins pixellate and posterize to 8-bit. Colour rides along with any of them, one channel per filter chip: `ColorChannels` opens `.red`/`.green`/`.blue` as that chip lands, so one red chip paints the room red and red plus green reads yellow. No chip is grey, all three is the world as it is. The clear chip is the brightness path — while it is missing, `isDim` takes `RobotVisionConfig.dimExposure` stops off *after* the channels, so a lone red chip reads dark red rather than unlit. `.all` with no defect and the clear chip down is `isIntact` and installs no callback at all. The mode and its channels are `nonisolated` (the project defaults to `MainActor` isolation) because the render thread reads them; only `init(assembledParts:)` is `@MainActor`. Outside `.assembly` the robot is simply `.colorBlind`.

## Entity builders

`RobotEntity` (`robot_shem`), `BoardEntity` (`Workspace_table`), `ReticleEntity` (procedural ring/dash/dot, untinted, `appliedPlacementAllowed: nil` so the system paints it on its first pass) and `PartEntity` (the prim(s) a `PartKind` names — header pins A and B are one hunted unit naming two) all load through `MartianScene.loadPrim(_:)`.

**The rule that is silent when broken: wrap the asset in a root entity, then measure and normalise in the *root's* space, applying scale and pivot to the child.** `Entity.scaleToHeight/scaleToWidth/scaleToLongestExtent/seatOnGround/centerPivot` (`Factory/Entity/EntityNormalization.swift`) all take the wrapping root. These prims carry baked rotations and scales (the table is authored Z-up with a −90° X correction; the robot has a −90° Y and a ×3), so measuring in the asset's own space reads the wrong axes, and overwriting its scale discards its unit correction — multiply instead. A root left at identity is what makes `placeRobot()`'s `robot.position = .zero` harmless.

**`RobotEntity`, `BoardEntity` and `PartEntity` must keep `generateCollisionShapes(recursive:)`** — without it `ARView.entity(at:)` returns nothing, they become untappable, and the robot's greeting cannot advance. Reticle child meshes are named from `ReticleComponent.Part`, the only thing its factory and system share.

Parts are deliberately **not** at true scale: the real components are millimetres across, so all eight normalise to one hunt size — which also lets one overlay frame size serve all of them.

**`SensorAssemblyEntity`** does not normalise piece by piece. Each hunted prim's transform in the shared scene *is* its place in the finished sensor (hence the scene's own `Color_Sensor__Completed_` being switched off), so it loads them in one pass, keeps those transforms, and normalises the group as a whole to `BoardConfig.assemblySize`. Pieces start disabled; `assemblePart(_:)` enables one and drops it the last of the way in.

The Bayer filter is the exception to that: four chips are hunted separately but the finished sensor carries **one** filter, so `showBayerFilter()` hides the chips and reveals it once all four land. Keep its authored parent chain — prune everything else, wrap the scene root in a frame cancelling its own transform — because that is what keeps the root's animation library reachable and the authored `BayerFilter` timeline bound. A second frame sizes and seats it on `TCS3200_Die` from RealityKit's bounds; don't copy the authored pose, which is written in a frame the hunted parts are not in. Fitting the outer frame rather than the filter is what lets the timeline play as drawn. Tune with `BoardConfig.bayerFilterCoverage`/`bayerFilterLift`.

`floatSensorCore(in:)` lifts the photodiode group and the filter's fitting frame by `BoardConfig.sensorCoreFloatHeight` — divided out of the assembly's normalising scale, as the drop-in is — and plays the authored `BayerFilter` timeline. Nothing settles on a timer: the pair hangs until `settleSensorCore(in:)` brings it down by the same lift and returns the filter to `BayerFilterComponent.resting`.

How It Works has its own builders — `SensorEntity`, `LightPathEntity`, `LightRayAssetEntity`, `LightWaveStepEntity`, `RGBWaveEntity`, `BayerFilterStepEntity` + `BayerStepAnimator`, `Step4StepEntity`, `StepTimelineEntity`, `SurfaceSnapshotEntity`, `RingMaterialFactory`. They predate the `loadPrim` convention and pull whole scenes rather than single prims (they need timelines and step groups), so they call `Entity(named:in: martianContentBundle)` directly. They are also the one place in the factory layer carrying animation, since the explainer's motion is authored in Reality Composer Pro; `ExplainStepVisibilitySystem` still owns what is on screen.

## Phase UI

- **`TitleScreen`** (`Features/Title`) — `VideoBackgroundView` (`title.mp4` into `title_loop.mp4`) under `.loopingSound("title_bgm")`, with a play disc fading in after a beat. The wordmark is in the clip, so no title text is drawn.
- **`StoryScreen`** — black full-bleed, one centred line of `Typography.story`, tap anywhere to continue. Takes a `line` and an `onContinue`; holds no view model.
- **`CalibrationOverlay`** — ends when the robot's greeting does, so it takes no `onContinue`.
- **`AssemblyOverlay`** — switches on `assemblyStage`, handing the whole screen to `PartCaptureOverlay` for `capturingPart`. `.intro` and `.boardPlaced` use the `Palette` vocabulary because they read as the robot talking: a `DialogueBox` of `AssemblyScript.intro` with a "Let's fix it!" `PillButton`, then the Workboard card whose Continue starts the hunt. `AssemblyStage` carries no instruction copy; later stages show only controls — parts counter and turn hint while hunting, the toolbox once parts are in, `GestureTipsBar` once the finished sensor is up. The phase ends on the sensor being whole but **not from this file**: the toolbox goes on `isAssemblyComplete`, and the "Let's see how it works!" button is `MissionView`'s. **`currentAside` outranks the stage switch** the way `RobotVisionOverlay` outranks the phase one: its `DialogueBox` replaces the controls while the view model hides the toolbox, closes `isAssemblyEnabled` and returns early from `handleWorldTap(at:)`, so the hunt cannot run behind the card. Only a robot tap gets through, while the front card `awaitsRobotTap`, which answers `.checkVision`.
- **`HowItWorksOverlay`** — plain values and closures only. Switches on `howItWorksStage`: the aiming hint, then `DialogueBox` + `RGBValueOverlay` once locked, then `StepBubble` and the chevron pair while explaining. The RGB card deliberately returns only on the last step. The locking tap goes through the shared `ARViewContainer` gesture like every other tap. The last step's "Attach sensor" calls `attachSensor()` rather than `advanceMissionPhase`: `.attaching` draws no UI at all and the ending waits for the animation.
- **`RobotVisionOverlay`** (`View/Components`, not `Phases` — it belongs to no phase) — the visor over whatever `RobotVisionEffect` makes of the camera: even-odd mask, gradient bezel, sensor notch, three-dot plates, `accentDefault` brackets, a "Back" `PillButton`. Traced from Figma by eye, so its proportions are window fractions rather than authored points; its three greys are private to the file.
- **`EndStoryScreen`** — terminal, so it owns no controls: `ending.mp4` into `ending_loop.mp4` under `ending_bgm.mp3`, drawn exactly like `TitleScreen`. The way out plays `troll_scene.mp4` once, and *that* clip's end calls `onReturnHome`. `ending_bgm` sits on the closing loop's own branch so it fades as the gag clip comes up — the clip is unmuted and carries that beat itself.

**`VideoBackgroundView`** (`Shared/Container`) splices both clips — intro once, then the loop repeated for half an hour — into **one** `AVMutableComposition` on a single `AVPlayer`: swapping items or players mid-playback flashes black, and `AVPlayerLooper` plus a cross-fade does not avoid it. Two rewrite traps: an `AVAssetTrack` holds its asset **weakly**, so the source `AVURLAsset`s must stay retained (in `sources`) or every `insertTimeRange` fails with a bare `-11800`; and the composition does end, so `didPlayToEndTime` seeks to `loopStart` rather than zero. **`.loopingSound(_:)`** (`Shared/Audio`) is an `AVAudioPlayer` with `numberOfLoops = -1` on `.playback`, starting and fading with the view — it plays past the silent switch and therefore pauses the user's own audio.

## The parts hunt

Three halves; the first two alternate one lap per part until every `PartKind` is in `collectedParts`.

1. **Finding** — `beginPartHunt()` scatters all missing parts at once, fanned around the user's shoulder (`PartConfig.spawn…`). `PartTurnHintView` points the way only after `PartConfig.hintDelay`, so the hunt is a hunt before it becomes a waypoint.
2. **Capturing** — tapping a part hands it to `PartCaptureSystem`; `PartCaptureOverlay` draws its `PartSilhouette` at screen centre with a border filling as the dwell does. Tolerances (`captureFillRange`, `captureCenterTolerance(in:)`, `captureDistance`) are deliberately loose — the step is "get close and roughly line it up", and rotation is not checked at all. `MissionView` watches `isCaptureComplete` and calls `collectActivePart()`.
3. **Assembling** — runs *across* the last two stages rather than as one of them: a collected part can go on the board the moment it is collected. `isAssemblyEnabled` opens the toolbox's drag, `attemptAssemble(_:at:)` is the one way in (refusing anything uncollected, already assembled, or dropped off the board), and `syncBoardHint()` keeps `AssembleHereBadge` on only while a part is in hand and none has landed. Every drop interrupts the loop, and `pendingAsides` is a list because one drop can raise several. The fourth chip merges all four via `showBayerFilter()` and queues `.bayerFilter`; whichever of the photodiode and the filter lands second queues `.sensorCore` — only those two kinds of drop are tested, or a later part would show the card again. Each card's scene work runs as it reaches the front rather than as it is queued (`.sensorCore` calls `floatSensorCore()` there), so the pair lifts under the card that talks about it and Continue settles it.

   **The last drop's last card ends the phase.** `syncSensorInspection()` is the single point acting on the derived `isInspectingSensor`: the toolbox goes, the whole sensor floats off the board to be pinched and turned over, the gesture tips are asked for once, and `syncBoardHint()` returns the projected point for the "Let's see how it works!" button — the only way into How It Works. Derived rather than an `AssemblyStage` case because it is exactly `assembledParts` and `pendingAsides` read together.

   **`.checkVision` is queued last on every drop**, after whatever the robot had to say about the part, and it is the one aside with no Continue button: it asks to be looked through, the robot pulses (the same `TapPromptComponent` the greeting's last page uses, so `wantsTapPrompt` covers both), and `exitRobotVision()` dismisses the card instead of advancing the greeting. That is what makes each drop legible.

**The capture frame is a fraction of the viewport's short edge, not a point count**, so it fits any device: `PartCaptureSystem` sizes it from `arView.bounds`, `PartCaptureOverlay` from `\.viewportSize`. Those are the same box — keep both reading one `PartConfig` helper or capture silently mis-calibrates.

Silhouettes are traced from the parts' own meshes. `MeshSilhouette` (`Shared/AR`) collects triangles under an entity, flattens along the bounding box's *thinnest* axis, rasterises to a coverage grid, marches squares, stitches closed contours and simplifies with Douglas–Peucker; the result is unit-space `[[CGPoint]]` with aspect preserved, so concavities and holes survive. Only `triangles(of:)` touches the entity and is `@MainActor`; the rest is `nonisolated` so `PartOutlineLibrary` can run it off the main actor. That library is the `@Observable` cache the scene controller fills as it scatters, published via `.environment(…)` in `MissionView`; `PartSilhouette` is a `Shape` over those contours, read by both the capture overlay and the toolbox, falling back to a rounded rect while a part is still being traced.

**The AR camera cannot be flown** — in `cameraMode == .ar` the camera pose *is* the device pose, and `.nonAR` would drop the video feed. Bring things to the viewer instead: `playBoardFocus()` glides the board to arm's length, turns it one way and back the way a held object is shown, then settles it onto the table (`isBoardIntroPlaying` holds the UI back; timings in `BoardConfig`). `ColorSensorSceneController.setZoom` does the same for the sensor. Reach for that trick, not a virtual camera, whenever something needs a closer look.

**`ToolboxBar`** (`Features/Toolbox`) is the screen-space inventory: one slot per `PartKind` along the bottom, each holding that part's dashed `outlineImageName` until it is found, then cross-fading to its full-colour `collectedImageName`. An assembled part **keeps** its colour and gains a checkmark top-trailing: the slot records what was found, the check says where it went. Colour is `isCollected` alone; only `canDrag` reads `isAssembled`, so a landed part cannot be carried out again. Gated on `showsToolbox` (`assemblyStage >= .searchingForParts`, minus the robot's asides) so it stays off screen rather than sitting empty. Its drag is a `DragGesture` in the `.global` space — the box `ARView.bounds` and `\.viewportSize` describe, so the hit test lines up. Two load-bearing slot details: the artwork is cross-faded rather than swapped, so the drag needs `.contentShape(Rectangle())` on the slot's own area; and the slot carries `.zIndex(isDragging ? 1 : 0)`, or the dragged part draws behind the slots to its right.

## Design system

`DesignTokens` and `ViewModifier.swift` hold spacing/color/typography/motion tokens and the glass-morphism modifiers (`glassStatusBorder`, `glassCapsuleBackground`, `glassCircleBackground`, `primaryActionCapsuleBackground`, `badgeStyle`). Prefer these over hardcoded styling. `CapsuleActionButton` is this vocabulary's one capsule button (`.glass`/`.primary`) — add a case rather than a fifth private button struct.

**There is a second vocabulary, and it is a known duplication rather than an accident.** `Palette` (hex colors, `accentDefault` green) and `Typography` (the `SudoVar` custom font) came in with How It Works and are what `HowItWorksOverlay`, `DialogueBox`, `StepBubble`, `RGBValueOverlay`, `PageSlider` and `ToolboxBar` are drawn in. New UI in that phase follows `Palette`/`Typography`; everything else stays on `DesignTokens`. Its button is `PillButton` — `.primary` (`backgroundLight` under black) or `.secondary` (`backgroundOverlay` under white), both from a Figma spec: 30×17 padding, 34pt corner radius, `Typography.caption` bold, `.glassEffect(.clear.interactive())`. It takes an optional `trailingSymbol` for chevrons — extend that rather than wrapping it in an `HStack`. `DialogueBox` renders copy through `LocalizedStringKey`, so a script can emphasise a term with markdown (`*color sensor*`). Match whichever vocabulary surrounds you; collapsing the two is worth doing, but as a deliberate follow-up, not halfway. The custom font is why `Martian/Info.plist` exists (`UIAppFonts` → `SudoVariable.ttf`), why the target sets `INFOPLIST_FILE`, and why `Info.plist` is listed in the synchronized folder's `membershipExceptions`.

**`Viewport.swift`** carries the vocabulary across devices — the `Palette`/`Typography` UI was drawn against a large iPad, and a landscape iPhone differs by more than 2×. `ContentView` publishes `\.viewportSize` (the whole window, safe areas included — the box `ARView.bounds` reports) and `\.layoutScale`, a clamped multiplier keyed off the window's **short edge** against an 820pt reference, so a rotation and a smaller device read alike. Wrap point values at the point of use — `scale(40)`, `scale.stroke(2)` (never thinner than a hairline), `Typography.caption(scale)`. Keep the design's own numbers as authored; **don't pre-scale a value and pass it down, or it gets scaled twice**. Nothing below `ContentView` should measure the device for itself. Layout a scale factor can't fix belongs to size classes: `HowItWorksOverlay` moves the RGB card and insets the step panel when `verticalSizeClass == .compact`; `DialogueBox` shrinks its avatar when `horizontalSizeClass == .compact`.

**Interactive controls must stay inside the safe area; only artwork may bleed under it.** Landscape-only means the Dynamic Island sits along a *long* edge and swallows anything near the leading or trailing edge — easy to miss on a large iPad, where the insets are small. Split the layers rather than dropping `.ignoresSafeArea()`: `RobotVisionOverlay` applies it to the visor artwork alone and draws Back in a sibling layer respecting the insets. `AssembleHereBadge` is full-bleed only because it is positioned from `BoardHintReading.point`, projected into `ARView.bounds`, and is artwork with nothing to tap.

## RealityKit content package

All 3D content lives in **one** local Swift package, `Martian/MartianContent`, holding a single Reality Composer Pro project. Its `Robot` scene carries the robot, the workspace table and the color-sensor components together. `martianContentBundle` is its `Bundle.module` accessor.

**The module is named `MartianContent`, not `Martian`** — the app target is itself `Martian`, and a module cannot import another module of its own name.

`Factory/Entity/MartianScene.swift` is the one place scene and prim names are written down: `Robot`, `robot_shem`, `Workspace_table`, the eight hunted parts (`Led_Lights`, `HeaderPin1`, `HeaderPin2`, `RangkaColor`, `Photodiode`, `FilterChip_Red/Green/Blue/Clear`, which `PartKind` maps onto, the two pins as one `headerPins` case), plus `ANCHOR_Assembly`, `Bayer_Filter`, the `BayerFilter` timeline, `TCS3200_Die`, the ending's `robot_assemble` prim with its `default subtree animation` and the `Robot_Rig` it is sized against, and `Light` — a stray Blender point light inside the filter's asset, pruned rather than dragged into the AR scene. A rename in Reality Composer Pro should be a one-line change there, not a hunt through the builders.

Two load paths, and the choice is about memory. `loadPrims(_:)`/`loadPrim(_:)` **clone** their prims out of a template loaded once and never handed out; `loadScene()` reads the asset afresh, and `detach(_:from:)` lifts named prims out of whatever scene it is given, keeping their transforms. **Prims taken out of one scene together still line up with one another**, because the scene is the frame their transforms are written in — the property the sensor assembly is built on, and one a clone keeps, since `clone(recursive:)` copies the same local transform along with the components (`AnimationLibraryComponent` among them, which is how the robot's idle survives). **A caller that prunes what it loads must keep using `loadScene()`**: `SensorAssemblyEntity` is the one that does, and putting the shared template through that would empty it for everyone else.

How It Works loads `BayerFilterAnimation` from the same package — five `Step<N>Components` groups and `Step2`/`Step4` timelines drive the explainer — plus the `Color Sensor [Completed]` usdz. It arrived from a separate `HowITWorks` package in `~/Downloads` and now lives in `MartianContent`. **Do not reintroduce that reference — a package path outside `Martian/` builds only on the machine that added it.** Stale `HowITWorks` paths in `Package.realitycomposerpro/ProjectData/main.json` are the editor's own bookkeeping and are harmless.

Editing the package has three steps that are easy to half-do, with quiet failure modes: the target name in `Package.swift` must match its `Sources/<name>/` directory; its product must be in the target's `packageProductDependencies` and Frameworks phase; **and** its folder name must appear in the `membershipExceptions` of the `Martian` folder's `PBXFileSystemSynchronizedBuildFileExceptionSet`. Miss the last and the synchronized group compiles the package's sources into the app target as well as the package.

**Never hand-edit `project.pbxproj` while Xcode is open.** Xcode flushes its stale in-memory copy back over the change — and when its cached package resolution no longer matches the file, it strips *all* product linkage rather than reverting the edit, taking unrelated packages down with it. Quit Xcode, edit, verify with `xcodebuild`, reopen.

## Testing on device

ARKit does not run on the simulator, so the AR phases need a real iPhone/iPad. One `#if DEBUG` launch argument (scheme → Run → Arguments): `-startPhase calibration` seeds `MissionViewModel.init(startingPhase:)` through `MissionPhase.debugOverride`, landing in any phase named case-insensitively. Release builds always start at `story`. It skips mission phases only, so you still tap Play — intentional, the title screen is not worth a bypass.

One `#if DEBUG` control sits in `AssemblyOverlay`, the longest phase: "Skip the hunt" under the parts counter, which leaves the remaining parts behind so the rest of the mission stays reachable.

## Orientation

The app is **landscape-only** on both iPhone and iPad (`INFOPLIST_KEY_UISupportedInterfaceOrientations_*` list `LandscapeLeft LandscapeRight` and nothing else). The How It Works UI — a wide dialogue card beside a portrait avatar, an RGB panel alongside — has nowhere to go in portrait, so don't add the key back without real portrait layouts for the phase overlays. Everything else about fitting the screen is `\.layoutScale` and the size classes, not orientation.
