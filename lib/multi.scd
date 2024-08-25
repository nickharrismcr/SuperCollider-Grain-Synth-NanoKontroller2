//------------------------------------------------------------------------------------------------------------------------
// collection of instruments
(

list:nil,
active:nil,
inst_count:0,
mappings:nil,
proto:nil,
tracefunc:nil,
soloed:-1,
mygui:nil,
mixbus:nil,
fxbus:nil,
out:nil,
fx:nil,
fx2:nil,
trace:true,
m_init: {
	arg self,gui,mappings,proto;

	Log(\multi).debug("init");
	self.mygui=gui;
	self.list.do {
		arg inst;

		inst.grain.free;
		inst.rev.free;
		inst.del.free;
		inst.out.free;
		MyNotificationCenter.unregister(\gui, \control_change, inst);
		MyNotificationCenter.unregister( \midi, \midi_in, inst);
	};
	self.list.free;
	self.list=Array.new(8);
	self.active=0;
	if ((self.mappings==nil), { self.mappings=mappings.deepCopy; });
	if ((self.proto==nil), { self.proto=proto; });
	self.inst_count=0;
	Log(\multi).debug("init done");

},
m_start_synths: {
	
	arg self;
	Log(\multi).debug("Starting synths");
	self.mixbus = Bus.audio(s,2);
	self.fxbus = Bus.audio(s,2);
	self.fx2bus = Bus.audio(s,2);
	self.out=Synth(\out, [ \in:self.mixbus , \out: 0, \vol: 1.0, \id: 99 ]);
	self.fx=Synth(\jpv, [ \in:self.fxbus, \out: self.mixbus ]);
	self.fx2=Synth(\dubecho, [ \in:self.fx2bus, \out: self.mixbus, \aux: self.fxbus ]);


},
m_active: {
	arg self;
	//Log(\multi).debug("active %".format(self.active));
	self.list.at(self.active);
},
m_get: {
	arg self,id;
	self.list.at(id);
},
m_set_active: {
	arg self,id;
	Log(\multi).debug("set active");
	self.active=id;
	self.list.at(self.active).active = true;
	Log(\multi).debug("set active done");
},
m_store_active_parameters: {
	arg self;
	Log(\multi).debug("instruments store_active_parameters");
	self.m_active().m_store_parameters();
	Log(\multi).debug("instruments store_active_parameters done");
},
//------------------------------------------------------------------------------------------------------------------------
// add a new instrument
m_new_instrument: {

	arg self,soundfile;
	var new_inst,slider;

	Log(\multi).debug("new_instrument");
	{
		self.m_set_all_inactive();
		self.inst_count=self.inst_count + 1;
		new_inst = Event.new(60,self.proto);
		new_inst.m_init(self.mygui,self.mappings,self);
		new_inst.m_load_sound_file(soundfile);
		new_inst.m_start_synths();
		new_inst.m_set_controller_defaults();
		self.list.add(new_inst);

		self.active=self.inst_count - 1;
		self.m_store_active_parameters();

		// wire MIDI cc change to instrument control change
		MyNotificationCenter.register( \midi, \midi_in, new_inst, {
			| name,val|
			new_inst.m_setcontrol(name,val);
		});
		MyNotificationCenter.register( \gui, \control_change, new_inst, {
			| name,val|
			new_inst.m_setcontrol_gui(name,val);
		});
		MyNotificationCenter.notify(\multi,\changed_inst,self.active);
		MyNotificationCenter.notify( \inst, \mixchange,nil);
		Log(\multi).debug("new_instrument done");
	}.defer;
},
//------------------------------------------------------------------------------------------------------------------------
// add a new instrument, cloning currently active
m_new_instrument_clone: {

	arg self;
	var new_inst,slider,params,soundfile;

	Log(\multi).debug("new_instrument_clone");
	{
		if ( (self.inst_count < 8), {
			self.m_store_active_parameters();
			params=self.m_active().params.deepCopy;
			soundfile = self.m_active().soundfilename;
			self.m_new_instrument(soundfile);
			self.m_active().params=params.deepCopy;
			self.m_active().m_set_synth();
		});
		Log(\multi).debug("f_new_instrument done");

	}.defer;
},
//------------------------------------------------------------------------------------------------------------------------
// select instrument
m_set_instrument: {

	arg self,inst_no;

	Log(\multi).debug("set instrument % ".format(inst_no));
	if (( inst_no < self.inst_count ), {

		self.m_store_active_parameters();
		self.m_set_all_inactive();
		self.m_set_active(inst_no);
		self.m_load_active_parameters();
		self.m_update_gui_grain_display();
		MyNotificationCenter.notify(\multi,\changed_inst,self.active);
	});
},
m_prev_instrument: {
	arg self;
	if ((self.active > 0),{
		self.m_set_instrument(self.active -1 );
	});
},
m_next_instrument: {
	arg self;
	if ((self.active < (self.inst_count - 1)),{
		self.m_set_instrument(self.active + 1 );
	});
},
//---------------------------------------------------------------------------------------------------------------------------------------------
// solo selected instrument
m_toggle_solo: {
	arg self,inst_id;

	// channel already solo'd, unmute all
	if (( inst_id == self.soloed ),{
		Log(\multi).debug("unsolo channel %".format(inst_id));
		self.list.do {
			arg inst;
			inst.m_set_mute(false);
		};
		self.soloed = -1;
	},{
		// solo a new channel
		Log(\multi).debug("new solo channel %".format(inst_id));
		self.list.do {
			arg inst;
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
	arg self;
	self.list.do {
		arg inst;
		var val;
		inst.m_seq_tick();
	};
},

//---------------------------------------------------------------------------------------------------------------------------------------------
m_set_seq_mode: {
	arg self,mode;
	self.m_active().m_set_seq_mode(mode);
},
//---------------------------------------------------------------------------------------------------------------------------------------------
m_toggle_seq_active: {
	arg self,mode;
	self.m_active().m_toggle_seq_active();
},
//-------------------------------------------------------------------------
m_toggle_seq_latch: {
	arg self,mode;
	self.m_active().m_toggle_seq_latch();
},
//-------------------------------------------------------------------------
m_set_seq_steps: {
	arg self,steps;
	self.m_active().m_set_seq_steps(steps);
},
//-------------------------------------------------------------------------
m_set_seq_tempo_division: {
	arg self,div;
	self.m_active().m_set_seq_tempo_division(div);
},
//--------------------------------------------------------
m_set_seq_mute_ramp_up: {
	arg self,val;
	self.m_active().m_set_seq_mute_ramp_up(val);
},
//--------------------------------------------------------
m_set_seq_mute_ramp_down: {
	arg self,val;
	self.m_active().m_set_seq_mute_ramp_down(val);
},
//-------------------------------------------------------------------------
// hide all soundfileviews then show the currently active one - run on change of instrument
m_update_gui_grain_display: {

	arg self;
	{
		Log(\multi).debug("update_gui_grain_display");
		self.list.do {
			arg inst;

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

	arg self;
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

	arg self;
	var inst,mapping;

	Log(\multi).debug("Load active parameters ");
	inst=self.m_active();
	inst.params.keysValuesDo {

		arg k,v;

		Log(\multi,"Load active parameters % = % ".format(k,v));
		mapping=self.mappings.m_get(k);
		if ((mapping[\name]!=nil),{
			mapping[\lastval]=v;
			mapping[\matched]=false;
			MyNotificationCenter.notify(\inst,\cc_change,Array.with(mapping[\name],mapping[\lastval],false));
		});
	};
	Log(\multi).debug("Load active parameters done");
},
//---------------------------------------------------------------------------------------------------------------------------------------------
// randomize a patch
m_randomize_active: {
	arg self;
	var inst;

	inst=self.m_active();
	self.mappings.m_get_all().keysValuesDo {

		arg name,mapping;
		var val;

		if ((mapping[\randomizable]==true),{
			val=exprand(1,127).floor;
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

	arg self,filename;
	var patchfile,params;

	patchfile=File(filename,"w");

	self.m_store_active_parameters();
	self.list.do {
		arg inst,inst_index;
		patchfile.write("*,%,%\n".format(inst_index,inst.soundfilename));
		inst.params.keysValuesDo {
			arg key,value;
			patchfile.write("+,%,%,%\n".format(inst_index,key,value));
		};
		patchfile.write("@,\n");
		( inst.scenes != nil).if {
			inst.scenes.do {
				arg scene,scene_index;
				( scene != nil ).if {
					scene.keysValuesDo {
						arg key,value;
						patchfile.write("=,%,%,%,%\n".format(inst_index,scene_index,key,value));
					};
				};
			};
		};
		patchfile.write(":,%,%\n".format(inst_index,inst.seq_mode.asString));
		patchfile.write("?,%,%\n".format(inst_index,inst.seq_latch.asString));
		inst.sequencer.rowsDo {
			arg row,irow;
			row.do {
				arg val,col;
				patchfile.write("!,%,%,%,%\n".format(inst_index,irow,col,val));
			};
		};
	};
	patchfile.close;
},
//------------------------------------------------------------------------------------------------------------------------
// load patch
m_load_patch: {

	arg self,path;
	var patch, inst;

	Log(\multi).debug("load_patch");

	self.m_init();

	patch=CSVFileReader.read(path);

	patch.do {
		arg line,index;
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
				arg cont,val;
				mapping=self.mappings.m_get(cont);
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
	Log(\multi).debug("load_patch done");
};


);

