# How It Works — Architecture Guide

This document explains how the **How It Works** feature is put together: the AR colour-sensor
explainer that lets a user aim at a real surface, lock its colour, and then walk through five
steps showing how an RGB colour sensor turns light into a colour reading.

It covers what each layer owns, how they talk to each other, and the non-obvious rules that
keep the AR content behaving. Those rules used to live as inline comments; they are recorded
here instead so the code can stay clean without losing the reasoning.

---

## 1. Layers at a glance

| Layer | Location | Responsibility |
|---|---|---|
| **View** | `Features/HowItWorks/View/` | SwiftUI surface. Renders panels and buttons, hosts `ARView`. Holds no AR logic. |
| **ViewModel** | `Features/HowItWorks/ViewModel/` | Owns the feature's state machine and published values. Translates user intent into service calls. |
| **Model** | `Models/` | Plain value types: `RGBReading`, `SensorState`, `ExplainStepContent`. No behaviour. |
| **Service** | `Services/` | Stateful helpers that talk to ARKit and own scene mutation. |
| **Entity** | `AR/Entity/` | Factories that *build* and *animate* RealityKit entities. Where the 3D content comes from. |
| **Component** | `AR/Component/` | Small data structs attached to entities. Pure data, no logic. |
| **System** | `AR/System/` | Per-frame logic that reads components and applies them to entities. |

The dependency direction is one-way:

```
View → ViewModel → Service → Entity factory → RealityKit scene
                                    ↑
                     Component ← System (per frame)
```

Nothing below the ViewModel knows the ViewModel exists.

---

## 2. Component / System split

This is the part most worth understanding, because it explains why some visual state is set
directly and other state is not.

**Components are data. Systems apply that data every frame.** A system runs on RealityKit's
update tick and overwrites whatever it owns.

| Component | System | What the system does each frame |
|---|---|---|
| `ExplainStepComponent` (`currentStep`) | `ExplainStepVisibilitySystem` | Reads the current step number |
| `ExplainStepVisibilityComponent` (`minStep`, `maxStep`) | `ExplainStepVisibilitySystem` | Sets `entity.isEnabled = visibility.isVisible(at: currentStep)` |
| `RotatableComponent` (`rotation`) | `RotationSystem` | Sets `entity.transform.rotation` |
| `ZoomableComponent` (`scale`, `gain`, `isAnimating`) | `ZoomSystem` | Sets `entity.transform.scale`, skipped while `isAnimating` |
| `SurfaceTrackingComponent` (`currentTransform`, `isTracking`) | `SurfaceTrackingSystem` | Moves the reticle to the raycast hit, hides it when not tracking |

> **Rule: never set a property a system owns.**
> Assigning `entity.isEnabled` from outside is pointless for any entity carrying
> `ExplainStepVisibilityComponent` — the system reassigns it on the next tick. To hide such an
> entity, change its component instead. The same applies to rotation, scale, and the reticle
> transform.

All systems are registered once in `ECSBootstrap.registerAll()`, called from
`ColorSensorARViewContainer.makeUIView`.

### Step-scoped visibility

`ExplainStepVisibilityComponent` has an **optional upper bound**:

- `minStep: 1` alone → visible from step 1 onward (appears and stays).
- `minStep: 1, maxStep: 1` → visible **only** on step 1.

The incident light cones use the bounded form so they disappear once the user leaves step 1.
`minStep` on its own cannot express "this step only", because `1` matches every later step.

---

## 3. The state machine

`SensorState` has three cases, and the whole feature is driven by transitions between them.

```mermaid
stateDiagram-v2
    [*] --> aiming
    aiming --> surfaceLocked : lockSurface()
    surfaceLocked --> explaining : enterExplain()
    explaining --> explaining : nextStep() / prevStep()
    surfaceLocked --> aiming : reset()
    explaining --> aiming : reset()

    note right of aiming
        Reticle raycasts every frame.
        Live RGB sampled from camera.
    end note

    note right of surfaceLocked
        Colour frozen, sensor model placed.
        Reticle paused.
    end note

    note right of explaining
        Zoomed to 5x, light path added.
        Steps 1-5 drive the AR content.
    end note
```

| State | What is live | What the user sees |
|---|---|---|
| `aiming` | `SurfaceReticleService` raycasting, `ColorSamplingService` sampling every frame | Reticle + live RGB panel |
| `surfaceLocked` | Nothing sampling; sensor model anchored | Sensor model + intro bubble |
| `explaining` | Step content driven by `explainStep` | Step panel + step-specific AR content |

