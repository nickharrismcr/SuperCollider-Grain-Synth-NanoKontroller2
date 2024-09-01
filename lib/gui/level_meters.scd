{
    |gui|

    var l_inst_level_panel;
    
    l_inst_level_panel=CompositeView.new(gui.win,Rect(30,30,900,90));
	l_inst_level_panel.decorator=FlowLayout(l_inst_level_panel.bounds);

	gui.level_meters=Array.fill(8, {
		|i|
		var l_item;
		l_item=LevelIndicator.new(l_inst_level_panel,50@80);
		l_item.warning = -6.dbamp;
		l_item.critical = -3.dbamp;
		l_item.drawsPeak = true;
		l_item.style = \led;
		l_item.stepWidth = 1;
		l_item.background = Color.clear;
		l_item.numTicks = 11;
		l_item.meterColor = gui.blue;
		l_item.warningColor = gui.lightblue;
		l_item.criticalColor = Color.white;
		l_item;
	});
};