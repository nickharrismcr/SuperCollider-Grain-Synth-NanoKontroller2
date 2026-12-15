{
    |gui,lfo_mappings|

    var l_counter,l_cont_list,l_panel;

    Log(\gui).debug("init_gui lfos");

	gui.lfopanel=CompositeView.new(gui.win,Rect(30,400,1000,550));
	gui.lfopanel.decorator=FlowLayout(gui.lfopanel.bounds);

	l_cont_list = Array.new;
	lfo_mappings.m_get_all().collect({
		|item,key|  l_cont_list=l_cont_list.add([ item[\order],item ]);
	});

	l_counter=0;
	l_cont_list.sort( { |a,b| a[0] < b[0] }).do ({

		|   x | 
		var l_controller,l_name,l_text,l_menu,l_bar,l_items,l_type,l_help;

		# z,l_controller = x;
		l_name=l_controller[\name];
		l_type=l_controller[\type]; //can be nil

		// a panel for each lfo, a row for each setting: its name, its value and its control
		if ((l_counter == 0 ), {
			l_panel=CompositeView.new(gui.lfopanel,Rect(0,0,156,284)).background_(gui.darkorange);
			l_panel.decorator=FlowLayout(l_panel.bounds);
			l_text=StaticText.new(l_panel,148@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
			l_text.font = Font("Monaco",10);
			l_text.string_("LFO %".format((l_controller[\group]) ? ""));
		});
		if (( l_name != nil && l_name != "" ), {
			var l_setting=l_name.copyRange(4,l_name.size-1);

			l_help=switch ( l_setting,
				"par", { "The parameter this LFO changes.\nThe mix entries move the instrument's mixer settings,\nand lfo1 rate to lfo6 level move another LFO ( or this one ).\nChoose the blank entry for none" },
				"wave", { "Shape of the LFO.\ntri and square take their shape from the width.\nrand = smooth swings to random peaks, snh = stepped random.\nBoth change twice per cycle" },
				"width", { "For tri, where in the cycle it peaks: 0 = a falling ramp, 64 = a triangle, 127 = a rising ramp.\nFor square, how much of the cycle it stays high" },
				"slew", { "Slew limiting: how fast the LFO's output can move.\n0 = no limit. Higher turns jumps ( square, snh, ramps ) into slopes,\nup to 5 seconds for a full swing at 127. Also shrinks fast LFOs" },
				"pol", { "Polarity. bi = swings both ways about the parameter's value,\nup = only above it, down = only below it" },
				"rate", { "Speed of the LFO, from one cycle every 100 seconds up to 10 cycles a second.\nEach step up speeds it up by the same proportion.\nNot used while the LFO is synced" },
				"sync", { "Lock the LFO to the BPM: one cycle lasts this long, in bars of 4 beats.\nt = triplet, a dot means dotted. Cycles start in step with the sequencers.\noff = use the rate" },
				"phase", { "Where in its cycle the LFO starts, in 128ths: 32 = a quarter, 64 = half way.\nGives LFOs on the same sync or retrigger different starting points" },
				"retrig", { "Restart the LFO on each sequencer step that has a scene.\nstep = restart and keep cycling.\n1 shot = run one cycle and hold its end, like an envelope:\ntry ramp down with polarity up" },
				"lev", { "How far the LFO moves the parameter.\n0 = no effect, 127 = about half its range either way" }
			);

			l_text=StaticText.new(l_panel,36@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
			l_text.font = Font("Monaco",10);
			l_text.string_(switch ( l_setting, "par", { "param" }, "lev", { "level" }, { l_setting }));
			l_text.toolTip_(l_help);

			l_text=StaticText.new(l_panel,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
			l_text.string_("%".format(l_controller[\init]));
			l_text.toolTip_(l_help);
			l_text.font = Font("Monaco",10);
			// the numbers of the bars ( width, slew, rate, phase and level ) step: from the value shown, sent as the bar does
			if ( l_type != "menu" ) {
				l_text.toolTip_(l_help ++ "\nClick: step down\nRight click: step up");
				l_text.mouseDownAction={
					|   view,x,y,modifiers,buttonNumber,clickCount |
					var val=view.string.asFloat;
					val=if ( buttonNumber == 1 ) { val.floor+1 } { val.ceil-1 };
					MyNotificationCenter.notify(\gui,\lfo_change,Array.with(l_name,val.clip(0,127).asInteger));
				};
			};

			if (l_type == "menu" ) {
				case 
				{ l_name.contains("par")} {
					// not .flatten: that would split the " " string into a Char
					// instrument parameters an lfo can move ( those with a mod spec ), then the mixer settings ( "mix ..." )
					// and last, the lfos' rates and levels
					l_items=([ " " ] ++ gui.mappings.m_get_all_params().keys.asArray.select { |p|
						gui.mappings.m_get(gui.mappings.m_get_param(p))[\mod] != nil
					}.sort ++ gui.multi.proto.mix_lfo_params ++ (1..6).collect { |i| [ "lfo% rate".format(i), "lfo% level".format(i) ] }.flatten(1));
				} 
				{ l_setting == "wave" } { l_items=gui.multi.proto.lfo_waves; }
				{ l_setting == "pol" } { l_items=gui.multi.proto.lfo_polarities; }
				{ l_setting == "retrig" } { l_items=gui.multi.proto.lfo_retrigs; }
				{ l_setting == "sync" } {
					l_items=gui.multi.proto.lfo_sync_lengths.collect { |l| l[0] };
				};
				l_menu=gui.m_menu_proto().copy;
				l_menu.addit(l_panel,Rect(0,0,84,20),l_name,l_items,\lfo_change);
				l_menu.view.toolTip_(l_help);
				gui.lfoparams.put(l_name,[ l_text,l_menu ]);
			} {
				l_bar=gui.m_hbar_proto().copy;
				l_bar.addit(l_panel,Rect(0,0,84,20),l_name,gui.blue,\lfo_change);
				l_bar.view.toolTip_(l_help);
				l_bar.updateit(0.1);
				gui.lfoparams.put(l_name,[ l_text,l_bar ]);
				// under the level bar, the lfo's output now
				if ( l_name.contains("lev") ) {
					var l_strip=gui.m_strip_proto().copy;
					l_strip.addit(l_panel,148@4,gui.orange);
					l_strip.view.toolTip_("This LFO's output now, scaled by its level.\nMiddle = zero, ends = full level either way");
					gui.lfo_strips[l_name.copyRange(3,3).asInteger-1]=l_strip;
				};
			};
		});
		
		l_counter = l_counter + 1;
		// eleven mappings to each lfo: a blank ( the panel's heading ), then par, wave, width, slew, pol, rate, sync, phase, retrig and lev
		if ((l_counter == 11 ), { l_counter = 0; } );

	});
	gui.lfopanel.visible_(false);
};