---

## 4. End-to-end flow

```mermaid
flowchart TD
    A[HowItWorksView] -->|owns| B[ColorSensorViewModel]
    A -->|hosts| C[ColorSensorARViewContainer]
    C -->|makeUIView| D[ARView]
    C -->|ECSBootstrap.registerAll| S[Systems registered]
    C -->|ARSessionDelegate didUpdate frame| B

    B -->|onFrameUpdate| E[ColorSamplingService]
    E -->|RGBReading| B
    B -->|attach| F[SurfaceReticleService]
    F -->|writes currentTransform| G[SurfaceTrackingComponent]
    G --> H[SurfaceTrackingSystem]
    H -->|moves| I[Reticle entity]

    B -->|lockSurface| J[SensorPlacementCoordinator]
    J -->|place| K[SensorEntityFactory]
    J -->|makeSnapshotPlane| L[SurfaceSnapshotService]
    B -->|enterExplain| J
    J -->|showLightPath| M[LightPathEntityFactory]
    M --> N[LightRayAssetFactory]
    J -->|loadStepTimelines| O[StepTimelineFactory]
    B -->|applyExplainStep| J
    J -->|step 3| P[BayerFilterStepFactory]
    P --> Q[BayerStepAnimator]
```

### Frame loop (state = `aiming`)

1. `ARSession` delivers a frame to `ColorSensorARViewContainer.Coordinator`.
2. The coordinator forwards `frame.capturedImage` to `ColorSensorViewModel.onFrameUpdate`.
3. `ColorSamplingService.sampleCenterRGB` averages an 11×11 pixel block at the frame centre and
   converts YCbCr → RGB.
4. The result is published as `liveRGB`; SwiftUI re-renders the colour panel.
5. Independently, `SurfaceReticleService` raycasts from the screen centre and writes the hit
   transform into `SurfaceTrackingComponent`. `SurfaceTrackingSystem` moves the reticle there.

### Locking a surface

```mermaid
sequenceDiagram
    participant V as HowItWorksView
    participant VM as ColorSensorViewModel
    participant R as SurfaceReticleService
    participant PC as SensorPlacementCoordinator
    participant SF as SensorEntityFactory
    participant AR as ARView.scene

    V->>VM: lockSurface()
    VM->>R: currentTransform
    R-->>VM: simd_float4x4
    VM->>VM: lockedRGB = liveRGB, state = .surfaceLocked
    VM->>R: pause()
    VM->>PC: place(color:sensorDistance:at:pixelBuffer:in:)
    PC->>AR: session.add(ARAnchor)
    PC->>SF: make(color:sensorDistance:)
    SF-->>PC: sensor body entity
    PC->>PC: wrap in content + group, install gestures
    PC->>AR: scene.addAnchor(anchor)
```

The entity hierarchy built here matters for gestures:

```
AnchorEntity (pinned to ARAnchor)
└── group (ModelEntity)          ← RotatableComponent, rotated by pan
    └── content (Entity)         ← ZoomableComponent, scaled by pinch
        ├── sensor body          ← from "Color Sensor [Completed].usdz"
        ├── surface snapshot     ← camera frame texture
        ├── incident cones       ← step 1
        ├── reading spot         ← step 2+
        ├── reflected ray        ← step 3+
        └── BayerFilterAnimation scene   ← steps 2-5 (RCP asset)
```

`content` is offset by `-center` and `group` by `+center`, so rotation happens about the
assembly's visual centre rather than the anchor point.

### Entering explain mode

```mermaid
sequenceDiagram
    participant VM as ColorSensorViewModel
    participant PC as SensorPlacementCoordinator
    participant LP as LightPathEntityFactory
    participant ST as StepTimelineFactory

    VM->>PC: setZoom(5)
    VM->>VM: explainStep = 1, state = .explaining
    VM->>PC: showLightPath(reflectedColor:sensorDistance:)
    PC->>LP: make(...)
    LP-->>PC: cones + spot + reflected ray
    PC->>PC: store lockedReading, attach entities
    VM->>PC: loadStepTimelines()
    PC->>ST: loadScene()
    ST-->>PC: BayerFilterAnimation entity
    PC->>ST: captureBaseline(of: scene)
    PC->>ST: showOnlyStepComponents(0)
    VM->>PC: applyExplainStep(1)
```

