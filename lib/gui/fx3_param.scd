{
    |gui|

    var l_panel;
	var l_vst_browser_button, l_vst_gui_button;

    Log(\gui).debug("init_gui fx3");
	gui.fx3panel=CompositeView.new(gui.win,Rect(30,400,1000,550));
	gui.fx3panel.decorator=FlowLayout(gui.fx3panel.bounds);

	l_panel=CompositeView.new(gui.fx3panel,Rect(0,0,120,150)).background_(gui.darkyellow);
	l_panel.decorator=FlowLayout(l_panel.bounds);

	l_vst_browser_button=Button.new(l_panel,Rect(10,10,70,20));
	l_vst_browser_button.font = Font("Monaco",10);
	l_vst_browser_button.toolTip_("Choose a VST plugin to use as the effect");
	l_vst_browser_button.states_([[ "Browse", Color.white, Color.black ]]);
	l_vst_browser_button.action={
		|view|
		MyNotificationCenter.notify(\gui,\vst_browse);
	};

	l_vst_gui_button=Button.new(l_panel,Rect(10,10,70,20));
	l_vst_gui_button.font = Font("Monaco",10);
	l_vst_gui_button.toolTip_("Open the VST plugin's own window");
	l_vst_gui_button.states_([[ "GUI", Color.white, Color.black ]]);
	l_vst_gui_button.action={
		|view|
		MyNotificationCenter.notify(\gui,\vst_gui);
	};

	gui.fx3panel.visible_(false);
	 
};