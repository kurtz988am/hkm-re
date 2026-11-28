# The images

Each Amiga image is built from the same source with more of it switched on, and each includes everything of the
one before it:

```
fixed  →  plus  →  enhanced  →  remaster  (Amiga)
                                    ↓
                                remaster  (Atari ST)
```

All four Amiga images run on a stock Amiga 500 (Kickstart 1.2, 512 KB of chip RAM), fit one double-density
floppy, never write to it, and use extra memory only where a feature says so. The Atari ST's image is the
remaster built from the same source for a 520ST: [the last section](#atari-st-the-remaster-converted) says what
differs.

## At a glance

| Feature | fixed | plus | enhanced | remaster |
|---|:-:|:-:|:-:|:-:|
| Loads from a standard disk; the same speed on every Amiga | ● | ● | ● | ● |
| The original's bugs fixed (input, music, Merkeva's sheet, round end) | ● | ● | ● | ● |
| Pause, quit to the title, keyboard control, no lost presses | | ● | ● | ● |
| Extra memory used to keep the fighters' pictures | | ● | ● | ● |
| Story, Versus and Gauntlet modes, any fighter on either side | | | ● | ● |
| Options menu: knockdowns, recharge, speed, controls, gameplay, difficulty | | | ● | ● |
| A new computer opponent, damage per move | | | ● | ● |
| Bios, story pages, endings, win quotes, credits | | | ● | ● |
| Blocking, jumps for everyone but Brutus, knockdowns that get up | | | | ● |
| New pictures, moves and voices for all eleven fighters | | | | ● |
| One or two fire buttons, each fighter's moves shared between them | | | | ● |
| Every stage redrawn, wide and scrolling, with parallax and graded skies | | | | ● |
| Sound effects; new fight music; a picture for every ending | | | | ● |
| A 32-colour title; new HUD portraits; impact shake, shadows, hit cues | | | | ● |

## fixed: the original game, fixed

The game as Tiertex made it, with what was broken mended and nothing else changed:

- **Loading:** its own loader reads standard AmigaDOS-format tracks in place of the original's custom format;
  Tiertex's "HKM" loading logo is shown while it loads, as on the original disk.
- **Speed:** the fights, fades and waits are timed by the display, not by the processor, so the game plays at
  the original Amiga 500's speed on any Amiga; caches, the vector base and AGA's registers are set up so that
  faster and later machines run it too.
- **Bugs fixed:**
  - Kwon used the previous frame's joystick: the fire press that left the title made him punch as the fight
    began, and every input came a frame late.
  - Kwon showed the wrong picture on a fight's first frame.
  - Corrupted music samples and song data; the music's speed is no longer self-modifying code.
  - Merkeva's sprite sheet was cut short on the Amiga disk; it is completed from the Atari ST version.
  - The screen froze for several seconds at a round's end while the jingle played.
  - The title picture loaded twice.

## plus: quality of life

- **P** pauses a fight, **Esc** returns to the title.
- Play with the keyboard, or with a joystick in either port.
- No lost presses: a press between two of the game's updates still counts.
- Fire skips the pre-fight screen; rounds start cleanly.
- A debug mode with an enemy select.
- Extra memory, if the Amiga has some, keeps both fighters' pictures ready (the loading screen says how much
  it found).
- Maria's portrait has her sprite's brown hair.

## enhanced: game modes, story and gameplay

- **A START / OPTIONS menu** in place of the bare title:
  - **Story mode**: Kwon's quest, told in pages between the fights, with an ending.
  - **Versus mode**: two players, any two fighters.
  - **Gauntlet**: every fighter in a row, in a random or fixed order.
- **Any fighter on either side**, chosen on a select screen with each one's flag and city.
- **Options**: knockdowns (carried over, best of three, best of five), lifebar recharge, speed (ORIGINAL, the
  original's 10 updates a second, or SMOOTHER: the same speed in 16.7 smaller updates a second), controls (one
  or two buttons, keys or joystick for player 2), gameplay (Tiertex's or enhanced), difficulty (Tiertex's or
  balanced).
- **Enhanced gameplay**: a full-width arena, one hit per attack, attacks whose strength depends on how long
  fire is held, a short input buffer, jump attacks decided by fire, knockback by move, and a fighter cornered
  against the edge no longer pinned there.
