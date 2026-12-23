# Audiobookshelf client: Phase 2 design system

23 December 2026. Awaiting approval; no application code has been written.

- **See it:** [design-preview.html](../design/design-preview.html) shows the main screens in light and dark.
- **Exact values:** [tokens.json](../design/tokens.json) is the source of truth. The app theme will be generated from it. If this document and the file ever disagree, the file wins.

## 1. Principles

1. **Covers bring the color.** The interface is neutral, with one accent. Now Playing takes its color from the book.
2. **One main action per screen.** It is filled with the accent. Everything else is quieter.
3. **Space before lines.** Group with spacing first, then background, then a separator.
4. **Same parts, different density.** Phones get larger type and touch targets. Desktop gets tighter rows, hover states and a keyboard.

Apple's SF Pro font and SF Symbols icons are licensed for Apple platforms. We use **Inter** and **Material Symbols Rounded** (weight 400, optical size 24), both bundled so the app looks right offline.

## 2. Color

| Token | Light | Dark (desktop) | OLED (phone) | Use |
|---|---|---|---|---|
| `canvas` | #FFFFFF | #1C1C1E | #000000 | Main background |
| `grouped` | #F5F5F7 | #161618 | #000000 | Background behind cards |
| `surface` | #FFFFFF | #262628 | #1A1A1C | Cards |
| `raised` | #FFFFFF | #303033 | #262628 | Menus, sheets, mini player |
| `sidebar` | #F0F0F3 | #242427 | #000000 | Desktop sidebar |
| `fill` | #E9E9ED | #343438 | #29292C | Search, chips, secondary buttons |
| `fillStrong` | #DCDCE2 | #444449 | #3A3A3E | Progress track, segmented control |
| `separator` | #DEDEE3 | #3A3A3E | #2C2C2F | Hairlines |
| `controlBorder` | #85858C | #85858C | #7E7E85 | Outlines that must be visible |
| `text` | #1D1D1F | #F5F5F7 | #F5F5F7 | Titles, body |
| `textSecondary` | #5C5C63 | #B4B4BB | #B4B4BB | Authors, details |
| `textTertiary` | #68686F | #A0A0A8 | #98989F | Hints, idle icons |
| `accent` | #006C84 | #5CCBE2 | #5CCBE2 | Main action, progress, selection |
| `onAccent` | #FFFFFF | #00252E | #00252E | Text on accent |
| `accentSoft` | #DDF0F4 | #143C46 | #10343D | Selected row or chip |
| `onAccentSoft` | #00566A | #A5E6F4 | #A5E6F4 | Text on it |
| `success` | #1F7A3D | #5DD27E | #5DD27E | Finished |
| `warning` | #8F5600 | #F2B04A | #F2B04A | Offline, unsynced |
| `danger` | #C4281C | #FF8278 | #FF8278 | Delete, failed |
| `onDanger` | #FFFFFF | #3A0400 | #3A0400 | Text on danger |

The app follows the system theme by default, with Light and Dark overrides. Phones use the OLED set for dark.

**Contrast, by calculation:** text, accent and status colors reach at least 4.5:1 on every background above. The lowest is `success` in light mode, at 4.72:1. `controlBorder` reaches at least 3.37:1. `separator` and `fill` are decorative and never the only sign of a control. Color never carries meaning alone; an icon or word goes with it.

### Now Playing backdrop

1. Shrink the cover to 64 × 64 and group its colors in OKLCH.
2. Pick up to 3 main colors at least 25° apart in hue.
3. Keep each hue. Limit chroma to 0.12, and lightness to 0.34–0.44 in light mode or 0.20–0.30 in dark mode.
4. Paint them as large, soft gradients. Cross-fade over 600 ms when the book changes.

The limits keep the backdrop deep enough for white text on **any** cover. Across all 360 hues, white reaches at least 6.85:1 and secondary white (80%) at least 5.0:1. Grey covers stay grey. Books with no cover use a fixed slate set. Colors are calculated once per cover and stored in the database.

### Translucent materials

| Material | Blur | Tint | Light | Dark | Where |
|---|---|---|---|---|---|
| Bar | 24 | `canvas` | 78% | 72% | Tab bar, scrolled toolbar |
| Player | 30 | `raised` | 82% | 78% | Mini player |
| Menu | 30 | `raised` | 90% | 88% | Menus, sheets |

Blur only over scrolling content, with at most two blurred layers on screen. Materials become solid when the system asks for less transparency or high contrast, and on phones that cannot keep up.

## 3. Typography

Sizes are size/line height in logical pixels.

