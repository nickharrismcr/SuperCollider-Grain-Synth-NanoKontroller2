# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

An 8-part sample-based granular synth written in SuperCollider (sclang + scsynth), controlled by a Korg nanoKONTROL2 and a Qt GUI, with a live-coding API for driving it from patterns. There is no build step and no test suite — everything is interpreted `.scd` code.

## Running

- SuperCollider 3.13 on Windows: `C:\Program Files\SuperCollider-3.13.0\sclang.exe` (see `.vscode/settings.json`).
- Normal workflow is interactive, not CLI: open `nanoK_grain4.1.scd` in scide or Neovim (scnvim), boot the server, then evaluate the single top-level `( ... )` block. The user's scnvim keys (from README): `\st` start SC, `F1` boot server, `ctrl-e` evaluate block, `F12` stop (CmdPeriod), `alt-L` clear post window.
- CmdPeriod is hooked to `s.freeAll; Buffer.freeAll; Window.closeAll;` — re-evaluating the main block after a stop is the "restart".
- `live/*.scd` are scratch live-coding snippets, evaluated block-by-block *after* the main block is running (they rely on the `\mset` etc. event types and `x` it defines).
- `tools/lfo_mappings_gen.py` prints boilerplate for `lib/mappings/lfo_mappings.scd`; `tools/myfind <pattern>` is a recursive grep.

### External dependencies