---

## 5. What each step does

`applyExplainStep(_:)` in `SensorPlacementCoordinator` is the single entry point. Every step
change runs the same sequence:

```mermaid
flowchart TD
    A[applyExplainStep step] --> B[applyLightRayLoop step]
    B --> C[stopAllTimelines]
    C --> D[restoreBaseline]
    D --> E[showOnlyStepComponents step]
    E --> F[applyBayerStep step]
    F --> G{timeline mapped?}
    G -->|step 2 or 4| H[playTimeline looping]
    G -->|otherwise| I[done]
```

| Step | Content source | Mechanism |
|---|---|---|
| 1 — Shine the light | Procedural cones from RCP `LightRay` | `LightRayAssetFactory.playShineInLoop`, only while step == 1 |
| 2 — Light bounces back | Authored RCP timeline `Step2` | `StepTimelineFactory.playTimeline(looping: true)` |
| 3 — Detect the colours | **Built in code** from RCP assets | `BayerFilterStepFactory` + `BayerStepAnimator` |
| 4 — Turn light into signals | Authored RCP timeline `Step4` | `StepTimelineFactory.playTimeline(looping: true)` |
| 5 — Know the colour | Static `Step5Components` | Visibility only |

### Why `restoreBaseline` exists

A Reality Composer Pro timeline animates entities with absolute `moveTo` actions. Stopping one
part-way leaves its targets wherever the tween had dragged them, and a `moveTo` interpolates
**from the entity's current transform** — so replaying a step from a half-finished pose starts
in the wrong place and never looks like it ran from the beginning.

`StepTimelineFactory.captureBaseline` snapshots every entity's transform and `isEnabled`
immediately after load, and `restoreBaseline` rewinds to it before each step plays.

> **Consequence:** anything staged outside the authored pose must be re-applied on every step
> entry, not just once at build time. `BayerFilterStepFactory.applyGroupVisibility` exists for
> exactly this reason — it re-applies group scale, rotation, filter position, light stripping,
> and the hidden `LightNotThrough` bars after each rewind.

---

## 6. Step 3 in detail — the dynamic RGBW mosaic

Step 3 is the only step generated at runtime, because the number of bars passing through the
filter has to follow the colour the user actually locked.

### Why not the authored timeline

The authored `Step3_*` timelines send **all** bars through and tint them one colour, which
reads as "the filter dyes the light". Physically a colour filter array *selects*: a cell only
passes the band its own filter matches. So the count of bars getting through each colour is the
whole lesson, and it must be computed, not baked.

### The asset is a 64-cell RGBW mosaic

`Step3Components` contains four groups — `Light_Red`, `Light_Green`, `Light_Blue`,
`Light_White` — each holding 16 arriving bars and 16 coloured bars. These are **not four
alternative versions of the same grid**. Each group is offset by half the bar pitch:

| Group | Offset (x, z) |
|---|---|
| `Light_Blue` | (0, 0) |
| `Light_White` | (−0.013, 0) |
| `Light_Green` | (0, +0.013) |
| `Light_Red` | (−0.013, +0.013) |

Interleaved, they form a single **8×8 grid of 64 cells, 16 per colour**, in a repeating 2×2
RGBW tile. The pattern therefore comes from the asset and is never hardcoded.

The filter asset is `bayer_filter.usdz`, whose mesh is named `RGBWFilter` and whose texture is
a red/green/blue/white palette — an RGBW array as used by sensors like the TCS34725, where the
clear cell passes every wavelength and represents the "total light" channel.

### How many bars pass

```
red   cells passing = round(r / 255 × 16)
green cells passing = round(g / 255 × 16)
blue  cells passing = round(b / 255 × 16)
clear cells passing = round((r + g + b) / (3 × 255) × 16)
```

| Colour | RGB | R | G | B | W | Total through |
|---|---|---|---|---|---|---|
| Purple | (200, 50, 200) | 13 | 3 | 13 | 9 | 38 / 64 |
| Red | (230, 20, 20) | 14 | 1 | 1 | 6 | 22 / 64 |
| Yellow | (240, 220, 30) | 15 | 14 | 2 | 10 | 41 / 64 |
| Black | (10, 10, 10) | 1 | 1 | 1 | 1 | 4 / 64 |