| Style | Mobile | Desktop | Weight | Tracking | Use |
|---|---|---|---|---|---|
| `display` | 34/41 | 32/38 | 700 | -0.022 em | Page title before scrolling |
| `title1` | 28/34 | 24/30 | 700 | -0.020 em | Book title on its page |
| `title2` | 22/28 | 20/26 | 650 | -0.017 em | Section title |
| `headline` | 17/22 | 15/20 | 600 | -0.010 em | Row title |
| `body` | 17/24 | 15/22 | 400 | -0.010 em | Descriptions |
| `callout` | 15/20 | 14/19 | 400 | -0.006 em | Supporting text, sidebar |
| `subhead` | 14/19 | 13/18 | 500 | -0.003 em | Authors, grid titles |
| `caption` | 13/17 | 12/16 | 500 | 0 | Times, counts, tab labels |

- Times and statistics use fixed-width digits, so they do not jiggle as they count.
- Grid titles take one line; book pages take up to three. Full titles appear in tooltips on desktop.
- Text follows the system size setting. Up to 130% the layout holds. Beyond that, to 200%, grids drop columns and rows grow. Text is never cut to fit a fixed height.
- Descriptions are at most 70 characters wide.

## 4. Spacing, shape and layout

**Spacing (4-point grid):** 4, 8, 12, 16, 20, 24, 32, 40, 48, 64.

| Radius | Value | | Radius | Value |
|---|---|---|---|---|
| Small | 6 | | Small cover | 6 |
| Buttons, inputs | 10 | | Grid cover | 10 |
| Cards, mini player | 14 | | Now Playing cover | 14 |
| Sheets | 20 | | Chips | Full |

| Shadow | Value |
|---|---|
| Cover | 0 6 16, black 18% |
| Now Playing cover | 0 24 60, black 35% |
| Mini player | 0 8 30, black 16% |
| Menu | 0 12 40, black 22% |

In dark modes, the mini player and menus also get a 1 px separator outline, because shadows barely show.

| Window width | Navigation | Page margin | Smallest grid cover |
|---|---|---|---|
| Compact, 0–599 | Bottom tabs | 20 | 104 |
| Medium, 600–1023 | Collapsed sidebar, 72 | 24 | 160 |
| Expanded, 1024+ | Sidebar, 240 | 28 | 160 |

Layout follows the **window width**, not the device, so tablets and narrow desktop windows work without extra designs. Content stops growing at 1440. The smallest desktop window is 480 × 640.

## 5. Motion and haptics

| Spring | Response, damping | Stiffness, damping coefficient | Use |
|---|---|---|---|
| Snappy | 0.28 s, 0.90 | 503.6, 40.39 | Press, toggle, hover |
| Standard | 0.38 s, 0.86 | 273.4, 28.44 | Sidebar, reorder |
| Sheet | 0.45 s, 0.88 | 195.0, 24.57 | Player opening, sheets |
| Gentle | 0.55 s, 0.92 | 130.5, 21.02 | Cover growing on play |

Mass is 1. Simple fades take 180 ms. Gestures hand their speed to the spring and can be interrupted at any time. When the system asks for reduced motion, movement becomes a 120 ms fade.

| Haptic (phone) | When |
|---|---|
| Light tick | Crossing a chapter while scrubbing; each speed step |
| Medium tap | Picking up and dropping a book in Planned |
| Success | Bookmark saved, download finished in the foreground, book finished |
| Warning | Swipe reaches the delete point |

There are no haptics for ordinary taps or play/pause.

## 6. Components

Every interactive part has these states: default, hover (desktop), pressed (scale 0.97), focused (2 px accent outline, 3 px away), disabled (40% opacity, with the reason available). Targets are at least 48 on touch and 32 with a pointer.

### Navigation

| | Mobile tab bar | Desktop sidebar |
|---|---|---|
| Size | 56 plus the system inset | 240, or 72 collapsed |
| Items | Home, Library, Downloads, Profile | The same, with Collections and the three shelves listed |
| Selected | Accent icon and label | `accentSoft` row, 36 high |
| Behavior | Tapping the current tab scrolls to the top | Remembers its state; Ctrl+B toggles it |

On Windows the title bar is ours, 52 high, holding search and the standard window buttons, with snap layouts kept.

### Mini player

| | Mobile | Desktop |
|---|---|---|
| Height | 60, floating 8 above the tabs | 76, floating 16 from the edges |
| Contents | Cover 44, title, chapter and time left, play | Cover 56, title, skips, play, speed, sleep, bookmark |
| Open player | Tap or swipe up; the cover flies to its place | Click the cover |

It appears once a book has been started and stays until dismissed.

### Now Playing

| | Mobile | Desktop |
|---|---|---|
| Layout | One column | Cover left, controls and chapter list right |
| Cover | Up to 300 wide | Up to 440 |
| Play button | 72, white | 64, white |

