# PC keyboard and mouse input target

This document records the intended GTA V-style PC layout and the current
state of the Vicegator input bridge. The mapping is a target for the title's
own GameInput keyboard/mouse path; it is not a claim that every action has
already been verified in a live game session.

## Default GTA V PC layout

The common on-foot bindings are:

| Input | Intended action |
|---|---|
| W / A / S / D | Move forward / left / backward / right |
| Left Shift | Jog / sprint |
| Left Ctrl | Stealth mode |
| Q | Enter / exit cover |
| F | Enter / exit vehicle |
| Tab | Weapon wheel |
| Left Alt | Character wheel |
| Space | Jump |
| Left mouse button | Fire |
| Right mouse button | Aim / lock on |
| R | Reload |
| V | Change camera |

For vehicles, the basic layout is W to accelerate, S to brake/reverse,
A/D to steer, and Space for the handbrake. GTA V also has separate vehicle
and flying controls and supports in-game rebinding. Rockstar documents the
PC control customization and the mouse override behavior for vehicles:
https://www.rockstargames.com/newswire/article/51974aa3a724o2/rockstar-game-tips-tailoring-your-settings-and-controls-in

A community reference for the full default key list is:
https://thegta.wiki/wiki/controls-for-gta-v/

## What the current bridge does

- Keeps the existing XInput gamepad path.
- Keeps the GameInput keyboard reading, sampled only while the Vicegator
  process owns the foreground window.
- Adds a distinct GameInput mouse reading using the v1
  `GameInputMouseState` layout: buttons, position flags, cumulative X/Y
  movement, absolute cursor coordinates and wheel counters.
- Samples left, right, middle and the two side buttons when the game process
  is in the foreground.
- Relative mouse motion uses Windows Raw Input when the runtime can safely
  register the mouse for its own host window. If registration is unavailable,
  it falls back to cursor-position deltas between the 8 ms polls.
- Also translates common GTA-style PC inputs into the virtual Xbox pad for
  titles that only consume gamepad actions: WASD movement, mouse aim, left
  click fire, right click aim, Shift sprint, Space jump, Q cover, F vehicle
  entry/exit, Tab weapon wheel, R reload, Ctrl stealth, V camera, B/middle-click melee and E context action.
- The mouse-to-stick translation is a compatibility fallback, not a claim
  that every GTA action, wheel gesture, sensitivity option or rebinding menu
  behaves exactly like the PC edition. Those still need live in-game testing.
- Vertical and horizontal wheel movement is accumulated from the runtime-owned
  host window's WM_MOUSEWHEEL and WM_MOUSEHWHEEL messages.
- Raw Input is registered by the host window owner, not the HLE input library,
  because Windows permits only one receiver per raw-input device class in a
  process.
The GameInput mouse state follows Microsoft's documented v1 layout. Microsoft
also specifies that relative movement is cumulative between readings and that
screen-space coordinates are a separate field:
https://learn.microsoft.com/en-us/gaming/gdk/docs/reference/input/gameinput/structs/gameinputmousestate?view=gdk-2604

Keyboard and mouse readings are only useful when the title requests the
corresponding GameInput state. The compatibility layer cannot force a
console title to use a PC-only action mapping if the title itself never
implements that mapping. For that reason, the first live test must verify
movement, aiming and firing separately rather than assuming the PC controls
are automatically active.

## Performance diagnostics

The in-game FPS panel has been removed from the present path. Use external
capture tools only when needed; do not inject an overlay into the game.
