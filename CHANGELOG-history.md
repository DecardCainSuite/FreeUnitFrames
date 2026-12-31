# Free Unit Frames — changelog

Newest first. Each release's notes come from `CHANGELOG.md` at the time it was published.

## Free Unit Frames 0.18.1

- **New icon**: the whole Free suite has new icons, one object per addon in the same colours, easier to tell apart in the AddOns list and in Free Hub.

## Free Unit Frames 0.18.0

- **Elite and rare marker**: works now. The dragon and the coloured outline never showed, on any frame. With the Free UI layout, the dragon sits on the free side of the frame instead of under the raid marker.
- **Incoming heals and shields**: shown in the health bar, after the health: your heals, the heals of others, then shields. A bright line at the end of the bar means the shield is larger than the missing health. Bars tab of each frame: turn them off or change their colours.
- **Threat number** (off by default): your threat on the target, the focus or a boss, in %, coloured like the game's threat warning. Indicators tab, "Show my threat in %". In a text of your own: [fuf:threat].
- **Threat glow on an enemy**: "Glow when you have threat" now follows your threat on that enemy, in a group or with a pet.
- **A display for each group size**: Party, Raid 10, Raid 20 and Raid 40, each with the number of players it starts from, its own size, spacing and layout, and its own place if you want one. The frames change by themselves when the group grows, in combat too. Raid card, Group tab. Nothing changes until you edit it; "Suggested sizes" gives larger frames to 10 players and smaller ones to 40.
- **Raid frames in a party**: set "From" to 2 on Raid 10 and turn Party off. This replaces "Only in raids of 6+"; if you had turned that off, your raid frames start from 2 players.
- **Level colour**: the level in a text now has the same colour as in the game (grey, green, yellow, orange, red). Mobs that should be green were shown in grey.
- **Shaman totems**: with buffs set to "mine", totem buffs are found by their spell, so they should no longer vanish when a totem is replaced. The same totem buff from another shaman of the group shows too.
- **Options window**: texts and buttons no longer cover each other (Healer, General and other pages), also when the window is narrow.
- **Castbar in class colour**: works on the target and the focus too.
- **Power bar**: energy and mana move smoothly on the single frames.

## Free Unit Frames 0.17.0

- **Aura zones** (Auras page, "Aura display: Zones"): a frame can show its auras in several groups, each with its place, size and direction, and a limit for each kind of aura (defensives, mine, crowd control, dispellable...). The important kinds come first and an aura never shows twice.
- **Free UI layout**: uses the zones on every frame. Yours sit against the frame, on the side of the centre of the screen; buffs over 2 minutes are left to the game's own buffs at the top right; party and raid members have fixed places for defensives, your heals and the debuffs that count.
- **Buffs you can purge**: when your class can remove them, they come first on an enemy target or focus, with a violet edge, whatever their duration.
- **Class buffs**: a row under the player frame shows the class buffs your group can give, grey with a red edge while one is missing. On party and raid frames, an icon marks who lacks a buff you can cast (out of combat).
- **Free UI layout**: keeps the font you already use.
- **Blocks** (the display used until now) are unchanged for your existing profiles. Fixed there: "Has an end" had no effect, and an aura could show twice when several types were ticked.
- **Drop-down lists in Free Hub**: clicking a line of an open list works again.
- **Icons with a duration and stacks** (poisons, auras): the two numbers no longer cover each other, on any icon size.
- **Preview beside Free Hub**: stays on the screen when there is no room next to the window.
- **Focus cast bar** (Free UI layout): sits under the focus frame instead of over it, where the spell name covered the unit's name. Existing profiles follow unless you moved or resized that bar.
- **Raids and battlegrounds**: the game's own raid frames are hidden while the raid frames of Free Unit Frames are on. The game's raid manager (markers, ready check) stays; turn the raid frames off and the game's come back.

## Free Unit Frames 0.16.0

- **Free UI layout**: the combo bar stays off when your Free Auras pack already shows the combo points.
- **Free UI layout, 1080p and 1200p screens**: the raid frames start above the chat, so a raid of 40 no longer covers it.

## Free Unit Frames 0.15.1

- **Raid and party frames**: loading the interface while already in a group (a /reload in a battleground or a raid) no longer draws the members as a staircase.
- **Battlegrounds**: frames are fully set up when the interface loads in a battleground. The "SetSize ... forbidden object" errors are gone; a change to the aura icons made there is applied when the game allows it.
- **Narrower options**: rows, tabs and the side list are tighter, so the options fit in a much smaller Free Hub window.

## Free Unit Frames 0.15.0

- **Fonts**: the default settings and the layout presets use Arial Narrow, a font of the game, instead of a font read from ElvUI. Saved settings keep their font.
- **Secret values**: the group-name tag returns a secret name untouched, and the mana-percent fallback does no arithmetic on secret values.
- **Right-click cancel**: a player whose freelook drag delay is set to 0 gets 0.001 (out of combat, that value only), and aura icons do not fail when the game refuses the mouse or cancel setting.
- **Healer**: a failed aura read keeps the dispel glow as it was, and the hover macro only edits a character macro, never a namesake in the account tab.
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

## Free Unit Frames 0.12.1

- **Party and raid frames in combat**: joining a group, a new member or a member leaving during a fight now shows on the frames at once instead of after the fight. The group header now stays shown inside its own container, and only that container is shown or hidden (as ElvUI and other full UIs do), so the game re-reads the group as soon as it changes, in combat too. The show/hide rule also reads the party and raid members themselves, because the game's "in a group" test keeps its pre-fight answer until the fight ends.
- **Clicks with "cast on key down"**: unit frames and healer click spells act on the mouse release even when that game option is on.
- **Hidden numbers in combat**: weapon enchant timers and poison charges keep showing when the game hides their values in a fight; name, colour, role and pet happiness texts check for hidden values before anything else; the dispel highlight no longer stops on a hidden debuff type.
- **Game's cast bar hidden**: while the player frame's own cast bar is on (and "Hide game frames" is on), the game's cast bar no longer shows as well (its "Interrupted" fade included); a failed or interrupted cast stays a moment on our bar in red.
- **Group growth**: changing the direction party or raid frames grow in no longer leaves frames at their old places.
- **Lighter auras**: buff and debuff rows are only pointed at a unit again when the unit changes.
- **Preview in combat**: the options preview waits for the end of the fight before resizing or showing itself.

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