`spreadIndices` picks the passing cells at even intervals so they scatter across the mosaic
rather than bunching into the first rows.

### Build and animation

`BayerFilterStepFactory.make` clones nothing — the 64 coloured bars already exist at the right
positions with the right materials, so it only decides which are enabled. It pairs each
arriving bar with the coloured bar under the same cell **by nearest (x, z) position, not array
index**, because the two groups were authored separately and their child order need not agree.

`BayerStepAnimator` then runs a three-phase cycle:

```
t = 0.0   reset      all bars to captured base transforms
t = 0.0   phase 1    64 white bars descend to the filter        (1.8 s)
t = 1.8   phase 2    passing → colour bar takes over, continues (1.8 s)
                     blocked → white bar collapses onto filter
t = 3.6   hold                                                   (0.9 s)
t = 4.5   repeat
```

---

## 7. Invariants worth keeping

These are the rules that caused real bugs during development. Breaking one of them produces a
subtle visual failure rather than a crash.

**Never re-read a transform that is being animated.**
`move(to:)` drives the transform continuously; reading it mid-tween returns an intermediate
value. Capture the resting transform once (`baseTransforms`, `baseHalfHeights`,
`loopFullScaleY`) and always derive from that. This bug appeared twice: light cones that shrank
by half on every step revisit, and coloured bars that jumped back up at handoff.

**Never guess a reset value.**
`reset()` must restore the *stored* transform, not an assumed default. Hardcoding `scale.y = 1`
silently squashed bars whose authored scale was `3`.

**Never animate a scale axis to exactly 0.**
A zero scale makes the transform matrix singular; decomposing it back into rotation + scale
normalises a zero-length basis vector, and the resulting rotation is arbitrary — the object
visibly spins as it flattens. Clamp to `minimumSquashScale` and use
`hideBlockedBarsAfterSquash` when the object should disappear entirely.

**Scale about the right pivot.**
Scaling happens about the entity's origin, which for these cubes is their centre. To collapse a
bar onto its bottom face, drop the centre by the height lost: `translation.y -= halfHeight × (1 − factor)`.

**Guard delayed work with a generation token.**
Every `start`/`stop` increments a counter; scheduled closures compare against it before
running. Without this, leaving a step mid-cycle lets a stale closure fire later and animate
content for a step the user already left.

**Look up prims by explicit path, not by name.**
`findEntity(named:)` searches the whole subtree, and names repeat across the scene — `Bar_Red`
exists under both `Step3Components` and `Step4Components`. Walk the exact child path instead.

**Timelines are keyed by prim path, not by name.**
Every compiled Reality Composer Pro animation reports `name == "group"`. The useful identifier
is the `AnimationLibraryComponent` dictionary key, e.g. `/Root/Step2`. Also note the library
lives on a **nested** entity — `Entity(named:)` returns a wrapper, so `availableAnimations` on
the root returns an empty array. RCP additionally emits a `<name>__auto_generated_looping` twin
for each timeline.

**Strip lights that ship inside imported assets.**
`bayer_filter.usdz` was exported from Blender with the scene's default lamp still in it — a
`SphereLight` at `/root/Light/Light`, intensity 318. RealityKit imports it as a real light, so
showing step 3 floods the entire AR scene. `stripLights` removes it, scoped to
`Step3Components` so that step 1's deliberate `SpotLightComponent` survives.

**Measure geometry instead of deriving it.**
The filter prim carries a compound rotation that maps its plate normal onto Y, so its effective
height cannot be reasoned about from raw scale values. `resolveIncomingTravel` measures with
`visualBounds(relativeTo: step3)` — in the group's local space, which means the group's own
scale and rotation are factored out and the travel distance stays valid at any `groupScale`.

---

## 8. File reference

### `AR/Component/`

| File | Purpose |
|---|---|
| `ExplainStepComponent` | Holds `currentStep` on the content root; the single source of truth the visibility system reads |
| `ExplainStepVisibilityComponent` | Per-entity `minStep` / optional `maxStep` window |
| `RotatableComponent` | Target rotation written by the pan gesture |
| `ZoomableComponent` | Target scale written by the pinch gesture, plus an `isAnimating` guard |
| `SurfaceTrackingComponent` | Raycast configuration and latest hit transform |

### `AR/System/`

