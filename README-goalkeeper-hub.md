# Zenith Hub | Ilegal Soccer — Goalkeeper build

`ZenithHub-Goalkeeper.lua` is a single script that puts the **Goalkeeper script's
own controls** inside the **Zenith template's window**. The interface is Zenith's;
the panels, names, bounds, defaults and dropdown options are the Goalkeeper
script's, so its feature code runs underneath without a single rename.

```
┌───────────────────────────────────────────────────────────────┐
│ ▣ Zenith Hub | Ilegal Soccer            [ Search ]        ×   │
├───────────┬───────────┬───────────┬───────────────────────────┤
│   Main    │  Extras   │  Visuals  │         Config            │
├───────────┴───────────┴───────────┴───────────────────────────┤
│ ┌──────────────────────┐  ┌──────────────────────┐            │
│ │ GOALKEEPER           │  │ POSITIONING          │            │
│ │ □ Auto Goalkeeper    │  │ □ Auto GK Positioning│            │
│ │ □ GK Jump Saves      │  │ □ GK Angle Cover     │            │
│ │ □ GK Air Dives       │  │ □ GK Manual Override │            │
│ │ GK Dive Directions   │  └──────────────────────┘            │
│ │ Auto              ▾  │  ┌──────────────────────┐            │
│ │ □ GK Friend Check    │  │ PRESSURE             │            │
│ └──────────────────────┘  │ □ GK Dive Tackle     │            │
│ ┌──────────────────────┐  │ □ GK Close Ball Dive │            │
│ │ TIMING               │  └──────────────────────┘            │
│ │ Dive Tolerance     1 │                                      │
│ │ ▬▬●───────────────── │                                      │
│ └──────────────────────┘                                      │
└───────────────────────────────────────────────────────────────┘
```

## What changed from the Goalkeeper script

| | Goalkeeper script | This build |
|---|---|---|
| Window | 420 × 540, its own layout | Zenith template, **720 × 460** landscape |
| Pages | Goalkeeper / Extras / Visuals / Config | **Main / Extras / Visuals / Config** |
| Controls | 58, hand-placed per column | 58, same names and bounds, placed by a measuring engine |
| Style | accent colours per section | Zenith monochrome: greys, Gotham, spark mark |
| Configs | `KaliHub/…` | `ZenithHub/configs/…`, plus place / game / global autoload |
| Keybinds | none | keybind panel with rebinding and saved binds |

Nothing is missing and nothing is renamed: `getValue("Dive Tolerance")` and friends
still find their control, including the two values the features only reach through
`randomDelay` (`Dribble Delay Min/Max`, `Tackle Delay Min/Max`).

## How the two halves fit together

```
shared.KaliHub  ←  published by the GUI on boot (values / setters / defaults)
       ↑
ZenithHub.values  ←  every toggle, slider, dropdown and input writes here
       ↓
Goalkeeper feature block  →  getValue(name, fallback)  →  same behaviour as before
```

1. `shared.KaliHub` is created **before** the GUI, so the features can boot even if
   the window fails.
2. The GUI fills `ZenithHub.values` while it builds its controls, then hands the
   live table to `shared.KaliHub` in `ZenithHub.applyDefaults()`.
3. The feature block at the bottom is the original goalkeeper code, unmodified
   except for one guard message. It reads the same names it always read and stops
   itself when the window goes away.
4. If the GUI never starts, the features run on their own defaults instead of dying.

## Layout engine

Panels no longer use fixed offsets — they measure themselves:

* every row kind has a height (`toggle 23, slider 32, dropdown 42, input 40,
  button 23, info 17`), and `measureRows` stacks blocks and reports the total;
* a **collapsible group** measures its children, so folding *Dribble* or *Tackle*
  shrinks its panel and the page re-flows instead of leaving a hole;
* `chooseColumns` picks the **fewest columns that fit** the visible area (min 158 px
  each, up to 4), then `splitColumns` cuts the panels into contiguous, balanced
  columns — so Main reads 2 columns, Extras 4, Visuals 2, Config 2;
* the page re-measures when a tab opens, when a group folds, when the window is
  resized and when the search box re-filters.

## Searching

Typing in *Search* hides non-matching rows, automatically opens the group that
holds a match, hides panels that end up empty, and re-splits the remaining panels
across the columns.

## Keybind panel

The template's side panel is real here. It lists eleven modules:

```
Auto Goalkeeper   Auto Dribble   Player Chams
GK Jump Saves     Auto Tackle    Goal ESP
GK Air Dives      Tackle Assist  Ball ESP
Auto GK Positioning
GK Dive Tackle
```

* **click** a row → flips that module (same setter the GUI uses)
* **right click** a row → the next key you press is bound to it (`Esc` cancels)
* binds are written to `ZenithHub/keybinds.json` and restored on the next run
* the *Menu Keybind* dropdown on Config also switches the window key

## Pages

**Main** — Goalkeeper (5 controls), Timing (4 sliders), Positioning (3),
Pressure (2). Dive Tolerance / detection distance / lookahead / input lead keep
their exact ranges, including the 0–300 ms sliders.

**Extras** — Auto Dribble + collapsible *Dribble* (10), Auto Tackle + collapsible
*Tackle* (10), Tackle Assist + collapsible *Assist* (8), Movement (3), Ranked (1).

**Visuals** — ESP (Goal/Ball ESP, Player Chams, ESP Max Distance 50–2000),
ESP Style (colour cycle, transparency 0–1 with 2 decimals), World (Time Changer,
Time Of Day 0–24 stepped by 0.1).

**Config** — configuration list and name box, create / load / overwrite / set
autoload / delete / refresh, the three autoload labels, plus the Interface panel
(Menu Keybind cycle, Unload, Reset settings).

## Verification

The script is checked two ways on every rebuild:

* **compile gate** — `luau` compiles the whole 4.6k-line file (`COMPILE OK`);
* **headless run** — the script is executed against a small Roblox shim and 21
  assertions pass: the window builds, 4 pages place their panels, all 58 feature
  names exist in the value store, setters write through, sliders honour their real
  minimums and maximums (`Dribble Lead 0.05`, `ESP Transparency 0 → 1`), the
  `shared.KaliHub` bridge is live, re-flow and collapse work, keybinds register an
  action, and the goalkeeper feature layer reaches `shared.AngelGKFeatures.frame`.

Previews of all four pages are in `docs/layout-previews/v4/`.

## Running it

Execute `ZenithHub-Goalkeeper.lua` in the executor while in Illegal Soccer.
The window opens on **Main**; **RightShift** (or whatever *Menu Keybind* is set to)
shows and hides it. Configs land in `ZenithHub/configs/`, keybinds in
`ZenithHub/keybinds.json`.
