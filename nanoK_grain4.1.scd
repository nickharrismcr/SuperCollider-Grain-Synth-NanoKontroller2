// =====================================================================================================================
// GRAIN SYNTH FOR NANOKONTROL 2
// =====================================================================================================================
// S buttons     : select instrument
// M buttons     : mute instrument
// R buttons     : select scene / (shift 1) store scene
// REW           : shift 1
// FF            : shift 2
// CYCLE	 : toggle instrument/mixer/fx ui
// SET MARKER    : new instrument
// PREV MARKER   : prev instrument
// NEXT MARKER   : next instrument
// KNOBS/SLIDERS : synth controls
// =====================================================================================================================

(
var f_dump,f_log_level;
var f_add_synthdefs;

var g_midi;
var f_midi_handler,f_set_general_actions;

var g_disk,g_diskbuf,g_playing;
var g_mappings,g_fx_mappings,g_fx2_mappings,g_lfo_mappings;
var f_toggle_record, f_reset, f_toggle_play_from_disk,f_set_log_to_file;
var f_make_instrument,f_make_multi, f_make_gui;
var f_toggle_sequence_scenes, f_set_sequence_bpm, f_load_first_instrument;
var g_saved_soundfile;
var g_instrument,g_recording,g_default_soundfile;
var g_multi,g_gui,g_scale,g_logs,g_log_level,g_log_to_file,g_log_file,g_vst_folder;


//-------------------------------------------------------------------------------------------------------------------------
// constants
//-------------------------------------------------------------------------------------------------------------------------
g_default_soundfile="D:/samples/saw.wav";
// startup scale for the pitch knob, one of the names in scales in lib/multi.scd
g_scale = "i-iv-v";
g_logs = [ \main, \gui, \multi, \instrument, \midi, \modulator, \notification, \api ];
g_log_level = \info;
g_log_to_file = false;
// next to this script
g_log_file = thisProcess.nowExecutingPath.dirname ++ "/debug.txt";
// VST plugins are searched for here as well as in the standard VST folders
g_vst_folder = "C:/Program Files/Native Instruments/VSTPlugins 64 bit";

//-------------------------------------------------------------------------------------------------------------------------
// return a function or event defined in an external file : crude import functionality!
Library.put(\path,thisProcess.nowExecutingPath.dirname);

Library.put(\import, {
	|  script |
	var path,func;

	path=Library.at(\path);
	script.debug("Import");
	func=this.compileFile(path++"/"++script);
	if ( func == nil ) { Log(\main).error("Import failed, could not compile %",script); };
	func.();
});
//------------------------------------------------------------------------------------------------------------------------
f_set_log_to_file = {
	if (g_log_to_file) {
		g_logs.do {
			|log|
			Log(log).actions.clear;
			Log(log).actions.add {
				|item,parent|
				File.use(g_log_file,"a",{
					|file|
					file.putString("% [%] % : %\n".format(
						item[\time].format("%Y-%m-%d %H:%M:%S"),
						parent.name.asString.toUpper,
						item[\level],
						item[\string]
					));
				});
			};
		};
	};
};
//------------------------------------------------------------------------------------------------------------------------
f_log_level = {
	|  level |
	Log(\main).level = level;
	g_logs.do { |x| Log(x).level = Log(\main).level; } ;
};
//------------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
// Imports
//------------------------------------------------------------------------------------------------------------------------
// add sythdefs to server
f_add_synthdefs=Library.at(\import).("lib/add_synthdefs.scd");
// object to for MIDI input
g_midi=Library.at(\import).("lib/midi_handler.scd");
// define midi cc param mappings
g_mappings = Library.at(\import).("lib/mappings/inst_mappings.scd");
g_fx_mappings = Library.at(\import).("lib/mappings/jpverb_mappings.scd");
g_fx2_mappings = Library.at(\import).("lib/mappings/dubecho_mappings.scd");
g_lfo_mappings = Library.at(\import).("lib/mappings/lfo_mappings.scd");
// instrument
f_make_instrument=Library.at(\import).("lib/instrument.scd").value;
// collection of instruments
f_make_multi=Library.at(\import).("lib/multi.scd").value;
// gui
f_make_gui=Library.at(\import).("lib/gui.scd");
// live coding api
x = Library.at(\import).("lib/api.scd");

//-------------------------------------------------------------------------------------------------------------------------
//-------------------------------------------------------------------------------------------------------------------------
//-------------------------------------------------------------------------------------------------------------------------
// MIDI CC event handler, calls midi object update method
f_midi_handler= {

	| p_val,p_num,p_chan,p_src |
	//g_midi.m_update(p_val,p_num,p_chan,p_src);
};


//-------------------------------------------------------------------------------------------------------------------------
// instrument object dump
f_dump={

	|  inst |

	if (( inst == nil ),
		{ "inst dump is nil".postln; },
		{ inst.keysValuesDo { |k,v|  "%:%".format(k,v).postln }; }
	);

};

//------------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
//-----------------------------------------------------------------------------------------------------------------------
//-----------------------------------------------------------------------------------------------------------------------
f_set_general_actions={

	// register to handle various buttons to add/select instruments etc
	MyNotificationCenter.register( \midi, \midi_in, this, {
		|  name,val,num,inst |

		// prev/next/new instrument
		if (( name == "PREV_MARK" && val == 127 ), { g_multi.m_prev_instrument(); });
		if (( name == "NEXT_MARK" && val == 127 ), { g_multi.m_next_instrument(); });
		if (( name == "SET_MARK"  && val == 127 ), { g_multi.m_new_instrument_clone(); });

		// cycle toggles synth/mixer mode
		if (( name == "CYCLE" && val == 127 ), {
			switch (g_gui.m_get_mode(),
				0,{ g_gui.m_set_mode(1); },
				1,{ g_gui.m_set_mode(2); },
				2,{ g_gui.m_set_mode(0); });
		});
		// synth mode
		if (( g_gui.m_get_mode() == 0 ), {

			// save scenes
			if (( name.find( "SHIFT_1+R_BUTTON") != nil && val == 127 ), {
				num=name.split($_)[3].asInteger;
				g_multi.m_active().m_save_scene(num-1);
			});

			// load scenes
			if (( name.beginsWith( "R_BUTTON")  && val == 127 ), {
				num=name.split($_)[2].asInteger;
				g_multi.m_active().m_load_scene(num-1);
			});

			// select active instrument
			if (( name.beginsWith( "S_BUTTON")  && val == 127 ), {
				num=name.split($_)[2].asInteger;
				g_multi.m_set_instrument(num-1);
			});

			// mute instrument
			if (( name.beginsWith( "M_BUTTON")  && val == 127 ), {
				num=name.split($_)[2].asInteger;
				inst=g_multi.m_get(num-1);
				if ((inst!=nil),{
					inst.m_toggle_mute();
				});
			});
			// solo instrument
			if (( name.beginsWith( "SHIFT_1+M_BUTTON")  && val == 127 ), {
				num=name.split($_)[3].asInteger;
				g_multi.m_toggle_solo(num-1);
			});
			// unset mixer slider matched flag
			if (( name.beginsWith("SLIDER" ) ), {
				num=name.split($_)[1].asInteger;
				inst=g_multi.m_get(num-1);
				if ((inst!=nil),{
					inst.m_unset_vol_match();
				});
			});
			// unset mixer knob matched flag
			if (( name.beginsWith("KNOB" ) ), {
				num=name.split($_)[1].asInteger;
				inst=g_multi.m_get(num-1);
				if ((inst!=nil),{
					inst.m_unset_pan_match();
					inst.m_unset_aux_match();
				});
			});
		});
		// mixer mode
		if (( g_gui.m_get_mode() == 1 ), {
			// set a mixer channel volume
			if (( name.beginsWith( "SLIDER_")), {
				num=name.split($_)[1].asInteger;
				inst=g_multi.m_get(num-1);
				if ((inst!=nil),{
					inst.m_setvol(val,false);
				});
			});
			// set a mixer channel pan
			if (( name.beginsWith( "KNOB_")), {
				num=name.split($_)[1].asInteger;
				inst=g_multi.m_get(num-1);
				if ((inst!=nil),{
					inst.m_setpan(val,false);
				});
			});
			// set a mixer channel aux
			if (( name.beginsWith( "SHIFT_1+KNOB_")), {
				num=name.split($_)[2].asInteger;
				inst=g_multi.m_get(num-1);
				if ((inst!=nil),{
					inst.m_setaux(val,false);
				});
			});
			// mute instrument
			if (( name.beginsWith( "M_BUTTON")  && val == 127 ), {
				num=name.split($_)[2].asInteger;
				inst=g_multi.m_get(num-1);
				if ((inst!=nil),{
					inst.m_toggle_mute();
				});
			});
			// solo instrument
			if (( name.beginsWith( "SHIFT_1+M_BUTTON")  && val == 127 ), {
				num=name.split($_)[3].asInteger;
				g_multi.m_toggle_solo(num-1);
			});
		});
		// fx mode
		if (( g_gui.m_get_mode() == 2 ), {
			var param,mapping;
			mapping=g_fx_mappings.m_get(name);
			if (( mapping != nil ), {
				param=mapping[\name];
				if (( val == mapping[\lastval]),{
					mapping[\matched]=true;
				});
				if (( mapping[\matched] == true ), {
					mapping[\lastval]=val;
					if (( mapping[\name] != nil ), {
						if (( mapping[\name] == "disk play vol"),{
							mapping.func(val,g_disk);
						},{
							mapping.func(val,g_multi.fx);
						});
					});
				});
				MyNotificationCenter.notify(\fx,\cc_change,Array.with(param,val,mapping[\matched]));
			});

		});
		// fx 2 mode
		if (( g_gui.m_get_mode() == 3 ), {
			var param,mapping;
			mapping=g_fx2_mappings.m_get(name);
			if (( mapping != nil ), {
				param=mapping[\name];
				if (( val == mapping[\lastval]),{
					mapping[\matched]=true;
				});
				if (( mapping[\matched] == true ), {
					mapping[\lastval]=val;
					if (( mapping[\name] != nil ), {
						mapping.func(val,g_multi.fx2);
					});
				});
				MyNotificationCenter.notify(\fx2,\cc_change,Array.with(param,val,mapping[\matched]));
			});
		});

	});
	MyNotificationCenter.register(\gui,\toggle_play,this,{
		|  path |
		Log(\main).debug("gui toggle play event");
		f_toggle_play_from_disk.(path);
	});
	MyNotificationCenter.register(\gui,\first_sample,this,{
		|  path |
		f_load_first_instrument.(path);
	});
	MyNotificationCenter.register(\gui,\reset,this,{
		Log(\main).debug("gui reset event");
		f_reset.();
	});
	MyNotificationCenter.register( \gui,\toggle_record,this,{
		Log(\main).debug("gui toggle rec event");
		f_toggle_record.();
	});
	MyNotificationCenter.register( \gui,\inst_sel,this,{
		|  instno |
		Log(\main).debug("gui inst sel event");
		if ((g_multi.inst_count == instno ),{
			g_multi.m_new_instrument_clone();
		});
		g_multi.m_set_instrument(instno);
	});
	MyNotificationCenter.register( \gui,\scene_sel,this,{
		|  sceneno |
		Log(\main).debug("gui scene sel %".format(sceneno+1));
		g_multi.m_active().m_load_scene(sceneno);
	});
	MyNotificationCenter.register( \gui,\scene_store,this,{
		|  sceneno |
		Log(\main).debug("gui scene store %".format(sceneno+1));
		g_multi.m_active().m_save_scene(sceneno);
	});
	MyNotificationCenter.register( \gui,\gui_sel,this,{
		|  mode |
		g_gui.m_set_mode(mode);
	});
	MyNotificationCenter.register( \gui,\level_change,this,{
		|  num,val |
		var inst;
		inst=g_multi.m_get(num.asInteger);
		if ((inst!=nil),{
			inst.m_setvol(val,true);
		});
	});
	MyNotificationCenter.register( \gui,\pan_change,this,{
		|  num,val |
		var inst;
		inst=g_multi.m_get(num.asInteger);
		if ((inst!=nil),{
			inst.m_setpan(val,true);
		});
	});

	MyNotificationCenter.register( \gui,\lpf_change,this,{
		|  num,val |
		var inst;
		inst=g_multi.m_get(num.asInteger);
		if ((inst!=nil),{
			inst.m_set_mix_lpf(val,true);
		});
	});

	MyNotificationCenter.register( \gui,\aux_change,this,{
		|  num,val |
		var inst;
		inst=g_multi.m_get(num.asInteger);
		if ((inst!=nil),{
			inst.m_setaux(val,true);
		});
	});
	MyNotificationCenter.register( \gui,\aux2_change,this,{
		|  num,val |
		var inst;
		inst=g_multi.m_get(num.asInteger);
		if ((inst!=nil),{
			inst.m_setaux2(val,true);
		});
	});

	MyNotificationCenter.register( \gui,\aux3_change,this,{
		|  num,val |
		var inst;
		inst=g_multi.m_get(num.asInteger);
		if ((inst!=nil),{
			inst.m_setaux3(val,true);
		});
	});

	MyNotificationCenter.register( \gui,\bpm_change,this,{
		|  bpm |
		f_set_sequence_bpm.(bpm);
	});

	MyNotificationCenter.register(\main,\sequence_scenes,this,{
		f_toggle_sequence_scenes.();
	});

	MyNotificationCenter.register(\gui,\fx_change,this,{
		|  name,val |
		var mapping;
		if (( g_gui.m_get_mode() == 2 ), {
			if (( name == "disk play vol"),{
				mapping=g_fx_mappings.m_getbyname(name);
				mapping.func(val,g_disk);
				MyNotificationCenter.notify(\fx,\cc_change,Array.with(name,val,mapping[\matched]));
			},{
				g_multi.m_set_fx(\fx,name,val);
			});
		});
	});
	MyNotificationCenter.register(\gui,\fx2_change,this,{
		|  name,val |
		g_multi.m_set_fx(\fx2,name,val);
	});

};

//------------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
//-----------------------------------------------------------------------------------------------------------------------
//-----------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
// start looping an audio file from disk
f_toggle_play_from_disk = {

	|  path |
	var sf;
	if ((g_playing),{
		Log(\main).info("Stop playing from disk");
		g_diskbuf.free;
		g_disk.free;
		g_playing=false;
	},{
		Log(\main).debug("Open % for playing",path);
		sf=SoundFile.openRead(path);
		if ( sf == nil ) { Log(\main).error("Could not open % for playing",path); };
		if ((sf.numChannels == 2),{
			Log(\main).info("Start playing % from disk",path);
			g_diskbuf = Buffer.cueSoundFile(s,path,0,2);
			g_disk=Synth(\disk, [ \out:g_multi.mixbus, \bufnum:g_diskbuf ]);
		},{
			Log(\main).warning("% has % channel(s), must be a stereo soundfile",path,sf.numChannels);
		});
		g_playing=true;
	});
};
//---------------------------------------------------------------------------------------------------------------------------------------------
// toggle recording mode

f_toggle_record = {

	if (( g_recording.not ), {
		g_recording = true;
		Log(\main).info("Start recording");
		s.record;
	},{
		g_recording = false;
		Log(\main).info("Stop recording");
		s.stopRecording;
	}
	);

};

//---------------------------------------------------------------------------------------------------------------------------------------------
f_toggle_sequence_scenes = {

	g_multi.m_active().m_toggle_sequence_scenes();
	g_multi.m_active().seq_step=1;
};
//---------------------------------------------------------------------------------------------------------------------------------------------
f_set_sequence_bpm = {
	|  bpm |
	Log(\main).debug("Set bpm %",bpm);
	g_multi.bpm=bpm;
	t.tempo_(32.0*(bpm/60.0));
	g_multi.m_tempo_changed();
};
//---------------------------------------------------------------------------------------------------------------------------------------------
// add the first instrument. if its sample can't be opened, ask for another, which becomes the default
f_load_first_instrument = {
	|  path |
	var sf;
	sf=SoundFile.openRead(path);
	if ( sf != nil ) {
		sf.close;
		g_multi.m_new_instrument(path);
		if ( path != g_default_soundfile ) {
			// remember it for next time
			g_default_soundfile=path;
			File.use(g_saved_soundfile,"w",{ |file| file.putString(path); });
			Log(\main).info("Default sample is now %",path);
		};
	} {
		Log(\main).warning("Could not open sample %, choose another",path);
		{
			FileDialog.new({ |paths|
				f_load_first_instrument.(paths[0]);
			},
			{ Log(\main).warning("No sample chosen, use the New Sample button to load one"); },
			0,
			0
			);
		}.defer;
	};
};
//---------------------------------------------------------------------------------------------------------------------------------------------
// go back to initial state
f_reset={

	var inst;

	Log(\main).info("Reset");
	g_multi.m_init(g_gui,g_mappings,g_instrument,g_lfo_mappings);
	f_load_first_instrument.(g_default_soundfile);
	g_mappings.m_clear_all_matches();
	if ( g_multi.m_active() != nil ) { MyNotificationCenter.notify(\multi,\changed_inst,g_multi.active); };
	8.do { |id| g_gui.m_update_levels(id,0,0); };
};

//------------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
//-----------------------------------------------------------------------------------------------------------------------
//-----------------------------------------------------------------------------------------------------------------------
// MAIN
//-----------------------------------------------------------------------------------------------------------------------


CmdPeriod.add( { Log(\main).debug("CmdPeriod: free all synths/buffers, close windows"); s.freeAll; Buffer.freeAll; Window.closeAll; });
MyNotificationCenter.clear;
// Events will throw on unknown m_ method calls.
Event.strict = true;
f_log_level.(g_log_level);
f_set_log_to_file.();
MIDIClient.init;
Log(\main).info("MIDI sources found: %",MIDIClient.sources.size);
MIDIIn.connectAll;
MIDIFunc.cc(f_midi_handler);
if ( File.exists(g_vst_folder) ) {
	VSTPlugin.search(s,g_vst_folder);
} {
	Log(\main).warning("VST folder % not found, searching only the standard VST folders. Set g_vst_folder",g_vst_folder);
	VSTPlugin.search(s);
};
if ( s.serverRunning.not ) { Log(\main).warning("Server is not running, boot it and evaluate again"); };

g_recording = false;

// use the sample chosen on an earlier run, if it's still there
g_saved_soundfile=Library.at(\path) ++ "/default_sample.txt";
if ( File.exists(g_saved_soundfile) ) {
	var saved=File.readAllString(g_saved_soundfile).stripWhiteSpace;
	if ( File.exists(saved) ) { g_default_soundfile=saved; };
};

f={
	Log(\main).info("Init...");
	f_set_general_actions.();
	g_multi=f_make_multi.();
	g_multi.fx_mappings=g_fx_mappings;
	g_multi.fx2_mappings=g_fx2_mappings;
	g_instrument=f_make_instrument.();
	g_gui=f_make_gui.();

	f_add_synthdefs.();
	Log(\main).debug("SynthDefs added");
	g_mappings.m_init();
	g_fx_mappings.m_init();
	g_fx2_mappings.m_init();
	g_lfo_mappings.m_init();
	Log(\main).debug("Mappings initialised");
	g_instrument.m_init(g_gui,g_mappings,g_multi);
	g_multi.m_init(g_gui,g_mappings,g_instrument,g_lfo_mappings);
	g_multi.m_set_scale(g_scale);
	g_gui.m_init(g_multi,g_mappings,g_fx_mappings,g_fx2_mappings,g_lfo_mappings);
	Log(\main).debug("GUI initialised");
	x.minit(g_multi);
	~x=x;
	Log(\main).info("Init complete");
	nil;
};
AppClock.sched(1,f);

t=TempoClock.new(16.0);

{
	Log(\main).debug("Starting...");
	s.sync;
	2.wait;
	g_diskbuf = Buffer.alloc(s,2,2);
	g_multi.m_start_synths();
	g_playing=false;
	f_load_first_instrument.(g_default_soundfile);
	MyNotificationCenter.notify( \inst, \mixchange,nil);
	t.sched(0,{
		g_multi.m_tick_seqs();
		1.0;
	});
	Log(\main).info("Started");
}.fork;



AppClock.sched(4,{

	// no instrument yet if waiting for a sample to be chosen
	if ( g_multi.m_active() != nil ) {
		g_gui.m_update_gui_sequencer();
		// the lfos run on the server: read the selected instrument's for its level strips and moving parameters
		g_multi.m_active().modulator.m_update_display();
	};
	g_gui.m_update_lfo_strips();
	0.05;
});

AppClock.sched(4,{
	g_multi.m_seq_step();
	// a step time of 0 would never return from this clock
	g_multi.inst_seq_step_time.max(0.1);
});

// handler to update GUI play cursor from position sent from grain Synth
o=OSCFunc( {
	|msg, time, addr, recvPort|

	var inst_id=msg[2];
	var framepos=msg[3];
	g_gui.m_update_gui_play_pos(inst_id,framepos);

},'/tr',s.addr);

// the instrument lfos' outputs, for the gui's level strips
OSCFunc( {
	|msg|
	g_gui.inst_lfo_levels.put(msg[2].asInteger,msg[3..5]);
},'/lfolev',s.addr);

OSCFunc({
	|  msg |
	{
		var id=msg[3].asInteger;
		if( id != 99 , {
			var amp=msg[4].ampdb.linlin(-40, 0, 0, 1);
			var peak=msg[5].ampdb.linlin(-40, 0, 0, 1);
			g_gui.m_update_levels(id,amp,peak);
		});

	}.defer;

},"/level", s.addr);
)
