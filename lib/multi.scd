//------------------------------------------------------------------------------------------------------------------------
// collection of instruments
(

list:nil,
active:nil,
inst_count:0,
mappings:nil,
lfo_mappings:nil,
proto:nil,
tracefunc:nil,
soloed:-1,
mygui:nil,
mixbus:nil,
fxbus:nil,
fx2bus:nil,
fx3bus:nil,
out:nil,
fx:nil,
fx2:nil,
fx3:nil,
fx_mappings:nil,
fx2_mappings:nil,
// fx params that have been changed, name -> 0-127 value
fx_params:nil,
fx2_params:nil,
// equivalent to the sequencer clock's starting tempo
bpm:30.0,
trace:true,
mute_ramp_time:2.0,
inst_seq:false,
inst_seq_step:0,
inst_seq_step_time:1,
vst_controller:nil,
// scales for the pitch knob : [ name, semitones above the root ]
// the first is the one used before scales could be chosen, and for patches saved then
scales:[
	[ "i-iv-v", [ 0, 5, 7 ] ],
	[ "chromatic", [ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 ] ],
	[ "major", [ 0, 2, 4, 5, 7, 9, 11 ] ],
	[ "minor", [ 0, 2, 3, 5, 7, 8, 10 ] ],
	[ "harmonic minor", [ 0, 2, 3, 5, 7, 8, 11 ] ],
	[ "major pentatonic", [ 0, 2, 4, 7, 9 ] ],
	[ "minor pentatonic", [ 0, 3, 5, 7, 10 ] ],
	[ "blues", [ 0, 3, 5, 6, 7, 10 ] ],
	[ "dorian", [ 0, 2, 3, 5, 7, 9, 10 ] ],
	[ "phrygian", [ 0, 1, 3, 5, 7, 8, 10 ] ],
	[ "lydian", [ 0, 2, 4, 6, 7, 9, 11 ] ],
	[ "mixolydian", [ 0, 2, 4, 5, 7, 9, 10 ] ],
	[ "whole tone", [ 0, 2, 4, 6, 8, 10 ] ],
	[ "fifths", [ 0, 7 ] ],
	[ "octaves", [ 0 ] ]
],
scale:"i-iv-v",
// rate ratios the pitch knob picks from, built from scale by m_set_scale
scale_ratios:nil,
// the same ratios on the server, for an lfo moving pitch. see the \parmod synth
ratio_buf:nil,
// a copied instrument's patch lines, split into fields, or nil. see m_copy_instrument
clipboard:nil,
// the patch last saved or loaded, which Quick Save saves over. nil after a reset
patch_path:nil,
// while a patch loads, its version ( 0 before version 2 ), else nil. see m_patch_value
loading_version:nil,
// controls whose parameters changed in patch version 3: the amp and lpf lfos became the phaser, disto type and tone, and
// lpf resonance. an older patch's values for them would mean something else now, so they load at their starting values
version3_controls:[ "SLIDER_1", "SHIFT_1+SLIDER_1", "SHIFT_2+SLIDER_1", "SLIDER_3", "SHIFT_1+SLIDER_3", "SHIFT_2+SLIDER_3" ],
m_init: {
	| self,gui,mappings,proto,lfo_mappings | 

	Log(\multi).debug("init, freeing % instrument(s)",self.list.size);
	self.mygui=gui;
	self.list.do {
		| inst |

		inst.m_set_sync("off");
		inst.grain.free;
		inst.rev.free;
		inst.del.free;
		inst.out.free;
		inst.modulator.m_free();
		MyNotificationCenter.unregister(\gui, \control_change, inst);
		MyNotificationCenter.unregister(\gui, \control_step, inst);
		MyNotificationCenter.unregister( \midi, \midi_in, inst);
	};
	self.list.free;
	self.list=Array.new(8);
	self.active=0;
	if ((self.mappings==nil), { self.mappings=mappings.deepCopy; });
	self.lfo_mappings=lfo_mappings;
	if ((self.proto==nil), { self.proto=proto; });
	self.inst_count=0;
	self.loading_version=nil;
	// a reset or a load starts from nothing. a load sets it again once it has finished
	self.m_set_patch_path(nil);
	if ((self.fx_params==nil), { self.fx_params=Dictionary.new(); });
	if ((self.fx2_params==nil), { self.fx2_params=Dictionary.new(); });

	// wire MIDI cc change to instrument control change. registered for self, not this: the main script's handler
	// for the nanoKONTROL2 buttons is registered for this, and would be replaced
	MyNotificationCenter.register( \midi, \midi_in, self, {
		| name, val |
		self.m_active().m_setcontrol(name,val);
	});
	MyNotificationCenter.register( \gui, \control_change, this, {
		| name, val |
		self.m_active().m_setcontrol_gui(name,val);
	});
	MyNotificationCenter.register( \gui, \control_step, this, {
		| name, button |
		self.m_active().m_stepcontrol_gui(name,button);
	});
	// a mixer send's pre/post button: channel num ( 0-7 ), which is 1 reverb, 2 echo, 3 vst
	MyNotificationCenter.register( \gui, \send_pre_change, this, {
		| num, which, pre |
		self.m_get(num.asInteger) !? { |inst| inst.m_set_send_pre(which,pre) };
	});
	MyNotificationCenter.register( \gui, \lfo_change, this, {
		| name, val | 
		self.m_active().m_setlfo_gui(name,val);
	} );
	MyNotificationCenter.register( \gui, \mute_ramp_time_change, this, {
		| val |
		self.m_set_mute_ramp_times(val);
	});
	MyNotificationCenter.register( \gui, \toggle_sequence, this, {
		self.m_toggle_sequence();
	});
	MyNotificationCenter.register( \gui, \seq_step_time_change, this, {
		| val |
		self.m_set_seq_step_time(val);
	});
	MyNotificationCenter.register( \gui, \scale_change, this, {
		| ccname, name |
		self.m_set_scale(name);
	});
	MyNotificationCenter.register( \gui, \vst_browse, this, {
		self.vst_controller.browse;
	});
	MyNotificationCenter.register( \gui, \vst_gui, this, {
		if ( self.vst_controller.isOpen ) {
			self.vst_controller.editor;
		} {
			Log(\multi).warning("No VST open yet: choose one with Browse, or wait for a patch's VST to open");
		};
	});

	Log(\multi).debug("init done");

},
m_start_synths: {
	
	| self | 
	Log(\multi).debug("Starting synths");
	self.mixbus = Bus.audio(s,2);
	self.fxbus = Bus.audio(s,2);
	self.fx2bus = Bus.audio(s,2);
	self.fx3bus = Bus.audio(s,2);
	self.out=Synth(\out, [ \in:self.mixbus , \out: 0, \vol: 1.0, \id: 99 ]);
	self.fx3=Synth(\vst, [ \in:self.fx3bus, \out: self.mixbus ]);
	self.fx=Synth(\jpv, self.m_fx_args());
	self.fx2=Synth(\dubecho, self.m_fx2_args());
	self.vst_controller=VSTPluginController(self.fx3);
	// room for the longest scale: 12 notes in 10 octaves
	self.ratio_buf=Buffer.alloc(s,128,1,{ |buf| self.scale_ratios !? { buf.setnMsg(0,self.scale_ratios) } });
	Log(\multi).debug("buses: mix % fx % fx2 % fx3 %",self.mixbus.index,self.fxbus.index,self.fx2bus.index,self.fx3bus.index);
	Log(\multi).debug("nodes: out % fx % fx2 % fx3 %",self.out.nodeID,self.fx.nodeID,self.fx2.nodeID,self.fx3.nodeID);
},
m_fx_args: {
	| self |
	[ \in:self.fxbus, \out: self.mixbus, \aux: self.fx3bus ];
},
m_fx2_args: {
	| self |
	[ \in:self.fx2bus, \out: self.mixbus, \aux: self.fxbus, \aux2: self.fx3bus ];
},
//------------------------------------------------------------------------------------------------------------------------
// set a param of a global fx ( which = \fx or \fx2 )
m_set_fx: {
	| self,which,name,val |
	var mapping;

	mapping=if ( which == \fx ) { self.fx_mappings.m_getbyname(name) } { self.fx2_mappings.m_getbyname(name) };
	if ( (mapping != nil) and: { mapping[\name] != nil } ) {
		if ( which == \fx ) {
			mapping.func(val,self.fx);
			self.fx_params.put(name,val);
		} {
			mapping.func(val,self.fx2);
			self.fx2_params.put(name,val);
		};
		MyNotificationCenter.notify(which,\cc_change,Array.with(name,val,mapping[\matched]));
	} {
		Log(\multi).warning("Unknown % param [%]",which,name);
	};
},
//------------------------------------------------------------------------------------------------------------------------
// put the global fx back to their starting state
m_reset_fx: {
	| self |

	self.fx_params.keysDo {
		| name |
		MyNotificationCenter.notify(\fx,\cc_change,Array.with(name,self.fx_mappings.m_getbyname(name)[\init],false));
	};
	self.fx2_params.keysDo {
		| name |
		MyNotificationCenter.notify(\fx2,\cc_change,Array.with(name,self.fx2_mappings.m_getbyname(name)[\init],false));
	};
	self.fx_params=Dictionary.new();
	self.fx2_params=Dictionary.new();
	self.fx=Synth.replace(self.fx,\jpv,self.m_fx_args());
	self.fx2=Synth.replace(self.fx2,\dubecho,self.m_fx2_args());
},
m_set: {
	| self, instno, param, val |
	var inst;
	inst=self.m_get(instno);
	if ( inst != nil ) { 
		inst.m_setcontrol_direct(param,val);
	} {
		Log(\multi).warning("No instrument %, cannot set [%] to %",instno,param,val);
	};
},
m_active: {
	| self | 
	//Log(\multi).debug("active %".format(self.active));
	self.list.at(self.active);
},
m_get: {
	| self,id | 
	self.list.at(id);
},
m_set_active: {
	| self,id | 
	Log(\multi).debug("set active %",id);
	self.active=id;
	self.list.at(self.active).active = true;
	Log(\multi).debug("set active done");
},
m_store_active_parameters: {
	| self | 
	Log(\multi).debug("instruments store_active_parameters");
	self.m_active().m_store_parameters();
	Log(\multi).debug("instruments store_active_parameters done");
},
//------------------------------------------------------------------------------------------------------------------------
// add a new instrument
m_new_instrument: {

	| self,soundfile | 
	var new_inst,slider;

	Log(\multi).debug("new_instrument %",soundfile);
	{
		self.m_set_all_inactive();
		self.inst_count=self.inst_count + 1;
		new_inst = Event.new(60,self.proto);
		new_inst.m_init(self.mygui,self.mappings,self,self.lfo_mappings);
		new_inst.m_load_sound_file(soundfile);
		new_inst.m_start_synths();
		new_inst.m_set_controller_defaults();
		self.list.add(new_inst);

		self.active=self.inst_count - 1;
		self.m_store_active_parameters();
		// show the new instrument's settings, its lfos' too, not the last selected one's
		self.m_load_active_parameters();

		MyNotificationCenter.notify(\multi,\changed_inst,self.active);
		MyNotificationCenter.notify( \inst, \mixchange,nil);
		Log(\multi).info("New instrument % : %",self.active,soundfile);
	}.defer;
},
//------------------------------------------------------------------------------------------------------------------------
// add a new instrument, cloning currently active
m_new_instrument_clone: {

	| self | 
	var new_inst,slider,params,lfo_settings,soundfile;

	Log(\multi).debug("new_instrument_clone");
	{
		if ( (self.inst_count < 8), {
			self.m_store_active_parameters();
			params=self.m_active().params.deepCopy;
			lfo_settings=self.m_active().modulator.settings.deepCopy;
			soundfile = self.m_active().soundfilename;
			self.m_new_instrument(soundfile);
			self.m_active().params=params.deepCopy;
			self.m_active().lfo_params=Dictionary.new(80);
			self.m_active().m_set_synth();
			// the lfos: the settings changed from the defaults, as copy and paste do
			lfo_settings.keysValuesDo { | name,val | self.m_active().m_setcontrol_direct(name,val); };
			self.m_load_active_parameters();
		},{
			Log(\multi).warning("Cannot add instrument, already have %",self.inst_count);
		});
		Log(\multi).debug("f_new_instrument done");

	}.defer;
},
//------------------------------------------------------------------------------------------------------------------------
// select instrument
m_set_instrument: {

	| self,inst_no | 

	Log(\multi).debug("set instrument % ".format(inst_no));
	if (( inst_no < self.inst_count ), {

		self.m_store_active_parameters();
		self.m_set_all_inactive();
		self.m_set_active(inst_no);
		self.m_load_active_parameters();
		self.m_update_gui_grain_display();
		MyNotificationCenter.notify(\multi,\changed_inst,self.active);
	},{
		Log(\multi).warning("No instrument % to select, have %",inst_no,self.inst_count);
	});
},
m_prev_instrument: {
	| self | 
	if ((self.active > 0),{
		self.m_set_instrument(self.active -1 );
	});
},
m_next_instrument: {
	| self | 
	if ((self.active < (self.inst_count - 1)),{
		self.m_set_instrument(self.active + 1 );
	});
},
//---------------------------------------------------------------------------------------------------------------------------------------------
// solo selected instrument
m_toggle_solo: {
	| self,inst_id | 

	// channel already solo'd, unmute all
	if (( inst_id == self.soloed ),{
		Log(\multi).debug("unsolo channel %".format(inst_id));
		self.list.do {
			| inst | 
			inst.m_set_mute(false);
		};
		self.soloed = -1;
	},{
		// solo a new channel
		Log(\multi).debug("new solo channel %".format(inst_id));
		self.list.do {
			| inst | 
			inst.m_set_mute(true);
			if (( inst.id == inst_id ),{
				inst.m_set_mute(false);
			});
		};
		self.soloed = inst_id;
	});
},
//---------------------------------------------------------------------------------------------------------------------------------------------
m_tick_seqs: {
	| self | 
	self.list.do {
		| inst | 
		var val;
		inst.m_seq_tick();
	};
},

//---------------------------------------------------------------------------------------------------------------------------------------------
m_set_seq_mode: {
	| self,mode | 
	self.m_active().m_set_seq_mode(mode);
},
//---------------------------------------------------------------------------------------------------------------------------------------------
m_toggle_seq_active: {
	| self,mode | 
	self.m_active().m_toggle_seq_active();
},
//-------------------------------------------------------------------------
m_toggle_seq_latch: {
	| self,mode | 
	self.m_active().m_toggle_seq_latch();
},
//-------------------------------------------------------------------------
m_set_seq_steps: {
	| self,steps | 
	self.m_active().m_set_seq_steps(steps);
},
//-------------------------------------------------------------------------
m_set_seq_tempo_division: {
	| self,div | 
	self.m_active().m_set_seq_tempo_division(div);
},
//--------------------------------------------------------
m_set_seq_mute_ramp_up: {
	| self,val | 
	self.m_active().m_set_seq_mute_ramp_up(val);
},
//--------------------------------------------------------
m_set_seq_mute_ramp_down: {
	| self,val | 
	self.m_active().m_set_seq_mute_ramp_down(val);
},
//-------------------------------------------------------------------------
// hide all soundfileviews then show the currently active one - run on change of instrument
m_update_gui_grain_display: {

	| self | 
	{
		Log(\multi).debug("update_gui_grain_display");
		self.list.do {
			| inst | 

			if (( inst != nil ),{
				if ((inst.active),{
					inst.soundFileView.visible = true;
				},
				{
					inst.soundFileView.visible = false;
				});
			});
		};
		Log(\multi).debug("update_gui_grain_display done");
	}.defer;
},
//------------------------------------------------------------------------------------------------------------------------
// set all instruments in g_instruments to inactive
m_set_all_inactive: {

	| self | 
	Log(\multi).debug("m_set_all_inactive");
 
	self.list.do {
		|inst|
		inst.active=false;
	};
	Log(\multi).debug("m_set_all__inactive done");
},
//------------------------------------------------------------------------------------------------------------------------
// load mappings from save for currently active instrument for display
m_load_active_parameters: {

	| self | 
	var inst,mapping,lfo_mapping;

	Log(\multi).debug("Load active parameters ");
	inst=self.m_active();
	inst.params.keysValuesDo {

		| k,v | 

		Log(\multi).debug("Load active parameters % = % ".format(k,v));
		mapping=self.mappings.m_get(k);
		if ((mapping[\name]!=nil),{
			mapping[\lastval]=v;
			mapping[\matched]=false;
			MyNotificationCenter.notify(\inst,\cc_change,Array.with(mapping[\name],mapping[\lastval],false));
		});
	};
	// read the instrument's own lfo mappings, not the lfo_params snapshot, so changes made
	// while it was inactive (api, patch load) are shown
	inst.lfo_mappings.m_get_all().keysValuesDo {
		| k,inst_mapping |
		var v=inst_mapping[\lastval];

		Log(\multi).debug("Load active lfo parameters % = % ".format(k,v));
		lfo_mapping=self.lfo_mappings.m_get(k);
		if ((lfo_mapping[\name]!=nil),{
			lfo_mapping[\lastval]=v;
			lfo_mapping[\matched]=false;
			MyNotificationCenter.notify(\lfos,\cc_change,Array.with(lfo_mapping[\name],lfo_mapping[\lastval],false));
		});
	};
	Log(\multi).debug("Load active parameters done");
},
//---------------------------------------------------------------------------------------------------------------------------------------------
// randomize a patch
m_randomize_active: {
	| self | 
	var inst;

	inst=self.m_active();
	Log(\multi).info("Randomize instrument %",self.active);
	inst.mappings.m_get_all().keysValuesDo {

		| name,mapping | 
		var val;

		if ((mapping[\randomizable]==true),{
			val=exprand(1,127).floor;
			Log(\multi).debug("Randomize % = %",mapping[\name],val);
			mapping.func(val,inst);
			mapping[\lastval]=val;
			mapping[\matched]=false;
			MyNotificationCenter.notify(\inst,\cc_change,Array.with(mapping[\name],mapping[\lastval],false));
		});
	};
},
//------------------------------------------------------------------------------------------------------------------------
/* save patch. csv, lines start with :

	# : global setting ( name, value )
	& : global fx param ( fx or fx2, name, value )
	* : new instrument ( inst no, sample ), following lines apply to it
	+ : param ( inst no, control, value )
	@ : end of params
	= : scene param ( inst no, scene no, control, value )
	: : sequencer mode ( inst no, mode )
	? : sequencer latch ( inst no, true/false )
	! : sequencer step ( inst no, row, column, true/false )
	$ : mixer / sequencer setting ( inst no, name, value )
	~ : lfo setting ( inst no, name, value )

	patches from before version 2 have no # & $ or ~ lines. before version 3, slider 1 and 3's controls were the amp and lpf lfos.
	if a vst is loaded its settings go in a second file, <patch name>.vst
*/
m_save_patch: {

	| self,filename | 
	var patchfile,params;

	patchfile=File(filename,"w");
	if ( patchfile.isOpen.not ) {
		Log(\multi).error("Could not open % to save patch",filename);
		self.mygui.m_alert("Save patch","Could not save to\n%".format(filename));
		false
	} {

		// inactive instruments can have been changed by live code
		self.list.do { | inst | inst.m_store_parameters(); };

		patchfile.write("#,version,3\n");
		patchfile.write("#,bpm,%\n".format(self.bpm));
		patchfile.write("#,mute_ramp_time,%\n".format(self.mute_ramp_time));
		patchfile.write("#,seq_step_time,%\n".format(self.inst_seq_step_time));
		patchfile.write("#,scale,%\n".format(self.scale));
		patchfile.write("#,soloed,%\n".format(self.soloed));
		patchfile.write("#,active,%\n".format(self.active));
		self.fx_params.keysValuesDo { | name,val | patchfile.write("&,fx,%,%\n".format(name,val)); };
		self.fx2_params.keysValuesDo { | name,val | patchfile.write("&,fx2,%,%\n".format(name,val)); };
		if ( (self.vst_controller != nil) and: { self.vst_controller.isOpen } ) {
			patchfile.write("#,vst,%\n".format(self.vst_controller.info.key));
			self.vst_controller.writeProgram(filename++".vst",{
				| vst,ok |
				if ( ok.not ) { Log(\multi).error("Could not save VST settings to %",filename++".vst"); };
			});
		};
		self.list.do {
			| inst,inst_index |
			self.m_instrument_lines(inst,inst_index).do { | line | patchfile.write(line++"\n"); };
		};
		patchfile.close;
		Log(\multi).info("Saved patch % (% instrument(s))",filename,self.list.size);
		self.m_set_patch_path(filename);
		true
	};
},
//------------------------------------------------------------------------------------------------------------------------
// remember the patch last saved or loaded, for Quick Save, and its folder for the Save and Load dialogs, on later runs too
m_set_patch_path: {

	| self,path |

	self.patch_path=path;
	if ( path != nil ) {
		File.use(Library.at(\path) ++ "/last_patch_dir.txt","w",{ |file| file.putString(path.dirname); });
	};
	MyNotificationCenter.notify(\multi,\patch_path,[ path ]);
},
//------------------------------------------------------------------------------------------------------------------------
// the folder the Save and Load dialogs open in : the last patch's, or else Documents
m_patch_dir: {

	| self |
	var file=Library.at(\path) ++ "/last_patch_dir.txt", dir;

	if ( File.exists(file) ) { dir=File.readAllString(file).stripWhiteSpace; };
	if ( (dir == nil) or: { File.exists(dir).not } ) {
		dir=Platform.userHomeDir ++ "/Documents";
		if ( File.exists(dir).not ) { dir=Library.at(\path); };
	};
	dir
},
//------------------------------------------------------------------------------------------------------------------------
// one instrument's patch lines ( * + @ = : ? ! $ ~ ), as strings without line ends. used by save and copy
m_instrument_lines: {

	| self,inst,inst_index |
	var lines=List.new;

	lines.add("*,%,%".format(inst_index,inst.soundfilename));
	inst.params.keysValuesDo {
		| key,value |
		lines.add("+,%,%,%".format(inst_index,key,value));
	};
	lines.add("@,");
	( inst.scenes != nil).if {
		inst.scenes.do {
			| scene,scene_index |
			( scene != nil ).if {
				scene.keysValuesDo {
					| key,value |
					lines.add("=,%,%,%,%".format(inst_index,scene_index,key,value));
				};
			};
		};
	};
	lines.add(":,%,%".format(inst_index,inst.seq_mode.asString));
	lines.add("?,%,%".format(inst_index,inst.seq_latch.asString));
	inst.sequencer.rowsDo {
		| row,irow |
		row.do {
			| val,col |
			lines.add("!,%,%,%,%".format(inst_index,irow,col,val));
		};
	};
	inst.m_patch_settings().do {
		| setting |
		lines.add("$,%,%,%".format(inst_index,setting[0],setting[1]));
	};
	inst.modulator.settings.keysValuesDo {
		| name,val |
		lines.add("~,%,%,%".format(inst_index,name,val));
	};
	lines.asArray;
},
//------------------------------------------------------------------------------------------------------------------------
// a parameter value from a patch line. a patch from before version 3 gets the starting value for the controls whose
// parameters have changed since. see version3_controls
m_patch_value: {

	| self,inst,cont,val |

	if ( (self.loading_version != nil) and: { self.loading_version < 3 } and: { self.version3_controls.includesEqual(cont) } ) {
		inst.mappings.m_get(cont)[\init]
	} {
		val
	};
},
//------------------------------------------------------------------------------------------------------------------------
// apply one instrument patch line ( + @ = : ? ! $ ~ ), split into fields, to inst. used by load and paste
m_apply_instrument_line: {

	| self,inst,line |
	var cont,val,scene,mapping,row,col;

	switch ( line[0],
		"+", {
			cont=line[2];
			val=self.m_patch_value(inst,cont,line[3].asInteger);
			inst.params.put(cont,val);
		},
		"@", {
			Log(\multi).debug("Set parameters");
			inst.params.keysValuesDo {
				| cont,val |
				mapping=inst.mappings.m_get(cont);
				mapping[\lastval]=val;
				mapping.func(val,inst);
				mapping[\matched]=false;
				MyNotificationCenter.notify(\inst,\cc_change,Array.with(mapping[\name],mapping[\lastval],false));
			};
		},
		"=", {
			scene=line[2].asInteger;
			cont=line[3];
			val=self.m_patch_value(inst,cont,line[4].asInteger);
			if (( inst.scenes[scene] == nil ),{
				inst.scenes[scene] = Dictionary.new();
			});
			inst.scenes[scene].put(cont,val);
			MyNotificationCenter.notify(\multi,\load_scene,inst);
		},
		"!", {
			row=line[2].asInteger;
			col=line[3].asInteger;
			inst.m_seq_set(row,col,(line[4]=="true"));
		},
		":", { inst.seq_mode=line[2].asSymbol; },
		"?", { inst.seq_latch=(line[2]=="true"); },
		"$", { inst.m_set_patch_setting(line[2],line[3]); },
		"~", {
			val=line[3];
			// whole numbers stay whole, so the lfo tab shows 100, not 100.0
			if ( line[2].contains("rate") || line[2].contains("lev") || line[2].contains("width") || line[2].contains("phase") || line[2].contains("slew") ) { val=val.asFloat; if ( val == val.round ) { val=val.asInteger }; };
			inst.m_setcontrol_direct(line[2],val);
		}
	);
},
//------------------------------------------------------------------------------------------------------------------------
// copy the selected instrument : its sample and all its settings except mute. true if copied
m_copy_instrument: {

	| self |
	var inst=self.m_active();

	if ( inst == nil ) {
		Log(\multi).warning("No instrument to copy");
		false;
	} {
		// it can have been changed by live code since it was last stored
		inst.m_store_parameters();
		self.clipboard=self.m_instrument_lines(inst,self.active).collect { | line | line.split($,) }.reject {
			| line | (line[0]=="$") && (line[2]=="mute")
		};
		Log(\multi).info("Copied instrument % (%)",self.active+1,inst.soundfilename.basename);
		true;
	};
},
//------------------------------------------------------------------------------------------------------------------------
// replace the selected instrument's sample and settings with the copied ones, then empty the clipboard. true if pasted
m_paste_instrument: {

	| self |
	var inst=self.m_active();
	var filename;

	case
	{ self.clipboard == nil } { Log(\multi).warning("Nothing copied to paste"); false; }
	{ inst == nil } { Log(\multi).warning("No instrument to paste into"); false; }
	{
		filename=self.clipboard[0][2];
		if ( filename != inst.soundfilename ) {
			inst.m_replace_soundfile(filename);
			// the new grain synth has its own mute ramps : make the $ lines below set them
			inst.seq_mute_ramp_up=nil;
			inst.seq_mute_ramp_down=nil;
		};
		inst.m_reset_lfos();
		inst.scenes=Array.fill(16,nil);
		self.clipboard.do { | line | self.m_apply_instrument_line(inst,line); };
		inst.m_store_parameters();

		self.m_load_active_parameters();
		self.m_update_gui_grain_display();
		MyNotificationCenter.notify(\multi,\changed_inst,self.active);
		Log(\multi).info("Pasted into instrument % (%)",self.active+1,filename.basename);
		// a copy pastes once
		self.clipboard=nil;
		true;
	};
},
//------------------------------------------------------------------------------------------------------------------------
// load patch
m_load_patch: {

	| self,path | 
	var patch, inst, version, active, soloed, vst;

	// read the file before m_init, which frees all current instruments
	patch=CSVFileReader.read(path);
	case
	{ patch == nil } {
		Log(\multi).debug("Could not read patch %",path);
		self.mygui.m_alert("Load patch","Could not read\n%".format(path));
	}
	// patches start with a # line, or a * line before version 2. anything else ( like the .vst settings file ) would remove all the instruments
	{ (patch.size == 0) or: { [ "#", "*" ].includesEqual(patch[0][0]).not } } {
		Log(\multi).debug("Not a patch file %",path);
		self.mygui.m_alert("Load patch",if ( path.endsWith(".vst") ) {
			"% holds a patch's VST settings, not a patch.\n\nLoad % instead: its VST settings load with it.".format(path.basename,path.basename.drop(-4))
		} {
			"% is not a patch file.".format(path.basename)
		});
		patch=nil;
	}
	{
		Log(\multi).info("Loading patch %",path);
		Log(\multi).debug("load_patch read % lines",patch.size);
		self.m_init(self.mygui,self.mappings,self.proto,self.lfo_mappings);
		// until its version line says otherwise, a patch from before version 2
		self.loading_version=0;
		// patches saved before scales could be chosen have no scale line, and used the first one
		self.m_set_scale(self.scales[0][0]);
	};

	patch.do {
		| line,index |
		var filename;

		if (( line[0]=="*" ), {
			filename = line[2];
			self.m_new_instrument(filename);
			inst=self.m_active();
			inst.scenes=Array.fill(16,nil);
			MyNotificationCenter.notify(\multi,\changed_inst,self.active);
		});
		if ( [ "+", "@", "=", "!", ":", "?", "$", "~" ].includesEqual(line[0]) ) {
			self.m_apply_instrument_line(inst,line);
		};
		if (( line[0]=="#"),{
			switch ( line[1].asSymbol,
				\version, { version=line[2].asInteger; self.loading_version=version; self.m_reset_fx(); },
				\bpm, { MyNotificationCenter.notify(\gui,\bpm_change,Array.with(line[2].asFloat)); },
				\mute_ramp_time, { self.m_set_mute_ramp_times(line[2].asFloat); },
				\seq_step_time, { self.m_set_seq_step_time(line[2].asFloat); },
				\scale, { self.m_set_scale(line[2]); },
				\soloed, { soloed=line[2].asInteger; },
				\active, { active=line[2].asInteger; },
				\vst, { vst=line[2]; }
			);
		});
		if (( line[0]=="&"),{
			self.m_set_fx(line[1].asSymbol,line[2],line[3].asFloat);
		});
	};
	self.loading_version=nil;
	if ( patch != nil ) {
		self.soloed=soloed ? -1;
		self.list.do { | inst | inst.m_store_parameters(); };
		if ( version != nil ) {
			self.m_set_instrument(active);
			// the server is still reading the samples. a plugin opened before it finishes never opens, so wait for it
			fork({ s.sync; self.m_load_vst(vst,path++".vst"); },AppClock);
			self.mygui.m_update_settings();
		};
		Log(\multi).info("Loaded patch % (% instrument(s))",path,self.inst_count);
		self.m_set_patch_path(path);
	};
},
//------------------------------------------------------------------------------------------------------------------------
// load a vst and its settings, or unload the current one if plugin is nil
m_load_vst: {
	| self,plugin,path |

	if ( plugin == nil ) {
		if ( self.vst_controller.isOpen ) { self.vst_controller.close; };
	} {
		Log(\multi).info("Opening VST %",plugin);
		self.vst_controller.open(plugin,editor:true,action:{
			| vst,ok |
			if ( ok ) {
				Log(\multi).info("Loaded VST %",plugin);
				if ( File.exists(path) ) {
					vst.readProgram(path,{
						| vst,ok |
						if ( ok.not ) { Log(\multi).error("Could not load VST settings from %",path); };
					});
				} {
					Log(\multi).warning("VST settings file % not found",path);
				};
			} {
				Log(\multi).error("Could not load VST %",plugin);
			};
		});
	};
},
//------------------------------------------------------------------------------------------------------------------------
m_set_mute_ramp_times: {
	| self, val | 

	self.mute_ramp_time = val; 
	Log(\multi).debug("Mute ramp time = %",val);
	self.list.do {
		|inst| 
		inst.m_set_mute_ramp_time();
	};
},
//------------------------------------------------------------------------------------------------------------------------
m_toggle_sequence: {
	| self |
	self.inst_seq = self.inst_seq.not; 
	Log(\multi).debug("Sequence running %".format(self.inst_seq));
},
//------------------------------------------------------------------------------------------------------------------------
// the BPM changed: tell the instruments' synced lfos
m_tempo_changed: {
	| self |
	self.list !? { self.list.do { | inst | inst.modulator.m_tempo_changed(); }; };
},
//------------------------------------------------------------------------------------------------------------------------
m_set_seq_step_time: {
	| self,val |
	Log(\multi).debug("Sequence step time = %".format(val));
	self.inst_seq_step_time = val;
},
//------------------------------------------------------------------------------------------------------------------------
// choose the scale the pitch knob steps through, by name from scales, and requantise every instrument's pitch
m_set_scale: {
	| self,name |
	var entry,midi;
	var tonic=60, octaves=10;

	entry=self.scales.detect { |item| item[0] == name };
	if ( entry == nil ) {
		Log(\multi).warning("Unknown scale [%], using %",name,self.scales[0][0]);
		entry=self.scales[0];
	};
	self.scale=entry[0];
	midi=Array.fill(octaves, { |i| entry[1] + (12 * i) + 12 }).flat;
	self.scale_ratios=midi.midicps / tonic.midicps;
	self.ratio_buf !? { self.ratio_buf.setn(0,self.scale_ratios) };
	Log(\multi).debug("Scale = % %",self.scale,entry[1]);

	self.list.do {
		| inst |
		var mapping=inst.mappings.m_get(inst.mappings.m_get_param("pitch"));
		if ( mapping != nil ) { mapping.func(mapping[\lastval],inst); };
	};
},
//------------------------------------------------------------------------------------------------------------------------
m_seq_step: {
	| self |
	if ( self.inst_seq && (self.list.size > 0) ) {
		// there can be fewer instruments than last time, after a reset or patch load
		if ( self.inst_seq_step >= self.list.size ) { self.inst_seq_step=0; };
		Log(\multi).debug("Sequence step %",self.inst_seq_step);
		// clear this so that an instrument that's already soloed stays soloed
		self.soloed = -1;
		self.m_toggle_solo(self.inst_seq_step);
		self.inst_seq_step=self.inst_seq_step+1;
	};
}
//------------------------------------------------------------------------------------------------------------------------
);

