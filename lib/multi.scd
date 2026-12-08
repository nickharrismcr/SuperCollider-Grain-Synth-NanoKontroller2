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
trace:true,
mute_ramp_time:2.0,
inst_seq:false,
inst_seq_step:0,
inst_seq_step_time:1,
vst_controller:nil,
m_init: {
	| self,gui,mappings,proto,lfo_mappings | 

	Log(\multi).debug("init, freeing % instrument(s)",self.list.size);
	self.mygui=gui;
	self.list.do {
		| inst | 

		inst.grain.free;
		inst.rev.free;
		inst.del.free;
		inst.out.free;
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

	// wire MIDI cc change to instrument control change
	MyNotificationCenter.register( \midi, \midi_in, this, {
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
	MyNotificationCenter.register( \gui, \vst_browse, this, {
		self.vst_controller.browse;
	});
	MyNotificationCenter.register( \gui, \vst_gui, this, {
		self.vst_controller.editor;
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
	self.fx=Synth(\jpv, [ \in:self.fxbus, \out: self.mixbus, \aux: self.fx3bus ]);
	self.fx2=Synth(\dubecho, [ \in:self.fx2bus, \out: self.mixbus, \aux: self.fxbus, \aux2: self.fx3bus  ]);
	self.vst_controller=VSTPluginController(self.fx3);
	Log(\multi).debug("buses: mix % fx % fx2 % fx3 %",self.mixbus.index,self.fxbus.index,self.fx2bus.index,self.fx3bus.index);
	Log(\multi).debug("nodes: out % fx % fx2 % fx3 %",self.out.nodeID,self.fx.nodeID,self.fx2.nodeID,self.fx3.nodeID);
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

		MyNotificationCenter.notify(\multi,\changed_inst,self.active);
		MyNotificationCenter.notify( \inst, \mixchange,nil);
		Log(\multi).info("New instrument % : %",self.active,soundfile);
	}.defer;
},
//------------------------------------------------------------------------------------------------------------------------
// add a new instrument, cloning currently active
m_new_instrument_clone: {

	| self | 
	var new_inst,slider,params,lfo_params,soundfile;

	Log(\multi).debug("new_instrument_clone");
	{
		if ( (self.inst_count < 8), {
			self.m_store_active_parameters();
			params=self.m_active().params.deepCopy;
			soundfile = self.m_active().soundfilename;
			self.m_new_instrument(soundfile);
			self.m_active().params=params.deepCopy;
			self.m_active().lfo_params=Dictionary.new(80);
			self.m_active().m_set_synth();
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
	inst.lfo_params.keysValuesDo {
		| k,v | 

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
// save patch (all instruments/scenes)
m_save_patch: {

	| self,filename | 
	var patchfile,params;

	patchfile=File(filename,"w");
	if ( patchfile.isOpen.not ) { Log(\multi).error("Could not open % to save patch",filename); };

	self.m_store_active_parameters();
	self.list.do {
		| inst,inst_index | 
		patchfile.write("*,%,%\n".format(inst_index,inst.soundfilename));
		inst.params.keysValuesDo {
			| key,value | 
			patchfile.write("+,%,%,%\n".format(inst_index,key,value));
		};
		patchfile.write("@,\n");
		( inst.scenes != nil).if {
			inst.scenes.do {
				| scene,scene_index | 
				( scene != nil ).if {
					scene.keysValuesDo {
						| key,value | 
						patchfile.write("=,%,%,%,%\n".format(inst_index,scene_index,key,value));
					};
				};
			};
		};
		patchfile.write(":,%,%\n".format(inst_index,inst.seq_mode.asString));
		patchfile.write("?,%,%\n".format(inst_index,inst.seq_latch.asString));
		inst.sequencer.rowsDo {
			| row,irow | 
			row.do {
				| val,col | 
				patchfile.write("!,%,%,%,%\n".format(inst_index,irow,col,val));
			};
		};
	};
	patchfile.close;
	Log(\multi).info("Saved patch % (% instrument(s))",filename,self.list.size);
},
//------------------------------------------------------------------------------------------------------------------------
// load patch
m_load_patch: {

	| self,path | 
	var patch, inst;

	Log(\multi).info("Loading patch %",path);

	// read the file before m_init, which frees all current instruments
	patch=CSVFileReader.read(path);
	if ( patch == nil ) {
		Log(\multi).error("Could not read patch %",path);
	} {
		Log(\multi).debug("load_patch read % lines",patch.size);
		self.m_init(self.mygui,self.mappings,self.proto,self.lfo_mappings);
	};

	patch.do {
		| line,index | 
		var filename,cont,val,scene,mapping;
		var row,col,seq_val;

		if (( line[0]=="*" ), {
			filename = line[2];
			self.m_new_instrument(filename);
			inst=self.m_active();
			inst.scenes=Array.fill(16,nil);
			MyNotificationCenter.notify(\multi,\changed_inst,self.active);
		});
		if (( line[0]=="+"),{
			cont=line[2];
			val=line[3].asInteger;
			inst.params.put(cont,val);
		});
		if (( line[0] == "@" ),{
			Log(\multi).debug("Set parameters");
			inst.params.keysValuesDo {
				| cont,val | 
				mapping=inst.mappings.m_get(cont);
				mapping[\lastval]=val;
				mapping.func(val,inst);
				mapping[\matched]=false;
				MyNotificationCenter.notify(\inst,\cc_change,Array.with(mapping[\name],mapping[\lastval],false));
			};
		});
		if (( line[0]=="="),{
			scene=line[2].asInteger;
			cont=line[3];
			val=line[4].asInteger;
			if (( inst.scenes[scene] == nil ),{
				inst.scenes[scene] = Dictionary.new();
			});
			inst.scenes[scene].put(cont,val);
			MyNotificationCenter.notify(\multi,\load_scene,inst);
		});
		if (( line[0]=="!"),{
			row=line[2].asInteger;
			col=line[3].asInteger;
			seq_val=(line[4]=="true");
			inst.m_seq_set(row,col,seq_val);
		});
		if (( line[0]==":"),{
			inst.seq_mode=line[2].asSymbol;
		});
		if (( line[0]=="?"),{
			inst.seq_latch=(line[2]=="true");
		});
	};
	if ( patch != nil ) {
		Log(\multi).info("Loaded patch % (% instrument(s))",path,self.inst_count);
	};
},
//------------------------------------------------------------------------------------------------------------------------
m_update_modulators: {
	| self | 

	self.list.do {
		|inst|
		inst.m_update_modulator();
	}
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
m_set_seq_step_time: {
	| self,val |
	Log(\multi).debug("Sequence step time = %".format(val));
	self.inst_seq_step_time = val; 
},
//------------------------------------------------------------------------------------------------------------------------
m_seq_step: {
	| self |
	if ( self.inst_seq ) {
		Log(\multi).debug("Sequence step");
		self.m_toggle_solo(self.seq_step);
		self.seq_step=self.seq_step+1;
		if ( self.seq_step == self.list.size ) {
			self.seq_step=0;
		};
	};
}
//------------------------------------------------------------------------------------------------------------------------
);

