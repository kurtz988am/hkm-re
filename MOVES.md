# Moves

Every fighter's moves in the remaster (the Amiga's `hkm_remaster.adf` and the Atari ST's `hkm_remaster.st` play
the same), with OPTIONS > GAME, GAMEPLAY set to ENHANCED, the default. GAMEPLAY TIERTEX keeps the original's few
moves and none of these.

The special moves' names in bold are this document's, to tell them apart: the game does not show them.

## Reading the tables

- **Inputs are for a fighter facing right**: *fwd* is right, *back* is left. Facing left, they mirror.
- **fire** is the button with CONTROLS 1 BUTTON. **F1** and **F2** are the two buttons with CONTROLS 2 BUTTONS
  (the stick's second button, Right Shift on player 1's keyboard, Left Shift on player 2's).
- **close**: the move comes out only where it lands; elsewhere the same input gives the move it says.
- **Reach**, against a standing opponent of middling size: close, mid or far. *Rushes in*: the move carries him
  forward until it lands.
- **Blocks**: unless the notes say *low* or *overhead*, a standing or a crouching block stops a blow. A low blow
  needs a crouching block, an overhead a standing one.
- **Times** are at SPEED SMOOTHER, the default (OPTIONS > GAME). Where SPEED ORIGINAL's differ, they are in
  brackets.

## Common to every fighter

### Buttons and strength

- A blow starts when fire is let go, and how long it was held sets its strength: under 0.16 s light, under 0.32 s
  medium; held 0.32 s, it goes off strong by itself. With two buttons, each has its own strength.
- With two buttons, pressing both at once spends both: nothing comes out (but see Brutus's quake).
- No input is left without a move. Where a fighter has none of his own for an input, it gives another of his: a
  missing spin kick his high kick, a missing spin sweep his sweep, a missing crouching move his standing one.
- A punch that lands, standing or crouching, stops the move the other had begun: a jab beats a wind-up.

### Blocking

- Hold back, away from the attacker, on the floor and not attacking. While the other attacks, holding back stands
  you on guard instead of walking away.
- A standing block stops all but low blows. A crouching block (down-back) stops any blow from the floor but an
  overhead; it does not stop jump attacks (Hans's elbow drop aside).
- Blocked, light and medium blows do no damage and strong ones a little. A blocked thrown object does a little too,
  standing or crouching (Franz's keg aside).
- Helga's, Brutus's and Merkeva's standing blocks stop low blows too. **Shepski never blocks.** **Merkeva never
  crouches.**
- With DIFFICULTY TIERTEX, the computer never blocks; with BALANCED it does.

### Jumps

- Up, up + fwd, up + back. One attack a jump: the stick as fire is pressed picks it (none, fwd or back), and the
  landing ends an attack still on.
- Everyone jumps but Brutus. Shepski jumps long and low; Helga, Hans, Franz and Merkeva lower than the others.

### Motions and charges

- **A tap must be a tap.** Each step of a motion is a fresh press of the stick; a direction held as a walk does not
  count. An armed motion runs out: fire must follow within its window, 0.6 s to 0.9 s at either speed for most;
  the fighters' notes give the others (Kwon's axe kick, Franz's Table Service, Sagan's run).
- **Charges may be held.** Hold back at least 0.8 s, as long as you like, then fwd + fire. The charge is kept about
  0.5 s after back is let go. Back held blocks too, so a guard is also a charge. (Brutus's charge, Kwon's 360,
  Franz's keg; the same times at either speed.)

### Control taken

- The rule: **"a press made while control is taken (Shepski's latch, the lasso's pull, a daze) is forgotten"**. It
  is not done afterwards. The stick still counts while control is taken: a charge goes on.
- A press that Shepski or Helga holds through his latch or her lasso is spent until it is let go.

### Knockdowns, takedowns and dazes

- A round ends on a knockdown, the last point of energy lost; OPTIONS > GAME, KNOCKDOWNS sets how many win the
  match.
- The takedowns below (throws, sweeps that floor, the keg) are not knockdowns. He falls, lies about 0.8 s (1.4 s)
  and gets up by himself. No input is needed and none is taken, and no blow lands on him while he is down.
- **Dazed** (Helga's chain, Maria's kiss, Hans's belch, Franz's splash, Shepski's bark, Miguel's cape): no control
  for a moment, open to any blow. A hit ends the daze.

### Thrown objects

- One flies at a time, whoever threw it: while one is in the air, the other fighter's throws wait (Maria's kiss
  gives her backfist then, Miguel's cape his lunge).
- Merkeva's missile is the one exception: if another is thrown while he aims, it still goes, and meets it in flight.

### Two buttons

- F1 has the upper body's moves, F2 the lower body's, with exceptions to keep both buttons in use.
- A button alone gives its plain move. In close, a direction with F1 gives the throws (Igor, Hans) and Kwon's elbow
  (fwd only); a direction with F2 gives the headbutts (Igor, Merkeva), Hans's belch and Maria's hip check.
- Motions end with the button the table names. Up with either button jumps.
- In the air either button gives the jump attack by the stick, as with one button. Helga and Merkeva are the
  exceptions: each has one attack per button.

## Kwon

Korea, Taekwondo. Tiertex's pictures with a new face, and new moves.

| Move | 1 button | 2 buttons | Notes |
|---|---|---|---|
| Jab | fire (light, medium) | F1, back + F1 | mid |
| **Gungdo Arrow** (reverse punch) | fire, held strong | F1, held strong | far |
| High kick | fwd + fire | F2, fwd + F2 | mid |
| **Temple Bell** (elbow strike) | fwd + fire, close | fwd + F1, close (else the jab) | at head height |
| **Tiger's Tail** (back kick) | back + fire | back + F2 | far |
| Crouching punch | down + fire | down + F1, any down | close, low |
| Sweep | down-fwd + fire | down + F2, down-fwd + F2 | close, low |
| Spin sweep | down-back + fire | down-back + F2 | close, low |
| **Mountain Splitter** (axe kick) | fwd, let go, then down + fire within 0.32 s | fwd, then down + F2 | two blows: the leg rising, the heel coming down; close |
| **Full Moon Wheel** (360 kick) | back held 0.8 s, then fwd + fire | back held 0.8 s, then F2 or fwd + F2 | a leap forward, the roundhouse coming down; far; a bigger push |
| **Kihap Reply** (guard cancel, push kick) | fire, back + fire or fwd + fire, just after a timed block | F1, back + F1, F2, fwd + F2 or back + F2; fwd + F1 during the block | see below |
| Flying kick | in the air: fire | either | close (Tiertex's) |
| **Kite Kick** (jumping back kick) | in the air: fwd + fire | either | far |
| Flying spin kick | in the air: back + fire | either | Tiertex's |

- **Kihap Reply**, the guard cancel: press back no more than about 1 s before a blow, and block it standing (a blow,
  not a thrown object). A press within 0.3 s of the blow's contact, during the block too, cuts the block short:
  a push kick at once, with his kiai. If it would not reach, he glides in on his walk first (up to 72 px, 0.3 s at
  most). Up or down held, or a charged fwd (the 360), give no counter. Then there is no counter for 2 s. A daze
  shuts the window. These times are the same at either speed.
- fwd + F1 gives the counter only when pressed during the block; pressed after it, the elbow or the jab.
- The computer's Kwon counters too, as often as its skill allows: it rises along the story and the gauntlet.

## Igor

Moscow, combat Sambo and his rifle.

| Move | 1 button | 2 buttons | Notes |
|---|---|---|---|
| Bayonet lunge | fire | F2 (fwd or back + F2 out of the headbutt's reach) | steps in at twice the walk until it lands |
| **Barrack Knock** (rifle-butt strike) | fwd + fire | F1, fwd + F1 out of the throw's reach | mid |
| Spinning butt strike | back + fire, out of the throw's reach | back + F1, likewise | his spin kick |
| **Iron Ushanka** (headbutt) | fwd + fire, close | fwd + F2 or back + F2, close | close |
| **Winter Toss** (hip throw) | back + fire, close | fwd + F1 or back + F1, close | unblockable; can be slipped; see below |
| Crouching strike | down + fire | down + F1, any down | mid, low |
| Long sweep | down-fwd + fire | down + F2, down-fwd + F2 | the rifle swung by the barrel; far, low |
| Spin sweep | down-back + fire | down-back + F2 | low |
| **Taiga Scissors** (flying knee, then scissor) | in the air: any | either | the knee, then a flying scissor that takes him down if it lands unblocked; a light blow whatever the press |

- **Winter Toss**: he steps in, grips, and throws the other over his back to land behind him, lying (a
  takedown). It reaches a little farther than the headbutt. Not Brutus (half a ton of bull), nor one in the air,
  reeling, down or in a move of his own. 2.4 s (4 s) between throws.
- **Slipping a throw**: while Igor closes in and grips, a fresh press of up or of back (away from him) slips it.
- His blocks are parries with the rifle held upright.

## Shepski

Moscow, Igor's dog.

| Move | 1 button | 2 buttons | Notes |
|---|---|---|---|
| Claw | fire | F1, back + F1 | mid |
| **Ankle Patrol** (lunge-bite) | fwd + fire | fwd + F1 | flat, rushes in; a long recovery |
| **Throat Medal** (leaping bite) | fwd, fwd + fire | fwd, fwd + F1 | rushes in; latches on; see below |
| Rearing | back + fire | F2, fwd + F2, back + F2 | springs forward as he rears; out at once, slow to recover; shoves twice as far |
| **Sentry's Alarm** (bark) | back, back + fire | back, back + F2 | no damage; dazes; see below |
| **Under the Wire** (run under the legs) | down + fire | down + F2, any down | see below |
| **Sled Dash** (dash-bite) | down-fwd + fire | down-fwd + F1 | rushes in; low |
| **Trench Snap** (counter-bite) | down-back + fire | down + F1, down-back + F1 | flat at once, a snap at the ankles; mid, low |
| Flying bite | in the air: any | either | a dive: forward and down fast, held to the landing |
| **Rodeo Comrade** (riding Brutus) | a fwd jump onto Brutus's charge | the same | see below |

- **He never blocks.** His crouch is flat: high blows pass over it. A back jump is a hop and a backflip.
- The double taps (fwd, fwd and back, back): a direction tapped and let go, then the same again within 0.6 s, the
  second with fire.
- **Throat Medal**: landing unblocked on one on the floor, he hangs from the throat. The victim reels, unpushed, and
  takes three small bites; then Shepski is thrown off, flat, and the victim is free a moment before him. A miss or
  a block can be punished.
- **Sentry's Alarm**: the other, on the floor within about 52 px of his snout, stands dazed 0.7 s (1.2 s). 2.9 s
  (4.8 s) between barks.
- **Under the Wire**: belly-low and fast, under the other and past him, then he turns to face him. Out of a corner:
  nothing hits him on the way, and no one is pushed.
- **Sled Dash**: from the flat crouch, a gallop into a bite. A crouching block stops it (Helga's, Brutus's and
  Merkeva's standing ones too). Landed, he follows through into the victim's reach and recovers just after a light
  low answer lands, before a medium one; missed or blocked, he hops back at once.
- **Rodeo Comrade**: during Brutus's charge, jump forward towards him without an attack. From the top of the jump
  or coming down, close to Brutus, Shepski lands on his back and rides him. Riding:
  - no blow lands either way;
  - fire barks: Brutus is dazed and Shepski hops off backwards;
  - a fresh up jumps off the stick's way, a jump attack allowed;
  - Brutus's buck (fwd + fire) or horn hook (back + fire) throws him off with its damage, and Brutus's crouch
    throws him off with none;
  - after 3 s he jumps off by himself.

  Once Shepski is off, Brutus can start no blow until 0.2 s (0.5 s) after Shepski lands: his first move is his own.
  The computer's Shepski rides too: it gets off as the charge ends, barking first if it can.

## Maria

Amsterdam, kickboxing: long legs, her reach her strength.

| Move | 1 button | 2 buttons | Notes |
|---|---|---|---|
| Punch | fire | F1, fwd + F1 | mid |
| **Stiletto Kick** (high kick) | fwd + fire | F2 (fwd or back + F2 out of the hip check's reach) | far |
| **Windmill Backfist** (spinning backfist) | back + fire | back + F1 | a turn stepping in, then the backfist; mid |
| **Canal Bump** (hip check) | fwd + fire, close | fwd + F2 or back + F2, close | a short shove with a big push |
| **Tulip Kiss** (blown kiss) | down, down, back + fire | down, down, back + F1 | a thrown object; dazes; see below |
| Crouching punch | down + fire | down + F1, any down | mid, low |
| Side kick | down-fwd or down-back + fire | down + F2, any down | from her crouch, a moment slower than anyone's sweep; far, low |
| Jump kicks | in the air: fire, fwd + fire, back + fire (spinning) | either | far |

- **Tulip Kiss**: tap down and let go, press down again within about 0.9 s, then back + fire within about 0.9 s. The
  lips glide to his mouth. On a man who does not block them, he stands dazed and blushing for 1 s (1.6 s).
  Shepski, Helga and Maria pay them no mind. They are ducked, jumped or blocked like any thrown object. 3 s (5 s)
  between kisses; while another object flies, the input gives her backfist.

## Helga

Amsterdam, street fighting.

| Move | 1 button | 2 buttons | Notes |
|---|---|---|---|
| Punch | fire | F1, fwd + F1, back + F1 | mid |
| **Anvil Drop** (hammer blow) | fire, held strong | F1, held strong | the fists raised first (a tell), then smashed down at belt height; mid |
| **Doorstep Kick** (front kick) | fwd + fire, back + fire | F2, fwd + F2, back + F2 | the knee guard first, as its wind-up; heavier and slower than the others' |
| **Iron Leash** (chain lasso) | fwd, then back + fire | fwd, then back + F1 | far; mid to low; see below |
| Crouching punch | down + fire | down + F1, any down | mid, low |
| Foot sweep | down-fwd or down-back + fire | down + F2, any down | crouched first (a tell); far, low |
| **Heel of Discipline** (air stomp) | in the air: fire | in the air: F1 | close; held all the way down; landing unblocked, a little more damage (never the last point) |
| Flying knee | in the air: fwd or back + fire | in the air: F2 | close |

- **Iron Leash**: tap fwd, then back within 0.6 s, then fire with back held. The chain flies out up to 150 px, mid
  to low: it catches crouchers and Shepski, and one jumping low enough, brought down. A standing or crouching
  block stops it. Landing, it pulls him in until she touches him; he then stands dazed in front of her, open to a
  blow, for 1.1 s (1.8 s), Shepski 0.5 s (0.9 s). Missed or blocked, it comes back and she recovers slowly. A hit on
  her cuts it. It ends Brutus's charge. 3 s (5 s) between lassos.
- Her standing block, the knee guard, stops low blows too. She has no spinning moves. Her jumps are heavy and low.

## Miguel

Barcelona, a matador. His cape is an object of its own: in his hand, in flight, on the floor or over a head.

| Move | 1 button | 2 buttons | Notes |
|---|---|---|---|
| Push kick | fire | F2, fwd + F2 | mid |
| **Estocada Real** (sword lunge) | fwd + fire | F1, fwd + F1, back + F1 | far; his sword hits hard |
| Spinning lunge | back + fire | back + F2 | far |
| **Low Banderilla** (crouching thrust) | down + fire | down + F1, any down | far, low |
| Sweep | down-fwd + fire | down + F2, down-fwd + F2 | far, low |
| Spin sweep | down-back + fire | down-back + F2 | low |
| **Capote Eclipse** (cape throw) | down, fwd, then fwd + fire or down-fwd + fire | down, fwd, then F1 | the cape held; blinds; see below |
| **Ghost Veronica** (cape dodge) | back, standing, the cape held | the same | a plain miss; see below |
| Jumping thrust | in the air: fire, fwd + fire | either | mid |
| Spinning thrust | in the air: back + fire | either | |

- **Capote Eclipse**: down, then fwd, each a fresh press within about 0.9 s, then fire. The cape flies at the
  other's head. Blocked, it drops before his feet; ducked or jumped, it lands behind him. On him, it blinds him for
  1.5 s (2.5 s): no control, turning about at random. A blow of Miguel's on the blinded one takes the cape back
  (on his turned back, a little more damage). Lying on the floor, the cape is picked up by walking over it.
  Knocked down, Miguel drops it; each round gives it back.
- **Ghost Veronica**: blocking standing with the cape in his hand, a blow is a plain miss: no damage, no stun, no
  push. Crouched, or without the cape, he parries with the sword, an ordinary block; thrown objects are always
  parried.
- **Against Brutus**: the cape passes over his horns and lands. If he is free, he cannot resist it: he runs after it,
  gores it and flings it back, and has no control meanwhile (a blow ends it).
- **Recorte Vault**: with his cape lying beyond the other, a forward jump into him without an attack springs off
  him and over, once a jump.
- If Merkeva's missile meets the cape in flight, the cape is gone until the next round.

## Brutus

Girona, a fighting bull.

| Move | 1 button | 2 buttons | Notes |
|---|---|---|---|
| Rearing | fire | F2, back + F2 | mid |
| Buck | fwd + fire | fwd + F2 | mid; throws a riding Shepski off |
| **Grand Cornada** (horn hook) | back + fire | F1, back + F1, down + F1 | close; throws a riding Shepski off |
| **Over the Barrera** (horn toss) | fwd + fire, close | fwd + F1, close | the scoop takes him down unless blocked |
| Stomp | down + fire, any down | down + F2, any down | close |
| **Ruedo Quake** | down + fire held 1 s, then let go | down + F2 held 1 s, then let go | see below |
| **Girona Express** (charge) | back held 0.8 s, then fwd + fire | back held 0.8 s, then fwd + F1 | rushes in; see below |

- **He does not jump.** His crouch lowers his front end under high blows. His standing block, a shoulder, stops low
  blows too, and back held to block also charges him.
- **Girona Express**: the horns lowered first (a tell), then five strides of gallop. Once the horns land, hit or
  blocked, he follows through with the horn hook's picture, not a second blow; a charge that misses ends without
  it. It runs its course: he does not turn mid-charge. A block stops it, standing or crouching. A blow met at the same moment beats the
  horns; a strong one stops the charge, a lighter one only pauses it; Helga's lasso ends it. Shepski can jump on
  his back during it.
- **Ruedo Quake**: the screen shakes and the other, anywhere on the floor, loses a little energy (never his last
  point). A jump clears it; a block does not. Held between 0.32 s and 1 s, the press is a strong stomp. He can walk
  while holding it, and with two buttons F1 attacks meanwhile without spoiling the hold. 3 s between quakes (both
  speeds). The computer's Brutus never quakes.
- Igor's and Hans's throws cannot lift him.

## Hans

Bavaria, a Ringer and a beer lover.

| Move | 1 button | 2 buttons | Notes |
|---|---|---|---|
| Punch | fire | F1 (fwd or back + F1 out of the throw's reach) | close |
| High kick | fwd + fire | F2, fwd + F2 out of the belch's reach | mid |
| Spin kick | back + fire, out of the throw's reach | back + F2, out of the belch's reach | |
| **Brewhouse Gale** (beer belch) | fwd + fire, close | fwd + F2 or back + F2, close | some damage, then a daze; see below |
| **Hau-Ruck Bridge** (bridge throw) | back + fire, close | fwd + F1 or back + F1, close | unblockable; can be slipped; see below |
| Crouching punch | down + fire | down + F1, any down | close, low |
| **Barrel Ram** (shoulder ram) | down-fwd or down-back + fire | down + F2, any down | under the high blows; a big push; mid, low |
| **Alpine Drop** (elbow drop) | in the air: any | either | see below |

- **Brewhouse Gale**: a cloud in his face; once his stun is over, the other stands dazed for 0.7 s (1.2 s).
- **Hau-Ruck Bridge**: as Igor's throw. He grabs, lifts, bridges and the other lands behind him, lying. A fresh up
  or back (away from Hans) during the grab slips it. Not Brutus, nor one in the air, reeling, down or in a move.
  2.4 s (4 s) between throws.
- **Alpine Drop**: whichever way he jumps, he drops straight down on his elbow. Landing unblocked it takes the
  other down, briefly: he is up before Hans. A crouching block stops it too, pushed back twice as far. Hans lands on
  his side and recovers slowly.

## Franz

Rhine valley, a beer-hall waiter who never touches anyone: his blows are a towel, a wallet and a tray, and the
rest he throws. His tray's drinks are never spilt.

| Move | 1 button | 2 buttons | Notes |
|---|---|---|---|
| Towel snap | fire | F1, fwd + F1 | far; wards off, twice a punch's push |
| **The Bill, Please** (wallet on its chain) | fwd + fire | fwd + F2 | far, his longest reach; light whatever the press, little push |
| **Tip Collector** (tray smack) | back + fire | back + F1 | dashes in; a big push |
| Kneeling snap | down + fire, down-fwd + fire | down + F1, any down | close, low |
| **Spätlese Splash** (wine splash) | three light snaps (fire) within 1.5 s (2.5 s) | three light F1 presses | short; dazes 0.7 s (1.2 s), soaked |
| **Stein Mortar** (stein lob) | down-back + fire | F2, back + F2, any down + F2 | a thrown object; see below |
| **Table Service** (thrown mat, Brezn or bottle) | down, then fwd + fire | down, then fwd + F2 | a thrown object; see below |
| **Rolling Round** (keg roll) | back held 0.8 s, then fwd + fire | back held 0.8 s, then fwd + F2 | a thrown object; takes down; see below |
| Towel snap in the air | in the air: any | either | |

- **Spätlese Splash**: light snaps only; a harder one starts the count again.
- **Stein Mortar**: a stein in an arc, onto jumpers and those coming in. Medium or strong, it takes one in the air
  down.
- **Table Service**: fire within 0.6 s (1 s) of down. The object flies straight, high enough to hit a standing
  Brutus and over any crouch: by the press, a beer mat (light), a Brezn (medium) or a bottle (strong, the
  strongest).
- **Rolling Round**: along the floor; it takes down whoever it meets. A crouching block stops it (Merkeva's standing
  one too), and a jump clears it.
- A short pause between his throws, and one object at a time.

## Sagan

Beirut, karate adapted to Tahtib: short, and using it.

| Move | 1 button | 2 buttons | Notes |
|---|---|---|---|
| Punch | fire | F1, fwd + F1, back + F1 | mid |
| High kick | fwd + fire | F2, fwd + F2 | mid |
| Spin kick | back + fire | back + F2 | |
| **Skyward Shuto** (rising knife-hand) | down + fire | down + F1, down-fwd + F1 | from the crouch, against jumpers; mid; not low |
| **Sirocco Slide** | down-fwd + fire | down + F2, any down | from the crouch, rushing low until it lands; low; takes down |
| **Stick-Dance Chop** (overhead) | down-back + fire | down-back + F1 | a step in, then the blow down onto the head; far; overhead |
| **Cedar Rush** (run) | fwd, let go, fwd and hold | the same | see below |
| Flying kick | in the air: fire, fwd + fire | either | mid |
| Flying spin kick | in the air: back + fire | either | |

- **Sirocco Slide**: landing unblocked, it takes the other down, and Sagan recovers quickly; missed or blocked,
  slowly.
- **Cedar Rush**: tap fwd, let go, then fwd again and hold, each within about 0.4 s. Two strides, low: high
  blows and thrown objects pass over him. He runs for about 1.2 s at most. To finish it:
  - fire, or fwd + fire, gives the overhead carried by the run, rushing;
  - down-fwd + fire gives the slide;
  - down alone stops him crouched, and fire soon after gives the slide;
  - let go, he stops with a short recovery.

  With two buttons, F1 finishes in the overhead and F2 in the slide, whatever the stick.

## Merkeva

Haifa, a former commando: Krav Maga and a missile launcher.

| Move | 1 button | 2 buttons | Notes |
|---|---|---|---|
| Punch | fire, down + fire | F1, fwd + F1, down + F1 | close |
| High kick | fwd + fire | F2, down + F2 (fwd + F2 out of the headbutt's reach) | mid |
| Spin kick | back + fire | back + F2, out of the headbutt's reach | |
| **Short Briefing** (headbutt) | fwd + fire, close | fwd + F2 or back + F2, close | close |
| **Corner Eviction** (shield shove) | back + fire, close, his back to the wall | back + F1, likewise | a step in behind the shield; unblockable; pushes far |
| **Special Delivery** (missile) | down, fwd, then fwd + fire or down-fwd + fire | down, fwd, then fwd + F1 or down-fwd + F1 | a thrown object; far; see below |
| **Breach Tackle** (flying tackle) | in the air: fwd + fire | in the air: F1 | far |
| Jumping knee | in the air: fire, back + fire | in the air: F2 | close; straight up, he drifts forward while it lasts |

- **He never crouches**: he lowers himself for no one. His one block, **Riot Wall**, standing, with back or down-back,
  stops high and low blows alike, and Franz's keg.
- **Special Delivery**: down, then fwd, each a fresh press within about 0.9 s, then fire. He aims (the lighter the
  press, the shorter the aim), fires, and stands. The missile flies straight at the other's face as he stood: a
  crouch ducks it and a jump clears it. It is blocked like any thrown object. It hits hard, and a strong press
  takes the other down. A blow or a daze during the aim stops it, and no wait is spent. 3.4 s (5.6 s) between
  missiles. With two buttons, F2 forgets an armed missile. It meets what else flies at it: BOOM!
- **Corner Eviction**: only within 24 px of the wall; it shoves the other far enough for a missile.
