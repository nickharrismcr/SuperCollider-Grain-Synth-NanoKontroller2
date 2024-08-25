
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
mixer_lpfs:nil,
bank_items:nil,
mappings:nil,
params:nil,
paramsel:nil,
mixersel:nil,
fxsel:nil,
fx2sel:nil,
lfosel:nil,
parampanel:nil,
mixerpanel:nil,
fxparams:nil,
fxpanel:nil,
fx2params:nil,
fx2panel:nil,
lfoparams:nil,
lfopanel:nil,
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
// construct the gui
m_init: {
	arg self, multi,mappings,fx_mappings,fx2_mappings,lfo_mappings;

	var l_scene_item_panel, l_bank_item_panel, l_inst_item_panel, l_cont_list;
	var l_inst_level_panel;
	var l_inst, l_scene_items, l_bank_items, l_inst_items;
	var l_randomize_button, l_load_patch_button, l_save_patch_button;
	var l_record_button, l_load_file_button, l_reset_button;
	var l_play_from_disk_button;
	var l_counter,l_panel2,l_panel3,l_panel4,l_ccname;
	var l_bpm,l_bpm_label;
	var l_ramp_up_label,l_ramp_down_label;

	Log(\gui).debug("init_gui");
	self.win = Window.new("NanoKontrol 2 Granulator", Rect(50, 50, 1400, 800), false).front;
	self.win.background = Color.grey(0.1, 0.9);

	self.multi=multi;
	self.mixerchans=Array.new(8);
	self.params=Dictionary.new();
	self.fxparams=Dictionary.new();
	self.fx2params=Dictionary.new();
	self.lfoparams=Dictionary.new();
	self.mappings=mappings;

	self.paramsel=StaticText.new(self.win,Rect(33,380,120,20)).background_(self.greyblue).stringColor_(Color.black).align_(\center);
	self.paramsel.string_("Instrument");
	self.paramsel.font = Font("Monaco",10);
	self.paramsel.mouseDownAction={
		arg  view,x,y,modifiers,buttonNumber,clickCount;
		MyNotificationCenter.notify(\gui,\gui_sel,0);
	};

	self.mixersel=StaticText.new(self.win,Rect(158,380,120,20)).background_(self.darkblue).stringColor_(Color.black).align_(\center);
	self.mixersel.string_("Mixer");
	self.mixersel.font = Font("Monaco",10);
	self.mixersel.mouseDownAction={
		arg  view,x,y,modifiers,buttonNumber,clickCount;
		MyNotificationCenter.notify(\gui,\gui_sel,1);
	};

	self.fxsel=StaticText.new(self.win,Rect(282,380,120,20)).background_(self.darkgreen).stringColor_(Color.black).align_(\center);
	self.fxsel.string_("Reverb");
	self.fxsel.font = Font("Monaco",10);
	self.fxsel.mouseDownAction={
		arg  view,x,y,modifiers,buttonNumber,clickCount;
		MyNotificationCenter.notify(\gui,\gui_sel,2);
	};

	self.fx2sel=StaticText.new(self.win,Rect(407,380,120,20)).background_(self.darkred).stringColor_(Color.black).align_(\center);
	self.fx2sel.string_("Echo");
	self.fx2sel.font = Font("Monaco",10);
	self.fx2sel.mouseDownAction={
		arg  view,x,y,modifiers,buttonNumber,clickCount;
		MyNotificationCenter.notify(\gui,\gui_sel,3);
	};

	self.lfosel=StaticText.new(self.win,Rect(532,380,120,20)).background_(self.darkorange).stringColor_(Color.black).align_(\center);
	self.lfosel.string_("LFOs");
	self.lfosel.font = Font("Monaco",10);
	self.lfosel.mouseDownAction={
		arg  view,x,y,modifiers,buttonNumber,clickCount;
		MyNotificationCenter.notify(\gui,\gui_sel,4);
	};

//------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------
//------------------------------------------------------------------------------------------------------
	// controllers are in a dictionary, which is unordered.
	// we need to sort them by the controllers \order property before adding to the guinst.
	Log(\gui).debug("init_gui controllers");

	self.parampanel=CompositeView.new(self.win,Rect(30,400,1000,550));
	self.parampanel.decorator=FlowLayout(self.parampanel.bounds);
	
	l_cont_list = Array.new;
	mappings.m_get_all().collect({
		|item,key|  l_cont_list=l_cont_list.add([ item[\order],item ]);
	});

	l_counter=0;
	l_cont_list.sort( { |a,b| a[0] < b[0] }).do ({

		arg  x;
		var l_controller,l_name,l_text,l_bar;

		l_controller=x[1];
		l_name=l_controller[\name];

		if ((l_counter == 0 ), {
			l_panel2=CompositeView.new(self.parampanel,Rect(0,0,120,150)).background_(self.greyblue);
			l_panel2.decorator=FlowLayout(l_panel2.bounds);
		});

		l_text=StaticText.new(l_panel2,110@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
		l_text.font = Font("Monaco",10);
		l_text.string_(l_name);
		if ((l_name == nil ), { l_text.visible_(false); });

		l_text=StaticText.new(l_panel2,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
		l_text.string_("%".format(l_controller[\init]));
		l_text.font = Font("Monaco",10);
		if ((l_name == nil ), { l_text.visible_(false); });

		if (( l_name != nil ), {
			Log(\gui).debug("Add %".format(l_name));
			l_bar=self.m_hbar_proto().copy;
			l_ccname=self.mappings.m_get_param(l_name);
			l_bar.addit(l_panel2,Rect(0,0,88,20),l_ccname,self.blue,\control_change);
			l_bar.updateit(0.5);
		});
		self.params.put(l_name,[ l_text,l_bar ]);

		l_counter = l_counter + 1;
		if ((l_counter == 3 ), { l_counter = 0; } );
	});
//------------------------------------------------------------------------------------------------------
	Log(\gui).debug("init_gui mixer");
	self.mixerpanel=CompositeView.new(self.win,Rect(30,400,1000,550));
	self.mixerpanel.decorator=FlowLayout(self.mixerpanel.bounds);
	self.mixerpanel.visible_(false);

	l_counter=0;
	8.do {
		arg  i;
		var l_controller,l_name,l_text,l_item;

		l_panel2=CompositeView.new(self.mixerpanel,Rect(0,0,120,245)).background_(self.darkblue);
		l_panel2.decorator=FlowLayout(l_panel2.bounds);
		l_item=StaticText.new(l_panel2,110@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
		l_item.font = Font("Monaco",10);
		l_item.string_("Level %".format(i+1));
		l_text=StaticText.new(l_panel2,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
		l_text.string_("64");
		l_text.font = Font("Monaco",10);
		l_item=self.m_hbar_proto().copy;
		l_item.addit(l_panel2,Rect(0,0,88,20),"%".format(i),self.blue,\level_change);
		l_item.updateit(1.0);
		self.mixer_levels = self.mixer_levels.add([l_text,l_item]);

				
		l_item=StaticText.new(l_panel2,110@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
		l_item.font = Font("Monaco",10);
		l_item.string_("LPF %".format(i+1));
		l_text=StaticText.new(l_panel2,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
		l_text.string_("0");
		l_item=self.m_hbar_proto().copy;
		l_item.addit(l_panel2,Rect(0,0,88,20),"%".format(i),self.blue,\lpf_change);
		l_item.updateit(1.0);
		self.mixer_lpfs = self.mixer_lpfs.add([l_text,l_item]);

		l_item=StaticText.new(l_panel2,110@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
		l_item.font = Font("Monaco",10);
		l_item.string_("Pan %".format(i+1));
		l_text=StaticText.new(l_panel2,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
		l_text.string_("64");
		l_item=self.m_hbar_proto().copy;
		l_item.addit(l_panel2,Rect(0,0,88,20),"%".format(i),self.blue,\pan_change);
		l_item.updateit(0.5);
		self.mixer_pans = self.mixer_pans.add([l_text,l_item]);


		l_item=StaticText.new(l_panel2,110@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
		l_item.font = Font("Monaco",10);
		l_item.string_("Aux send %".format(i+1));
		l_text=StaticText.new(l_panel2,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
		l_text.string_("0");
		l_item=self.m_hbar_proto().copy;
		l_item.addit(l_panel2,Rect(0,0,88,20),"%".format(i),self.blue,\aux_change);
		l_item.updateit(0.0);
		self.mixer_auxs = self.mixer_auxs.add([l_text,l_item]);

		l_item=StaticText.new(l_panel2,110@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
		l_item.font = Font("Monaco",10);
		l_item.string_("Aux2 send %".format(i+1));
		l_text=StaticText.new(l_panel2,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
		l_text.string_("0");
		l_item=self.m_hbar_proto().copy;
		l_item.addit(l_panel2,Rect(0,0,88,20),"%".format(i),self.blue,\aux2_change);
		l_item.updateit(0.0);
		self.mixer_aux2s = self.mixer_aux2s.add([l_text,l_item]);


	};
//------------------------------------------------------------------------------------------------------
	Log(\gui).debug("init_gui fx");
	self.fxpanel=CompositeView.new(self.win,Rect(30,400,1000,550));
	self.fxpanel.decorator=FlowLayout(self.fxpanel.bounds);

	l_cont_list = Array.new;
	fx_mappings.m_get_all().collect({
		|item,key|  l_cont_list=l_cont_list.add([ item[\order],item ]);
	});

	l_counter=0;
	l_cont_list.sort( { |a,b| a[0] < b[0] }).do ({

		arg  x;
		var l_controller,l_name,l_text,l_bar;

		# z,l_controller = x;
		l_name=l_controller[\name];

		if ((l_counter == 0 ), {
			l_panel2=CompositeView.new(self.fxpanel,Rect(0,0,120,150)).background_(self.darkgreen);
			l_panel2.decorator=FlowLayout(l_panel2.bounds);
		});

		l_text=StaticText.new(l_panel2,110@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
		l_text.font = Font("Monaco",10);
		l_text.string_(l_name);
		if ((l_name == nil ), { l_text.visible_(false); });

		l_text=StaticText.new(l_panel2,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
		l_text.string_("%".format(l_controller[\init]));
		l_text.font = Font("Monaco",10);
		if ((l_name == nil ), { l_text.visible_(false); });

		if (( l_name != nil ), {
			l_bar=self.m_hbar_proto().copy;
			l_bar.addit(l_panel2,Rect(0,0,88,20),l_name,self.blue,\fx_change);
			l_bar.updateit(0.5);
		});
		self.fxparams.put(l_name,[ l_text,l_bar ]);
		l_counter = l_counter + 1;
		if ((l_counter == 3 ), { l_counter = 0; } );

	});
	self.fxpanel.visible_(false);
//------------------------------------------------------------------------------------------------------
	Log(\gui).debug("init_gui fx2");
	self.fx2panel=CompositeView.new(self.win,Rect(30,400,1000,550));
	self.fx2panel.decorator=FlowLayout(self.fx2panel.bounds);

	l_cont_list = Array.new;
	fx2_mappings.m_get_all().collect({
		|item,key|  l_cont_list=l_cont_list.add([ item[\order],item ]);
	});

	l_counter=0;
	l_cont_list.sort( { |a,b| a[0] < b[0] }).do ({

		arg  x;
		var l_controller,l_name,l_text,l_bar;

		# z,l_controller = x;
		l_name=l_controller[\name];

		if ((l_counter == 0 ), {
			l_panel3=CompositeView.new(self.fx2panel,Rect(0,0,120,150)).background_(self.darkred);
			l_panel3.decorator=FlowLayout(l_panel3.bounds);
		});

		l_text=StaticText.new(l_panel3,110@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
		l_text.font = Font("Monaco",10);
		l_text.string_(l_name);
		if ((l_name == nil ), { l_text.visible_(false); });

		l_text=StaticText.new(l_panel3,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
		l_text.string_("%".format(l_controller[\init]));
		l_text.font = Font("Monaco",10);
		if ((l_name == nil ), { l_text.visible_(false); });

		if (( l_name != nil ), {
			l_bar=self.m_hbar_proto().copy;
			l_bar.addit(l_panel3,Rect(0,0,88,20),l_name,self.blue,\fx2_change);
			l_bar.updateit(0.1);
		});
		self.fx2params.put(l_name,[ l_text,l_bar ]);
		l_counter = l_counter + 1;
		if ((l_counter == 3 ), { l_counter = 0; } );

	});
	self.fx2panel.visible_(false);
	 
	//------------------------------------------------------------------------------------------------------
	Log(\gui).debug("init_gui lfos");
	self.lfopanel=CompositeView.new(self.win,Rect(30,400,1000,550));
	self.lfopanel.decorator=FlowLayout(self.lfopanel.bounds);

	l_cont_list = Array.new;
	lfo_mappings.m_get_all().collect({
		|item,key|  l_cont_list=l_cont_list.add([ item[\order],item ]);
	});

	l_counter=0;
	l_cont_list.sort( { |a,b| a[0] < b[0] }).do ({

		arg  x;
		var l_controller,l_name,l_text,l_menu,l_bar,l_items,l_type;

		# z,l_controller = x;
		l_name=l_controller[\name];
		l_type=l_controller[\type]; //can be nil

		if ((l_counter == 0 ), {
			l_panel4=CompositeView.new(self.lfopanel,Rect(0,0,120,250)).background_(self.darkorange);
			l_panel4.decorator=FlowLayout(l_panel4.bounds);
		});

		l_text=StaticText.new(l_panel4,110@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
		l_text.font = Font("Monaco",10);
		l_text.string_(l_name);
		if ((l_name == nil ), { l_text.visible_(false); });

		l_text=StaticText.new(l_panel4,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
		l_text.string_("%".format(l_controller[\init]));
		l_text.font = Font("Monaco",10);
		if ((l_name == nil ), { l_text.visible_(false); });

		if (( l_name != nil ), {
			if (l_type == "menu" ) {
				case 
				{ l_name.contains("inst") } {
					l_items=Array.series(8,1,1);
				} 
				{ l_name.contains("par")} {
					l_items=Array.with(" ",mappings.m_get_all_params().keys.asArray).flatten.sort;
				} 
				{ l_name.contains("wave") } {
					l_items=[ "sine","ramp up","ramp down","rand","snh"];
				};
				l_menu=self.m_menu_proto().copy;
				l_menu.addit(l_panel4,Rect(0,0,88,20),l_name,l_items,\lfo_change);
			} {
				l_bar=self.m_hbar_proto().copy;
				l_bar.addit(l_panel4,Rect(0,0,88,20),l_name,self.blue,\lfo_change);
				l_bar.updateit(0.1);
			};
		});
		self.lfoparams.put(l_name,[ l_text,l_bar ]);
		l_counter = l_counter + 1;
		if ((l_counter == 5 ), { l_counter = 0; } );

	});
	self.lfopanel.visible_(false);

	//------------------------------------------------------------------------------------------------------
	Log(\gui).debug("init_gui insts");
	l_inst_item_panel=CompositeView.new(self.win,Rect(30,0,900,25));
	l_inst_item_panel.decorator=FlowLayout(l_inst_item_panel.bounds);

	self.inst_items=Array.fill(8, {
		|i|
		var l_item;
		l_item=StaticText.new(l_inst_item_panel,50@20).background_(self.blue).string_("inst %".format(i+1)).align_(\center);
		l_item.font = Font("Monaco",10);
		l_item.mouseDownAction={
			arg  view,x,y,modifiers,buttonNumber,clickCount,inst;
			if (( buttonNumber == 0 ),{
				MyNotificationCenter.notify(\gui,\inst_sel,i);
			});
			if ((buttonNumber == 1 ),{
				inst=self.multi.m_get(i);
				if ((inst!=nil),{
					inst.m_toggle_mute();
				});
			});
		};
	});

	l_inst_level_panel=CompositeView.new(self.win,Rect(30,30,900,90));
	l_inst_level_panel.decorator=FlowLayout(l_inst_level_panel.bounds);

	self.level_meters=Array.fill(8, {
		|i|
		var l_item;
		l_item=LevelIndicator.new(l_inst_level_panel,50@80);
		l_item.warning = -6.dbamp;
		l_item.critical = -3.dbamp;
		l_item.drawsPeak = true;
		l_item.style = \led;
		l_item.stepWidth = 1;
		l_item.background = Color.clear;
		l_item.numTicks = 11;
		l_item.meterColor = self.blue;
		l_item.warningColor = self.lightblue;
		l_item.criticalColor = Color.white;
		l_item;
	});

	//update_gui_bank_items.(inst);
	self.m_update_gui_inst_items();

	Log(\gui).debug("init_gui scenes");

	l_scene_item_panel=CompositeView.new(self.win,Rect(30,130,1400,25));
	l_scene_item_panel.decorator=FlowLayout(l_scene_item_panel.bounds);

	self.scene_items=Array.fill(16, {
		|i|
		var l_item;
		l_item=StaticText.new(l_scene_item_panel,50@20).background_(self.darkgreen).string_("scene %".format(i+1)).align_(\center);
		l_item.font = Font("Monaco",10);
		l_item.mouseDownAction={
			arg  view,x,y,modifiers,buttonNumber,clickCount;
			if ((buttonNumber == 0 ), {
				MyNotificationCenter.notify(\gui,\scene_sel,i);
			});
			if ((buttonNumber == 1 ), {
				MyNotificationCenter.notify(\gui,\scene_store,i);
			});
		};
	});


	// sequencer

	self.sequencer=CompositeView.new(self.win,Rect(1050,400,336,336));
	self.sequencer.decorator=FlowLayout(self.sequencer.bounds);

	self.seq_buttons=Array2D.new(self.seq_rows,self.seq_columns);
	self.seq_rows.do {
		arg  r;

		self.seq_columns.do {
			arg  c;
			var l_item,l_bg;
			l_item=StaticText.new(self.sequencer,16@16).background_(self.darkblue );
			l_item.mouseDownAction={
				arg  view,x,y,modifiers,buttonNumber,clickCount,inst;
				if (( buttonNumber == 0 ),{
					self.multi.m_active().m_toggle_seq(r,c);
				});
			};
			self.seq_buttons.put(r,c,l_item);
		};
	};

	self.seq_tempo_division=PopUpMenu(self.win,Rect(1050,380,60,20));
	self.seq_tempo_division.items = self.seq_tempo_divisions;
	self.seq_tempo_division.background = Color.black;
	self.seq_tempo_division.stringColor = Color.white;
	self.seq_tempo_division.action={
		arg  view;
		self.multi.m_set_seq_tempo_division(view.item);
	};

	l_bpm_label = StaticText.new(self.win,Rect(1070,0,30,20));
	l_bpm_label.background = Color.black;
	l_bpm_label.stringColor = Color.white;
	l_bpm_label.string = "BPM";

	l_bpm = NumberBox.new(self.win,Rect(1120,0,40,20));
	l_bpm.step_(1);
	l_bpm.value_(60.0);
	l_bpm.background = self.darkblue;
	l_bpm.normalColor = Color.white;
	l_bpm.action={
		arg  view;
		MyNotificationCenter.notify(\gui,\bpm_change,view.value);
	};

	self.seq_steps = NumberBox.new(self.win,Rect(1120,380,40,20));
	self.seq_steps.step_(1);
	self.seq_steps.value_(16);
	self.seq_steps.clipLo_(1.0);
	self.seq_steps.clipHi_(16.0);
	self.seq_steps.background = Color.black;
	self.seq_steps.normalColor = Color.white;
	self.seq_steps.action={
		arg  view;
		self.multi.m_set_seq_steps(view.value.asInteger);
	};

	self.seq_active=Button.new(self.win,Rect(1170,380,40,20));
	self.seq_active.font = Font("Monaco",10);
	self.seq_active.states_([[ "Off", Color.white, Color.black ],[ "On", Color.black, Color.white ]]);
	self.seq_active.action={
		self.multi.m_toggle_seq_active();
	};

	self.seq_mode=PopUpMenu(self.win,Rect(1220,380,80,20));
	self.seq_mode.items = [ "step", "random" ];
	self.seq_mode.background = Color.black;
	self.seq_mode.stringColor = Color.white;
	self.seq_mode.action={
		arg  view;
		self.multi.m_set_seq_mode(view.item.asSymbol);
	};

	self.seq_latch=Button.new(self.win,Rect(1320,380,50,20));
	self.seq_latch.font = Font("Monaco",10);
	self.seq_latch.states_([[ "Latch", Color.white, Color.black ],[ "Latch", Color.black, Color.white ]]);
	self.seq_latch.action={
		self.multi.m_toggle_seq_latch();
	};

	l_ramp_up_label = StaticText.new(self.win,Rect(1050,725,50,20));
	l_ramp_up_label.background = Color.black;
	l_ramp_up_label.stringColor = Color.white;
	l_ramp_up_label.string = "Ramp up";

	self.seq_ramp_up = NumberBox.new(self.win,Rect(1110,725,50,20));
	self.seq_ramp_up.step_(1);
	self.seq_ramp_up.value_(50);
	self.seq_ramp_up.clipLo_(1);
	self.seq_ramp_up.clipHi_(99);
	self.seq_ramp_up.background = self.darkgreen;
	self.seq_ramp_up.normalColor = Color.white;
	self.seq_ramp_up.action={
		arg  view;
		self.multi.m_set_seq_mute_ramp_up(view.value);
	};

	l_ramp_down_label = StaticText.new(self.win,Rect(1180,725,50,20));
	l_ramp_down_label.background = Color.black;
	l_ramp_down_label.stringColor = Color.white;
	l_ramp_down_label.string = "Ramp dn";

	self.seq_ramp_down = NumberBox.new(self.win,Rect(1240,725,50,20));
	self.seq_ramp_down.step_(1);
	self.seq_ramp_down.value_(50);
	self.seq_ramp_down.clipLo_(1);
	self.seq_ramp_down.clipHi_(99);
	self.seq_ramp_down.background = self.darkgreen;
	self.seq_ramp_down.normalColor = Color.white;
	self.seq_ramp_down.action={
		arg  view;
		self.multi.m_set_seq_mute_ramp_down(view.value);
	};

	// main functions

	l_play_from_disk_button=Button.new(self.win,Rect(30,760,70,20));
	l_play_from_disk_button.states_([[ "Play", self.orange, Color.black ], [ "Stop", Color.black, self.orange ]]);
	l_play_from_disk_button.font = Font("Monaco",10);
	l_play_from_disk_button.action={
		|view|
		if ((self.playing.not), {
			FileDialog.new({ |paths|
				MyNotificationCenter.notify(\gui,\toggle_play,paths[0]);
			},
			nil,
			0,
			0
			);
			self.playing=true;
		},{
			MyNotificationCenter.notify(\gui,\toggle_play,"");
			self.playing=false;
		});
	};

	l_randomize_button=Button.new(self.win,Rect(130,760,70,20));
	l_randomize_button.font = Font("Monaco",10);
	l_randomize_button.states_([[ "Random", Color.cyan, Color.black ]]);
	l_randomize_button.action={
		|view|
		self.multi.m_randomize_active();
	};


	l_save_patch_button=Button.new(self.win,Rect(230,760,70,20));
	l_save_patch_button.states_([[ "Save", Color.green, Color.black ]]);
	l_save_patch_button.font = Font("Monaco",10);
	l_save_patch_button.action={
		|view|
		FileDialog.new({ |paths|
			self.multi.m_save_patch(paths[0]);
		},
		nil,
		0,
		1,
		false,
		"C:\Users\nick\Documents\SC"
		);
	};



	l_load_patch_button=Button.new(self.win,Rect(330,760,70,20));
	l_load_patch_button.states_([[ "Load", Color.blue, Color.black]]);
	l_load_patch_button.font = Font("Monaco",10);
	l_load_patch_button.action={
		|view|
		FileDialog.new({ |paths|
			self.multi.m_load_patch(paths[0]);
		},
		nil,
		0,
		0,
		false,
		"C:\Users\nick\Documents\SC"
		);
	};

	l_load_file_button=Button.new(self.win,Rect(430,760,70,20));
	l_load_file_button.states_([[ "New Sample", Color.yellow, Color.black ]]);
	l_load_file_button.font = Font("Monaco",10);
	l_load_file_button.action={
		|view|
		FileDialog.new({ |paths|
			l_inst=self.multi.m_active();
			l_inst.m_replace_soundfile(paths[0]);
		},
		nil,
		0,
		0
		);
	};



	l_record_button=Button.new(self.win,Rect(530,760,70,20));
	l_record_button.states_([[ "Record", Color.white, Color.black ], [ "Stop", Color.black, Color.red ]]);
	l_record_button.font = Font("Monaco",10);
	l_record_button.action={
		|view|
		MyNotificationCenter.notify(\gui,\toggle_record);
	};

	l_reset_button=Button.new(self.win,Rect(630,760,70,20));
	l_reset_button.states_([[ "Reset", Color.magenta, Color.black ]]);
	l_reset_button.font = Font("Monaco",10);
	l_reset_button.action={
		|view|
		MyNotificationCenter.notify(\gui,\reset);
	};

	self.win.front;

	MyNotificationCenter.register(\inst,\cc_change,self.win, {
		arg  name,val,matched;
	
		self.m_update_param_gui("inst",self.params,name,val,matched);
	});

	MyNotificationCenter.register(\fx,\cc_change,self.win, {
		arg  name,val,matched;
		self.m_update_param_gui("fx",self.fxparams,name,val,matched);
	});

	MyNotificationCenter.register(\fx2,\cc_change,self.win, {
		arg  name,val,matched;
		self.m_update_param_gui("fx2",self.fx2params,name,val,matched);
	});

	MyNotificationCenter.register(\lfos,\cc_change,self.win, {
		arg  name,val,matched;
		self.m_update_param_gui("lfo",self.lfoparams,name,val,matched);
	});

	MyNotificationCenter.register( \multi, \changed_inst, self.win, {
		arg  id;
		self.m_changed_inst();

	});

	MyNotificationCenter.register( \multi, \save_scene, self.win, {
		arg  inst;
		self.m_update_gui_scene_items(inst);
	});

	MyNotificationCenter.register( \multi, \load_scene, self.win, {
		arg  inst;
		var active=self.multi.m_active();
		self.m_update_gui_scene_items(active);
	});

	MyNotificationCenter.register( \multi, \grain_window, self.win, {
		arg  inst;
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
m_changed_inst:{

	arg self;
	var active=self.multi.m_active();
	self.m_update_gui_inst_items();
	self.m_update_gui_grain_window(active);
	self.m_update_gui_scene_items(active);
	self.m_clear_mappings();
	self.seq_ramp_up.value_(active.seq_mute_ramp_up );
	self.seq_ramp_down.value_(active.seq_mute_ramp_down );
},
//---------------------------------------------------------------------------------------------------------------------------------------------
m_clear_mappings:{
	arg self;

	self.mappings.m_clear_all_matches();
},
//---------------------------------------------------------------------------------------------------------------------------------------------
// get the gui mode
m_get_mode: {
	arg self;
	self.mode;
},
//---------------------------------------------------------------------------------------------------------------------------------------------
//---------------------------------------------------------------------------------------------------------------------------------------------
// update the gui mode
m_set_mode: {
	arg self, mode;
	self.mode=mode;
	self.m_show_mixer();
},
//---------------------------------------------------------------------------------------------------------------------------------------------
// update the scene buttons ( active, in use, unused )
m_update_gui_scene_items: {

	arg self, inst;
	var snap;

	{
		Log(\gui).debug("update_gui_scene_items");
		self.scene_items.do {

			arg   x,i;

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

	arg self, inst_id,framepos;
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

	arg self, name, array,  param , val, matched ;
	{
		var item,text,bar;
		Log(\gui).debug("update_gui_%_param v % p % m % ".format(name,val,param,matched));

		item=array.at(param);

		if (( item == nil ), { "item is nil".postln; });

		if (( item != nil ), {

			# text, bar = item;
			try {
				if (( val != nil), {
					text.string_("%".format(val));
					bar.updateit(val.linlin(0,127,0.0,1.0));
				});

				if (( matched == true ),{
					text.background_(Color.green);
					bar.setcolor(Color.white);
				},
				{
					text.background_(self.darkgreen);
					bar.setcolor(self.blue);
				}); 
			} {};
			
		});

		Log(\gui).debug("update_gui_%_param done".format(name));
	}.defer;
},

//---------------------------------------------------------------------------------------------------------------------------------------------
// update the waveform display selection
m_update_gui_grain_window: {

	arg self, inst;

	var pos,size;

	{
		//Log(\gui).debug("m_update_gui_grain_window");
		pos=inst.soundFileView.numFrames * ( inst.sample_pos_fine + inst.sample_pos - ( inst.scan_width/2 ));
		size=inst.soundFileView.numFrames * inst.scan_width;

		if ( size < 5000,{ size =5000; });
		inst.soundFileView.setSelection(0,[ pos, size ]);
		//Log(\gui).debug("m_update_gui_grain_window done");
	}.defer;
},
//---------------------------------------------------------------------------------------------------------------------------------------------
// set state of inst buttons ( active, in use, unused, muted )
m_update_gui_inst_items: {

	arg self;
	{
		Log(\gui).debug("update_gui_inst_items");
		self.inst_items.do {

			arg item,id;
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

	arg self;
	Log(\gui).debug("show mixer %".format(self.mode));
	{
		self.mixerpanel.visible_(false);
		self.parampanel.visible_(false);
		self.fxpanel.visible_(false);
		self.fx2panel.visible_(false);
		self.lfopanel.visible_(false);

		switch (self.mode,
			0, {self.parampanel.visible_(true);},
			1, {self.mixerpanel.visible_(true);},
			2, {self.fxpanel.visible_(true);},
			3, {self.fx2panel.visible_(true);},
			4, {self.lfopanel.visible_(true);},
		);
	}.defer;
},
//---------------------------------------------------------------------------------------------------------------------------------------------
// update mixer panel sliders
m_update_mixer: {

	arg self;
	{
		Log(\gui).debug("m_update_mixer");

		self.mixer_levels.do {

			arg item,id;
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

			arg item,id;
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

			arg item,id;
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

			arg item,id;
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
		self.mixer_lpfs.do {

			arg item,id;
			var inst,text,bar;

			inst=self.multi.list.at(id);

			if (( inst != nil ),{
				# text,bar = item;
				text.string_("%".format(inst.lpfreq));
				bar.updateit(inst.lpfreq.linlin(0,127,0.0,1.0));
				bar.setcolor(self.blue);
				// if (( inst.aux2_matched == true ),{
				// 	bar.setcolor(self.lightblue);
				// });
			},{
				# text,bar = item;
				bar.setcolor(Color.gray(0.4));
			});
		};
		Log(\gui).debug("m_update_mixer done");
	}.defer;
},
//---------------------------------------------------------------------------------------------------------------------------------------------
m_update_gui_sequencer: {

	arg self;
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
		arg r;
		var scene_set,bg;
		scene_set = ( inst.scenes.at(r) != nil );

		self.seq_columns.do {
			arg c;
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
m_update_levels: {
	arg self, id,amp,peak;
	self.level_meters.at(id).value = amp;
	self.level_meters.at(id).peakLevel = peak;
},
// prototype object for horizontal slider
m_hbar_proto: {
	arg self;
	(

		view:0,
		val:0.5,
		color:self.blue,
		ccname:"",
		event:nil,
		addit: {

			arg self,parent,rect,ccname,color,event;
			var bar;
			self.ccname=ccname;
			self.event=event;
			// (1) create a UserView
			bar = UserView(parent,rect) ;
			bar.background_(Color.black);
			// (2) define a drawing function using Pen
			bar.drawFunc={
				// Draw the fill

				Pen.fillColor = self.color;
				Pen.addRect(Rect(1,1, (bar.bounds.width*self.val)-2,bar.bounds.height-2));
				Pen.fill;

				// Draw the frame
				Pen.strokeColor = self.blue;
				Pen.width=2;
				Pen.addRect(Rect(0,0, bar.bounds.width,bar.bounds.height));
				Pen.stroke;
			};
			bar.refresh;
			self.view=bar;
			self.view.mouseMoveAction={
				arg v,x,y;
				var ccval;
				if (( (x >= 0) && (x <= self.view.bounds.width) && (y >= 0) && (y <= self.view.bounds.height) ), {
					ccval=x.linlin(0,self.view.bounds.width,0,127).floor;
					MyNotificationCenter.notify(\gui,self.event,Array.with(self.ccname,ccval));
					Log(\gui).debug("bar move % % %".format(self.ccname,ccval,self.event));
				});
			};
		},
		updateit: {
			arg  self,v;
			{
				self.val=v;
				self.view.refresh;
			}.defer;
		},
		setcolor: {
			arg  self,v;
			{
				self.color=v;
				self.view.refresh;
			}.defer;
		}
	)
},
// prototype for dropdown menu 
m_menu_proto: {
	arg self;
	(

		view:0,
		ccname:"",
		event:nil,
		addit: {

			arg self,parent,rect,ccname,items,event;

			self.ccname=ccname;
			self.event=event;
			self.view=PopUpMenu(parent,rect);
			self.view.items = items;
			self.view.value = 0;
			self.view.background = Color.black;
			self.view.stringColor = Color.white;
			self.view.action={
				arg  view;
				MyNotificationCenter.notify(\gui,self.event,Array.with(self.ccname,view.item));
			};
		},
		updateit: {
			arg  self,v;
			{
				self.view.item=v;
			}.defer;
		},
	)
}
);


