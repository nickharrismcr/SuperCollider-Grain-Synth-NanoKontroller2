{
    |gui|
    
    gui.paramsel=StaticText.new(gui.win,Rect(33,380,120,20)).background_(gui.greyblue).stringColor_(Color.black).align_(\center);
	gui.paramsel.string_("Instrument");
	gui.paramsel.font = Font("Monaco",10);
	gui.paramsel.mouseDownAction={
		|   view,x,y,modifiers,buttonNumber,clickCount | 
		MyNotificationCenter.notify(\gui,\gui_sel,0);
	};

	gui.mixersel=StaticText.new(gui.win,Rect(158,380,120,20)).background_(gui.darkblue).stringColor_(Color.black).align_(\center);
	gui.mixersel.string_("Mixer");
	gui.mixersel.font = Font("Monaco",10);
	gui.mixersel.mouseDownAction={
		|   view,x,y,modifiers,buttonNumber,clickCount | 
		MyNotificationCenter.notify(\gui,\gui_sel,1);
	};

	gui.fxsel=StaticText.new(gui.win,Rect(282,380,120,20)).background_(gui.darkgreen).stringColor_(Color.black).align_(\center);
	gui.fxsel.string_("Reverb");
	gui.fxsel.font = Font("Monaco",10);
	gui.fxsel.mouseDownAction={
		|   view,x,y,modifiers,buttonNumber,clickCount | 
		MyNotificationCenter.notify(\gui,\gui_sel,2);
	};

	gui.fx2sel=StaticText.new(gui.win,Rect(407,380,120,20)).background_(gui.darkred).stringColor_(Color.black).align_(\center);
	gui.fx2sel.string_("Echo");
	gui.fx2sel.font = Font("Monaco",10);
	gui.fx2sel.mouseDownAction={
		|   view,x,y,modifiers,buttonNumber,clickCount | 
		MyNotificationCenter.notify(\gui,\gui_sel,3);
	};

	gui.lfosel=StaticText.new(gui.win,Rect(532,380,120,20)).background_(gui.darkorange).stringColor_(Color.black).align_(\center);
	gui.lfosel.string_("LFOs");
	gui.lfosel.font = Font("Monaco",10);
	gui.lfosel.mouseDownAction={
		|   view,x,y,modifiers,buttonNumber,clickCount | 
		MyNotificationCenter.notify(\gui,\gui_sel,4);
	};

	gui.fx3sel=StaticText.new(gui.win,Rect(655,380,120,20)).background_(gui.darkyellow).stringColor_(Color.black).align_(\center);
	gui.fx3sel.string_("VST FX");
	gui.fx3sel.font = Font("Monaco",10);
	gui.fx3sel.mouseDownAction={
		|   view,x,y,modifiers,buttonNumber,clickCount | 
		MyNotificationCenter.notify(\gui,\gui_sel,5);
	};

	gui.codesel=StaticText.new(gui.win,Rect(778,380,120,20)).background_(Color.blue).stringColor_(Color.black).align_(\center);
	gui.codesel.string_("Code");
	gui.codesel.font = Font("Monaco",10);
	gui.codesel.mouseDownAction={
		|   view,x,y,modifiers,buttonNumber,clickCount | 
		MyNotificationCenter.notify(\gui,\gui_sel,6);
	};

};
