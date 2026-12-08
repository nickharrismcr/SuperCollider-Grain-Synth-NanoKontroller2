{
    |gui|

    var l_panel,l_counter, l_cont_list;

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
		});
		gui.params.put(l_name,[ l_text,l_bar ]);

		l_counter = l_counter + 1;
		if ((l_counter == 3 ), { l_counter = 0; } );
	});
};