- **Cover:** shrinks to 86% when paused. Covers that are not square sit on a blurred copy of themselves.
- **Scrubber:** covers the **current chapter**. The track is 6 thick and grows to 10 while dragging. Dragging down gives finer control, at half then quarter speed. Nothing moves until release, and "Undo" then appears for 5 seconds.
- **Times:** elapsed in chapter, time left in the book at the current speed, time left in chapter.
- **Skips:** back 15, forward 30; both can be changed in Settings. Quick taps add up.
- **Speed:** 0.5x to 3.0x in steps of 0.05, with presets at 0.75, 1, 1.25, 1.5 and 2. Saved per book.
- **Sleep timer:** 5, 15, 30, 45 or 60 minutes, or end of chapter. The last 20 seconds fade out. Shaking the phone in that time adds 5 minutes.
- **Bookmark:** one tap saves it, named with the chapter and time. "Edit" in the confirmation adds a note.
- **Chapters:** a sheet on mobile, a side list on desktop. It opens at the current chapter and shows each length.

### Library

- **Grid item:** cover, title, author. A 4 px progress line sits under the cover once started. A check marks finished books; a small arrow marks downloaded ones.
- **Continue card:** cover 84, title, author, progress. One press resumes.
- **Filters:** a scrolling chip row, with sort and more filters in a menu. Results change as you type.
- **Large libraries:** only visible items are built. A letter scrubber appears when sorted by title or author.
- **Loading:** still grey shapes in place of covers, with no shimmer.

### Profile

- Three figures: time listened, day streak, books completed. A seven-day bar chart sits below, each bar labelled with its minutes when selected.
- A segmented control switches Currently Listening, Planned and Completed. Each keeps its own search and sort.
- **Planned:** drag handles on the right, with "Move up" and "Move down" in the menu for keyboard and screen reader use. Books are grouped by library, because the order is stored per library.
- **Completed:** finish date and optional rating. Notes open in a sheet that says "Saved on this device only".

### Downloads and status

| State | Shown as |
|---|---|
| Available | Down arrow |
| Downloading | Accent ring with pause inside |
| Paused | Grey ring with resume arrow |
| Saved | Accent check |
| Failed | Red cross and "Retry" |
| Offline | Small "Offline" label in the toolbar, not a banner. Books not downloaded dim to 40% |
| Unsynced listening | "3 sessions waiting to sync" in Settings; a warning icon on Profile after 24 hours |

### Buttons, menus and messages

| Part | Spec |
|---|---|
| Button | Height 48 mobile, 36 desktop; radius 10; `headline`. Filled, grey, plain, or red |
| Chip | Height 36; full radius; selected uses `accentSoft` |
| Menu | Row 44 mobile, 32 desktop; right-click or long press on any book |
| Sheet (mobile) | Radius 20 top; half or full height; swipe down to close |
| Dialog | Only for actions that lose data. Buttons name the action: "Delete download" |
| Message bar | Above the mini player; 5 seconds; one action, usually "Undo" |
| Empty state | One sentence and one button, such as "Nothing planned yet" and "Browse library" |

**Sync offer:** "Picked up from your desktop. You were at 1:02:10 here." with "Go back". It stays until answered or until 2 minutes of listening, and remains in the book's menu for 7 days.

## 7. Desktop keyboard

| Key | Action | | Key | Action |
|---|---|---|---|---|
| Space | Play or pause | | Ctrl+F | Search |
| ← / → | Back 15 / forward 30 | | Ctrl+B | Toggle sidebar |
| Ctrl+← / → | Previous / next chapter | | Ctrl+D | Add bookmark |
| [ / ] | Slower / faster | | Esc | Close player, sheet or menu |

Single-key shortcuts pause while typing. When a button has focus, Space presses that button.

## 8. Android Auto

The car draws these screens, so our colors and fonts do not apply. We supply:

- Two tabs: Currently Listening (list with progress) and Downloaded (grid).
- Titles that make sense when cut short, with the author as the second line.
- Square cover images from local storage.
- Custom buttons for back 15, forward 30 and speed.
- Short, plain messages, such as "Connect to the internet or play a download".

## 9. Accessibility

- Every icon button has a spoken label. The scrubber reads "Chapter 4, 14 minutes of 20" and moves in 15-second steps.
- Everything works by keyboard, including reordering and scrubbing, in a visible focus order.
- Windows high contrast replaces our colors with the system's.
- Time-limited messages stay longer when a screen reader is on.

## 10. Checked, and not yet checked

**Checked:** contrast figures and spring values were calculated from `tokens.json`. The preview was viewed in a browser in light and dark, and at phone width.

**Not checked:** nothing has run in Flutter. Blur speed on older phones, the title bar with Windows snap layouts, and backdrop colors from real covers need testing in Phase 3. The preview is a web page that approximates the springs, uses fixed hues for its sample covers, and leaves out desktop Now Playing and Android Auto.
