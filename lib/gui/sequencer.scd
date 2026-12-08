{
    |gui|
    
    var l_ramp_up_label,l_ramp_down_label;

    gui.sequencer=CompositeView.new(gui.win,Rect(1050,400,336,336));
	gui.sequencer.decorator=FlowLayout(gui.sequencer.bounds);

	gui.seq_buttons=Array2D.new(gui.seq_rows,gui.seq_columns);
	gui.seq_rows.do {
		|   r | 

		gui.seq_columns.do {
			|   c | 
			var l_item,l_bg;
			l_item=StaticText.new(gui.sequencer,16@16).background_(gui.darkblue );
			l_item.toolTip_("Step %, scene %\nClick: play this scene on this step\nThe scene must be stored first".format(c+1,r+1));
			l_item.mouseDownAction={
				|   view,x,y,modifiers,buttonNumber,clickCount,inst | 
				if (( buttonNumber == 0 ),{
					gui.multi.m_active().m_toggle_seq(r,c);
				});
			};
			gui.seq_buttons.put(r,c,l_item);
		};
	};

	gui.seq_tempo_division=PopUpMenu(gui.win,Rect(1050,380,60,20));
	gui.seq_tempo_division.items = gui.seq_tempo_divisions;
	gui.seq_tempo_division.background = gui.grey;
	gui.seq_tempo_division.toolTip_("Length of each step");
	gui.seq_tempo_division.stringColor = Color.white;
	gui.seq_tempo_division.action={
		|   view | 
		gui.multi.m_set_seq_tempo_division(view.item);
	};


	
    
    gui.seq_steps = NumberBox.new(gui.win,Rect(1120,380,40,20));
	gui.seq_steps.step_(1);
	gui.seq_steps.value_(16);
	gui.seq_steps.clipLo_(1.0);
	gui.seq_steps.clipHi_(16.0);
	gui.seq_steps.background = gui.grey;
	gui.seq_steps.toolTip_("Number of steps, 1 to 16");
	gui.seq_steps.normalColor = Color.white;
	gui.seq_steps.action={
		|   view | 
		gui.multi.m_set_seq_steps(view.value.asInteger);
	};

	gui.seq_active=Button.new(gui.win,Rect(1170,380,40,20));
	gui.seq_active.font = Font("Monaco",10);
	gui.seq_active.toolTip_("Turn this instrument's step sequencer on or off");
	gui.seq_active.states_([[ "Off", Color.white, gui.grey ],[ "On", gui.grey, Color.white ]]);
	gui.seq_active.action={
		gui.multi.m_toggle_seq_active();
	};

	gui.seq_mode=PopUpMenu(gui.win,Rect(1220,380,80,20));
	gui.seq_mode.items = [ "step", "random" ];
	gui.seq_mode.background = gui.grey;
	gui.seq_mode.toolTip_("step: play the steps in order\nrandom: play them in random order");
	gui.seq_mode.stringColor = Color.white;
	gui.seq_mode.action={
		|   view | 
		gui.multi.m_set_seq_mode(view.item.asSymbol);
	};

	gui.seq_latch=Button.new(gui.win,Rect(1320,380,50,20));
	gui.seq_latch.font = Font("Monaco",10);
	gui.seq_latch.toolTip_("On: the sound carries on through empty steps\nOff: empty steps are silent");
	gui.seq_latch.states_([[ "Latch", Color.white, gui.grey ],[ "Latch", gui.grey, Color.white ]]);
	gui.seq_latch.action={
		gui.multi.m_toggle_seq_latch();
	};

	l_ramp_up_label = StaticText.new(gui.win,Rect(1050,725,50,20));
	l_ramp_up_label.background = gui.grey;
	l_ramp_up_label.toolTip_("Fade in time when the sequencer unmutes the sound.\nOnly used when Latch is off");
	l_ramp_up_label.stringColor = Color.white;
	l_ramp_up_label.string = "Ramp up";

	gui.seq_ramp_up = NumberBox.new(gui.win,Rect(1110,725,50,20));
	gui.seq_ramp_up.step_(1);
	gui.seq_ramp_up.value_(50);
	gui.seq_ramp_up.clipLo_(1);
	gui.seq_ramp_up.clipHi_(99);
	gui.seq_ramp_up.background = gui.darkgreen;
	gui.seq_ramp_up.toolTip_("Fade in time when the sequencer unmutes the sound.\nOnly used when Latch is off");
	gui.seq_ramp_up.normalColor = Color.white;
	gui.seq_ramp_up.action={
		|   view | 
		gui.multi.m_set_seq_mute_ramp_up(view.value);
	};

	l_ramp_down_label = StaticText.new(gui.win,Rect(1180,725,50,20));
	l_ramp_down_label.background = gui.grey;
	l_ramp_down_label.toolTip_("Fade out time when the sequencer mutes the sound.\nOnly used when Latch is off");
	l_ramp_down_label.stringColor = Color.white;
	l_ramp_down_label.string = "Ramp dn";

	gui.seq_ramp_down = NumberBox.new(gui.win,Rect(1240,725,50,20));
	gui.seq_ramp_down.step_(1);
	gui.seq_ramp_down.value_(50);
	gui.seq_ramp_down.clipLo_(1);
	gui.seq_ramp_down.clipHi_(99);
	gui.seq_ramp_down.background = gui.darkgreen;
	gui.seq_ramp_down.toolTip_("Fade out time when the sequencer mutes the sound.\nOnly used when Latch is off");
	gui.seq_ramp_down.normalColor = Color.white;
	gui.seq_ramp_down.action={
		|   view | 
		gui.multi.m_set_seq_mute_ramp_down(view.value);
	};
};