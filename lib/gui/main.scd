{
    |gui|

    var l_randomize_button, l_load_patch_button, l_save_patch_button;
	var l_quick_save_button, l_quick_save_tip, l_save_dialog;
	var l_record_button, l_load_file_button, l_reset_button, l_copy_button, l_paste_button, l_copy_tip;
	var l_play_from_disk_button;
	var l_bpm,l_bpm_label,l_ramp_time,l_ramp_time_label,l_scale_label;
	var l_sequence_insts_button,l_sequence_insts_time,l_sequence_insts_time_label;

// main functions

	l_play_from_disk_button=Button.new(gui.win,Rect(30,760,70,20));
	l_play_from_disk_button.states_([[ "Play", gui.orange, Color.black ], [ "Stop", Color.black, gui.orange ]]);
	l_play_from_disk_button.font = Font("Monaco",10);
	l_play_from_disk_button.toolTip_("Play a stereo sound file along with the instruments.\nSet its volume with disk play vol on the Reverb tab");
	l_play_from_disk_button.action={
		|view|
		if ((gui.playing.not), {
			FileDialog.new({ |paths|
				MyNotificationCenter.notify(\gui,\toggle_play,paths[0]);
			},
			nil,
			0,
			0
			);
			gui.playing=true;
		},{
			MyNotificationCenter.notify(\gui,\toggle_play,"");
			gui.playing=false;
		});
	};

	l_randomize_button=Button.new(gui.win,Rect(130,760,70,20));
	l_randomize_button.font = Font("Monaco",10);
	l_randomize_button.toolTip_("Randomize the sound of the selected instrument");
	l_randomize_button.states_([[ "Random", Color.cyan, Color.black ]]);
	l_randomize_button.action={
		|view|
		gui.multi.m_randomize_active();
	};


	l_save_patch_button=Button.new(gui.win,Rect(230,760,70,20));
	l_save_patch_button.states_([[ "Save", Color.green, Color.black ]]);
	l_save_patch_button.font = Font("Monaco",10);
	l_save_patch_button.toolTip_("Save everything except the Code tab to a patch file:\ninstruments, scenes, sequences, mixer, effects and LFOs");
	// opens in the folder of the patch last saved or loaded
	l_save_dialog={
		FileDialog.new({ |paths|
			gui.multi.m_save_patch(paths[0]);
		},
		nil,
		0,
		1,
		false,
		gui.multi.m_patch_dir()
		);
	};
	l_save_patch_button.action={
		|view|
		l_save_dialog.();
	};

	// saves over the patch last saved or loaded without asking. shows Saved for a moment
	l_quick_save_button=Button.new(gui.win,Rect(930,760,70,20));
	l_quick_save_button.states_([[ "Quick Save", Color.green, Color.black ], [ "Saved", Color.black, Color.green ]]);
	l_quick_save_button.font = Font("Monaco",10);
	l_quick_save_tip={
		|path|
		if ( path == nil ) {
			"Save over the patch last saved or loaded, without asking.\nNone yet, so this asks for a file like Save"
		} {
			"Save over %\nwithout asking".format(path)
		};
	};
	l_quick_save_button.toolTip_(l_quick_save_tip.(gui.multi.patch_path));
	MyNotificationCenter.register(\multi,\patch_path,l_quick_save_button,{
		|path|
		{ if ( l_quick_save_button.isClosed.not ) { l_quick_save_button.toolTip_(l_quick_save_tip.(path)); }; }.defer;
	});
	l_quick_save_button.action={
		|view|
		var path=gui.multi.patch_path;
		// clicking moves the button to its Saved state: only show that once it has saved
		view.value_(0);
		if ( path == nil ) {
			l_save_dialog.();
		} {
			if ( gui.multi.m_save_patch(path) ) {
				view.value_(1);
				AppClock.sched(0.6,{ if ( view.isClosed.not ) { view.value_(0); }; nil });
			};
		};
	};



	l_load_patch_button=Button.new(gui.win,Rect(330,760,70,20));
	l_load_patch_button.states_([[ "Load", Color.blue, Color.black]]);
	l_load_patch_button.font = Font("Monaco",10);
	l_load_patch_button.toolTip_("Load a patch file.\nReplaces all current instruments");
	l_load_patch_button.action={
		|view|
		FileDialog.new({ |paths|
			gui.multi.m_load_patch(paths[0]);
		},
		nil,
		0,
		0,
		false,
		gui.multi.m_patch_dir()
		);
	};

	l_load_file_button=Button.new(gui.win,Rect(430,760,70,20));
	l_load_file_button.states_([[ "New Sample", Color.yellow, Color.black ]]);
	l_load_file_button.font = Font("Monaco",10);
	l_load_file_button.toolTip_("Load a new sample into the selected instrument.\nResets its parameters to their defaults");
	l_load_file_button.action={
		|view|
		// open in the folder of the last sample chosen here, saved between runs, or else the selected instrument's sample
		var l_dir_file=Library.at(\path) ++ "/last_sample_dir.txt", l_dir;
		if ( File.exists(l_dir_file) ) { l_dir=File.readAllString(l_dir_file).stripWhiteSpace; };
		if ( (l_dir == nil) or: { File.exists(l_dir).not } ) {
			l_dir=gui.multi.m_active() !? { |inst| inst.soundfilename !? { |f| f.dirname } };
		};
		FileDialog.new({ |paths|
            var l_inst;
			File.use(l_dir_file,"w",{ |file| file.putString(paths[0].dirname); });
			l_inst=gui.multi.m_active();
			if ( l_inst != nil ) {
				l_inst.m_replace_soundfile(paths[0]);
			} {
				MyNotificationCenter.notify(\gui,\first_sample,Array.with(paths[0]));
			};
		},
		nil,
		0,
		0,
		false,
		l_dir
		);
	};



	l_record_button=Button.new(gui.win,Rect(530,760,70,20));
	l_record_button.states_([[ "Record", Color.white, Color.black ], [ "Stop", Color.black, Color.red ]]);
	l_record_button.font = Font("Monaco",10);
	l_record_button.toolTip_("Record the output to a sound file\nin the SuperCollider recordings folder");
	l_record_button.action={
		|view|
		MyNotificationCenter.notify(\gui,\toggle_record);
	};

	l_reset_button=Button.new(gui.win,Rect(630,760,70,20));
	l_reset_button.states_([[ "Reset", Color.magenta, Color.black ]]);
	l_reset_button.font = Font("Monaco",10);
	l_reset_button.toolTip_("Remove all instruments and start again with the default sample");
	l_reset_button.action={
		|view|
		MyNotificationCenter.notify(\gui,\reset);
	};

	// second state ( orange ) shows that an instrument has been copied
	l_copy_button=Button.new(gui.win,Rect(730,760,70,20));
	l_copy_button.states_([[ "Copy", Color.white, Color.black ], [ "Copy", Color.black, gui.orange ]]);
	l_copy_button.font = Font("Monaco",10);
	l_copy_tip="Copy the selected instrument: its sample, sound, scenes,\nsequence, mixer settings and LFOs. Orange until pasted";
	l_copy_button.toolTip_(l_copy_tip);
	l_copy_button.action={
		|view|
		var l_inst;
		if ( gui.multi.m_copy_instrument() ) {
			l_inst=gui.multi.m_active();
			view.value_(1);
			view.toolTip_("Copied instrument % (%).\nClick to copy the selected instrument instead".format(gui.multi.active+1,l_inst.soundfilename.basename));
		} {
			// nothing new copied : keep showing whether there is an earlier copy
			view.value_(gui.multi.clipboard.notNil.binaryValue);
		};
	};

	l_paste_button=Button.new(gui.win,Rect(830,760,70,20));
	l_paste_button.states_([[ "Paste", gui.orange, Color.black ]]);
	l_paste_button.font = Font("Monaco",10);
	l_paste_button.toolTip_("Replace the selected instrument with the copied one.\nIts mute and solo stay as they are. Empties the copy");
	l_paste_button.action={
		|view|
		// pasting empties the copy, so show Copy as not copied
		if ( gui.multi.m_paste_instrument() ) {
			l_copy_button.value_(0);
			l_copy_button.toolTip_(l_copy_tip);
		};
	};

	l_bpm_label = StaticText.new(gui.win,Rect(1200,5,30,20));
	l_bpm_label.background = gui.grey;
	l_bpm_label.toolTip_("Tempo of the step sequencers");
	l_bpm_label.stringColor = Color.white;
	l_bpm_label.string = "BPM";

	l_bpm = NumberBox.new(gui.win,Rect(1250,5,40,20));
	gui.bpm_box=l_bpm;
	l_bpm.step_(1);
	// the sequencers' starting tempo
	l_bpm.value_(gui.multi.bpm);
	l_bpm.background = gui.darkblue;
	l_bpm.toolTip_("Tempo of the step sequencers");
	l_bpm.normalColor = Color.white;
	l_bpm.action={
		|   view | 
		MyNotificationCenter.notify(\gui,\bpm_change,view.value);
	};

	l_ramp_time_label = StaticText.new(gui.win,Rect(860,5,90,20));
	l_ramp_time_label.background = gui.grey;
	l_ramp_time_label.toolTip_("Fade time in seconds when muting, soloing or changing levels");
	l_ramp_time_label.stringColor = Color.white;
	l_ramp_time_label.string = "Mute Ramp Time";

	l_ramp_time = NumberBox.new(gui.win,Rect(950,5,40,20));
	gui.mute_ramp_box=l_ramp_time;
	l_ramp_time.step_(1);
	l_ramp_time.scroll_step_(1);
	l_ramp_time.value_(gui.multi.mute_ramp_time);
	l_ramp_time.clipLo_(0);
	l_ramp_time.clipHi_(20);
	l_ramp_time.background = gui.darkblue;
	l_ramp_time.toolTip_("Fade time in seconds when muting, soloing or changing levels");
	l_ramp_time.normalColor = Color.white;
	l_ramp_time.action={
		|   view | 
		MyNotificationCenter.notify(\gui,\mute_ramp_time_change,view.value);
	};

	l_scale_label = StaticText.new(gui.win,Rect(1010,5,40,20));
	l_scale_label.background = gui.grey;
	l_scale_label.toolTip_("Scale the pitch knob steps through, for all instruments");
	l_scale_label.stringColor = Color.white;
	l_scale_label.string = "Scale";

	gui.scale_menu=gui.m_menu_proto().copy;
	gui.scale_menu.addit(gui.win,Rect(1055,5,125,20),"scale",gui.multi.scales.collect { |item| item[0] },\scale_change);
	gui.scale_menu.view.toolTip_("Scale the pitch knob steps through, for all instruments");
	gui.scale_menu.updateit(gui.multi.scale);

	l_sequence_insts_button=Button.new(gui.win,Rect(500,5,70,20));
	l_sequence_insts_button.states_([[ "Sequence", Color.white, Color.black ],[ "Sequence", Color.black, Color.white ]]);
	l_sequence_insts_button.font = Font("Monaco",10);
	l_sequence_insts_button.toolTip_("Step through the instruments, soloing each one in turn");
	l_sequence_insts_button.action={
		|view|
		MyNotificationCenter.notify(\gui,\toggle_sequence);
	};

	
	l_sequence_insts_time_label = StaticText.new(gui.win,Rect(660,5,90,20));
	l_sequence_insts_time_label.background = gui.grey;
	l_sequence_insts_time_label.toolTip_("Seconds spent on each instrument when Sequence is on");
	l_sequence_insts_time_label.stringColor = Color.white;
	l_sequence_insts_time_label.string = "Step Time";

	l_sequence_insts_time=NumberBox.new(gui.win,Rect(580,5,70,20));
	gui.seq_step_time_box=l_sequence_insts_time;
	l_sequence_insts_time.step_(1);
	l_sequence_insts_time.scroll_step_(1);
	l_sequence_insts_time.value_(1);
	l_sequence_insts_time.clipLo_(0);
	l_sequence_insts_time.clipHi_(20);
	l_sequence_insts_time.background = gui.darkblue;
	l_sequence_insts_time.toolTip_("Seconds spent on each instrument when Sequence is on");
	l_sequence_insts_time.normalColor = Color.white;
	l_sequence_insts_time.action={
		|   view | 
		MyNotificationCenter.notify(\gui,\seq_step_time_change,view.value);
	};
};