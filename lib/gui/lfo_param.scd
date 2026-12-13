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

		if ((l_counter == 0 ), {
			l_panel=CompositeView.new(gui.lfopanel,Rect(0,0,120,260)).background_(gui.darkorange);
			l_panel.decorator=FlowLayout(l_panel.bounds);
		});
		if (( l_name != nil && l_name != "" ), {

			l_help=case
			{ l_name.contains("par") } { "The parameter this LFO changes.\nChoose the blank entry for none" }
			{ l_name.contains("wave") } { "Shape of the LFO.\nrand = smooth swings to random peaks, snh = stepped random.\nBoth change twice per cycle" }
			{ l_name.contains("rate") } { "Speed of the LFO, from one cycle every 100 seconds up to 10 cycles a second.\nEach step up speeds it up by the same proportion.\nNot used while the LFO is synced" }
			{ l_name.contains("sync") } { "Lock the LFO to the BPM: one cycle lasts this long, in bars of 4 beats.\nt = triplet, a dot means dotted. Cycles start in step with the sequencers.\noff = use the rate" }
			{ l_name.contains("lev") } { "How far the LFO moves the parameter.\n0 = no effect, 127 = about half its range either way" };

			l_text=StaticText.new(l_panel,110@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
			l_text.font = Font("Monaco",10);
			l_text.string_(l_name);
			l_text.toolTip_(l_help);
			if ((l_name == nil ), { l_text.visible_(false); });

			l_text=StaticText.new(l_panel,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
			l_text.string_("%".format(l_controller[\init]));
			l_text.toolTip_(l_help);
			l_text.font = Font("Monaco",10);
			if ((l_name == nil ), { l_text.visible_(false); });

			if (l_type == "menu" ) {
				case 
				{ l_name.contains("par")} {
					// not .flatten: that would split the " " string into a Char
					// instrument parameters an lfo can move ( those with a mod spec ), then the mixer settings ( "mix ..." )
					l_items=([ " " ] ++ gui.mappings.m_get_all_params().keys.asArray.select { |p|
						gui.mappings.m_get(gui.mappings.m_get_param(p))[\mod] != nil
					}.sort ++ gui.multi.proto.mix_lfo_params);
				} 
				{ l_name.contains("wave") } {
					l_items=[ "sine","ramp up","ramp down","rand","snh"];
				}
				{ l_name.contains("sync") } {
					l_items=gui.multi.proto.lfo_sync_lengths.collect { |l| l[0] };
				};
				l_menu=gui.m_menu_proto().copy;
				l_menu.addit(l_panel,Rect(0,0,88,20),l_name,l_items,\lfo_change);
				l_menu.view.toolTip_(l_help);
				gui.lfoparams.put(l_name,[ l_text,l_menu ]);
			} {
				l_bar=gui.m_hbar_proto().copy;
				l_bar.addit(l_panel,Rect(0,0,88,20),l_name,gui.blue,\lfo_change);
				l_bar.view.toolTip_(l_help);
				l_bar.updateit(0.1);
				gui.lfoparams.put(l_name,[ l_text,l_bar ]);
				// under the level bar, the lfo's output now
				if ( l_name.contains("lev") ) {
					var l_strip=gui.m_strip_proto().copy;
					l_strip.addit(l_panel,110@4,gui.orange);
					l_strip.view.toolTip_("This LFO's output now, scaled by its level.\nMiddle = zero, ends = full level either way");
					gui.lfo_strips[l_name.copyRange(3,3).asInteger-1]=l_strip;
				};
			};
		});
		
		l_counter = l_counter + 1;
		// six mappings to each lfo: a blank, then par, wave, rate, sync and lev
		if ((l_counter == 6 ), { l_counter = 0; } );

	});
	gui.lfopanel.visible_(false);
};