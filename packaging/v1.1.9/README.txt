larp v1.1.9 (local merge) - Community Enhanced Fork v1.1.8 + the original larp's features
=========================================================================================
GPL-3.0-or-later. Built locally from gamingwithhomie/larp v1.1.8 (33974a0) with the
features of the original larp (67a25de) that the fork did not have merged back in.

This package contains NO game files. You need your own copy of the game
(the folder containing game_scarlett_master.exe).

HOW TO RUN (Windows)
--------------------
1. Run  configure.cmd  once. It asks for (and writes into options.ini):
   - the game folder (an older package's game-dir.txt is taken over),
   - the output size (4K, 32:9, 21:9, 1440p, 1080p, 936p, 720p),
   - the add-ons you own (Ultimate Edition Upgrade, Vice City Pack),
   - whether to download NVIDIA Streamline (DLSS frame generation);
     DLSS and FSR are already in bin\,
   - NVIDIA's shader heap (2048 or 1024 MB), set as administrator after a yes.
   Run it again any time to change them.
2. Run  series-x.cmd  (Xbox Series X) or  series-s.cmd  (Series S,
   recommended for 6-12 GB VRAM cards).
3. First launch compiles shaders - loads are slow the first time.

OPTIONS.INI
-----------
game_dir, frame_rate, resolution, stream_budget, licenses   as in the original larp
mouse_aim = native | stick     1:1 aiming through the game's camera, or the mouse as right stick
dlss_fg   = auto | streamline | larp   DLSS frame generation through Streamline (auto: when
                                       downloaded) or the fork's own path
pads      = sdl | xinput       sdl: every pad SDL3.dll sees, several at once (the original's
                               gamepad fix); xinput: the fork's own XInput + DualSense reader

CONTROLS
--------
- F9  performance panel,  F10  settings menu,  F7  first-person view
- Keys: controls.ini beside options.ini if you make one (copy controls.example.ini);
  otherwise the original larp's bindings.ini is read. bindings.ini's NativeAim,
  AimSensitivity and MenuMouse lines are honoured (its Sensitivity line is not:
  the fork's sensitivity scale differs; set it in F10 or controls.ini).
- Mouse on the menus: on the pause menu, frontend, shop and pop-ups the cursor shows,
  hovering selects, left click = A, right click = B, wheel = up/down.
- World map: click = waypoint, drag = pan, wheel = zoom.

MERGED FROM THE ORIGINAL LARP
-----------------------------
- Owned add-ons (licenses in options.ini -> LARP_OWNED)
- Mouse cursor and hover-to-select on the game's menus (pause menu, frontend, shop, modals)
- bindings.ini read when there is no controls.ini; 1:1 mouse aim on by default
- configure.cmd does the whole setup; the game folder lives in options.ini
- NVIDIA shader heap set from configure.cmd
- SDL3.dll shipped, so several gamepad-like devices are all seen
- DLSS frame generation through Streamline when it is downloaded

Already in the fork and kept as it is: resolution choices, reverb, the audio mixer fix,
the water dark-block fix, and everything else in v1.1.8 (RAM leak fix, stutter fix, ...).

UPDATING FROM AN OLDER PACKAGE
------------------------------
Extract into a NEW folder, then copy over: data\  cache\  (and your options.ini values,
controls.ini or bindings.ini). Don't copy the v1.1.8 fork's options.ini: run configure.cmd.

Bug report: run  bin\larp.exe zip-logs  and attach the ZIP from logs\.
