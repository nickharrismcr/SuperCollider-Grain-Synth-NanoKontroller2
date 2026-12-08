{
    |gui|

    var l_scene_item_panel;
    
    Log(\gui).debug("init_gui scenes");

	l_scene_item_panel=CompositeView.new(gui.win,Rect(30,130,1400,25));
	l_scene_item_panel.decorator=FlowLayout(l_scene_item_panel.bounds);

	gui.scene_items=Array.fill(16, {
		|i|
		var l_item;
		l_item=StaticText.new(l_scene_item_panel,50@20).background_(gui.darkgreen).string_("scene %".format(i+1)).align_(\center);
		l_item.font = Font("Monaco",10);
		l_item.toolTip_("Click: load scene %\nRight click: store the current sound here".format(i+1));
		l_item.mouseDownAction={
			|   view,x,y,modifiers,buttonNumber,clickCount | 
			if ((buttonNumber == 0 ), {
				MyNotificationCenter.notify(\gui,\scene_sel,i);
			});
			if ((buttonNumber == 1 ), {
				MyNotificationCenter.notify(\gui,\scene_store,i);
			});
		};
	});
};