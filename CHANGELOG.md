## Unreleased

- **Alerts** (General > Alerts, off by default): the player frame flashes once when health falls under a set threshold (optional sound), and an arrow beside each party or raid member out of range points at them when the game gives positions.

## Free Unit Frames 0.14.0

- **Secret values**: combo points stay visible in combat, no arithmetic is made on secret percents, and secret values are tested before nil checks.
- **Healer and charges**: a burst of events is handled in one pass, charge errors are logged, and the hover macro cancels a pending target.
- **Combat**: test mode ends when a fight starts, and the unit tooltip is owned by an unprotected frame.

## Free Unit Frames 0.13.0

- **PvP flag**: the faction PvP flag shows on the player and target frames. Indicators tab, "PvP flag" (size, anchor and offsets like the other icons).
- **Elite and rare marker**: an elite dragon (gold) or a rare dragon (silver) shows beside the target, focus and boss frames, and/or a gold or silver edge around the frame (Indicators tab, "Elite / rare", Outline). The name tag [classification] also writes Elite, Rare, Rare Elite or Boss.
- **Pet experience bar**: a thin bar under the pet frame shows your hunter pet's experience. Indicators tab, "Pet XP bar": on, height, width, colour, offsets, or free on the screen (drag it in unlock mode). Hidden when there is nothing to show.
- **Game's cast bar**: General tab, "Show the game's cast bar too" (off by default, as before). Changes apply after a /reload.
