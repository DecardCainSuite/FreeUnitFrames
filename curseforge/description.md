# Free Unit Frames — CurseForge

## Fields

- **Project name:** Free Unit Frames
- **Summary:** Fully customisable unit frames for player, target, focus, party, raid and bosses, with an ElvUI-style preset in one click.
- **Main category:** Unit Frames
- **Extra categories:** Combat, HUDs, Buffs & Debuffs
- **Logo:** `images/FreeUnitFrames-logo-1024.png` (the 400 px version is there if needed)

## Gallery (title — description)

1. `images/fuf_1_banner.png` — **Free Unit Frames** — Unit frames exactly the way you want them.
2. `images/fuf_2_ingame.png` — **The Free UI look, in one click** — Player, target, pet, party and cast bars with their auras, in test mode.
3. `images/fuf_3_options.png` — **Texts** — Add as many texts as you want, each with its own format, font, size, colour and outline.
4. `images/fuf_4_portraits_auras.png` — **Portraits and aura presets** — 3D, 2D or class portraits, inside or detached. Aura presets in one click.
5. `images/fuf_5_groups.png` — **Party, boss and raid** — Growth, spacing, sorting, range fading and test mode.
6. `images/fuf_6_aura_zones.png` — **Auras in zones** — Several groups of icons on one frame, each with its own place, size and limit.

---

## Description (paste into the Markdown editor)

# Free Unit Frames

**Unit frames for every unit — player to boss — that you can shape however you like, without installing a full UI suite.**

Free Unit Frames replaces the default unit frames with clean, flat frames built on oUF, the same library ElvUI uses. Every frame has its own size, position, bars, texts, portrait, auras, castbar and border, and everything is changed from a single options window with live results.

## One click to an ElvUI look

Not sure where to start? Open the options, click **Apply ElvUI dark** on the General page, and your player, target and target of target frames get the familiar dark ElvUI look: thin bars, class-coloured names, yellow levels, abbreviated health and mana. Then change anything you like.

There is a second preset, **Apply Free UI**: the look and the place of every frame, party and raid included, for the layout shared by the whole Free suite.

## What you can customise

| Area | What you get |
|---|---|
| **Frames** | Player, target, target of target, focus, focus target, pet, party, raid and boss. Size, scale (for all frames and per frame), position (drag and drop), opacity, border on or off per frame. |
| **Bars** | Health and power: textures, class or reaction colours, custom colours, background colour or tint, vertical or reversed fill, power bar on any side. |
| **Texts** | As many texts as you want per frame. Ready-made formats (name, level, health, percent, mana, target name…) or your own tags. Own font, size, colour, outline, anchor, offsets and max width for each. |
| **Portraits** | 3D model, 2D portrait or class icon. Inside the frame, behind the bars or detached at any size. 3D camera: zoom, distance, position, rotation, pause, background on or off. |
| **Auras** | Buffs and debuffs with presets: everything (Blizzard-like), mine only, others only, what I can dispel, raid-relevant, crowd control, defensive cooldowns, short effects… Then size, per row, growth, spacing, duration numbers, stacks and border colour by type. |
| **Aura zones** | A frame can show its auras in several groups, each with its place, size, direction and limits by kind: defensives, mine, crowd control, dispellable… The important kinds come first and an aura never shows twice. |
| **Buffs that matter** | Buffs you can purge from an enemy come first, with a violet edge. A row of your group's class buffs turns grey with a red edge when one is missing. Your weapon poisons and oils show with their time and charges. |
| **Castbar** | Size, offsets, icon, spell name, cast time, colours (including uninterruptible) and border. A failed or interrupted cast stays a moment in red, and the game's own cast bar is hidden while yours is on. |
| **Indicators** | Raid marker, leader, ready check, combat and resting icons, **group role** (tank, healer, damage), PvP flag, elite and rare marker, threat outline. |
| **Combo points** | Seven styles: bars, squares, circles, diamonds, stars, vertical, and animated tally marks drawn stroke by stroke (hand-drawn, pencil, chalk or plain lines). Colours, empty points, outline, animation, and placement on the player, the target or anywhere on screen. They refresh instantly when you change target. |
| **Pet happiness** | Hunter pet happiness as a face or a coloured dot, on the pet frame or anywhere on screen, optionally hidden while the pet is happy. A thin bar can show the pet's experience. |
| **Groups** | Party and raid headers, boss frames: growth direction, spacing, sorting by group, class or role, range fading, test mode to set them up without a group. **Invites, joins and leaves show at once, even in combat.** The game's own raid frames are hidden while yours are on. |

## Alerts

Off by default: General › Alerts. The player frame flashes when your health falls under the threshold you set, with an optional sound. An arrow beside each party or raid member out of range points at them when the game gives positions.

## Healer tools (work in progress)

Off by default: General › Healer. On party and raid frames, a spell for each click and modifier (left, right, middle, Shift / Ctrl / Alt), your class's dispel on one click, a coloured frame around a member who has something you can dispel, and up to three mouseover macros for your bars. Not yet tried in a real group: feedback welcome.

## Profiles

Each character (known by its full name) can use its own profile or share one. Create, copy, reset and delete profiles from the General page, and copy the look of one frame onto another in one click.

## Fonts

Around fifteen fonts come with the addon or the game, and every font list shows each font in its own typeface. **Want more fonts?** Install [SharedMedia Additional Fonts](https://www.curseforge.com/wow/addons/shared-media-additional-fonts) (or any LibSharedMedia font pack): its fonts appear automatically in the font lists of Free Unit Frames, Free Bars and Free Swing. If ElvUI is installed, its Expressway and Homespun fonts can be used too.

## Commands

- `/fuf` — open the options
- `/fuf unlock` — move the frames
- `/fuf test` — show test frames (party, raid, boss)
- `/fuf preset elvui` — apply the ElvUI-style preset
- `/fuf preset freeui` — apply the Free UI preset
- `/fuf reset` — reset all frames

## Free Hub

Free Unit Frames works on its own. With **Free Hub** installed, its options open inside the hub next to the other Free addons, and a single minimap button replaces theirs.

## Notes

- Built for WoW Forever. On this client, auras go through the game's own aura system: in test mode the buffs and debuffs are sample icons that show where they will appear.
- Not affiliated with ElvUI. Free Unit Frames embeds oUF (MIT licence, included in the download).
- Bug reports and ideas are welcome in the comments.
