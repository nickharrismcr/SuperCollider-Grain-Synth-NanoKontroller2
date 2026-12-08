
{
    |gui|

    var l_panel,l_default,l_code_window,l_execute_button,l_reset_button,l_clear_button,l_load_button;
	var l_selector_panel,l_selector,l_current=0;
	var l_set_current;
	
	l_default="//x.mpat(\\first,0,\"lpf\",Pseq([0,50,100],inf),1);\n//x.mstop(\\first);";

	l_set_current={
		l_selector.do {
			|item,index|
			if ( index == l_current ) {
				item.background_(Color.white);
			} { 
				if ( ~x.mget_code(index) != nil ) {
					item.background_(Color.grey(0.6));
				} {
					item.background_(Color.grey(0.3));
				};
			};
		};
	};

    Log(\gui).debug("init_gui code");
	gui.codepanel=CompositeView.new(gui.win,Rect(30,400,1000,550));
	gui.codepanel.decorator=FlowLayout(gui.codepanel.bounds);

	l_panel=CompositeView.new(gui.codepanel,Rect(0,0,800,350)).background_(Color.blue);
	l_panel.decorator=FlowLayout(l_panel.bounds);

	l_code_window=TextView.new(l_panel,Rect(10,10,680,320));
	l_code_window.string=l_default;
	l_code_window.syntaxColorize;
    l_code_window.font = Font("Courier New",15);

	l_selector_panel=CompositeView.new(l_panel,Rect(700,10,65,300)).background_(Color.black);
	l_selector_panel.decorator=FlowLayout(l_selector_panel.bounds);

	l_selector=Array.newClear(64);
	l_selector.do {
		| item,n | 
		var l_item,l_bg;
		l_item=StaticText.new(l_selector_panel,10@10).background_(Color.grey(0.3));
		l_item.toolTip_("Click: load the code stored here\nRight click: store the current code here");
		l_item.mouseDownAction={
			| view,x,y,modifiers,buttonNumber,clickCount,inst | 
			if ( buttonNumber == 0 ) {
				if ( ~x.mget_code(n) != nil ) {
					l_current = n;
					l_set_current.();
					l_code_window.string = ~x.mget_code(n);
				};
			};
			if ( buttonNumber == 1 ) {
				l_current = n;
				l_set_current.();
				~x.mstore_code(n,l_code_window.string);
			};
		};
		l_selector.put(n,l_item);
	};

	l_execute_button=Button.new(l_panel,Rect(10,340,70,20));
	l_execute_button.font = Font("Monaco",10);
	l_execute_button.toolTip_("Run the code in the window");
	l_execute_button.states_([[ "Run", Color.white, Color.black ]]);
	l_execute_button.action={
		|view|
		l_code_window.syntaxColorize;
		Log(\gui).debug("run code slot % : %",l_current,l_code_window.string);
		l_code_window.string.interpret; 
		//l_routine_list_window.string = x.mlist().join("\n");
	};

	l_clear_button=Button.new(l_panel,Rect(10,340,70,20));
	l_clear_button.font = Font("Monaco",10);
	l_clear_button.toolTip_("Replace the code with the example");
	l_clear_button.states_([[ "Clear", Color.white, Color.black ]]);
	l_clear_button.action={
		|view|
		l_code_window.string=l_default;
	};

	l_reset_button=Button.new(l_panel,Rect(10,340,70,20));
	l_reset_button.font = Font("Monaco",10);
	l_reset_button.toolTip_("Stop all running patterns");
	l_reset_button.states_([[ "Reset", Color.white, Color.black ]]);
	l_reset_button.action={
		|view|
		x.mclear();
		//l_routine_list_window.string = x.mlist().join("\n");
	};
	l_load_button=Button.new(l_panel,Rect(10,340,70,20));
	l_load_button.font = Font("Monaco",10);
	l_load_button.toolTip_("Load code from a file");
	l_load_button.states_([[ "Load", Color.white, Color.black ]]);
	l_load_button.action={
		|view|
		FileDialog.new({ |paths|
			Log(\gui).debug("load code from %",paths[0]);
			l_code_window.string=File.readAllString(paths[0]);
		},path:Library.at(\path));
	};

	gui.codepanel.visible_(false);
	 
};