| File | Purpose |
|---|---|
| `ECSBootstrap` | Registers every system once |
| `ExplainStepVisibilitySystem` | Applies the step window to entity visibility |
| `RotationSystem` / `ZoomSystem` | Apply gesture state to transforms |
| `SurfaceTrackingSystem` | Positions the reticle, hides it when tracking stops |

### `AR/Entity/`

| File | Purpose |
|---|---|
| `SensorEntity` | Loads and scales the sensor body from USDZ |
| `LightPathEntity` | Builds the step 1–3 procedural light path |
| `LightRayAssetEntity` | Extracts the light-ray cone from the RCP scene, runs its shine loop |
| `StepTimelineEntity` | Loads the RCP scene, finds and plays authored timelines, captures/restores the baseline |
| `BayerFilterStepEntity` | Builds step 3's mosaic from the locked reading; all staging tunables live here |
| `BayerStepAnimator` | Runs the step 3 three-phase cycle |
| `RingMaterialFactory`, `ReticleEntity`, `SurfaceSnapshotEntity`, `RobotEntity` | Smaller visual helpers |

### Related files outside `AR/`

| File | Purpose |
|---|---|
| `Services/SensorPlacementCoordinator` | Owns the placed scene, gestures, and per-step orchestration |
| `Services/SurfaceReticleService` | Per-frame raycast feeding `SurfaceTrackingComponent` |
| `Services/ColorSamplingService` | Centre-pixel YCbCr → RGB sampling |
| `Services/SurfaceSnapshotService` | Turns a camera frame into a texture |
| `Features/HowItWorks/ViewModel/ColorSensorViewModel` | State machine and published values |
| `Features/HowItWorks/View/HowItWorksView` | SwiftUI panels and step navigation |
| `Features/HowItWorks/View/ColorSensorARViewContainer` | `UIViewRepresentable` bridge, ARSession delegate |
| `Models/ExplainStep` | Step titles and copy |

---

## 9. Extending it

**Adding a step timeline.** Author it in Reality Composer Pro under `Root`, then map the step
number to its name in `SensorPlacementCoordinator.timelineName(for:)`. Nothing else changes.

**Making an entity step-scoped.** Attach `ExplainStepVisibilityComponent(minStep:maxStep:)`.
Do not touch `isEnabled` yourself.

**Retuning step 3.** Every knob is a `static var` at the top of `BayerFilterStepFactory`:
`groupScale`, `groupPosition`, `groupRotationDegrees`, `filterPosition`, `throughTravel`,
`blockedSquashFactor`, and the phase durations. `autoAlignBarsToFilter` keeps the bars landing
on the filter surface as you move it, so the two do not need tuning in lockstep.

**Positioning the step 3 light wave.** Do not hand-tune it. `LightWaveStageFactory.alignBeamToFilter`
measures the gap between the surface snapshot and the filter's resting bounds and fits the beam
into it, so it tracks `filterPosition` and `groupScale` automatically. Only `beamSurfaceGap` and
`beamFilterGap` are meant to be adjusted; the `beamHeight` / `position` in `stages[3]` are a
fallback for when alignment is switched off.

Alignment is **opt-in per stage** via `LightWaveStage.alignsToFilter`, and only step 3 sets it.
`filterRestBounds` is a static measured in `Step3Components` local space, so letting any other
stage read it would place that stage's beam from a foreign coordinate space — step 2's wave
would silently move the first time the user visited step 3 and came back. `applyBayerStep`
also clears the bounds on leaving step 3, so a stale value cannot outlive the step.

Two traps live here. `Step3Components` carries a **180° flip about X**, so a larger local `y`
puts an entity *lower* in the world and the filter's world-facing underside is its local
`max.y` — `alignBeam` derives the side from geometry rather than assuming it. And the surface
snapshot is **not** part of step 3: it is a sibling of the timeline scene, pinned at content
`y = 0.001` by `SurfaceSnapshotEntity`, so nothing you change inside `Step3Components` moves it.

**Order of operations in `applyExplainStep`.** `LightWaveStageFactory.apply` must run *after*
`applyBayerStep`. `restoreBaseline` rewinds the filter to its authored pose on every step
entry, and only `BayerFilterStepFactory.applyStaging` moves it back to `filterPosition` —
aligning the beam before that would measure the wrong pose. `applyStaging` caches
`filterRestBounds` at that moment precisely so the beam can be aligned against a resting
filter rather than one mid-entrance-tween.