- **Balanced difficulty**: damage per move, and a new computer opponent that reads the fight (it blocks,
  retreats, punishes, and lets the player out of a corner) in place of Tiertex's.
- **The attract loop**: a disclaimer, the fighters' bios, the scores, credits.
- Win screens, story exchanges before fights, quick rematches, high-score modes.
- A loading logo of your own, if you give one to the build.

## remaster: presentation, moves and blocking

Still one floppy and a stock Amiga 500: the data on the disk is packed, and the fight's code and the menus'
take turns in the same memory.

### The fight

- **Blocking**: back held blocks, standing or crouching, against blows and thrown objects alike; the computer
  blocks too.
- **Everyone jumps but Brutus**, and a knocked-down fighter gets up.
- **A landed punch stops the other's move**: a jab beats a wind-up.
- **Special moves by motion** (a tap, then a direction with fire; a charge held and let go), with no input
  left without a move.
- **One or two fire buttons** (OPTIONS, CONTROLS): with two, each fighter's moves are shared between them.
- **A fair start**: the fighters begin a set distance apart, and nothing moves before "FIGHT!".
- **The pause** (P) has a clean view: H while paused shows the picture undimmed, for a screenshot. Fire pressed
  during the pause is forgotten. Tiertex's F9/F10 pause is retired.

### The fighters

All eleven have new pictures and moves. Tiertex's own frames stay where they were good; the rest is redrawn.
[MOVES.md](MOVES.md) lists every fighter's moves and their inputs.

- **Kwon**: a new face on his original pictures; a back kick, a reverse punch, an elbow in close, an axe kick
  of two blows, a jumping back kick, a 360 kick with a leap; Taekwondo blocks. After a timed standing block,
  fire within 0.3 s of the blow cuts the block short: a push kick at once, gliding in if it would not reach.
- **Igor**: Sambo and his rifle: a butt strike, a headbutt, a bayonet lunge, a long sweep, a flying knee and
  scissor, a hip throw that can be slipped, parries.
- **Shepski**: a dash-bite, a leaping bite that latches onto the throat, a rearing claw, a run under the
  other's legs, a counter-bite from the crouch, a lunge-bite, a bark that dazes; a walk in four steps. He
  can jump onto Brutus's back during a charge and ride him: fire barks Brutus dazed, a jump gets him off;
  Brutus's buck, horn hook or crouch throws him off.
- **Maria**: a new set of pictures; a backfist, a hip check, a blown kiss that dazes.
- **Helga**: a striding walk, a knee guard, a high kick, a hammer blow, a foot sweep, a stomp from the air, a
  chain lasso that pulls the other in, dazed.
- **Miguel**: redrawn. His cape is an object of its own: held, he dodges behind it; thrown, it blinds the
  other until it is taken off; without it he parries. A kick, a crouching thrust, a sweep, a longer lunge.
