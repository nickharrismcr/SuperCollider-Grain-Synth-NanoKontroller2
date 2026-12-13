{
    |gui,fx2_mappings|

    var l_cont_list,l_counter,l_panel;

    Log(\gui).debug("init_gui fx2");
	gui.fx2panel=CompositeView.new(gui.win,Rect(30,400,1000,550));
	gui.fx2panel.decorator=FlowLayout(gui.fx2panel.bounds);

	l_cont_list = Array.new;
	fx2_mappings.m_get_all().collect({
		|item,key|  l_cont_list=l_cont_list.add([ item[\order],item ]);
	});

	l_counter=0;
	l_cont_list.sort( { |a,b| a[0] < b[0] }).do ({

		|   x | 
		var l_controller,l_name,l_text,l_bar,l_help;

		# z,l_controller = x;
		l_name=l_controller[\name];
		l_help=l_controller[\help] ? "";

		if ((l_counter == 0 ), {
			l_panel=CompositeView.new(gui.fx2panel,Rect(0,0,120,150)).background_(gui.darkred);
			l_panel.decorator=FlowLayout(l_panel.bounds);
		});

		l_text=StaticText.new(l_panel,110@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
		l_text.font = Font("Monaco",10);
		l_text.string_(l_name);
		l_text.toolTip_(l_help);
		if ((l_name == nil ), { l_text.visible_(false); });

		l_text=StaticText.new(l_panel,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
		l_text.string_("%".format(l_controller[\init]));
		l_text.toolTip_(l_help ++ "\nClick: step down\nRight click: step up");
		l_text.font = Font("Monaco",10);
		// step from the value shown, which follows every change, and send it as the bar does
		l_text.mouseDownAction={
			|   view,x,y,modifiers,buttonNumber,clickCount |
			var val=view.string.asFloat;
			val=if ( buttonNumber == 1 ) { val.floor+1 } { val.ceil-1 };
			MyNotificationCenter.notify(\gui,\fx2_change,Array.with(l_name,val.clip(0,127).asInteger));
		};
		if ((l_name == nil ), { l_text.visible_(false); });

		if (( l_name != nil ), {
			l_bar=gui.m_hbar_proto().copy;
			l_bar.addit(l_panel,Rect(0,0,88,20),l_name,gui.blue,\fx2_change);
			l_bar.view.toolTip_(l_help);
			l_bar.updateit(0.1);
		});
		gui.fx2params.put(l_name,[ l_text,l_bar ]);
		l_counter = l_counter + 1;
		if ((l_counter == 3 ), { l_counter = 0; } );

	});
	gui.fx2panel.visible_(false);
	 
};
