{
    |gui|

    var l_inst_item_panel;

    Log(\gui).debug("init_gui insts");
	l_inst_item_panel=CompositeView.new(gui.win,Rect(30,0,900,25));
	l_inst_item_panel.decorator=FlowLayout(l_inst_item_panel.bounds);

	gui.inst_items=Array.fill(8, {
		|i|
		var l_item;
		l_item=StaticText.new(l_inst_item_panel,50@20).background_(gui.blue).string_("inst %".format(i+1)).align_(\center);
		l_item.font = Font("Monaco",10);
		l_item.toolTip_("Click: select instrument %\nRight click: mute\nCtrl + right click: solo\n\nClick the first empty one to add a copy of the current instrument".format(i+1));
		l_item.mouseDownAction={
			|   view,x,y,modifiers,buttonNumber,clickCount,inst | 
			if (( buttonNumber == 0 ),{
				MyNotificationCenter.notify(\gui,\inst_sel,i);
			});
			if ((buttonNumber == 1 ),{
				inst=gui.multi.m_get(i);
				if ((inst!=nil),{
					if ( Library.at(\control)== 1) {
						gui.multi.m_toggle_solo(i);
					} {
						inst.m_toggle_mute();
					};
				});
			});
		};
	});

};