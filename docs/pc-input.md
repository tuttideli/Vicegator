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
- Keeps the existing GameInput keyboard reading, sampled only while the
  Vicegator process owns the foreground window.
- Adds a distinct GameInput mouse reading using the v1
  `GameInputMouseState` layout: buttons, position flags, cumulative X/Y
  movement, absolute cursor coordinates and wheel counters.
- Samples left, right, middle and the two side buttons when the game process
  is in the foreground.
- Builds relative movement by accumulating cursor-position changes between
  the 8 ms input polls. This is a first compatibility step, not Windows Raw
  Input; it can miss movement when the cursor is hidden, clipped or warped.
- The wheel counters currently remain zero. Cursor clipping, cursor hiding,
  raw high-polling-rate deltas, sensitivity, smoothing and rebinding are not
  implemented yet.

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

## In-game performance panel

The diagnostic build already has a D3D12 panel composited into the game's
presented image. The RX 7600 launch profile turns it on by default. Press F3
while the game window is focused to show or hide it. The panel is compiled
into the `diag` build; it is not included in the plain release build yet.
