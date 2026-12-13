
(

win:nil,
mode:0,
scene_items:nil,
inst_items:nil,
level_meters:nil,
mixer_levels:nil,
mixer_pans:nil,
mixer_auxs:nil,
mixer_aux2s:nil,
mixer_aux3s:nil,
// each channel's pre/post buttons for its 3 sends
mixer_pres:nil,
mixer_lpfs:nil,
bank_items:nil,
mappings:nil,
params:nil,
paramsel:nil,
mixersel:nil,
fxsel:nil,
fx2sel:nil,
fx3sel:nil,
lfosel:nil,
codesel:nil,
parampanel:nil,
mixerpanel:nil,
fxparams:nil,
fxpanel:nil,
fx2panel:nil,
fx3params:nil,
fx3panel:nil,
codepanel:nil,
lfoparams:nil,
lfopanel:nil,
// level strips: the 8 on the lfo tab, and the amp, posn and lpf lfos' on the instrument tab
lfo_strips:nil,
inst_lfo_strips:nil,
// instrument id -> [ amp, posn, lpf ] lfo values, -1 to 1, as the grain synths last sent them
inst_lfo_levels:nil,
// instruments whose waveform selection is waiting to be redrawn
grain_window_pending:nil,
sequencer:nil,
seq_buttons:nil,
seq_rows:16,
seq_columns:16,
seq_steps:nil,
seq_mode:nil,
seq_active:nil,
seq_latch:nil,
seq_ramp_up:nil,
seq_ramp_down:nil,
seq_tempo_division:nil,
seq_tempo_divisions:['1/16','1/8','1/4','1/2','1','1.','2','3','4','5','6'],
multi:nil,
playing:false,
orange:Color.new255(255,105,0),
darkorange:Color.new255(170,50,0),
darkgreen:Color.new255(0,120,0),
green:Color.new255(0,200,0),
greyblue:Color.new255(42,85,117),
darkblue:Color.new255(0,150,150),
darkred:Color.new255(100,0,0),
blue:Color.new255(0,155,255),
lightblue:Color.new255(0,255,255),
grey:Color.grey(0.1, 0.9),
darkyellow:Color.new255(168, 159, 3),
// construct the gui
m_init: {
	|  self, multi,mappings,fx_mappings,fx2_mappings,lfo_mappings | 

	var l_scene_item_panel, l_bank_item_panel, l_inst_item_panel, l_cont_list;
	var l_inst_level_panel;
	var l_inst, l_scene_items, l_bank_items, l_inst_items;
	
	var l_counter,l_panel2,l_panel3,l_panel4,l_ccname;
	var l_bpm,l_bpm_label;
	var l_ramp_up_label,l_ramp_down_label;
	 
 
	// scnvim starts sclang hidden, so windows hides the first window it shows. use up that on a throwaway window
	Window.new("", Rect(0, 0, 1, 1)).front.close;
	self.win = Window.new("NanoKontrol 2 Granulator", Rect(0, 0, 1620, 1080), false).front;
	self.win.background = self.grey; 
	self.multi=multi;
	self.params=Dictionary.new();
	self.fxparams=Dictionary.new();
	self.fx2params=Dictionary.new();
	self.lfoparams=Dictionary.new();
	self.lfo_strips=Array.newClear(8);
	self.inst_lfo_strips=Array.newClear(3);
	self.inst_lfo_levels=Dictionary.new();
	self.grain_window_pending=IdentitySet.new;
	self.mappings=mappings;
	Library.put(\control,0); 

	self.win.view.keyDownAction = {
		|view, char, modifiers, unicode, keycode, key|
		if (keycode == 17 ) {
			Library.put(\control,1);
		}
	};
	self.win.view.keyUpAction = {
		|view, char, modifiers, unicode, keycode, key|
		if (keycode == 17 ) {
			Library.put(\control,0);
		}
	};

//------------------------------------------------------------------------------------------------------
	Library.at(\import).("lib/gui/tabs.scd").(self);
//------------------------------------------------------------------------------------------------------
	Library.at(\import).("lib/gui/inst_param.scd").(self);
//------------------------------------------------------------------------------------------------------
	Library.at(\import).("lib/gui/mixer.scd").(self);
//------------------------------------------------------------------------------------------------------
	Library.at(\import).("lib/gui/fx_param.scd").(self,fx_mappings);
//------------------------------------------------------------------------------------------------------
	Library.at(\import).("lib/gui/fx2_param.scd").(self,fx2_mappings);
//------------------------------------------------------------------------------------------------------
	Library.at(\import).("lib/gui/fx3_param.scd").(self);
//------------------------------------------------------------------------------------------------------
	Library.at(\import).("lib/gui/code_param.scd").(self);
//------------------------------------------------------------------------------------------------------
	Library.at(\import).("lib/gui/lfo_param.scd").(self,lfo_mappings);
//------------------------------------------------------------------------------------------------------
	Library.at(\import).("lib/gui/inst_sel.scd").(self);
//------------------------------------------------------------------------------------------------------
	Library.at(\import).("lib/gui/scene_sel.scd").(self);
//------------------------------------------------------------------------------------------------------
	Library.at(\import).("lib/gui/level_meters.scd").(self);
//------------------------------------------------------------------------------------------------------
	Library.at(\import).("lib/gui/sequencer.scd").(self);
//------------------------------------------------------------------------------------------------------
	Library.at(\import).("lib/gui/main.scd").(self);
//------------------------------------------------------------------------------------------------------
	
	
	self.m_update_gui_inst_items();
	self.win.front;

	MyNotificationCenter.register(\inst,\cc_change,self.win, {
		|   name,val,matched | 
	
		self.m_update_param_gui("inst",self.params,name,val,matched);
	});

	MyNotificationCenter.register(\fx,\cc_change,self.win, {
		|   name,val,matched | 
		self.m_update_param_gui("fx",self.fxparams,name,val,matched);
	});

	MyNotificationCenter.register(\fx2,\cc_change,self.win, {
		|   name,val,matched | 
		self.m_update_param_gui("fx2",self.fx2params,name,val,matched);
	});

	MyNotificationCenter.register(\lfos,\cc_change,self.win, {
		|   name,val,matched | 
		self.m_update_param_gui("lfo",self.lfoparams,name,val,matched);
	});

	MyNotificationCenter.register( \multi, \changed_inst, self.win, {
		|   id | 
		self.m_changed_inst();

	});

	MyNotificationCenter.register( \multi, \save_scene, self.win, {
		|   inst | 
		self.m_update_gui_scene_items(inst);
	});

	MyNotificationCenter.register( \multi, \load_scene, self.win, {
		|   inst | 
		var active=self.multi.m_active();
		self.m_update_gui_scene_items(active);
	});

	MyNotificationCenter.register( \multi, \grain_window, self.win, {
		|   inst | 
		self.m_update_gui_grain_window(inst);
	});

	MyNotificationCenter.register( \inst, \mixchange, self.win, {
		self.m_update_mixer();
	});

	Log(\gui).debug("init_gui done");
	// prevent rescheduling
	nil;
},
//---------------------------------------------------------------------------------------------------------------------------------------------
// refresh the global settings number boxes
m_update_settings:{

	|  self | 
	{
		self.bpm_box.value_(self.multi.bpm);
		self.mute_ramp_box.value_(self.multi.mute_ramp_time);
		self.seq_step_time_box.value_(self.multi.inst_seq_step_time);
		self.scale_menu.updateit(self.multi.scale);
	}.defer;
},
//---------------------------------------------------------------------------------------------------------------------------------------------
m_changed_inst:{

	|  self | 
	var active=self.multi.m_active();
	self.m_update_gui_inst_items();
	self.m_update_gui_grain_window(active);
	self.m_update_gui_scene_items(active);
	self.m_clear_mappings();
	self.seq_ramp_up.value_(active.seq_mute_ramp_up.explin(0.01,10,0,100));
	self.seq_ramp_down.value_(active.seq_mute_ramp_down.explin(0.01,10,0,100));
},
//---------------------------------------------------------------------------------------------------------------------------------------------
m_clear_mappings:{
	|  self | 

	self.mappings.m_clear_all_matches();
},
//---------------------------------------------------------------------------------------------------------------------------------------------
// get the gui mode
m_get_mode: {
	|  self | 
	self.mode;
},
//---------------------------------------------------------------------------------------------------------------------------------------------
//---------------------------------------------------------------------------------------------------------------------------------------------
// update the gui mode
m_set_mode: {
	|  self, mode | 
	self.mode=mode;
	self.m_show_mixer();
},
//---------------------------------------------------------------------------------------------------------------------------------------------
// update the scene buttons ( active, in use, unused )
m_update_gui_scene_items: {

	|  self, inst | 
	var snap;

	{
		Log(\gui).debug("update_gui_scene_items");
		self.scene_items.do {

			|    x,i | 

			x.background_(self.darkgreen);
			snap=inst.scenes[i];

			if (( snap != nil ),{

				self.scene_items[i].background_(self.green);

				if (( inst.scene != nil), {

					if (  ( i == inst.scene ), {
						self.scene_items[i].background_(self.orange);
					})
				});
			});
		};
		Log(\gui).debug("update_gui_scene_items done");
	}.defer;
},

//---------------------------------------------------------------------------------------------------------------------------------------------
// update the sample position cursor
m_update_gui_play_pos: {

	|  self, inst_id,framepos | 
	{
		var inst;

		inst=self.multi.list.at(inst_id);
		if (( inst != nil ),{
			inst.soundFileView.setSelection(1, [ framepos.floor,(inst.soundFile.numFrames/1100) ]);
		});

	}.defer;
},

 
//---------------------------------------------------------------------------------------------------------------------------------------------
// refresh the slider position etc of a gui parameter item
m_update_param_gui: {

	|  self, name, array,  param , val, matched  | 
	{
		var item,text,widget;
		Log(\gui).debug("update_gui_%_param v % p % m % ".format(name,val,param,matched));

		if ( param != nil ) {
			item=array.at(param);
			if (( item != nil ), {
			# text, widget = item;
			if ( widget.view.isKindOf(UserView)) {
				try {
					if (( val != nil), {
						// lfo-modulated values arrive as floats: show whole numbers like the controls do
						text.string_("%".format(if (val.isKindOf(Float)) { val.round.asInteger } { val }));
						widget.updateit(val.linlin(0,127,0.0,1.0));
					});

					if (( matched == true ),{
						text.background_(Color.green);
						widget.setcolor(Color.white);
					},
					{
						text.background_(self.darkgreen);
						widget.setcolor(self.blue);
					}); 
				} {
					|err|
					Log(\gui).debug("update_gui_%_param [%] failed : %",name,param,err.errorString);
				};
			} {
				if (( val != nil), {
					widget.updateit(val);
				});
			};
		});
		};
	

		Log(\gui).debug("update_gui_%_param done".format(name));
	}.defer;
},

//---------------------------------------------------------------------------------------------------------------------------------------------
// update the waveform display selection.
// an lfo on position asks 20 times a second, so redraw each instrument's at most every 0.03 s, with its latest values
m_update_gui_grain_window: {

	|  self, inst | 

	if ( self.grain_window_pending.includes(inst).not ) {
		self.grain_window_pending.add(inst);
		AppClock.sched(0.03,{
			self.grain_window_pending.remove(inst);
			self.m_draw_gui_grain_window(inst);
			nil;
		});
	};
},
m_draw_gui_grain_window: {

	|  self, inst | 

	var pos,size,mod;

	{
		//Log(\gui).debug("m_update_gui_grain_window");
		// the window may have closed while this waited
		if ( inst.soundFileView.notNil and: { inst.soundFileView.isClosed.not } ) {
			// where the lfos have moved them to, if they move them
			mod=inst.modulator;
			pos=inst.soundFileView.numFrames * ( mod.m_shown_value("fine position",inst.sample_pos_fine)
				+ mod.m_shown_value("position",inst.sample_pos) - ( mod.m_shown_value("scan width",inst.scan_width)/2 ));
			size=inst.soundFileView.numFrames * mod.m_shown_value("scan width",inst.scan_width);

			if ( size < 5000,{ size =5000; });
			inst.soundFileView.setSelection(0,[ pos, size ]);
		};
		//Log(\gui).debug("m_update_gui_grain_window done");
	}.defer;
},
//---------------------------------------------------------------------------------------------------------------------------------------------
// set state of inst buttons ( active, in use, unused, muted )
m_update_gui_inst_items: {

	|  self | 
	{
		Log(\gui).debug("update_gui_inst_items");
		self.inst_items.do {

			|  item,id | 
			var inst;

			item.background_(self.darkblue);

			inst=self.multi.list.at(id);

			if (( inst != nil ),{

				item.background_(self.blue);
				if (( inst[\mute] == 0.0 ), {
					item.background_(Color.gray(0.25));
				});

				if (( self.multi.active == id),{
					item.background_( self.lightblue );
					if ((inst[\mute] == 0.0 ), {
						item.background_(Color.gray(0.5));
					});
				});
			});
		};
		Log(\gui).debug("update_gui_inst_items done");
	}.defer;
},
//---------------------------------------------------------------------------------------------------------------------------------------------
// show/hide mixer
m_show_mixer: {

	|  self | 
	Log(\gui).debug("show mixer %".format(self.mode));
	{
		self.mixerpanel.visible_(false);
		self.parampanel.visible_(false);
		self.fxpanel.visible_(false);
		self.fx2panel.visible_(false);
		self.lfopanel.visible_(false);
		self.fx3panel.visible_(false);
		self.codepanel.visible_(false);

		switch (self.mode,
			0, {self.parampanel.visible_(true);},
			1, {self.mixerpanel.visible_(true);},
			2, {self.fxpanel.visible_(true);},
			3, {self.fx2panel.visible_(true);},
			4, {self.lfopanel.visible_(true);},
			5, {self.fx3panel.visible_(true);},
			6, {self.codepanel.visible_(true);}
		);
	}.defer;
},
//---------------------------------------------------------------------------------------------------------------------------------------------
// update mixer panel sliders
m_update_mixer: {

	|  self | 
	{
		Log(\gui).debug("m_update_mixer");

		self.mixer_levels.do {

			|  item,id | 
			var inst,text,bar;

			inst=self.multi.list.at(id);

			if (( inst != nil ),{
				# text,bar = item;
				text.string_("%".format(inst.vol));
				bar.updateit(inst.vol.linlin(0,127,0.0,1.0));
				bar.setcolor(self.blue);
				if (( inst.vol_matched == true ),{
					bar.setcolor(self.lightblue);
				});
			},{
				# text,bar = item;
				bar.setcolor(Color.gray(0.4));
			});
		};
		self.mixer_pans.do {

			|  item,id | 
			var inst,text,bar;

			inst=self.multi.list.at(id);

			if (( inst != nil ),{
				# text,bar = item;
				text.string_("%".format(inst.pan));
				bar.updateit(inst.pan.linlin(0,127,0.0,1.0));
				bar.setcolor(self.blue);
				if (( inst.pan_matched == true ),{
					bar.setcolor(self.lightblue);
				});
			},{
				# text,bar = item;
				bar.setcolor(Color.gray(0.4));
			});
		};
		self.mixer_auxs.do {

			|  item,id | 
			var inst,text,bar;

			inst=self.multi.list.at(id);

			if (( inst != nil ),{
				# text,bar = item;
				text.string_("%".format(inst.aux));
				bar.updateit(inst.aux.linlin(0,127,0.0,1.0));
				bar.setcolor(self.blue);
				if (( inst.aux_matched == true ),{
					bar.setcolor(self.lightblue);
				});
			},{
				# text,bar = item;
				bar.setcolor(Color.gray(0.4));
			});
		};
		self.mixer_aux2s.do {

			|  item,id | 
			var inst,text,bar;

			inst=self.multi.list.at(id);

			if (( inst != nil ),{
				# text,bar = item;
				text.string_("%".format(inst.aux2));
				bar.updateit(inst.aux2.linlin(0,127,0.0,1.0));
				bar.setcolor(self.blue);
				if (( inst.aux2_matched == true ),{
					bar.setcolor(self.lightblue);
				});
			},{
				# text,bar = item;
				bar.setcolor(Color.gray(0.4));
			});
		};
		self.mixer_aux3s.do {

			|  item,id | 
			var inst,text,bar;

			inst=self.multi.list.at(id);

			if (( inst != nil ),{
				# text,bar = item;
				text.string_("%".format(inst.aux3));
				bar.updateit(inst.aux3.linlin(0,127,0.0,1.0));
				bar.setcolor(self.blue);
				if (( inst.aux3_matched == true ),{
					bar.setcolor(self.lightblue);
				});
			},{
				# text,bar = item;
				bar.setcolor(Color.gray(0.4));
			});
		};
		self.mixer_lpfs.do {

			|  item,id | 
			var inst,text,bar;

			inst=self.multi.list.at(id);

			if (( inst != nil ),{
				# text,bar = item;
				text.string_("%".format(inst.lpfreq));
				bar.updateit(inst.lpfreq.linlin(0,127,0.0,1.0));
				bar.setcolor(self.blue);
			},{
				# text,bar = item;
				bar.setcolor(Color.gray(0.4));
			});
		};
		self.mixer_pres.do {
			|  buttons,id |
			var inst=self.multi.list.at(id);
			buttons.do { |button,n|
				button.enabled_(inst != nil);
				button.value_(if ( (inst != nil) and: { inst.m_send_pre(n+1) } ) { 1 } { 0 });
			};
		};
		Log(\gui).debug("m_update_mixer done");
	}.defer;
},
//---------------------------------------------------------------------------------------------------------------------------------------------
m_update_gui_sequencer: {

	|  self | 
	var inst,val,but,step,mode,active,latch,steps,div;
	inst=self.multi.m_active();
	mode = inst.seq_mode;
	active = inst.seq_active;
	latch = inst.seq_latch;
	steps = inst.seq_columns;
	div = inst.m_get_seq_division();


	self.seq_active.value_(if (active,{1;},{0;}));
	self.seq_latch.value_(if (latch,{1;},{0;}));
	self.seq_steps.value_(steps);

	self.seq_tempo_division.value_(
		self.seq_tempo_divisions.indexOfEqual(div)
	);

	case
	{ mode == \step } { self.seq_mode.value_(0); }
	{ mode == \random } { self.seq_mode.value_(1); };


	self.seq_rows.do {
		|  r | 
		var scene_set,bg;
		scene_set = ( inst.scenes.at(r) != nil );

		self.seq_columns.do {
			|  c | 
			var val,color;
			but=self.seq_buttons.at(r,c);
			color=Color.gray(0.2);

			if ( scene_set, {
				val=inst.m_seq_get(r,c);
				step=inst.seq_step - 1;
				if ( c < inst.seq_columns,{
					if (val.not,{
						if ( ( c ==  step  ),{
							color=self.blue;
						},{
							color=self.greyblue;
						});
					},{
						if ( ( c ==  step  ),{
							color=Color.white;
						},{
							color=self.lightblue;
						});

					});
				});
			});
			but.background_(color);
		};
	}

},
//---------------------------------------------------------------------------------------------------------------------------------------------
// show a message in a small window in front of the main one, closed with OK
m_alert: {
	|  self, title, text |
	{
		var w=620, h=180, centre=self.win.bounds.center, alert, ok;
		alert=Window.new(title,Rect(centre.x-(w/2),centre.y-(h/2),w,h),false);
		alert.background=self.grey;
		alert.alwaysOnTop=true;
		StaticText.new(alert,Rect(20,15,w-40,h-75))
			.string_(text)
			.stringColor_(Color.white)
			.font_(Font("Monaco",16))
			.align_(\topLeft);
		ok=Button.new(alert,Rect((w-90)/2,h-50,90,30));
		ok.states_([[ "OK", Color.white, Color.black ]]);
		ok.font=Font("Monaco",14);
		ok.action={ alert.close; };
		alert.front;
		ok.focus(true);
	}.defer;
},
//---------------------------------------------------------------------------------------------------------------------------------------------
// move the lfo level strips of the tab on show to the active instrument's lfos. call on the AppClock
m_update_lfo_strips: {
	|  self |
	var inst=self.multi.m_active();
	if ( (inst != nil) && self.win.isClosed.not ) {
		switch ( self.mode,
			0, {
				var levels=self.inst_lfo_levels.at(inst.id) ? [ 0,0,0 ];
				self.inst_lfo_strips.do { |strip,i| strip !? { strip.updateit(levels[i]) } };
			},
			4, {
				self.lfo_strips.do { |strip,i| strip !? { strip.updateit(inst.modulator.lfos[i].last_val) } };
			}
		);
	};
},
//---------------------------------------------------------------------------------------------------------------------------------------------
m_update_levels: {
	|  self, id,amp,peak | 
	self.level_meters.at(id).value = amp;
	self.level_meters.at(id).peakLevel = peak;
},
//---------------------------------------------------------------------------------------------------------------------------------------------

m_hbar_proto:  Library.at(\import).("lib/gui/hbar.scd"),
m_menu_proto: Library.at(\import).("lib/gui/menu.scd"),
m_strip_proto: Library.at(\import).("lib/gui/lfo_strip.scd")
);


