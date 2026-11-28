# Supersta' Convincin' Sta'

Step into the shoes of a groom determined to marry his beloved. Although, to reach the wedding, you must first travel down the wedding path and convince four key members in a set of rapid-fire minigames before the fuse runs out.

Built with Godot Engine 4.4.

## Overview

In **Supersta' Convincin' Sta'**, you play as a determined groom on a mission to marry the love of his life. Before the wedding can happen, you must walk "The Wedding Path" and win over her skeptical family members through rapid-fire, WarioWare-inspired mini-challenges.

Convince the Broker Uncle, Mother, Father, and the Bride along the way to earn their blessings and make it to the wedding stage.

## The Encounters

### 1. Broker Uncle — Flood of Proposals
Broker Uncle is flooding you with unwanted matrimonial biodatas.
- **Objective:** Swiftly reject every absurd proposal before the timer burns down.

### 2. Bride's Mother — Laundry Rush
Mother tests your domestic skills before handing over her daughter.
- **Objective:** Drag and fold clothes into the laundry basket before time expires.

### 3. Bride's Father — Manual Transmission Trial
Father insists every real partner must know how to handle a stick-shift car.
- **Objective:** Shift to the requested gear order quickly and accurately.


### 4. The Bride & Brother — A Sweet Catch
To convince the Bride, you must survive her hyperactive younger brother's snack barrage.
- **Objective:** Catch falling sweets (ladoos and pedas) while dodging incoming flip-flops (*chappals*) and cricket bats.

## Development & Setup

### Prerequisites
- **Godot Engine 4.4** (Standard / Official release)

### Running Locally
1. Clone the repository:
   ```bash
   git clone https://github.com/your-username/superstar-convincing-star.git
   ```
2. Open Godot Engine and choose **Import**.
3. Select `project.godot` inside the cloned directory.
4. Press **F5** (or click the Play icon) to start from `res://scenes/main/TitleScreen.tscn`.

### Project Structure
- `assets/`: Custom pixel art character sprites, overworld tiles, icons, and audio files.
- `scenes/`: Scene trees separated by encounter, story cutscenes, UI components, and the overworld map.
- `scripts/`: Modular GDScript files handling gameplay logic, dialogue sequencing, and global state.
- `resources/`: Shared font assets and audio bus layouts.

---

## License & Credits

- **Font:** Kenney Pixel (CC0 1.0 Universal / Public Domain).
- **Artwork & Audio:** All original custom assets created for Supersta' Convincin' Sta'.