Not vendored — installed in `%LOCALAPPDATA%\SuperCollider\`:
- `Extensions/MyNotificationCenter.sc` — a `NotificationCenter` subclass whose `notify` also logs to `Log(\notification)`. All inter-module messaging goes through it.
- `Extensions/VSTPlugin` (the `\vst` synth / fx3 slot; main script searches `C:/Program Files/Native Instruments/VSTPlugins 64 bit`).
- Quarks: `Log` (all logging), `Feedback` (`Fb` in `\dubecho`), plus ddwCommon/ddwPrototype/crucial-library etc.
- sc3-plugins UGens: `TGrains2`, `JPverb`, `Greyhole`, `DiodeRingMod`.

Paths set at the top of `nanoK_grain4.1.scd`: default sample `g_default_soundfile` (if it won't open, the app asks for one and saves the choice in `default_sample.txt`), `g_vst_folder` (searched as well as the standard VST folders; a warning if missing). The log file is `debug.txt` next to the main script. `last_sample_dir.txt` and `last_patch_dir.txt` remember dialog folders between runs; all of these are gitignored.

## Architecture

### Module/"object" pattern

There are no classes. Each file in `lib/` evaluates to an **Event used as an object**: fields declared as `key:nil`, methods as `m_name: { |self, ...| ... }`, called as `obj.m_name(args)` (Event passes `self` implicitly). Some files instead return a function that builds/returns such an Event (`instrument.scd`, `multi.scd` are imported then `.value`d; GUI sub-panels in `lib/gui/*.scd` are functions taking the gui object).

`Library.at(\import).("lib/foo.scd")` is the homemade import: it `compileFile`s a path relative to the main script's directory and evaluates it. Modules are wired together by passing references into `m_init(...)` calls in the main block's init function `f`, not by globals.

`Event.strict = true` is set at startup — calling an unknown `m_` method on an Event throws instead of silently returning nil. Typos in method names are runtime errors.

### Object graph

- **`multi`** (`lib/multi.scd`) — the collection of up to 8 instruments, the active index, soloing, and the global buses/synths: `mixbus` → master `\out` synth (id 99), plus fx sends `fxbus`→`\jpv` (JPverb, "fx"), `fx2bus`→`\dubecho` ("fx2"), `fx3bus`→`\vst` ("fx3"). Also patch save/load (custom CSV with line-type prefixes, documented above `m_save_patch`) and instrument-sequencing. Patches are version 3: loading an older one gives `version3_controls` ( slider 1 and 3's, once the amp and lpf lfos ) their `init` values via `m_patch_value`, since patches store values by control, not by name. Bump the version the same way when a control's meaning changes.
- **instrument** (`lib/instrument.scd`) — the prototype. `multi.m_new_instrument` creates each part as `Event.new(60, proto)` and calls `m_init`. Each instance owns: a `\grain` synth → per-instrument `\delay` and `\rev` synths → its `\out` channel-strip synth (vol/pan/lpf/3 aux sends to the global fx buses), 16 scenes, a 16×16 step sequencer, and a `modulator`.
- **modulator** (`lib/modulator.scd`) — 8 `\lfo` synths writing to one 8-channel control bus block. The LFOs run entirely on the server: each parameter an LFO targets gets a `\parmod` synth that adds the LFOs (±63 at full level) to the parameter's 0–127 value, applies the parameter's curve and writes a bus the synth argument is `.map`ped to. The curve comes from the mapping's `mod:` spec (instrument params) or the instrument's `mix_mod_specs` (mixer settings, which go through the `\out` synth's `*mod` offset inputs). sclang only reads the buses for display (`m_update_display`, 20 Hz, selected instrument). An LFO targeting another LFO (`"lfo2 rate"`, `"lfo2 level"`) needs no parmod: each `\lfo` synth reads the whole bus block and weights it by its `ratemods`/`levmods`. Retriggered LFOs restart from `inst.m_seq_tick` via `modulator.m_step`. The wave/polarity/retrigger choices live on the instrument proto (`lfo_waves`, `lfo_polarities`, `lfo_retrigs`), in the order the synth's `Select`s use.
- **gui** (`lib/gui.scd` + `lib/gui/*`) — one window; `mode` selects the panel: 0 instrument params, 1 mixer, 2 fx (JPverb), 3 fx2 (dubecho), further tabs for fx3/LFO/code. `m_get_mode()` is consulted by MIDI handlers to decide what knobs/sliders mean.
- **api** (`lib/api.scd`, bound to interpreter var `x` and `~x`) — live-coding entry points; registers custom event types `\mset \mpan \maux \maux2 \maux3 \mpre \mfx2 \msolo` so `Pbind(type: \mset, inst:, param:, val:, ...)` drives instrument params. Header comment in the file documents them.

### Parameter mappings and soft takeover

`lib/mappings/*_mappings.scd` define a dictionary keyed by **control name** (`"KNOB_1"`, `"SHIFT_1+KNOB_1"`, `"SHIFT_2+SLIDER_8"`…) → mapping Event `(group, order, name, lastval, matched, init, func, randomizable)`. `func` is `{ |self, val, inst| ... }` and converts a 0–127 value to synth units (`linlin`/`linexp`) and calls `inst.grain.set(...)` etc. Instrument mappings also have a `mod:` spec ( node, arg, lo, hi, curve, optional mul / offset / lag ) that must describe the same curve as `func`, for the LFOs' `\parmod` synths. `lag` names the synth's glide-time input for that argument and its usual time: while moved, the modulator shortens it so LFO jumps stay sharp, and the parmod glides the base value instead. Setting a mapped synth argument unmaps it, so `inst.m_wrap_funcs` wraps every func to re-map in the same bundle while any LFO moves a parameter: set moved arguments only through the mapping funcs ( or the mixer setters, which call `modulator.m_mix_changed` ). All parameter values throughout (params dicts, scenes, patches, LFO offsets, api `val`s) are in **0–127 MIDI space**.

- `m_get(controlName)` looks up by control; `m_get_param(paramName)` maps human param name (e.g. `"position"`, `"lpf"`) → control name. The api and LFOs address params by name; MIDI/GUI by control.
- **Soft takeover:** a hardware control only takes effect once its value equals `lastval` (`matched` becomes true). `m_unmatch_group` and the `m_unset_*_match` methods reset this when context changes. GUI and api paths (`m_setcontrol_gui`, `m_setcontrol_direct`) bypass matching.
- Each instrument `deepCopy`s the mappings at init so `lastval`/`matched` are per-instrument.
- `menu:true` makes the instrument panel show a menu instead of a bar, its choices spread evenly over 0–127: the mapping's `items`, or the scan sync periods if it has none. Menus have no `mod:` spec, so LFOs can't move them.

### Event flow

Everything is decoupled via `MyNotificationCenter.register(object, message, listener, fn)` / `.notify(object, message, argsArray)`. Object symbols in use: `\midi`, `\gui`, `\inst`, `\multi`, `\fx`, `\fx2`, `\lfos`, `\main`. Typical flows:
- GUI widget → `notify(\gui, \control_change | \level_change | \fx_change | ...)` → handler in main script or `multi` → instrument method → `notify(\inst, \cc_change, [param, val, matched])` → GUI updates display.
- MIDI CC → `lib/midi_handler.scd` `m_update` maps CC number → control name, prefixes `SHIFT_1+`/`SHIFT_2+`/`SHIFT_3+` while REW/FF/STOP are held → `notify(\midi, \midi_in, [name, val])`. Note: the call into it in `f_midi_handler` is currently commented out, so hardware input is disabled.
- scsynth → sclang: `\grain` sends `SendTrig` (`/tr`, play position for the waveform cursor); `\out` sends `SendReply` `/level` (meters). OSCFuncs at the bottom of the main script route these to the GUI.

`NotificationCenter` stores one action per (object, message, listener). Most registrations pass `this` (the Interpreter) as listener, so two registrations of the same object+message from anywhere overwrite each other. `multi.m_init` registers its `\midi,\midi_in` handler for `self` so the main script's ( `f_set_general_actions`, the nanoKONTROL2 buttons ) survives. Use a distinct listener object when adding handlers.

### Clocks

- `t = TempoClock(16)` ticks `multi.m_tick_seqs` (step sequencers); BPM changes set `t.tempo_(32*bpm/60)`.
- AppClock loops: GUI sequencer, LFO display ( level strips, moved parameters, waveform selection ) refresh every 0.05 s; instrument-sequence stepping every `inst_seq_step_time`.
- GUI-touching code from non-AppClock contexts must be wrapped in `{ ... }.defer`.

## Gotchas

- **Single-letter interpreter variables are shared global state.** The main block uses `s` (server), `t` (TempoClock), `x` (api), `o` (OSCFunc), `f` (init fn). Assigning one in live code ( `t=0` ) clobbers it: use `~envir` vars or locals in live snippets.
- Logging: `Log(\gui|\multi|\instrument|\midi|\modulator|\notification|\api|\main)`; level set by `g_log_level` at the top of the main script, and `g_log_to_file` redirects all logs to `g_log_file`.
- Line endings are mixed (some files CRLF, some LF, `.gitattributes` has `text=auto`). Preserve each file's existing endings when editing.
