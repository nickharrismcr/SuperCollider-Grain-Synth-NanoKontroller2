{
    |gui|

    var l_panel,l_counter, l_cont_list;
    // the instrument lfo's level control, in the order the grain synth sends their values
    var l_lfo_levels=[ "posn lfo level" ], l_strip_index, l_last_title, l_last_bar;

    // controllers are in a dictionary, which is unordered.
	// we need to sort them by the controllers \order property before adding to the guinst.
	Log(\gui).debug("init_gui controllers");

	gui.parampanel=CompositeView.new(gui.win,Rect(30,400,1000,550));
	gui.parampanel.decorator=FlowLayout(gui.parampanel.bounds);
	
	l_cont_list = Array.new;
	gui.mappings.m_get_all().collect({
		|item,key|  l_cont_list=l_cont_list.add([ item[\order],item ]);
	});

	l_counter=0;
	l_cont_list.sort( { |a,b| a[0] < b[0] }).do ({

		|   x | 
		var l_controller,l_name,l_text,l_bar,l_ccname,l_help;

		l_controller=x[1];
		l_name=l_controller[\name];
		l_help=l_controller[\help] ? "";
		l_ccname=gui.mappings.m_get_param(l_name);

		if ((l_counter == 0 ), {
			l_panel=CompositeView.new(gui.parampanel,Rect(0,0,120,150)).background_(gui.greyblue);
			l_panel.decorator=FlowLayout(l_panel.bounds);
		});

		l_text=StaticText.new(l_panel,110@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
		l_text.font = Font("Monaco",10);
		l_text.string_(l_name);
		l_text.toolTip_(l_help);
		if ((l_name == nil ), { l_text.visible_(false); });
		l_last_title=l_text;
		if ( l_lfo_levels.indexOfEqual(l_name) != nil ) { l_strip_index=l_lfo_levels.indexOfEqual(l_name) };

		// a menu parameter's choices are spread evenly over 0-127. it has no number box or bar
		if ( l_controller[\menu] == true ) {
			// the mapping's own choices, or for scan sync its periods
			var l_items=l_controller[\items] ?? { gui.multi.proto.sync_periods.collect(_[0]) }, l_menu;
			l_menu=(
				view:PopUpMenu(l_panel,110@20),
				updateit:{ |self,v| { self.view.value=(v*(l_items.size-1)/127).round.clip(0,l_items.size-1) }.defer },
				setcolor:{}
			);
			l_menu.view.items=l_items;
			l_menu.view.background=Color.black;
			l_menu.view.stringColor=Color.white;
			l_menu.view.font=Font("Monaco",10);
			l_menu.view.toolTip_(l_help);
			l_menu.view.action={
				|view|
				MyNotificationCenter.notify(\gui,\control_change,Array.with(l_ccname,(view.value*127/(l_items.size-1)).round.asInteger));
			};
			gui.params.put(l_name,[ nil,l_menu ]);
		} {

		l_text=StaticText.new(l_panel,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
		l_text.string_("%".format(l_controller[\init]));
		l_text.toolTip_(l_help ++ "\nClick: step down\nRight click: step up");
		l_text.font = Font("Monaco",10);
		l_text.mouseDownAction={
		|   view,x,y,modifiers,buttonNumber,clickCount | 
			MyNotificationCenter.notify(\gui,\control_step,Array.with(l_ccname,buttonNumber));
		};
		if ((l_name == nil ), { l_text.visible_(false); });

		if (( l_name != nil ), {
			Log(\gui).debug("Add %".format(l_name));
			l_bar=gui.m_hbar_proto().copy;
			l_bar.addit(l_panel,Rect(0,0,88,20),l_ccname,gui.blue,\control_change);
			l_bar.view.toolTip_(l_help);
			l_bar.updateit(0.5);
			l_last_bar=l_bar;
		});
		gui.params.put(l_name,[ l_text,l_bar ]);
		};

		// at the end of an lfo's box, its level strip goes in the gap along the bottom
		if ( (l_counter == 2) && (l_strip_index != nil) ) {
			var l_strip=gui.m_strip_proto().copy;
			l_strip.addit(l_panel,110@4,gui.blue);
			l_strip.view.bounds=Rect(l_last_title.bounds.left,l_last_bar.view.bounds.bottom+1,110,4);
			l_strip.view.toolTip_("This LFO's output now, scaled by its level.\nMiddle = zero, ends = full level either way");
			gui.inst_lfo_strips[l_strip_index]=l_strip;
			l_strip_index=nil;
		};

		l_counter = l_counter + 1;
		if ((l_counter == 3 ), { l_counter = 0; } );
	});
};