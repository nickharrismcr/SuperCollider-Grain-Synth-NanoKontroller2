# SuperCollider-Grain-Synth-NanoKontroller2

An 8 part granular synth written in SuperCollider. Each part plays grains from a sample, with its own filters, distortion, ring modulation, delay, reverb, LFOs, scenes and step sequencer. The parts share a mixer, a reverb, an echo and a VST effect. Play it from its window, from live code, or (once [turned on](#nanokontrol2)) from a Korg nanoKONTROL2.

It is developed and tested on Windows 10 with SuperCollider 3.13.

- [What it does](#what-it-does)
- [Installation](#installation)
- [Starting and stopping](#starting-and-stopping)
- [Neovim cheat sheet](#neovim-cheat-sheet)
- [Using the synth](#using-the-synth)
- [Instrument parameters](#instrument-parameters)
- [Patches](#patches)
- [Live coding](#live-coding)
- [nanoKONTROL2](#nanokontrol2)
- [Settings](#settings)
- [Troubleshooting](#troubleshooting)
- [Files](#files)

## What it does

- Up to 8 instruments, each with its own sample
- 16 scenes per instrument, to store and recall its sound
- A 16 step sequencer per instrument that plays its scenes
- 6 LFOs per instrument, running on the server, each able to move any instrument parameter except the scan sync and disto type menus, the instrument's mixer level, pan, LPF and sends, or another LFO's rate or level. Seven waves, polarity, tempo sync, and retriggering from the sequencer for envelopes
- Per instrument effects: four kinds of distortion (fuzz, fold, tube, crush) with a tone control, ring modulation, a resonant low pass, a phaser, delay and reverb
- Mixer with level, low pass filter, pan, mute, solo and three effect sends
- Patches that save everything except the Code tab
- Recording to disk, and playing a sound file along with the instruments
- Patterns that control any parameter, written in the app or your editor

This is how the sound gets to the output:

```mermaid
flowchart LR
    subgraph inst [each instrument]
        grain[Grains] --> strip[Channel: level, pan, LPF]
        grain -- delay send --> delay[Delay] --> strip
        grain -- reverb send --> rev[Reverb] --> strip
    end
    strip --> out[Output]
    strip -- Rev send --> jpv[Shared reverb] --> out
    strip -- Echo send --> echo[Shared echo] --> out
    strip -- VST send --> vst[VST effect] --> out
    echo -- rev send --> jpv
    echo -- VST fx send --> vst
    jpv -- VST fx send --> vst
```

## Installation

The instructions are for Windows. In the paths below, `%LOCALAPPDATA%` is usually `C:\Users\<you>\AppData\Local`. Paste it into the File Explorer address bar as it is.

| What | Needed for | Required? |
|---|---|---|
| [SuperCollider 3.13](https://github.com/supercollider/supercollider/releases/tag/Version-3.13.0) | everything | yes |
| [Git](https://git-scm.com/download/win) | installing quarks | yes |
| [sc3-plugins](https://github.com/supercollider/sc3-plugins/releases/tag/Version-3.13.0) | grains, shared reverb, ring modulation (`TGrains2`, `JPverb`, `Greyhole`, `DiodeRingMod`) | yes |
| [VSTPlugin](https://git.iem.at/pd/vstplugin/-/releases) | VST effect. The app won't start without it, even if you have no VSTs | yes |
| Quarks: `Log`, `Feedback`, `ddwPrototype` | logging, shared echo, parameter mappings | yes |
| `MyNotificationCenter.sc` | messages between parts of the app (code in step 4) | yes |
| [Neovim](https://neovim.io) with [scnvim](https://github.com/davidgranstrom/scnvim) | editing and running | no, the SuperCollider IDE works too |
| Korg nanoKONTROL2 | hardware control | no |

### 1. SuperCollider and the app

Install SuperCollider and Git, then get the app:

```
git clone https://github.com/nickharrismcr/SuperCollider-Grain-Synth-NanoKontroller2.git
```

### 2. Extensions

Make the folder `%LOCALAPPDATA%\SuperCollider\Extensions` if it isn't there. Then:

1. **sc3-plugins:** download the Windows 64 bit zip and copy its `SC3plugins` folder into `Extensions`.
2. **VSTPlugin:** download the SuperCollider Windows zip and copy its `VSTPlugin` folder into `Extensions`.

### 3. Quarks

Open the SuperCollider IDE and run each of these with Ctrl+Enter:

```supercollider
Quarks.install("Log");
Quarks.install("Feedback");
Quarks.install("ddwPrototype");
```

The other quarks they depend on are installed automatically: `Singleton`, `WindowViewRecall` and `Collapse` for `Log`, and `ddwCommon` and `crucial-library` for `ddwPrototype`.

### 4. MyNotificationCenter

Save this as `%LOCALAPPDATA%\SuperCollider\Extensions\MyNotificationCenter.sc`:

```supercollider
MyNotificationCenter : NotificationCenter {

	*notify { arg object, message, args;
		Log(\notification).debug("% % %".format(object,message,args));
		registrations.at(object,message).copy.do({ arg function;
			function.valueArray(args)
		})
	}
}
```

### 5. Startup file

Put this in `%LOCALAPPDATA%\SuperCollider\startup.scd`:

```supercollider
// memory for the delays and reverbs
Server.local.options.memSize = 64000;

// your audio device. leave this out to use the default one
// Server.local.options.device = "KORG Basic Audio";

// lets Neovim find the server, not needed for the IDE
if (\SCNvim.asClass.notNil) {
	Server.program = "C:\\PROGRA~1\\SuperCollider-3.13.0\\scsynth.exe"
}
```

To see the names of your audio devices, run `ServerOptions.devices`.

### 6. Edit the main script

In `nanoK_grain4.1.scd`:

1. **Remove the line `Event.strict = true;`**, or put `//` in front of it. A standard SuperCollider doesn't understand it and stops there with `Message 'strict_' not understood`. (It makes mistyped method names give an error, and needs a [change to SuperCollider itself](#strict-mode).)
2. **Set your VST folder** in `g_vst_folder`, if your plugins aren't in the standard VST folders. If it isn't there, the app says so and searches only the standard folders.

There is no need to set a sample: if the default one isn't there, the app asks for one and remembers it.

### 7. Check it

Restart the SuperCollider IDE, or recompile with Ctrl+Shift+L, and run this:

```supercollider
[\Log, \Fb, \Proto, \MyNotificationCenter, \VSTPluginController, \TGrains2, \JPverb, \Greyhole, \DiodeRingMod].reject { |c| c.asClass.notNil }.postln;
```

It lists anything that's missing, so you want to see `[  ]`.

### 8. Neovim (optional)

1. Install [Neovim](https://neovim.io) and [vim-plug](https://github.com/junegunn/vim-plug).
2. Put this in `%LOCALAPPDATA%\nvim\init.vim`:

   ```vim
   call plug#begin()
   Plug 'davidgranstrom/scnvim'
   Plug 'preservim/nerdtree'
   call plug#end()

   lua << EOF
   local scnvim = require('scnvim')
   local map = scnvim.map
   local map_expr = scnvim.map_expr

   scnvim.setup({
     keymaps = {
       ['<M-e>'] = map('editor.send_line', {'i', 'n'}),
       ['<C-e>'] = {
         map('editor.send_block', {'i', 'n'}),
         map('editor.send_selection', 'x'),
       },
       ['<CR>'] = map('postwin.toggle'),
       ['<M-CR>'] = map('postwin.toggle', 'i'),
       ['<M-L>'] = map('postwin.clear', {'n', 'i'}),
       ['<C-k>'] = map('signature.show', {'n', 'i'}),
       ['<F12>'] = map('sclang.hard_stop', {'n', 'x', 'i'}),
       ['<leader>st'] = map('sclang.start'),
       ['<leader>sk'] = map('sclang.recompile'),
       ['<F1>'] = map_expr('s.boot'),
       ['<F2>'] = map_expr('s.meter'),
     },
     sclang = {
       cmd = 'C:/Program Files/SuperCollider-3.13.0/sclang.exe'
     },
   })
   EOF

   autocmd VimEnter * NERDTree
   set tabstop=4
   set shiftwidth=4
   ```

3. Start Neovim, run `:PlugInstall`, and restart it. It shows an error about `scnvim` until you've done this.
4. Open a `.scd` file and run `:checkhealth scnvim`.
5. For syntax colours, start SuperCollider with `\st`, then run `:SCNvimGenerateAssets`.

## Starting and stopping

| Step | Neovim | SuperCollider IDE |
|---|---|---|
| 1. Open `nanoK_grain4.1.scd` | `nvim nanoK_grain4.1.scd` | File > Open |
| 2. Start SuperCollider | `\st` | already running |
| 3. Boot the server, and wait until it's ready | `F1` | Ctrl+B |
| 4. Put the cursor inside the big `( ... )` block and run it | `Ctrl-e` | Ctrl+Enter |
| Stop | `F12` | Ctrl+. |

The window opens after a second or so, and the first instrument starts a few seconds later. The first time, a dialog may ask you to choose a sample.

Stopping ends all sound and closes the window, so **save your patch first**. To start again, run the block again. The server doesn't need booting again.

## Neovim cheat sheet

`\` is the leader key. The SuperCollider keys only work in `.scd` and `.sc` files.

**SuperCollider**

| Key | Does |
|---|---|
| `\st` | start SuperCollider |
| `F1` | boot the server |
| `Ctrl-e` | run the block the cursor is in (or the selection, in visual mode) |
| `Alt-e` | run the current line |
| `F12` | stop everything |
| `F2` | show the server's level meters |
| `\sk` | recompile, after adding quarks or extensions |
| `Enter` | show or hide the post window |
| `Alt-Enter` | the same, in insert mode |
| `Alt-Shift-l` | clear the post window |
| `Ctrl-k` | show the arguments of the method under the cursor |
| `K` | help for the word under the cursor |
| `:SCNvimStop` | quit SuperCollider |

**Files, windows and tabs**

| Key | Does |
|---|---|
| `:w` | save |
| `:e` | reload the file after it was changed elsewhere |
| `:e!` | reload it and throw away your own changes |
| `:checktime` | reload every open file that was changed elsewhere |
| `gt` / `gT` | next / previous tab |
| `Ctrl-w w` | next window |
| `Ctrl-w h j k l` | window to the left / below / above / right |
| `:NERDTreeToggle` | show or hide the file list |
| `o` or `Enter` | (in the file list) open a file |
| `t` | (in the file list) open a file in a new tab |
| `u` / `Ctrl-r` | undo / redo |
| `/text` then `n` / `N` | search, next / previous match |
| `:qa` | quit |

Files in `lib/` are read from disk each time you run the main block. After changing one, save it, then stop and run the block again.

## Using the synth

Hold the mouse over any control to see what it does. All values go from 0 to 127. Drag along a bar to change it.

### Top of the window

| Control | Does |
|---|---|
| **inst 1-8** | Click to select an instrument, right click to mute, Ctrl + right click to solo. Click the first empty one to add an instrument, starting with the current one's sample and sound |
| **Level meters** | What each instrument sends to the mix: after its pan, LPF, level and mute, from the louder channel |
| **scene 1-16** | Right click to store the current sound, click to recall it. Scenes don't change the instrument's level |
| **Sequence**, **Step Time** | Solo each instrument in turn, and how many seconds to stay on each. When you turn it off, the last one stays soloed: Ctrl + right click it to hear the others again |
| **Mute Ramp Time** | Fade time in seconds for mutes, solos and level and send changes. Fades are even in loudness and take the whole time. Press Enter after typing a value |
| **Scale** | Scale the `pitch` knob steps through, for all instruments: i-iv-v (root, fourth and fifth), chromatic, major, minor, pentatonics, blues, modes and more. Changing it retunes every instrument straight away, keeping the knob where it is |
| **BPM** | Tempo of the step sequencers |

The waveform shows the selected instrument's sample, the part of it being used, and where it is playing.

### Tabs

| Tab | What's on it |
|---|---|
| **Instrument** | The selected instrument's sound: see [Instrument parameters](#instrument-parameters). Click a number to step down, right click to step up |
| **Mixer** | Level, low pass filter, pan and effect sends for every instrument. Click a level's name to mute, Ctrl + click to solo. The button beside each send's name switches it between `post` (after the level, so turning the level down turns the send down too; the default) and `pre` (before the level, so the level doesn't change it: turn the level right down to hear only the effect). Muting or soloing silences a send either way. Patches save the switches |
| **Reverb** | The shared reverb, and the volume of the Play button's file |
| **Echo** | The shared echo. With feedback above about 64, the echoes build up instead of dying away |
| **LFOs** | The selected instrument's 6 LFOs: see [LFOs](#lfos) |
| **VST FX** | **Browse** chooses a VST effect, **GUI** opens its window |
| **Code** | [Live coding](#live-coding) |

To hear a shared effect, turn up an instrument's send to it on the Mixer tab.

### LFOs

Each instrument has 6 LFOs. An LFO moves one parameter up and down around the value you've set.

**To start one:** choose a parameter in **par**, then turn up **lev**. The other settings start at usable values.

The thin strip under each level shows what the LFO is doing now: zero in the middle, full level at the ends. Click a number to step it down, right click to step it up. To set LFOs from live code, see [Events](#events).

#### LFO settings

| Setting | Range | Does |
|---|---|---|
| **par** | A parameter | What the LFO moves. See [What an LFO can move](#what-an-lfo-can-move) |
| **wave** | `sine`, `ramp up`, `ramp down`, `tri`, `square`, `rand`, `snh` | The shape. See [Waves](#waves) |
| **width** | 0–127 | Changes the shape of `tri` and `square` only |
| **slew** | 0–127 | Limits how fast the output can move. 0 is no limit. Higher values turn jumps into slopes, up to 5 seconds for a full swing at 127. See [Waves](#waves) |
| **pol** | `bi`, `up`, `down` | `bi` swings both ways around the parameter's value. `up` moves it only above, `down` only below |
| **rate** | 0–127 | Speed, from one cycle every 100 seconds up to 10 cycles a second. 64 is about one cycle every 3 seconds. Not used while **sync** is on |
| **sync** | `off`, `1/16` to `16` | Ties one cycle to a length at the BPM. See [Sync and phase](#sync-and-phase) |
| **phase** | 0–127 | Where in its cycle the LFO starts. See [Sync and phase](#sync-and-phase) |
| **retrig** | `off`, `step`, `1 shot` | Restarts the LFO from the step sequencer. See [Retrigger](#retrigger) |
| **lev** | 0–127 | How far it moves the parameter. At 127, up to 63 steps either way |

#### Waves

| Wave | Shape |
|---|---|
| `sine` | A smooth swing |
| `ramp up`, `ramp down` | Rises or falls steadily, then jumps back |
| `tri` | Rises, then falls. **width** sets where it peaks: 0 is a falling ramp, 64 a triangle, 127 a rising ramp |
| `square` | Jumps between high and low. **width** sets how much of each cycle it stays high |
| `rand` | Swings smoothly like `sine`, but each swing goes to a random point. It changes direction twice per cycle |
| `snh` | Sample and hold: jumps to a random value twice per cycle |

**slew** smooths any wave by limiting how fast it can move. It turns `square` into a trapezoid, the ramps' jumps into slopes, and `snh` into gliding random steps. A fast LFO with a lot of slew can't reach its peaks, so it also gets smaller.

#### Sync and phase

**sync** sets the length of one cycle at the BPM, measured in bars of 4 beats:
- `1/4` is one beat, `1` is a bar, and the longest is `16` bars.
- A `t` means a triplet, and a dot means dotted.
- Every cycle starts in step with the sequencers.
- `off` goes back to using **rate**.

**phase** shifts where the LFO starts, in 128ths of a cycle: 32 is a quarter of the way through, 64 halfway. Use it to put LFOs with the same sync or retrigger out of step. For example, two synced sines with phases 0 and 32 make a quadrature pair, each a quarter cycle behind the other.

#### Retrigger

**retrig** restarts the LFO on each sequencer step that has a scene:
- `step` restarts it and keeps it cycling.
- `1 shot` runs one cycle, then holds at its end, like an envelope. For a decay on each step, try `ramp down` with **pol** `up`.

#### What an LFO can move

The **par** list has, in order:
1. **The instrument's parameters**, all except the scan sync and disto type menus.
2. **`mix ...`**, the instrument's mixer settings: level, pan, LPF and the three sends. The mixer's sliders don't move with the LFO.
3. **`lfo1 rate` to `lfo6 level`**, which let one LFO move another LFO's rate or level, or its own. At full level, it moves the setting by up to 63 steps either way. Moving the rate also speeds up or slows down a synced LFO.

#### Starting values

A new instrument's LFOs don't move anything until you choose a **par** and turn up **lev**. They start with:
- **par:** none
- **wave:** `sine`
- **width:** 64
- **slew:** 0
- **pol:** `bi`
- **rate:** 64
- **sync:** `off`
- **phase:** 0
- **retrig:** `off`
- **lev:** 0

Some instruments start with LFOs already set:
- An instrument added with the next empty instrument button, or SET, copies the selected instrument's LFOs.
- **Paste** brings in the copied instrument's LFOs.

### Step sequencer

Each instrument has its own, shown on the right. It plays the instrument's scenes.

1. Store some scenes.
2. Click squares in the grid. Columns are steps and rows are scenes: the first row is scene 1. A step can play one scene, and only stored scenes can be used.
3. Press **Off**, so that it says **On**.

| Control | Does |
|---|---|
| Length menu | Length of a step. A step of `1` lasts 30 / BPM seconds, for example half a second at 60 BPM |
| Number | How many steps to play, 1 to 16 |
| **Off / On** | Turns this instrument's sequencer on or off |
| **step / random** | Play the steps in order, or at random |
| **Latch** | On: the sound carries on through empty steps. Off: empty steps are silent |
| **Ramp up**, **Ramp dn** | Fade times for when empty steps are silent |

### Buttons

| Button | Does |
|---|---|
| **Play** | Plays a stereo sound file along with the instruments |
| **Random** | Randomizes the selected instrument's sound |
| **Save**, **Load**, **Quick Save** | [Patches](#patches) |
| **New Sample** | Loads another sample into the selected instrument, and resets its sound. Mono or stereo |
| **Record** | Records the output, usually to `Documents\SuperCollider\Recordings` |
| **Reset** | Removes all the instruments and starts again with the default sample |
| **Copy**, **Paste** | Copy copies the selected instrument: its sample, sound, scenes, sequence, mixer settings and LFOs. It turns orange while something is copied, and its tooltip says which instrument. Paste replaces the selected instrument with the copy, except for its mute and solo, then empties the copy so Copy goes back to normal. To duplicate an instrument into a new slot, add an instrument and paste into it |

## Instrument parameters

The names are the ones to use in live code. The columns show which nanoKONTROL2 control sets each one, alone or with REW or FF held down.

| Control | Alone | + REW | + FF |
|---|---|---|---|
| Knob 1 | `master vol` | `lpf` | `hpf` |
| Knob 2 | `grain rate` | `grain rate jitter` | `distortion` |
| Knob 3 | `pitch` | `pitch jitter` | `fine pitch` |
| Knob 4 | `position` | `fine position` | `scan sync` |
| Knob 5 | `grain duration` | `grain attack` | `grain release` |
| Knob 6 | `volume` | `ring lev` | `ring freq` |
| Knob 7 | `delay send` | `delay mod` | `del mod rate` |
| Knob 8 | `reverb send` | `reverb time` | `reverb damp` |
| Slider 1 | `phaser mix` | `phaser rate` | `phaser feedback` |
| Slider 2 | `posn lfo level` | `posn lfo rate` | `posn lfo shape` |
| Slider 3 | `disto type` | `disto tone` | `lpf resonance` |
| Slider 4 | `scan rate` | `scan shape` | `scan width` |
| Slider 5 | `duration jitter` | `pan jitter` | |
| Slider 7 | `delay time` | `delay repeats` | |

Good ones to start with:

- **position** chooses which part of the sample you hear, and **scan width** and **scan rate** sweep through it.
- **scan sync** restarts the sweep from its start every period, or never with `off`. The period is in bars of 4 beats at the BPM: `1` is a bar, `1/4` a beat and `1/16` a sixteenth note, and a dot means dotted. These aren't the sequencer's step lengths, where `1` is half a beat. Every instrument's restarts fall on the same sequencer clock, so different periods line up: `2` and `4` restart together every `4`. A sweep slower than the period never reaches the right of the scan width. With the **ramp down** scan shape the sweep starts at the right.
- The **posn** LFO box has a thin strip along the bottom showing the LFO's output now: zero in the middle, full level at the ends. For tremolo, filter sweeps and the like, use the [LFOs](#lfos) tab.
- **distortion** blends in the kind chosen in **disto type**: `fuzz` (hard and buzzy), `fold` (a wavefolder: smooth, then metallic as you turn it up), `tube` (warm overdrive) or `crush` (lo-fi: fewer samples and bits). **disto tone** darkens the distorted sound only. Turn it down to tame fold and crush.
- **lpf resonance** adds a peak at the **lpf** cutoff. It turns the rest down a little, like an analogue filter. At 0 the filter is a plain low pass.
- **phaser mix** sweeps notches through the sound: 0 is off. **phaser rate** sets the sweep's speed, and **phaser feedback** makes it sharper and more ringing. The left and right sides sweep a quarter cycle apart.
- **grain rate** and **grain duration** set the texture, from separate clicks to a smooth drone.
- **pitch** moves in steps of the scale chosen in the **Scale** menu at the top of the window.
- The **jitter** parameters add randomness.

`volume` is the dry sound only, so turning it down leaves just the delay and reverb. `master vol` is the whole instrument, and is the same as its level in the mixer.

## Patches

**Save** stores all the instruments with their samples, scenes, sequences, LFOs and mixer settings, plus the shared effects, the tempo, the scale and the VST effect. It doesn't store the Code tab.

**Quick Save** saves over the patch you last saved or loaded, without asking, and shows Saved for a moment. Its tooltip names the file. After a Reset, or before any save or load, it asks for a file like Save. The Save and Load dialogs open in the folder of the last patch, remembered between runs in `last_patch_dir.txt`.

- **The sample itself isn't saved, only its location.** Keep samples where they are.
- **A VST effect's settings go in a second file**, `<patch name>.vst`. Keep the two files together, and load the patch file, not the `.vst` one. The VST opens once the samples have loaded, which takes a few seconds with long samples: the post window says `Loaded VST` when it's ready.
- **Loading replaces all the current instruments.** If one of the patch's samples is missing, loading stops there, and the instruments you had are gone.
- **Patches saved before the phaser was added** load with the phaser, disto type, disto tone and lpf resonance at their starting values: those controls used to be the amp and lpf LFOs. An LFO that pointed at one of those LFOs moves nothing.
- Patches from older versions still load.

The file format is described above `m_save_patch` in `lib/multi.scd`.

## Live coding

With the synth running, you can control it with patterns, from your editor or the Code tab. There are examples in `live/`.

**Instruments are numbered from 0 in code**, so `inst: 0` is the one called inst 1 in the window.

### Simple patterns

```supercollider
// name, instrument, parameter, values, seconds between them
x.mpat(\first, 0, "lpf", Pseq([0, 50, 100], inf), 1);

x.mstop(\first);   // stop it
x.mstart(\first);  // start it again
x.mstopall;        // stop all of them
x.mlist;           // names of the patterns
```

Running `x.mpat` again with the same name replaces the pattern. To set something just once:

```supercollider
x.mset(0, "position", 64);
```

### Events

These event types work with `Pbind` and the rest of SuperCollider's patterns:

| Type | Sets | Keys |
|---|---|---|
| `\mset` | an instrument parameter | `inst`, `param`, `val` |
| `\mpan` | pan | `inst`, `val` |
| `\maux` | reverb send | `inst`, `val` |
| `\maux2` | echo send | `inst`, `val` |
| `\maux3` | VST send | `inst`, `val` |
| `\mpre` | take a send before the level (`val` `true`) or after it (`false`) | `inst`, `send` (1 reverb, 2 echo, 3 VST), `val` |
| `\mfx2` | a shared echo parameter | `param`, `val` |
| `\msolo` | solo. The same instrument again turns it off | `inst` |

```supercollider
(
Pdef(\pos, Pbind(
	\type, \mset,
	\inst, 0,
	\param, "position",
	\val, Pwhite(10, 110, inf),
	\dur, Prand([1, 2, 4], inf)
)).play;
)

Pdef(\pos).stop;
```

For `param`, use:

- **`\mset`:** any name in [Instrument parameters](#instrument-parameters), or an LFO setting. `lfo1par` is LFO 1's parameter, and `lfo1wave` (`"sine"`, `"ramp up"`, `"ramp down"`, `"tri"`, `"square"`, `"rand"` or `"snh"`), `lfo1width` (0-127), `lfo1slew` (0-127), `lfo1pol` (`"bi"`, `"up"` or `"down"`), `lfo1rate`, `lfo1sync` (`"off"` or a length from the sync menu, such as `"1/4"`), `lfo1phase` (0-127), `lfo1retrig` (`"off"`, `"step"` or `"1 shot"`) and `lfo1lev` are its other settings. The rest are `lfo2par` to `lfo6lev`.
- **`\mfx2`:** `FX level`, `length`, `lpf`, `feedback`, `sep`, `hpf`, `rev send` or `VST fx send`.

**Don't use the variables `s`, `t`, `x`, `o` or `f` in your own code.** The app uses them, and changing `t`, for example, breaks the BPM control. Names that start with `~` are safe, apart from `~x`.

### Code tab

**Run** runs the code in the window, **Clear** goes back to the example, **Reset** stops the `x.mpat` patterns, and **Load** gets code from a file. The small squares store pieces of code: right click to store, click to get it back. They last until you stop the app.

## nanoKONTROL2

**Control from the nanoKONTROL2 is currently turned off.** To turn it on, remove the `//` from this line in `nanoK_grain4.1.scd`, and plug it in before starting SuperCollider:

```supercollider
//g_midi.m_update(p_val,p_num,p_chan,p_src);
```

The knobs and sliders then change the selected instrument, as shown in [Instrument parameters](#instrument-parameters), while the Instrument tab is showing. A control does nothing until you move it to the parameter's current value, so the sound doesn't jump. Its number turns bright green when it has taken over.

The buttons, and the knobs and sliders on the other tabs:

| Control | Does |
|---|---|
| S buttons | select instrument |
| M buttons | mute (+ REW: solo) |
| R buttons | recall scene (+ REW: store scene) |
| CYCLE | switch between the Instrument, Mixer and Reverb tabs |
| SET | new instrument |
| marker `<` and `>` | previous and next instrument |
| Knobs and sliders, on the Mixer tab | pan (+ REW: reverb send) and level |
| Knobs, on the Reverb and Echo tabs | effect settings |

## Settings

These are near the top of `nanoK_grain4.1.scd`:

| Setting | Does |
|---|---|
| `g_default_soundfile` | Sample to start with. If you choose another when asked, that is saved in `default_sample.txt` and used instead. Delete that file to go back |
| `g_scale` | Scale to start with, by name, such as `"major"`. The names and their notes are in `scales` in `lib/multi.scd`, where you can add your own |
| `g_log_level` | How much to log: `\error`, `\warning`, `\info` or `\debug` |
| `g_log_to_file`, `g_log_file` | Log to a file instead of the post window, and where it is: `debug.txt` next to the main script |
| `g_vst_folder` | A folder of VST plugins to search as well as the standard VST folders. If it's missing, the post window says so |

### Strict mode

Optional, and only useful if you're changing the code. `Event.strict = true` gives an error when the code calls a method that doesn't exist, instead of ignoring it. It needs two changes to the `IdentityDictionary` class, in `SCClassLibrary\Common\Collections\Dictionary.sc` where SuperCollider is installed. Add this at the top of the class:

```supercollider
	classvar <>strict = false;
```

Then, in its `doesNotUnderstand` method, add this just before `^nil`:

```supercollider
			if ( selector.asString.beginsWith("m_") && strict) {
				"Method [%] not understood by identity dictionary.".format(selector.asCompileString).throw;
			};
```

## Troubleshooting

| Problem | Try |
|---|---|
| `Message 'strict_' not understood` | Do [step 6](#6-edit-the-main-script) of the installation |
| `Class not defined` | Something isn't installed: [step 7](#7-check-it) shows what |
| SuperCollider won't compile after installing a quark | Check that the quarks it depends on were installed too: `Quarks.gui` |
| `Server is not running` | Boot the server, wait until it's ready, and run the block again |
| The server won't boot | Check the audio device and the path to `scsynth.exe` in `startup.scd` |
| `alloc failed` | Increase `memSize` in `startup.scd`, and reboot the server |
| No sound | Check the instrument isn't muted, and that its level is up in the Mixer |
| Nothing from the reverb, echo or VST | Turn up the instrument's send on the Mixer tab |
| No VSTs in the list | Check the folder in the `VSTPlugin.search` line |
| The window doesn't fit | It's 1620 x 1080, and can't be resized |
| Anything else | Set `g_log_level` to `\debug`, run the block again, and look in the post window |

## Files

| File | What it is |
|---|---|
| `nanoK_grain4.1.scd` | Main script: the one to run |
| `lib/multi.scd` | The set of instruments, shared effects and patches |
| `lib/instrument.scd` | One instrument |
| `lib/modulator.scd` | LFOs |
| `lib/add_synthdefs.scd` | The sounds and effects themselves |
| `lib/mappings/` | Parameters, their ranges and nanoKONTROL2 controls |
| `lib/gui.scd`, `lib/gui/` | The window |
| `lib/midi_handler.scd` | nanoKONTROL2 input |
| `lib/api.scd` | Live coding |
| `live/` | Live coding examples |
| `tools/` | Scripts used in development |
| `CLAUDE.md` | Notes on how the code works |
