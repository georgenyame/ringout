# Ringout

A watchOS music ideation app. A beat-locked ball drives a four-on-the-floor kick while diatonic seventh-chord arpeggios play underneath — you shape the groove by placing bricks, cycling arpeggio patterns, and adjusting swing per chord.

## Overview

Ringout started as a brick-breaker game and pivoted into a **generative music tool**. The ball and bricks remain, but they are now musical instruments:

- The **ball** is a visual metronome — it hits the inner ring on every beat and triggers the kick drum.
- **Bricks** add syncopation: when the ball passes through one, you hear an early kick and the brick disappears.
- The **outer ring** tracks a four-chord progression across a 4/4 loop (8 segments, 2 per chord).
- **Arpeggio icons** and **swing %** controls in the donut zone let you customize each chord's melodic feel.

There is no score or fail state — it runs as a continuous loop you can play, pause, and reshape.

## Gameplay loop

```mermaid
flowchart LR
    Setup["Settings\nKey · Progression · BPM"] --> Play
    Play["Main screen\nKick + arpeggio loop"] --> Shape
    Shape["Tap bricks · cycle arp · adjust swing"] --> Play
    Play --> Setup
```

1. **Configure** — pick a major key, build a 4-chord diatonic-7th progression, set BPM (40–140).
2. **Play** — the transport starts: four-on-the-floor kick, continuous 8th-note arpeggio, chord changes every bar.
3. **Shape** — tap inside the inner circle to place up to 3 bricks (syncopated kicks), tap arpeggio icons to cycle patterns, tap swing % to bump feel (0–50%).
4. **Repeat** — the 4-bar progression loops; adjust anything live without stopping.

## Main screen

![Main screen — beat-locked ball, outer ring segments, arpeggio and swing controls](Designs/main-screen.png)

| Element | What it does |
| --- | --- |
| **Inner circle + ball** | Ball bounces on the beat; each inner-ring hit fires the kick drum. |
| **Outer ring (8 segments)** | Grey when idle, blue when active. Two segments per chord (beats 1–2, then 3–4). Full loop = 4 bars. |
| **Green bar icon** | Arpeggio order for that chord. **Tap** to cycle presets. |
| **Swing %** | How much the off-beat arpeggio note is delayed (0 = straight, 50 = max swing). **Tap** to bump +5%. |
| **Tap inside inner circle** | Place a brick (max 3). Tap an existing brick to remove it. |
| **Gear (top-left)** | Open settings. |
| **Play / Stop (top-right)** | Pause or resume the loop. |

### Arpeggio order presets

Each green bar icon reflects the current preset. Bar height maps to chord tone: shortest = root, tallest = 7th.

![Arpeggio order icon presets](Designs/arpeggio-order-icons.png)

| Preset | Order |
| --- | --- |
| Up | 1 → 3 → 5 → 7 |
| Down | 7 → 5 → 3 → 1 |
| 1-7-3-5 | 1 → 7 → 3 → 5 |
| 1-5-3-7 | 1 → 5 → 3 → 7 |
| 3-1-7-5 | 3 → 1 → 7 → 5 |

Tap an arpeggio icon to cycle through presets. Focus an icon or swing label and use the **Digital Crown** for fine adjustment.

## Settings

Swipe horizontally between three pages. **Done** on any page returns to the main screen.

### 1 · Key

![Settings — key selection](Designs/settings-1-key.png)

- Major keys only.
- C at the top; scroll the crown or tap a note to change the root.

### 2 · Progression

![Settings — chord progression builder](Designs/settings-2-progression.png)

- Four slots for your chord progression.
- Tap a slot, then tap a diatonic 7th chord (`Imaj7`, `ii m7`, `iii m7`, `IVmaj7`, `V7`, `vi m7`, `vii ø7`).
- Duplicates are allowed. Tap a filled slot again to clear it.

### 3 · BPM

![Settings — tempo](Designs/settings-3-bpm.png)

- BPM range: **40–140** (default 120).
- Time signature is always **4/4**.

## Requirements

- Xcode 16+
- watchOS 11+ simulator or device
- Apple Watch paired for on-device testing

## Getting started

```bash
git clone git@github.com:georgenyame/ringout.git
cd ringout
open ringout.xcodeproj
```

1. Select the **ringout Watch App** scheme.
2. Choose an Apple Watch simulator (or your paired watch).
3. Run (⌘R).

## Project structure

```
ringout/
├── Designs/                  # UI mockups (referenced in this README)
├── ringout Watch App/
│   ├── App/                  # AppModel, RootView
│   ├── Game/                 # RingoutScene, ball/brick physics
│   ├── Music/                # MusicEngine, MusicTheory, TonePlayer
│   └── Setup/                # PlayView, settings flow
├── ringout Watch AppTests/
├── ringout Watch AppUITests/
└── ringout.xcodeproj
```

## License

All rights reserved.
