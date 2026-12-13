

//------------------------------------------------------------------------------------------------------------------------
// object to hold an instrument
(

mappings:nil,
lfo_mappings:nil,
multi:nil,
id:nil,
active:false,
params:nil,
lfo_params:nil,
out:nil,
grain:nil,
del:nil,
rev:nil,
soundfilename:nil,
soundFileView:nil,
modulator:nil,
scene:0,
bank:0,
scenes:nil,
buf1:nil,
buf2:nil,
delbuf1:nil,
delbuf2:nil,
envbuf:nil,
outbus:nil,
reverbbus:nil,
delaybus:nil,
sample_rate:nil,
fine_rate:nil,
mute:1.0,
vol:127,
vol_matched:false,
pan:64,
pan_matched:false,
aux:0,
aux_matched:false,
aux2:0,
aux2_matched:false,
aux3:0,
aux3_matched:false,
// whether each send ( 1 reverb, 2 echo, 3 vst ) is taken before the channel's level ( pre ) or after it ( post, the default )
send_pre:nil,
lpfreq:127,
// mixer settings an lfo can move, as well as the instrument parameters
mix_lfo_params:[ "mix level", "mix pan", "mix lpf", "mix rev send", "mix echo send", "mix vst send" ],
// how an lfo moves each, as the mod specs of the instrument mappings: through an offset input of the out synth, so the
// mixer's own value ( the instrument field base ) keeps its mute ramp. see the modulator
mix_mod_specs:Dictionary.newFrom([
	"mix level", ( node:\out, arg:\volmod, lo:0, hi:1, curve:\lin, offset:true, base:\vol ),
	"mix pan", ( node:\out, arg:\panmod, lo:-1, hi:1, curve:\lin, offset:true, base:\pan ),
	"mix lpf", ( node:\out, arg:\lpfmod, lo:10, hi:20000, curve:\exp, offset:true, base:\lpfreq ),
	"mix rev send", ( node:\out, arg:\auxmod, lo:0, hi:1, curve:\lin, offset:true, base:\aux ),
	"mix echo send", ( node:\out, arg:\aux2mod, lo:0, hi:1, curve:\lin, offset:true, base:\aux2 ),
	"mix vst send", ( node:\out, arg:\aux3mod, lo:0, hi:1, curve:\lin, offset:true, base:\aux3 )
]),
mygui:nil,
trace:true,
sequencer:nil,
seq_active:false,
seq_rows:16,
seq_columns:16,
seq_step:0,
seq_mode:\step,
seq_latch:true,
seq_ticks_per_beat:16,
seq_tick_counter:0,
seq_mute_ramp_up:0.1,
seq_mute_ramp_down:0.1,
// scan sync periods: name in bars of 4 beats at the BPM, and length in sequencer clock ticks ( 32 a beat, so 128 a bar ). see m_set_sync
sync_periods:[
	[ "off", nil ], [ "1/16", 8 ], [ "1/16.", 12 ], [ "1/8", 16 ], [ "1/8.", 24 ], [ "1/4", 32 ], [ "1/4.", 48 ], [ "1/2", 64 ], [ "1/2.", 96 ],
	[ "1", 128 ], [ "1.", 192 ], [ "2", 256 ], [ "2.", 384 ], [ "3", 384 ], [ "4", 512 ], [ "4.", 768 ], [ "5", 640 ], [ "6", 768 ]
],
sync:"off",
// lfo sync lengths, one cycle each, named and measured as sync_periods. t is a triplet. see the modulator's m_set_sync
lfo_sync_lengths:[
	[ "off", nil ], [ "1/16", 8 ], [ "1/8t", 32/3 ], [ "1/8", 16 ], [ "1/8.", 24 ], [ "1/4t", 64/3 ], [ "1/4", 32 ], [ "1/4.", 48 ],
	[ "1/2", 64 ], [ "1/2.", 96 ], [ "1", 128 ], [ "2", 256 ], [ "4", 512 ], [ "8", 1024 ], [ "16", 2048 ]
],
// the choices for each lfo's wave, polarity and retrigger, in the order the lfo synth's selects use. see the modulator
lfo_waves:[ "sine", "ramp up", "ramp down", "tri", "square", "rand", "snh" ],
lfo_polarities:[ "bi", "up", "down" ],
lfo_retrigs:[ "off", "step", "1 shot" ],
// bumped to stop the scheduled syncs of an earlier period
sync_gen:0,
m_init: {

	|  self,gui,mappings,multi,lfo_mappings | 

	Log(\instrument).debug("init");
	self.mappings=mappings.deepCopy;
	self.m_wrap_funcs();
	self.lfo_mappings=lfo_mappings.deepCopy;
	self.mygui=gui;
	self.multi=multi;
	self.active=true;
	self.id = self.multi.inst_count - 1;
	Log(\instrument).debug("init id %",self.id);
	self.params = Dictionary.new(80);
	self.lfo_params = Dictionary.new(80);
	self.sample_pos=0.5;
	self.scan_width=0.5;
	self.scan_dir=1;
	self.sample_rate=1;
	self.fine_rate=0;
	self.scan_rate_range=0.1;
	self.grain_dur=0.1;
	self.sample_pos_fine=0;
	self.bank=0;
	self.scene=0;
	self.scenes=Array.fill(16,nil);

	self.outbus=Bus.audio(s,2);
	self.delaybus=Bus.audio(s,2);
	self.reverbbus=Bus.audio(s,2);
	self.delbuf1=Buffer.alloc(s,44100*8,1);
	self.delbuf2=Buffer.alloc(s,44100*8,1);
	self.m_init_seq();
	self.modulator=Library.at(\import).("lib/modulator.scd").m_init(self);
	// the lfo mappings were copied from the shared ones, which hold the last selected instrument's settings
	self.m_show_lfo_defaults();
	Log(\instrument).debug("init done");
},
// an lfo-moved parameter's synth argument is mapped to its parmod's bus, and setting the argument unmaps it. so while any
// parameter is moved, each func also tells the modulator, which maps it again ( and keeps the parmod's base value up to
// date ), in one bundle with the func's set so the server never plays the argument unmapped
m_wrap_funcs: {
	|  self |
	self.mappings.m_get_all().do {
		|  mapping |
		var func=mapping[\func];
		if ( (mapping[\mod] != nil) && (func != nil) ) {
			mapping[\func]={
				|  ev,val,inst |
				var mod=inst.modulator;
				if ( (mod == nil) or: { mod.mods.isEmpty } ) {
					func.(ev,val,inst);
				} {
					s.makeBundle(nil,{
						func.(ev,val,inst);
						mod.m_param_changed(ev[\name],val);
					});
				};
			};
		};
	};
},
// on init, is registered to be called on \midi_in event
m_setcontrol: {

	|  self,name,val | 
	var mapping,lastvalue,matched,param,group;

	Log(\instrument).debug("setcontrol % % ".format(name,val));
	if ((self.active == true && self.mygui.m_get_mode() == 0 ), {
		mapping=self.mappings.m_get(name);

		if (( mapping != nil ), {
			Log(\instrument).debug(" inst id % : % = % => %  matched % ".format(self.id,name,val, mapping[\name], mapping[\matched] ));
			param=mapping[\name];
			self.m_unmatch_group(mapping);
			if (( val == mapping[\lastval]),{
				mapping[\matched]=true;
			});
			if (( mapping[\matched] == true ), {
				mapping[\lastval]=val;
				if (( mapping[\name] != nil ), {
					mapping.func(val,self);
				});
			});
			MyNotificationCenter.notify(\inst,\cc_change,Array.with(param,val,mapping[\matched]));
		});
	});
},
m_setcontrol_gui: {

	|  self,name,val | 
	var mapping,param,group;

	Log(\instrument).debug("gui setcontrol % % ".format(name,val));


	if ((self.active == true && self.mygui.m_get_mode() == 0 ), {
		mapping=self.mappings.m_get(name);

		if (( mapping != nil ), {
			Log(\instrument).debug(" inst id % : % = % => %    ".format(self.id,name,val, mapping[\name]  ));
			param=mapping[\name];
			mapping[\lastval]=val;
			if (( mapping[\name] != nil ), {
				mapping.func(val,self);
			});
			MyNotificationCenter.notify(\inst,\cc_change,Array.with(param,val,mapping[\matched]));
		});
	});
},
m_stepcontrol_gui: {

	|  self,name,button | 
	var mapping,param,val;

	Log(\instrument).debug("gui stepcontrol % % ".format(name,button));


	if ((self.active == true && self.mygui.m_get_mode() == 0 ), {
		mapping=self.mappings.m_get(name);

		if (( mapping != nil ), {
			Log(\instrument).debug(" inst id % : % = % => %    ".format(self.id,name,button, mapping[\name]  ));
			param=mapping[\name];
			val=mapping[\lastval];
			if ( (button==0) && (val > 0) ) {
				val=val-1;
			};
			if ( (button==1) && (val < 127) ) {
				val=val+1;
			};
			mapping[\lastval]=val;
			if (( mapping[\name] != nil ), {
				mapping.func(val,self);
			});
			MyNotificationCenter.notify(\inst,\cc_change,Array.with(param,val,mapping[\matched]));
		});
	});
},
m_setlfo_gui: {

	|  self,name,val | 
	var param,mapping;
	Log(\instrument).debug("lfo change % %".format(name,val));
	if (( self.mygui.m_get_mode() == 4 ), {

		mapping=self.lfo_mappings.m_getbyname(name);
		Log(\instrument).debug("lfo change : mapping % ".format(mapping));
		if (( mapping != nil ), {
			param=mapping[\name];
			mapping[\lastval]=val;
			self.modulator.m_cc_change(param,val);
			MyNotificationCenter.notify(\lfos,\cc_change,Array.with(param,val,mapping[\matched]));
		});

	});
},
m_setcontrol_direct: {
	|self,name,val|

	var control,mapping,param,group;

	Log(\instrument).debug("direct setcontrol % % ".format(name,val));

	control=self.mappings.m_get_param(name); 
	mapping=self.mappings.m_get(control);

	if ( mapping != nil ) {
		Log(\instrument).debug(" inst id % : % = % => %    ".format(self.id,name,val, mapping[\name]  ));
		param=mapping[\name];
		mapping[\lastval]=val;
		if (( mapping[\name] != nil ), {
			mapping.func(val,self);
		});
		if (self.active) {
			MyNotificationCenter.notify(\inst,\cc_change,Array.with(param,val,mapping[\matched]));
		};
	} { 
		mapping=self.lfo_mappings.m_getbyname(name);
		if ( mapping != nil )  {
			Log(\instrument).debug("lfo change : mapping % ".format(mapping));
			param=mapping[\name];
			mapping[\lastval]=val;
			self.modulator.m_cc_change(param,val);
			if (self.active) {
				MyNotificationCenter.notify(\lfos,\cc_change,Array.with(param,val,mapping[\matched]));
			};
		} {
			Log(\instrument).warning("inst id % : unknown param [%]",self.id,name);
		};
	};
},
//------------------------------------------------------------------------------------------------------------------------
// start synths for an instrument

m_start_synths: {

	|  self | 

	Log(\instrument).debug("m_start_synths");
	self.out=Synth(\out,
		[
			\in:self.outbus,
			\out: self.multi.mixbus ,
			\aux: self.multi.fxbus,
			\auxlev: 0.0,
			\aux2: self.multi.fx2bus,
			\aux2lev: 0.0,
			\aux3: self.multi.fx3bus,
			\aux3lev: 0.0,
			\id:self.id,
			\muteramp:self.multi.mute_ramp_time
		]
	);
	self.rev=Synth(\rev, [ \in:self.reverbbus, \out: self.outbus ]);
	self.del=Synth(\delay , [ \in:self.delaybus, \out: self.outbus, \buf1: self.delbuf1, \buf2: self.delbuf2 ]);
	self.grain=Synth(\grain, [ \out:self.outbus, \sendone: self.delaybus, \sendtwo: self.reverbbus,  \leftbuf:self.buf1, \rightbuf:self.buf2, \envbuf:self.envbuf, \id:self.id ]);
	Log(\instrument).debug("out node % ".format(self.out.nodeID));
	Log(\instrument).debug("grain node % ".format(self.grain.nodeID));
	Log(\instrument).debug("rev node % ".format(self.rev.nodeID));
	Log(\instrument).debug("del node % ".format(self.del.nodeID));
	Log(\instrument).debug("m_start_synths done");

},

// set default values on all controllers
m_set_controller_defaults: {

	|  self | 
	self.mappings.m_get_all().keysValuesDo
	{
		|k,v|
		var param;
		v[\lastval]=v[\init];
		v[\matched]=false;

		if (( v[\name] != nil ), {
			param=v[\name];
			v.func(v[\init],self);
			Log(\instrument).debug("Initialised % = % ".format(v[\name],v[\init]));
			MyNotificationCenter.notify(\inst,\cc_change,Array.with(param,v[\init],false));
		});
	};
},

//------------------------------------------------------------------------------------------------------------------------
// set instrument volume
m_setvol: {

	|  self,val,forced=false | 

	Log(\instrument).debug("setvol % % ".format(self.id, val));
	if (( (self.vol_matched == false) && (forced.not)),{
		if (( self.vol == val ),{
			self.vol_matched = true;
		});
	},{
		self.vol = val;
		// stays silent if muted
		self.out.set(\vol,self.mute*self.vol.linlin(0,127,0.0,1.0 ));
		self.modulator.m_mix_changed();
	});
	MyNotificationCenter.notify(\inst,\mixchange);
},
//------------------------------------------------------------------------------------------------------------------------
// set instrument pan
m_setpan: {

	|  self,val,forced | 

	Log(\instrument).debug("setpan % % ".format(self.id, val));
	if (( (self.pan_matched == false ) && (forced.not)),{
		if (( self.pan == val ),{
			self.pan_matched = true;
		});
	},{
		Log(\instrument).debug("pan %".format(val));
		self.pan = val;
		self.out.set(\pan,self.pan.linlin(0,127,-1.0,1.0 ));
		self.modulator.m_mix_changed();
	});
	MyNotificationCenter.notify(\inst,\mixchange);
},

//------------------------------------------------------------------------------------------------------------------------
// set instrument mix lpf
m_set_mix_lpf: {

	|  self,val,forced | 

	Log(\instrument).debug("setlpf % % ".format(self.id, val));

	Log(\instrument).debug("lpf %".format(val));
	self.lpfreq = val;
	self.out.set(\lpfreq,self.lpfreq.linexp(0,127,10,20000));
	self.modulator.m_mix_changed();
 
	MyNotificationCenter.notify(\inst,\mixchange);
},
//------------------------------------------------------------------------------------------------------------------------
// set instrument aux send
m_setaux: {

	|  self,val,forced | 

	Log(\instrument).debug("setaux % % ".format(self.id, val));
	if (( (self.aux_matched == false ) && (forced.not)) ,{
		if (( self.aux == val ),{
			self.aux_matched = true;
		});
	},{
		self.aux = val;
		self.out.set(\auxlev,self.aux.linlin(0,127,0.0,1.0 ));
		self.modulator.m_mix_changed();
	});
	MyNotificationCenter.notify(\inst,\mixchange);
},
//------------------------------------------------------------------------------------------------------------------------
// set instrument aux2 send
m_setaux2: {

	|  self,val,forced | 

	Log(\instrument).debug("setaux2 % % ".format(self.id, val));
	if (( (self.aux2_matched == false ) && (forced.not)) ,{
		if (( self.aux2 == val ),{
			self.aux2_matched = true;
		});
	},{
		self.aux2 = val;
		self.out.set(\aux2lev,self.aux2.linlin(0,127,0.0,1.0 ));
		self.modulator.m_mix_changed();
	});
	MyNotificationCenter.notify(\inst,\mixchange);
},
//------------------------------------------------------------------------------------------------------------------------
// set instrument aux3 send
m_setaux3: {

	|  self,val,forced | 

	Log(\instrument).debug("setaux3 % % ".format(self.id, val));
	if (( (self.aux3_matched == false ) && (forced.not)) ,{
		if (( self.aux3 == val ),{
			self.aux3_matched = true;
		});
	},{
		self.aux3 = val;
		self.out.set(\aux3lev,self.aux3.linlin(0,127,0.0,1.0 ));
		self.modulator.m_mix_changed();
	});
	MyNotificationCenter.notify(\inst,\mixchange);
},
//------------------------------------------------------------------------------------------------------------------------
// take send which ( 1 reverb, 2 echo, 3 vst ) before the channel's level ( pre true ) or after it ( false )
m_set_send_pre: {
	|  self,which,pre |
	if ( [ 1,2,3 ].includes(which) ) {
		if ( self.send_pre == nil ) { self.send_pre=[ false,false,false ] };
		self.send_pre[which-1]=pre;
		self.out.set([ \auxpre,\aux2pre,\aux3pre ][which-1],if ( pre ) { 1 } { 0 });
		MyNotificationCenter.notify(\inst,\mixchange);
	} {
		Log(\instrument).warning("inst id % : unknown send [%]",self.id,which);
	};
},
// whether send which ( 1-3 ) is pre the level
m_send_pre: {
	|  self,which |
	(self.send_pre ? [ false,false,false ])[which-1];
},
//------------------------------------------------------------------------------------------------------------------------
// toggle instrument mute
m_toggle_mute: {
	|  self | 
	if (( self.mute == 0 ) ,{
		self.mute=1.0;
	},{
		self.mute=0.0;
	});
	Log(\instrument).debug("toggle mute % muted %",self.id,self.mute == 0);
	// the sends follow the level in the out synth, so they fade out with it. so do the lfos' offsets
	self.out.set(\vol,self.mute*self.vol.linlin(0,127,0.0,1.0 ),\modgate,self.mute);
	MyNotificationCenter.notify(\multi,\changed_inst,self.id);
},
//------------------------------------------------------------------------------------------------------------------------
// set instrument mute ( used by solo )
m_set_mute: {
	|  self,setting | 
	Log(\instrument).debug("set mute % % ".format(self.id, setting));
	if (( setting ) ,{
		self.mute=0.0;
	},{
		self.mute=1.0;
	});
	// the sends follow the level in the out synth, so they fade out with it. so do the lfos' offsets
	self.out.set(\vol,self.mute*self.vol.linlin(0,127,0.0,1.0 ),\modgate,self.mute);
	MyNotificationCenter.notify(\multi,\changed_inst,self.id);
},
//------------------------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------------------------
// mixer inst vol match status
m_unset_vol_match: {

	|  self | 
	self.vol_matched = false;
	MyNotificationCenter.notify(\inst,\mixchange);
},
//------------------------------------------------------------------------------------------------------------------------
// mixer inst pan match status
m_unset_pan_match: {

	|  self | 
	self.pan_matched = false;
	MyNotificationCenter.notify(\inst,\mixchange);
},
//------------------------------------------------------------------------------------------------------------------------
// mixer inst aux match status
m_unset_aux_match: {

	|  self | 
	self.aux_matched = false;
	MyNotificationCenter.notify(\inst,\mixchange);
},
//------------------------------------------------------------------------------------------------------------------------
// mixer inst aux2 match status
m_unset_aux2_match: {

	|  self | 
	self.aux2_matched = false;
	MyNotificationCenter.notify(\inst,\mixchange);
},
//------------------------------------------------------------------------------------------------------------------------
// store all mapping parameters
m_store_parameters:  {

	|  self | 
	Log(\instrument).debug("Store parameters ");
	self.mappings.m_get_all().keysValuesDo {

		|  k,v | 
		Log(\instrument).debug("Store parameters % = % ".format(v[\name],v[\lastval]));
		self.params.put(k,v[\lastval]);
	};
	self.lfo_mappings.m_get_all().keysValuesDo { 
		|  k,v | 
		Log(\instrument).debug("Store parameters % = % ".format(v[\name],v[\lastval]));
		self.lfo_params.put(k,v[\lastval]);
	};
	Log(\instrument).debug("Store parameters done");
},
//------------------------------------------------------------------------------------------------------------------------
// reset matched status of all params sharing this controller
m_unmatch_group: {

	|  self,mapping | 
	var group;

	Log(\instrument).debug("m_unmatch_group");
	group=mapping[\group];
	self.mappings.m_get_group(group).do {
		|  v | 
		if ((v[\name] != nil ),{
			if ((v[\order] != mapping[\order] ),{
				v[\matched]=false;
				MyNotificationCenter.notify(\inst,\cc_change,Array.with(v[\name],nil,false));
			});
		});
	};

	Log(\instrument).debug("m_unmatch_group done");
},
//--------------------------------------------------------------------------------------------------------------------------
// load a sound file
m_load_sound_file:{

	|  self,filename | 

	Log(\instrument).debug("load_sound_file %",filename);
	self.soundfilename=filename;
	self.soundFile=SoundFile.openRead(self.soundfilename);
	if ((self.soundFile == nil), {
		Log(\instrument).error("inst id % : could not open soundfile %",self.id,filename);
		Error("Could not find % ".format(filename)).throw;
	});
	self.buf1=Buffer.readChannel(s,self.soundFile.path,0,-1,[0]);
	if (( self.soundFile.numChannels == 2 ), {
		self.buf2=Buffer.readChannel(s,self.soundFile.path,0,-1,[1]);
	},
	{
		self.buf2=Buffer.readChannel(s,self.soundFile.path,0,-1,[0]);
	});

	// Sound File View
	if ( ( self.soundFileView != nil ), {
		self.soundFileView.destroy;
	});

	// TODO gui object should hold and manage sound file views
	Log(\instrument).debug("load_sound_file % channel(s), % frames, sample rate %",self.soundFile.numChannels,self.soundFile.numFrames,self.soundFile.sampleRate);
	Log(\instrument).debug("load_sound_file set view");
	self.soundFileView = SoundFileView.new(self.mygui.win, Rect(30, 160, 1300, 200))
	.soundfile_(self.soundFile)
	.read(0, self.soundFile.numFrames)
	.gridColor_(Color.gray(0.3))
	.gridOn_(false)
	.setSelectionColor(0, self.mygui.darkblue)
	.setSelectionColor(1, self.mygui.greyblue);
	self.soundFileView.peakColor=self.mygui.blue;
	self.soundFileView.rmsColor=self.mygui.lightblue;
	Log(\instrument).debug("load_sound_file done");
},
//------------------------------------------------------------------------------------------------------------------------
// replace a sound file
m_replace_soundfile: {

	|  self,path | 

	Log(\instrument).info("inst id % : replace soundfile with %",self.id,path);
	self.m_load_sound_file(path);
	self.grain.free;

	self.grain=Synth(\grain, [ \out:self.outbus, \sendone: self.delaybus, \sendtwo: self.reverbbus,  \leftbuf:self.buf1, \rightbuf:self.buf2, \envbuf:self.envbuf, \id:self.id ]);
	self.m_set_controller_defaults();
	Log(\instrument).debug("replace_soundfile done");
},
//------------------------------------------------------------------------------------------------------------------------
// load instrument scene into current params
m_load_scene: {

	|  self,scene | 
	var slot,mapping,params;

	if ( scene != self.scene ) {
		Log(\instrument).debug("f_load_scene slot %".format(scene));
		self.scene=scene;
		slot=self.scene + ( self.bank * 8);
		params=self.scenes.at(slot);
		if ((params != nil ), {
			self.params=params.deepCopy;
			self.m_set_synth();
		},{
			Log(\instrument).debug("inst id % : scene slot % is empty",self.id,slot);
		});
		Log(\instrument).debug("f_load_scene done");
	};
	
},
//------------------------------------------------------------------------------------------------------------------------
// set synths for current params
m_set_synth: {

	|  self | 
	var mapping;

	Log(\instrument).debug("m_set_synth");
	self.params.keysValuesDo {
		|  cont,val | 

		mapping=self.mappings.m_get(cont);
		if ((mapping[\name] != "master vol"),{
			mapping[\lastval]=val;
			mapping.func(val,self);
			mapping[\matched]=false;
			if ( (self.id == self.multi.active),{
				MyNotificationCenter.notify(\inst,\cc_change,Array.with(mapping[\name],mapping[\lastval],false));
			});
		});
	};
	MyNotificationCenter.notify(\multi,\load_scene,self);

	Log(\instrument).debug("m_set_synth done");
},
//------------------------------------------------------------------------------------------------------------------------
// store current params as instrument scene
m_save_scene: {

	|  self,scene | 
	var slot;

	Log(\instrument).debug("m_save_scene ");
	self.multi.m_store_active_parameters();
	self.scene=scene;
	slot=self.scene;
	self.scenes.put(slot,self.params.deepCopy);
	MyNotificationCenter.notify(\multi,\save_scene,self);
	Log(\instrument).info("inst id % : saved scene %",self.id,slot+1);
},
//--------------------------------------------------------
// mixer and sequencer settings to save in a patch. mute is after the levels, which unmute
m_patch_settings: {
	|  self | 
	[
		[ \vol, self.vol ],
		[ \pan, self.pan ],
		[ \lpf, self.lpfreq ],
		[ \aux, self.aux ],
		[ \aux2, self.aux2 ],
		[ \aux3, self.aux3 ],
		[ \aux_pre, self.m_send_pre(1) ],
		[ \aux2_pre, self.m_send_pre(2) ],
		[ \aux3_pre, self.m_send_pre(3) ],
		[ \mute, self.mute == 0 ],
		[ \scene, self.scene ],
		[ \seq_steps, self.seq_columns ],
		[ \seq_ticks, self.seq_ticks_per_beat ],
		[ \seq_ramp_up, self.seq_mute_ramp_up ],
		[ \seq_ramp_down, self.seq_mute_ramp_down ],
		[ \seq_active, self.seq_active ]
	];
},
//--------------------------------------------------------
// apply a setting loaded from a patch
m_set_patch_setting: {
	|  self,name,val | 
	// a mixer value: whole numbers come back as integers, so the mixer shows 127, not 127.0
	var mixval={ var f=val.asFloat; if ( f == f.round ) { f.asInteger } { f } };
	switch ( name.asSymbol,
		\vol, { self.m_setvol(mixval.value,true); },
		\pan, { self.m_setpan(mixval.value,true); },
		\lpf, { self.m_set_mix_lpf(mixval.value,true); },
		\aux, { self.m_setaux(mixval.value,true); },
		\aux2, { self.m_setaux2(mixval.value,true); },
		\aux3, { self.m_setaux3(mixval.value,true); },
		\aux_pre, { self.m_set_send_pre(1,val=="true"); },
		\aux2_pre, { self.m_set_send_pre(2,val=="true"); },
		\aux3_pre, { self.m_set_send_pre(3,val=="true"); },
		\mute, { self.m_set_mute(val=="true"); },
		\scene, { self.scene=val.asInteger; },
		\seq_steps, { self.seq_columns=val.asInteger; },
		\seq_ticks, { self.seq_ticks_per_beat=val.asInteger; },
		// only set these if changed, the grain synth's own starting values are different
		\seq_ramp_up, {
			if ( val.asFloat != self.seq_mute_ramp_up ) {
				self.seq_mute_ramp_up=val.asFloat;
				self.grain.set(\mute_time_up,self.seq_mute_ramp_up);
			};
		},
		\seq_ramp_down, {
			if ( val.asFloat != self.seq_mute_ramp_down ) {
				self.seq_mute_ramp_down=val.asFloat;
				self.grain.set(\mute_time_down,self.seq_mute_ramp_down);
			};
		},
		\seq_active, { self.seq_active=(val=="true"); },
		{ Log(\instrument).warning("inst id % : unknown patch setting [%]",self.id,name); }
	);
},
//--------------------------------------------------------
m_init_seq:{
	|  self | 
	self.sequencer=Array2D.new(self.seq_rows,self.seq_columns);
	self.seq_rows.do {
		|  r | 
		self.seq_columns.do {
			|  c | 
			self.m_seq_set(r,c,false);
		};
	};

},
//--------------------------------------------------------
m_toggle_seq: {
	|  self,row,col,val | 
	val=self.m_seq_get(row,col);
	Log(\instrument).debug("inst id % : seq toggle row % col % => %",self.id,row,col,val.not);
	self.seq_rows.do {
		|  r | 
		self.m_seq_set(r,col,false);
		if ( (r == row)  , {
			self.m_seq_set(r,col,val.not);
		});
	};
},
//--------------------------------------------------------
m_seq_set: {
	|  self,row,col,val | 
	self.sequencer.put(row,col,val);
},
//--------------------------------------------------------
m_seq_get: {
	|  self,row,col | 
	self.sequencer.at(row,col);
},
//--------------------------------------------------------
m_seq_tick: {
	|  self | 
	var val;

	if ( self.seq_active, {
		self.seq_tick_counter = self.seq_tick_counter + 1;
		if ( self.seq_tick_counter == self.seq_ticks_per_beat,{
			self.seq_tick_counter = 0;
			case
			{ self.seq_mode == \step } {
				self.seq_step = self.seq_step + 1;
				if (self.seq_step > self.seq_columns, { self.seq_step = 1; });
			}
			{ self.seq_mode == \random } {
				self.seq_step = rrand(1,self.seq_columns);
			};
			val=self.m_seq_val();
			Log(\instrument).debug("inst id % : seq step % scene %",self.id,self.seq_step,val);
			if ( ( val != 0 ), {
				self.m_seq_mute(false);
				self.m_load_scene(val - 1);
				// retriggered lfos restart on each step with a scene, even one that's already loaded
				self.modulator.m_step();
			},{
				if ( self.seq_latch.not, {
					self.m_seq_mute(true);
				});
			});
		});
	});
},
//--------------------------------------------------------
m_seq_val: {
	|  self | 
	var rv=0;
	self.seq_rows.do{
		|  r | 
		if ( self.m_seq_get(r,self.seq_step-1), {
			rv = r+1;
		});
	};
	rv;
},
//--------------------------------------------------------
m_set_seq_mode: {
	|  self,mode | 
	Log(\instrument).debug("inst id % : seq mode %",self.id,mode);
	self.seq_mode = mode;
},
//--------------------------------------------------------
m_toggle_seq_active: {
	|  self | 
	self.seq_active=self.seq_active.not;
	Log(\instrument).debug("inst id % : seq active %",self.id,self.seq_active);
	if (self.seq_active.not,{ self.seq_mute_target_lev = 1.0 ;}); 
},
//--------------------------------------------------------
m_set_seq_steps: {
	|  self,steps | 
	Log(\instrument).debug("inst id % : seq steps %",self.id,steps);
	self.seq_columns=steps;
},
//--------------------------------------------------------
m_toggle_seq_latch: {
	|  self | 
	Log(\instrument).debug("inst id % : seq latch %",self.id,self.seq_latch.not);
	self.seq_latch=self.seq_latch.not;
},
//--------------------------------------------------------
m_set_seq_tempo_division: {

	|  self,division | 
	var tpb;
	switch (
		division,
		'1/16',{ tpb = 1; },
		'1/8',{ tpb = 2; },
		'1/4',{ tpb = 4; },
		'1/2',{ tpb = 8; },
		'1',{ tpb = 16; },
		'1.',{ tpb = 24; },
		'2',{ tpb = 32; },
		'3',{ tpb = 48; },
		'4',{ tpb = 64; },
		'5',{ tpb = 80; },
		'6',{ tpb = 96; }
	);
	if ( tpb == nil ) { Log(\instrument).warning("inst id % : unknown seq tempo division [%]",self.id,division); };
	Log(\instrument).debug("inst id % : seq tempo division % (% ticks)",self.id,division,tpb);
	self.seq_tick_counter = 0;
	self.seq_ticks_per_beat = tpb;
},
//--------------------------------------------------------
m_get_seq_division: {

	|  self  | 
	var div;
	switch (
		self.seq_ticks_per_beat,
		1, { div = '1/16' } ,
		2, { div = '1/8' } ,
		4, { div = '1/4' } ,
		8, { div = '1/2' } ,
		16, { div = '1' } ,
		24, { div = '1.' } ,
		32, { div = '2' } ,
		48, { div = '3' } ,
		64, { div = '4' } ,
		80, { div = '5' } ,
		96, { div = '6' }

	);
	div;
},
//--------------------------------------------------------
// sequencer version of mute with ramp up/down
m_seq_mute: {
	|  self, which | 
	var lev = if (which) {0.0;}{1.0;};
	self.grain.set(\mute_level,lev);
},
//--------------------------------------------------------
m_set_seq_mute_ramp_up: {
	|  self,val | 
	self.seq_mute_ramp_up = val.linexp(0,100,0.01,10);
	Log(\instrument).debug("inst id % : seq mute ramp up %",self.id,self.seq_mute_ramp_up);
	self.grain.set(\mute_time_up,self.seq_mute_ramp_up);
},
//--------------------------------------------------------
m_set_seq_mute_ramp_down: {
	|  self,val | 
	self.seq_mute_ramp_down = val.linexp(0,100,0.01,10);
	Log(\instrument).debug("inst id % : seq mute ramp down %",self.id,self.seq_mute_ramp_down);
	self.grain.set(\mute_time_down,self.seq_mute_ramp_down);
},
//--------------------------------------------------------
//--------------------------------------------------------
// put all lfos back to their starting settings ( used by paste )
m_reset_lfos: {
	|  self |
	self.modulator.m_clear_targets();
	self.modulator.m_free();
	self.modulator=Library.at(\import).("lib/modulator.scd").m_init(self);
	self.m_show_lfo_defaults();
},
// set the lfo mappings to the settings a new modulator starts with, so they show what the lfos do
m_show_lfo_defaults: {
	|  self |
	// the prototype instrument is initialised without lfo mappings
	if ( self.lfo_mappings != nil ) {
		self.lfo_mappings.m_get_all().do {
			| mapping |
			var name=mapping[\name] ? "";
			mapping[\lastval]=if ( name == "" ) { 0 } { self.modulator.m_default(name) };
			mapping[\matched]=false;
		};
	};
},
//--------------------------------------------------------
// restart the scan at the start of its sweep every period ( a name from sync_periods ), or stop with "off".
// syncs fall on multiples of the period on the sequencer clock, so every instrument's syncs line up
m_set_sync: {
	|  self,name |
	var ticks, gen;
	ticks=self.sync_periods.detect({ |p| p[0] == name });
	if ( ticks == nil ) { Log(\instrument).warning("inst id % : unknown sync period [%]",self.id,name); name="off"; ticks=[ "off", nil ]; };
	ticks=ticks[1];
	// an lfo or scene can set the same period again: leave it running
	if ( (name != self.sync) or: { name == "off" } ) {
		Log(\instrument).debug("inst id % : sync %",self.id,name);
		self.sync=name;
		self.sync_gen=self.sync_gen+1;
		if ( ticks != nil ) {
			if ( t.isKindOf(TempoClock) ) {
				gen=self.sync_gen;
				t.schedAbs(((t.beats/ticks).floor+1)*ticks,{
					if ( gen == self.sync_gen ) { self.grain !? { self.grain.set(\t_sync,1) }; ticks } { nil };
				});
			} {
				Log(\instrument).warning("inst id % : no sequencer clock in t, so no sync",self.id);
			};
		};
	};
},
//------------------------------------------------------------------------------------------------------------------------
m_set_mute_ramp_time: {
	| self |
	self.out.set(\muteramp,self.multi.mute_ramp_time);
}
);

