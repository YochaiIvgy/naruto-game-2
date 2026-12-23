# Lanternfall: notes for whoever works on this next (also on another computer)

An open-world ninja sandbox in Godot 4.8 (Forward+, Jolt, 120 physics steps a second). The whole world is made in code. The point of it all: elite, flowing
traversal with top-studio animation. The world is original (town: Mizuakari). Character files were supplied by the user.

## Start it
- Windows: `Play Lanternfall.bat` (Godot sits in `engine/`, which is not in git).
- Mac: install Godot 4.8 (standard build), then double-click `Play Lanternfall.command`. If macOS refuses: right-click it, Open. Written on Windows and not yet tried on a Mac.

## How the user wants to work
- Not a programmer. Plain, short words; no jargon, no long silences: a check that takes minutes runs in the background and gets one line of explanation.
- Claude installs and does everything itself and keeps it all inside this folder.
- Automated tests never make a sound (`--audio-driver Dummy`) and must not disturb a game window the user has open.
- Every playable change is one commit in plain words that says how it feels, so going back is easy. Push when the user asks for it.
- Controls and snappiness never change because of a picture. Never let a wish for looks touch them.
- No movement built on `Windstep-Animations` (clips from a commercial game). Free licences only for new animation; list them in `CREDITS.txt`.

## What feels right and what does not (from playing it)
- The run stays the ORIGINAL clip, arms included. No random posture changes on it. Wanted instead: leaning into turns, head following things, adapting to going up and down hill.
- Loves: in the Q stance the head follows the camera first and then he steps/hops round ("this is perfect"). Keep it.
- Dislikes: body twisting or spinning in jumps ("distracting"), the Q crouch with one arm up, and hand-coded poses that look worse than his idle clip.
- Stopping from a run should blend softly, but the control snappiness must never change.
- Zigzag (Q): his body leans to the side each leg goes, more for sharper angles. A Q that just goes straight forward must NOT tilt: only real left/right changes of direction lean.
- E: a tap is the classic ninja tree jump (forward lean, arms back, run stride); holding it goes higher with the SAME alternating legs. Both legs together only rarely, when he goes nearly straight up (tried as the normal long E, the user did not like it). No wide open pose. The user wants poses for every angle of the arc.
- Legs must follow from the move before: the leg in front in the air lands first and stays in front; short E and long E land differently. Never legs spread wide. In a zigzag one leg pushes and the body goes that way.
- On the side of a tree: the crouch against the trunk (his old one), never just standing there.
- Running should react to the mouse: head and shoulders look into the turn, the body tilts. The run clip itself stays the original.
- Steep hills: the whole body turns with the hill and the feet stay on the ground.
- Wall running up a house: the tucked flip over each roof edge must stay. "No spinning in jumps" does not mean this one.
- Kunai on a wire for mid-air pulls: tried on 2026-12-23, the user had it removed ("no proper animation"). Do not bring back props without a real animation for them.
- Walls: letting go of the keys on a wall must never make him fall. He stops and simply stands there, upright on the wall, relaxed, chakra under his feet. NOT a crouch ("dumbest animation I've seen"). This is about walls he runs on; waiting on a tree trunk in Q is still the crouch.
- Suddenly hitting a wall in the air needs a real reaction (side-leaning, feet and hand on the wall), never a stiff body against it.
- Wall running is as fast as running on the ground.
- Holding Space: a shadow clone appears under him and throws him up high (the user's idea, 2026-12-23).
- Standing: right after a run the wide stance, about two seconds later he steps his feet in and stands up into a relaxed idle with a little movement. Same idle on walls and on water. Hands never straight down with flat fingers: curled, like in the wide stance.
- Hand-made standing poses, and then a free library idle with one foot far ahead, were both rejected ("absolute shit"). Asked for and used now: the stance of the Itachi character (2itc nut0), who just stands there with his hands down. Copied bone by bone by scripts/bakestand.gd.
- The clone throw needs a natural, readable flight pose: arms not flung back, forward or to one side.
- Water: he stands and runs on it with chakra on the feet like on walls. No swimming.
- Clothes and hair move for real when he runs, and the cloth should look realistic (folds, wrinkles, weight), not just wobble.
- E should also use sides (walls, trunks), whatever flows. Overall aim: "you look at it and say whoa", flowy, silky smooth.


## Where things are (`lanternfall/scripts`)
- `player.gd` all movement (Q zip and zigzag, E tree jump, walls, water, clone throw). `camera_rig.gd` camera. `world.gd` builds the world.
- `hero.gd` picks and plays his clips. After a clip come, in this order: `poses.gd` (standing at ease, flight pose of the throw), `vary.gd` (small differences,
  leaning, looking, feet), `loose.gd` (physics of hair, headband, jacket hem, cuffs), `cloth.gd` + `shaders/cloth.gdshader` (ripples in the fabric).
- No clip sets every bone. Whatever a script puts on a bone has to be taken off again before the next frame (`poses.undo()`, `vary.undo()`),
  or it stays on him and bends the next run or jump. This broke the run once; `--afterstand` checks it.
- `lanternfall/assets/idle.json` is the standing animation, copied from the character 2itc by `bakestand.gd`.

## Checks
`engine/apply.sh <edit.py>` applies a scripted change and puts the old scripts back if the game no longer loads.
`engine/run_quiet.sh <seconds> --<check>` runs without a picture: `--standfilm --afterstand --clothfilm --movefilm --posecheck --edgecheck --legcheck --part1|--part2`.
`engine/run_test.sh <seconds> --<check>` makes pictures in `test_shots/`. `engine/check_quiet.sh <folder>` runs the control set, three at a time.
Known leftover: `edging` (forest) marks 9 of 14 places.
On a Mac the scripts look for Godot in Applications and use `python3` (`engine/env.sh`); `check_quiet.sh` needs a newer bash there (`brew install bash`). Not yet tried on a Mac.

## Plan
1. Animation and feel (nearly there). 2. One really beautiful area of 500 x 500 m. 3. Loading while moving. 4. Better models with free libraries and AI help.
5. Grow the world to 12, then 24 km. 6. People, animals, missions. Also open: realistic water and better sounds.
