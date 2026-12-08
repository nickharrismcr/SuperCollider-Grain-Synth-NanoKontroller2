{
    |gui|

    var l_counter,l_panel;

    Log(\gui).debug("init_gui mixer");
    
	gui.mixerpanel=CompositeView.new(gui.win,Rect(30,400,1000,550));
	gui.mixerpanel.decorator=FlowLayout(gui.mixerpanel.bounds);
	gui.mixerpanel.visible_(false);

	l_counter=0;
	8.do {
		|   i | 
		var l_controller,l_name,l_text,l_item;

		l_panel=CompositeView.new(gui.mixerpanel,Rect(0,0,120,300)).background_(gui.darkblue);
		l_panel.decorator=FlowLayout(l_panel.bounds);

		l_item=StaticText.new(l_panel,110@20 ).background_(Color.green).stringColor_(Color.black).align_(\center);
		l_item.font = Font("Monaco",10);
		l_item.string_("Level %".format(i+1));
		l_item.toolTip_("Volume of instrument %\nClick: mute\nCtrl + click: solo".format(i+1));
		l_item.mouseDownAction={
			| view,x,y,modifiers,buttonNumber,clickCount | 
			var inst=gui.multi.m_get(i);
			if ((inst!=nil),{
				if ( Library.at(\control)== 1) {
					gui.multi.m_toggle_solo(i);
				} {
					inst.m_toggle_mute();
				};
			});
		};
		l_text=StaticText.new(l_panel,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
		l_text.string_("64");
		l_text.font = Font("Monaco",10);
		l_item=gui.m_hbar_proto().copy;
		l_item.addit(l_panel,Rect(0,0,88,20),"%".format(i),gui.blue,\level_change);
		l_item.view.toolTip_("Volume of instrument %".format(i+1));
		l_text.toolTip_("Volume of instrument %".format(i+1));
		l_item.updateit(1.0);
		gui.mixer_levels = gui.mixer_levels.add([l_text,l_item]);

				
		l_item=StaticText.new(l_panel,110@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
		l_item.font = Font("Monaco",10);
		l_item.string_("LPF %".format(i+1));
		l_item.toolTip_("Low pass filter on instrument %.\nTurn down to remove high frequencies".format(i+1));
		l_text=StaticText.new(l_panel,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
		l_text.string_("0");
		l_item=gui.m_hbar_proto().copy;
		l_item.addit(l_panel,Rect(0,0,88,20),"%".format(i),gui.blue,\lpf_change);
		l_item.view.toolTip_("Low pass filter on instrument %.\nTurn down to remove high frequencies".format(i+1));
		l_text.toolTip_("Low pass filter on instrument %.\nTurn down to remove high frequencies".format(i+1));
		l_item.updateit(1.0);
		gui.mixer_lpfs = gui.mixer_lpfs.add([l_text,l_item]);

		l_item=StaticText.new(l_panel,110@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
		l_item.font = Font("Monaco",10);
		l_item.string_("Pan %".format(i+1));
		l_item.toolTip_("Stereo position of instrument %.\n0 = left, 127 = right".format(i+1));
		l_text=StaticText.new(l_panel,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
		l_text.string_("64");
		l_item=gui.m_hbar_proto().copy;
		l_item.addit(l_panel,Rect(0,0,88,20),"%".format(i),gui.blue,\pan_change);
		l_item.view.toolTip_("Stereo position of instrument %.\n0 = left, 127 = right".format(i+1));
		l_text.toolTip_("Stereo position of instrument %.\n0 = left, 127 = right".format(i+1));
		l_item.updateit(0.5);
		gui.mixer_pans = gui.mixer_pans.add([l_text,l_item]);


		l_item=StaticText.new(l_panel,110@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
		l_item.font = Font("Monaco",10);
		l_item.string_("Rev send %".format(i+1));
		l_item.toolTip_("Amount of instrument % sent to the reverb (Reverb tab)".format(i+1));
		l_text=StaticText.new(l_panel,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
		l_text.string_("0");
		l_item=gui.m_hbar_proto().copy;
		l_item.addit(l_panel,Rect(0,0,88,20),"%".format(i),gui.blue,\aux_change);
		l_item.view.toolTip_("Amount of instrument % sent to the reverb (Reverb tab)".format(i+1));
		l_text.toolTip_("Amount of instrument % sent to the reverb (Reverb tab)".format(i+1));
		l_item.updateit(0.0);
		gui.mixer_auxs = gui.mixer_auxs.add([l_text,l_item]);

		l_item=StaticText.new(l_panel,110@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
		l_item.font = Font("Monaco",10);
		l_item.string_("Echo send %".format(i+1));
		l_item.toolTip_("Amount of instrument % sent to the echo (Echo tab)".format(i+1));
		l_text=StaticText.new(l_panel,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
		l_text.string_("0");
		l_item=gui.m_hbar_proto().copy;
		l_item.addit(l_panel,Rect(0,0,88,20),"%".format(i),gui.blue,\aux2_change);
		l_item.view.toolTip_("Amount of instrument % sent to the echo (Echo tab)".format(i+1));
		l_text.toolTip_("Amount of instrument % sent to the echo (Echo tab)".format(i+1));
		l_item.updateit(0.0);
		gui.mixer_aux2s = gui.mixer_aux2s.add([l_text,l_item]);

		l_item=StaticText.new(l_panel,110@20 ).background_(Color.gray(0.1)).stringColor_(Color.white).align_(\center);
		l_item.font = Font("Monaco",10);
		l_item.string_("VST send %".format(i+1));
		l_item.toolTip_("Amount of instrument % sent to the VST effect (VST FX tab)".format(i+1));
		l_text=StaticText.new(l_panel,20@20 ).background_(Color.gray(0.5)).stringColor_(Color.black).align_(\center);
		l_text.string_("0");
		l_item=gui.m_hbar_proto().copy;
		l_item.addit(l_panel,Rect(0,0,88,20),"%".format(i),gui.blue,\aux3_change);
		l_item.view.toolTip_("Amount of instrument % sent to the VST effect (VST FX tab)".format(i+1));
		l_text.toolTip_("Amount of instrument % sent to the VST effect (VST FX tab)".format(i+1));
		l_item.updateit(0.0);
		gui.mixer_aux3s = gui.mixer_aux3s.add([l_text,l_item]);

	};
};
