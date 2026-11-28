# Changelog

Each entry names the image it first appears in: **fixed**, **plus**, **enhanced** or **remaster** (and every
image after it), or the **Atari ST**'s. [PROFILES.md](PROFILES.md) describes them.

## 0.1.0 (2026-11-28): the first source release

The first public release: the build, the source patch and the new pictures, rebuilt from your own copy of the
game (see [README.md](README.md)): four Amiga images and an Atari ST image, all of them or one platform's.

### fixed
- A loader for standard disk tracks; Tiertex's loading logo restored.
- The same speed on every Amiga: fights, fades and waits timed by the display; caches, vector base and AGA
  registers set up for later machines.
- Kwon's stale fire at a fight's start and his one-frame input lag; his first frame.
- Corrupted music samples, song length data, the music's self-modifying speed.
- Merkeva's sprite sheet completed from the Atari ST version.
- The freeze at a round's end while its jingle played; the title loaded twice.

### plus
- Pause (P), quit to the title (Esc), keyboard control, either joystick port.
- No lost presses between updates; fire skips the pre-fight screen; clean round starts.
- Extra memory used for the fighters' pictures; the loading screen reports it.
- A debug mode with an enemy select; Maria's portrait recoloured.

### enhanced
- The START / OPTIONS menu: story, versus and gauntlet modes.
- Kwon's quest: story pages, exchanges before fights, win screens, endings.
- Any fighter on either side; the select screen with flags and cities.
- Options: knockdowns, recharge, speed (SMOOTHER: the same speed in 16.7 updates a second), one or two buttons,
  player 2's controls, gameplay, difficulty.
- Enhanced gameplay: the full-width arena, one hit per attack, strength by the press, an input buffer,
  knockback by move, the corner rule.
- Balanced difficulty: damage per move and a new computer opponent.
- The attract loop's disclaimer, bios, scores and credits; quick rematches; high-score modes.
- An optional loading logo of your own (`bootlogo.*`).

### remaster
- Blocking, standing and crouching, for the player and the computer.
- Jumps for every fighter but Brutus; knockdowns that get up; a landed punch stops the other's move.
- New pictures, moves and voices for all eleven fighters (see [PROFILES.md](PROFILES.md)); Kwon's new face on
  his original pictures; Miguel redrawn, his cape an object of its own.
- Special moves by motion, no input without a move; one or two fire buttons.
- Every stage redrawn and wide, scrolling with parallax: Moscow's St Basil's, Amsterdam's De Wallen at night,
  Barcelona's bullring by floodlight, a thatched inn on Sylt, Beirut's ruins and their Centurion, Kwon's Korea;
  graded skies with drifting clouds, smoke rising in Beirut; animated with extra memory.
- Sound effects, the fighters' voices, a slow-motion final fall.
- Two fight tunes picked at random: a remix of the original's, and a remix of the Atari ST original's own
  in-fight tune (its notes read from your ST disk 1); the pre-fight jingle remixed; "Fight!" called.
- A 32-colour title with a new logo; new HUD portraits; each winner's pose on the win screen.
- A picture for every ending, its text typed under it.
- Demo fights in the attract loop (extra memory).
- The impact shake, shadows, block pops and the splash's cue; F1 / F2 / F3 switch them.
- Packed data and an overlay for the fight's code: everything on one floppy, in 512 KB; a fight's files loaded
  during its pre-fight screen; with extra memory, everything kept and the next fight preloaded.
- A faster fight HUD; no scores in versus.
- Continues in the story and the gauntlet (OPTIONS > GAME > CONTINUES, 0 to 3): after a lost fight the winner's
  screen counts down from 9; fire fights again, the score kept; GAME OVER when none are left.
- MATCH OVER at every match's last knockdown, whoever wins.
- The pre-fight, win and story screens on one blue, their texts and the city's name shadowed; the winner and the
  loser stand higher on the win screen.
- Pause: H shows the paused screen undimmed (for a screenshot); presses made in the pause are forgotten.
- Shepski can ride Brutus's charge: a forward jump onto his back; his bark from the saddle; Brutus's buck, horn
  hook or crouch throws him off.
- Kwon's counter after a standing block: fire within 0.3 s of the blocked blow cuts the block short and he
  glides in with a push kick.
- Brutus's charge keeps its direction to its end.
- Fixes: a game started after demo fights no longer shows a broken score; demo fights with every pairing;
  Helga's lasso no longer stays out after she is dazed or knocked down; Merkeva blocks Franz's keg; Hans's and
  Igor's throws grip in contact and land where they should from either side; the stage riders keep their pace in busy fights; a second fire button held
  through a pause or into a round no longer attacks.
- Touched-up pictures: Helga's walk (her arms swing with her legs), Shepski's win pose, Kwon's face.

### Atari ST
- The remaster converted for a 520ST with a double-sided drive: one 720 KB disk, booted by TOS (1.02, 1.04,
  EmuTOS), then the machine's own; the game's code the Amiga's, its hardware's parts replaced by a kernel of its
  own.
- The fighters and the wide stages drawn by the processor, the stages in 16-pixel steps; the skies graded a
  colour a row; a 200-row title in two palettes; the endings in 16 colours.
- The tunes arranged for the YM2149, the sound effects on it.
- SMOOTHER at the Amiga's 16.7 updates a second, as many drawn as the ST can.
- Player 1 on a joystick or the keys, player 2 on the keys or a joystick in the mouse's port; the second
  button from the keyboard.
- A 1040: a cache of the fighters' pictures, the stages' animations, clouds and fliers, 4-pixel scrolling on F4.
- An STE: 4,096 colours for the skies, the title and the endings; Atari Jaguar pads.
- Tiertex's loading logo while the game loads.