- **Brutus**: a block, a crouch, a charge with a wind-up that ends in a horn hook (it runs its course: a
  bull doesn't turn mid-charge), a stomp, a horn toss in close, and a quake: a stomp held and let go that shakes
  the ground, costing the other a little energy anywhere on the floor (a jump clears it).
- **Hans**: a wrestler: a jump, an elbow drop, a shoulder ram, a grab and bridge throw, a beer belch that
  dazes, blocks.
- **Franz**: a waiter who never touches anyone: a towel snap, a wallet on its chain, a tray smack, a wine
  splash that soaks, a beer stein lobbed, mats, Brezn, bottles and a keg thrown.
- **Sagan**: a crouch and its block, a rising knife-hand, a slide that takes the other down, an overhead blow
  a crouching guard cannot stop, a run with its finishers.
- **Merkeva**: his missile at last (aimed, cancellable, with a cooldown; it meets what flies at it), a
  headbutt, a shield shove out of his corner, a jumping knee, a flying tackle, a laugh when he wins.

The computer opponent knows the new moves, and the fighters were balanced against each other over thousands
of simulated fights.

### Picture and sound

- **Every stage redrawn**, 480 pixels wide and scrolling with the fight, with parallax: Moscow (St Basil's
  whole, a cobbled Red Square), Amsterdam (De Wallen by night), Barcelona (the Monumental's ring by floodlight),
  Germany (a thatched inn on Sylt), Beirut (the ruins, and their Centurion), Kwon's Korea; graded skies with
  clouds drifting behind the scenery, smoke rising over Beirut. With extra memory the stages are animated: the
  crowd and its flashes in Barcelona, lights, windows and the canal in Amsterdam, and more.
- **Sound effects**: hits by strength, blocks, falls; each fighter's shouts on their moves, a groan when
  beaten, a line when they win; the last fall of a fight in slow motion.
- **Music**: each fight plays one of two tunes at random: a remix of the original's with a drum machine and a
  guitar, or a remix of the Atari ST original's own in-fight tune (a tune the Amiga release never had: its notes
  are read from your ST disk 1), its riff on a funk bass, its lead on Tiertex's strings. The pre-fight jingle is
  remixed to match, and a voice calls "Fight!".
- **A 32-colour title** with a new logo, and new portraits in the fight's HUD.
- **Endings**: a picture for the story's ending and one for each fighter's gauntlet ending, the text typed
  under it.
- **Effects**: the screen shakes on a knockdown and a strong blow, the fighters cast shadows, blocked and
  thrown hits have their own cues. In a fight, F1, F2 and F3 switch parallax, shake and shadows.
- Each winner's own pose on the win screen; bio pages that show each fighter's signature moves.
- The pre-fight, win and story screens share one blue instead of black, which hid dark outlines and swords;
  their texts and the city's name have a black shadow, and the win screen's fighters stand a little higher.
- MATCH OVER ends every match. In the story and the gauntlet, CONTINUES (0 to 3, OPTIONS > GAME) lets you fight a
  lost match again from the win screen's countdown, keeping your score.

### Loading and memory

- A fight loads while its pre-fight screen is shown: about half a second of waiting after it, not six.
- The drive's motor stays on through a series of loads and stops as soon as it ends.
- Extra memory, if there is some, keeps everything loaded (no disk access after the first time), preloads the
  next fight, and adds the stages' animation and demo fights between the attract loop's bio pages.
- A faster fight HUD (no scores in versus, where they mean nothing).

## Atari ST: the remaster, converted

The remaster's game, from one 720 KB disk: the same fighters, moves, computer opponent (it decides update by
update as the Amiga's does), modes, options, story, stages and endings. Its code is the Amiga's, with the parts
that drive the Amiga's hardware replaced by the ST's (`re/src`, under `ifd ST`) and a kernel of its own
(`re/atari/src`): the boot, the keyboard and joysticks, the floppy, the screen and the YM2149.

### Machines

- **520ST** (512 KB), a double-sided drive: the whole game. TOS 1.02, TOS 1.04 and EmuTOS were tested.
- **1040ST** (1 MB): the fighters drawn faster (a cache of their shifted pictures); the stages' animations, their
  drifting clouds and their fliers; **F4** in a fight scrolls the stage in 4-pixel steps in place of 16 (off by
  default: the fight's pace comes first).
- **STE** (520 or 1040): the skies, the title and the endings in its 4,096 colours; Atari Jaguar pads in its
  joypad ports (pad A player 1, pad B player 2; A or C the fire button, B the second button, Pause the pause).

### What differs from the Amiga's remaster

- **Pictures**: 16 colours on the screen at once, as the ST has. The fighters and stages keep the Amiga's
  colours (they were drawn on the ST's grid), the skies keep their gradient (a colour a row), the title is
  redrawn in 200 rows with a palette above and below its logo, and the endings are cut to 16 colours each.
- **Scrolling**: the ST has no hardware scrolling, so the processor redraws the stage in 16-pixel steps (4 with
  F4 on a 1040). The fighters are drawn by the processor too: the Amiga uses its blitter.
- **Speed**: ORIGINAL plays as the Amiga does. SMOOTHER keeps the Amiga's 16.7 updates a second and the fight's
  speed, and draws as many of them as the ST can (about 10 a second).
- **Sound**: the tunes arranged for the YM2149's three voices (the ST original's vibrato on the strings), and the
  sound effects on it. No voices: the fighters' shouts and the "Fight!" call are samples, and playing samples
  through the YM would take processor time and disk room the game does not have.
- **Not on the ST**: the attract loop's demo fights, the stages' larger moving extras (Moscow's parade,
  Amsterdam's cyclist) and the smoke over Germany's chimney and Beirut's ruins.
- **Controls**: the ST's joystick has one button; the second comes from the keyboard (Right Shift for player 1,
  Left Shift for player 2) or a Jaguar pad. Player 1's keyboard fire is Caps Lock, and Alternate too outside
  versus.
