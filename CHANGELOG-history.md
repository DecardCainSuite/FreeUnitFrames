# Free Unit Frames — changelog

Newest first. Each release's notes come from `CHANGELOG.md` at the time it was published.

## Free Unit Frames 0.12.0

- **Profiles under your full name**: names have a space on this server and the game gave the first name only, so two characters with the same first name (Decard Exe, Decard Cainn) shared their profile. Each character is now known by its full name and takes over the profile it had (its own copy when it was its old personal profile).
- **Windows in combat**: the options window closes when a fight starts and opens again when it ends (open in a fight, it could not be closed and Escape only emptied it).
- **Unlock all**: this addon's move mode now also opens and closes with Free Hub's "Unlock all frames" button (or /free unlock, /free lock); its own unlock stays as before.
- **Healer tools (work in progress, off by default)**: General › Healer. On party and raid frames: a spell for each click and modifier (left, right, middle, Shift / Ctrl / Alt), your class's dispel on one click (DISPEL), a coloured frame around a member who has something you can dispel, and up to three "mouseover" macros to put on your bars. Not yet tried in a real group.

## Free Unit Frames 0.11.0

- **Options window**: the tabs became a side list under the unit cards, with the path (unit › page) above the page; labels have a wider column and are cut with a tooltip instead of running under the controls.
- Profiles: a character whose realm the game never gives (seen on this server) keeps its own profile; the Free UI layout could land on a profile shared by such characters.
- Fix: the options preview no longer stops with an error when a sample text uses a value the game keeps hidden ("attempt to compare a secret string value").
- New role icon (tank, healer, damage) on group frames: Indicators tab, "Role". On by default for Party and Raid, can be turned on for any frame.
- Fix: inviting someone while in combat no longer leaves the party frames hidden until the fight ends. Group frames are now created ahead of time, out of combat.
- New layout preset "Free UI": sizes, places, colours, texts, auras, castbars and icons of every frame (General tab > Layout presets, or /fuf preset freeui). It replaces the settings of the current profile: make a new profile first to keep yours. Free UI puts the frames at the places computed for your screen in one go, class resource above the cast bar included.
- New texts: [fuf:hpshort] (156.4K), [fuf:perhpn] and [fuf:perppn] (percent as a number; power hidden when empty or full), [fuf:perppnc] (in the power colour), [fuf:targetnamec], [fuf:name5] / [fuf:name10] (short names for friends), [fuf:healermana] and [fuf:pethappy].
- New settings used by the preset: opacity of the health fill, castbar background colour and spark, mana colour, role icon for tanks and healers only.

## Free Unit Frames 0.11.0

- **Options window**: the tabs became a side list under the unit cards, with the path (unit › page) above the page; labels have a wider column and are cut with a tooltip instead of running under the controls.
- Profiles: a character whose realm the game never gives (seen on this server) keeps its own profile; the Free UI layout could land on a profile shared by such characters.
- Fix: the options preview no longer stops with an error when a sample text uses a value the game keeps hidden ("attempt to compare a secret string value").
- New role icon (tank, healer, damage) on group frames: Indicators tab, "Role". On by default for Party and Raid, can be turned on for any frame.
- Fix: inviting someone while in combat no longer leaves the party frames hidden until the fight ends. Group frames are now created ahead of time, out of combat.
- New layout preset "Free UI": sizes, places, colours, texts, auras, castbars and icons of every frame (General tab > Layout presets, or /fuf preset freeui). It replaces the settings of the current profile: make a new profile first to keep yours. Free UI puts the frames at the places computed for your screen in one go, class resource above the cast bar included.
- New texts: [fuf:hpshort] (156.4K), [fuf:perhpn] and [fuf:perppn] (percent as a number; power hidden when empty or full), [fuf:perppnc] (in the power colour), [fuf:targetnamec], [fuf:name5] / [fuf:name10] (short names for friends), [fuf:healermana] and [fuf:pethappy].
- New settings used by the preset: opacity of the health fill, castbar background colour and spark, mana colour, role icon for tanks and healers only.

## Free Unit Frames 0.10.1

- Turning combo points off now hides them for good (they could come back in combat with a target).
- "Reset tab" on the Happiness tab now resets the happiness icon, and the Indicators tab no longer resets it.
- Fresh installs: the default positions are now measured from the centre of the screen and fit a 1920×1080 screen (they were set for a very wide screen and could end up off screen).
- Cleanup: an unused copy of a shared library is no longer shipped.

## Free Unit Frames 0.10.0

- New **combo point styles**, including animated hand-drawn sticks.
- Combo points refresh instantly when you change target.
- New **Combo points** tab in the Player and Target options.
- Pet **happiness** icon on the pet frame.

Older versions: see the file list on CurseForge.
