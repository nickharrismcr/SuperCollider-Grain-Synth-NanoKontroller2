
// assigns dictionary of midi control / instrument param mapping definitions to passed in vars
(

mappings:nil,
groups:nil,
m_init: {
	|  self | 

	self.mappings=Dictionary.new(80);
	self.groups=Dictionary.new(20);
	self.params=Dictionary.new(80);

	self.mappings.put("KNOB_1",
		(
			group:1,
			order:1,
			name:"master vol",
			// how an lfo moves it on the server: the same curve as func. see the modulator. lag, for a parameter its synth
			// glides: the synth's lag time input, its usual time, and optionally its time while moved ( else the modulator's )
			mod:( node:\out, arg:\mvolmod, lo:0, hi:1, curve:\lin, offset:true ),
			help:"Overall volume of this instrument.\nSame as its level in the mixer",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				inst.out.set(\vol,val.linlin(0,127,0.0,1.0 )*inst.mute);
				inst.vol=val;
			},

			randomizable:false
	));

	self.mappings.put("SHIFT_1+KNOB_1",
		(
			group:1,
			order:2,
			name:"lpf",
			mod:( node:\grain, arg:\lpf, lo:100, hi:10000, curve:\exp, lag:[ \lpf_lag, 0.1 ] ),
			help:"Low pass filter: turn down to remove high frequencies",
			lastval:0,
			matched:false,
			init:127,
			func:{
				|self,val,inst|
				inst.grain.set(\lpf,val.linexp(0,127,100,10000 ));
			},

			randomizable:false
	));

	self.mappings.put("SHIFT_2+KNOB_1",
		(
			group:1,
			order:3,
			name:"hpf",
			mod:( node:\grain, arg:\hpf, lo:50, hi:8000, curve:\lin, lag:[ \hpf_lag, 0.1 ] ),
			help:"High pass filter: turn up to remove low frequencies",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				a=val.linlin(0,127,50,8000 );
				inst.grain.set(\hpf,a);
			},

			randomizable:false
	));
	self.mappings.put("KNOB_2",
		(
			group:2,
			order:4,
			name:"grain rate",
			mod:( node:\grain, arg:\trate, lo:0.1, hi:300, curve:\lin, lag:[ \trate_lag, 0.1 ] ),
			help:"How many grains are played per second, up to 300",
			lastval:0,
			matched:false,
			init:5,
			func:{
				|self,val,inst|
				inst.grain.set(\trate,val.linlin(0,127,0.1,300 ));
			},

			randomizable:true
	));
	self.mappings.put("SHIFT_1+KNOB_2",
		(
			group:2,
			order:5,
			name:"grain rate jitter",
			mod:( node:\grain, arg:\grate_jit, lo:0, hi:1, curve:\lin ),
			help:"Randomly speeds up the grain rate,\nby up to 6 grains per second",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				a=val.linlin(0,127,0,1 );
				inst.grain.set(\grate_jit,a);
			},

			randomizable:true
	));
	self.mappings.put("SHIFT_2+KNOB_2",
		(
			group:2,
			order:6,
			name:"distortion",
			mod:( node:\grain, arg:\disto_amt, lo:0.0001, hi:1.0, curve:\lin ),
			help:"Blends from clean to distorted",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				inst.grain.set(\disto_amt,val.linlin(0,127,0.0001,1.0));
			},
			randomizable:true
	));
	self.mappings.put("KNOB_3",
		(
			group:3,
			order:7,
			name:"pitch",
			mod:( node:\grain, arg:\rate, curve:\ratio ),
			help:"Pitch of the grains, in steps of the scale\nchosen in the Scale menu",
			lastval:0,
			matched:false,
			init:67,
			func:{
				|ev,val,inst|
				// set by multi.m_set_scale. min stops 127 running off the end
				var ratios=inst.multi.scale_ratios;
				inst.sample_rate=ratios.at(val.linlin(0,127,0.001,ratios.size ).asInteger.min(ratios.size-1));
				inst.grain.set(\rate, inst.sample_rate);
			},

			randomizable:true
	));
	self.mappings.put("SHIFT_1+KNOB_3",
		(
			group:3,
			order:8,
			name:"pitch jitter",
			mod:( node:\grain, arg:\pitch_jit, lo:0.001, hi:3.0, curve:\exp ),
			help:"Random pitch change for each grain.\nSmall amounts detune, large amounts scatter the pitch",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				inst.grain.set(\pitch_jit,val.linexp(0,127,0.001,3.0 ));
			},

			randomizable:false
	));
	self.mappings.put("SHIFT_2+KNOB_3",
		(
			group:3,
			order:9,
			name:"fine pitch",
			mod:( node:\grain, arg:\finerate, lo:-0.2, hi:0.2, curve:\lin ),
			help:"Small pitch adjustment without scale steps.\n64 = centre",
			lastval:0,
			matched:false,
			init:64,
			func:{
				|self,val,inst|
				inst.fine_rate=val.linlin(0,127,-0.2,0.2 );
				inst.grain.set(\finerate,inst.fine_rate);
			},

			randomizable:false
	));
	self.mappings.put("KNOB_4",
		(
			group:4,
			order:10,
			name:"position",
			mod:( node:\grain, arg:\pos, lo:0, hi:1, curve:\lin, lag:[ \pos_lag, 0.1 ] ),
			help:"Where in the sample the grains are taken from",
			lastval:0,
			matched:false,
			init:64,
			func:{
				|self,val,inst|
				inst.sample_pos=val.linlin(0,127,0,1 );
				inst.grain.set(\pos,inst.sample_pos);
				MyNotificationCenter.notify(\multi, \grain_window, inst);
			},

			randomizable:true
	));

	self.mappings.put("SHIFT_1+KNOB_4",
		(
			group:4,
			order:11,
			name:"fine position",
			mod:( node:\grain, arg:\posfine, lo:-0.02, hi:0.02, curve:\lin, lag:[ \pos_lag, 0.1 ] ),
			help:"Small adjustment to the position.\n64 = centre",
			lastval:0,
			matched:false,
			init:64,
			func:{
				|self,val,inst|
				inst.sample_pos_fine=val.linlin(0,127,-0.02,0.02 );
				inst.grain.set(\posfine,inst.sample_pos_fine);
				MyNotificationCenter.notify(\multi, \grain_window, inst);
			},
			randomizable:true
	));
	self.mappings.put("SHIFT_2+KNOB_4",
		(
			group:4,
			order:12,
			name:"scan sync",
			help:"Restart the scan at the start of its sweep every period, in bars of 4 beats at the BPM. A dot means dotted.\nAll instruments' syncs line up on the sequencer clock",
			// the gui shows a menu of these instead of a bar. see lib/gui/inst_param.scd
			menu:true,
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				var periods=inst.sync_periods;
				inst.m_set_sync(periods[(val*(periods.size-1)/127).round.clip(0,periods.size-1)][0]);
			},
			randomizable:false
	));
	self.mappings.put("KNOB_5",
		(
			group:5,
			order:13,
			name:"grain duration",
			mod:( node:\grain, arg:\dur, lo:0.01, hi:1, curve:\lin ),
			help:"Length of each grain, 10 ms to 1 second",
			lastval:0,
			matched:false,
			init:64,
			func:{
				|self,val,inst|
				inst.grain_dur=val.linlin(0,127,0.01,1 );
				inst.grain.set(\dur,inst.grain_dur);
			},

			randomizable:true
	));
	self.mappings.put("SHIFT_1+KNOB_5",
		(
			group:5,
			order:14,
			name:"grain attack",
			mod:( node:\grain, arg:\grain_att, lo:0, hi:1, curve:\lin, mul:\grain_dur ),
			help:"Fade in time of each grain, as a fraction of its duration.\nSet again after changing grain duration",
			lastval:0,
			matched:false,
			init:64,
			func:{
				|self,val,inst|
				a=val.linlin(0,127,0,1 );
				inst.grain.set(\grain_att,a*inst.grain_dur);
			},

			randomizable:true
	));
	self.mappings.put("SHIFT_2+KNOB_5",
		(
			group:5,
			order:15,
			name:"grain release",
			mod:( node:\grain, arg:\grain_rel, lo:0, hi:1, curve:\lin, mul:\grain_dur ),
			help:"Fade out time of each grain, as a fraction of its duration.\nSet again after changing grain duration",
			lastval:0,
			matched:false,
			init:64,
			func:{
				|self,val,inst|
				a=val.linlin(0,127,0,1 );
				inst.grain.set(\grain_rel,a*inst.grain_dur);
			},

			randomizable:true
	));
	self.mappings.put("KNOB_6",
		(
			group:6,
			order:16,
			name:"volume",
			mod:( node:\grain, arg:\amp, lo:0, hi:1, curve:\lin ),
			help:"Dry volume of the grains.\nDoes not change the level sent to delay and reverb",
			lastval:0,
			matched:false,
			init:30,
			func:{
				|self,val,inst|
				inst.grain.set(\amp,val.linlin(0,127,0,1 ));
			},

			randomizable:false
	));
	self.mappings.put("SHIFT_1+KNOB_6",
		(
			group:6,
			order:17,
			name:"ring lev",
			mod:( node:\grain, arg:\ringmod_lev, lo:0, hi:1, curve:\lin ),
			help:"Blends in ring modulation",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				inst.grain.set(\ringmod_lev,val.linlin(0,127,0,1));
			},

			randomizable:true
	));
	self.mappings.put("SHIFT_2+KNOB_6",
		(
			group:6,
			order:18,
			name:"ring freq",
			mod:( node:\grain, arg:\ringmod_freq, lo:30, hi:2000, curve:\lin ),
			help:"Ring modulation frequency, 30 Hz to 2 kHz",
			lastval:0,
			matched:false,
			init:64,
			func:{
				|self,val,inst|
				inst.grain.set(\ringmod_freq,val.linlin(0,127,30,2000));
			},

			randomizable:true
	));
	self.mappings.put("KNOB_7",
		(
			group:7,
			order:19,
			name:"delay send",
			mod:( node:\grain, arg:\sendonelev, lo:0, hi:1, curve:\lin ),
			help:"Amount sent to this instrument's delay",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				inst.grain.set(\sendonelev,val.linlin(0,127,0,1 ));
			},

			randomizable:false
	));
	self.mappings.put("SHIFT_1+KNOB_7",
		(
			group:7,
			order:20,
			name:"delay mod",
			mod:( node:\del, arg:\moddepth, lo:0, hi:0.01, curve:\lin ),
			help:"Depth of delay time wobble",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				inst.del.set(\moddepth,val.linlin(0,127,0,0.01));
			},

			randomizable:false
	));
	self.mappings.put("SHIFT_2+KNOB_7",
		(
			group:7,
			order:21,
			name:"del mod rate",
			mod:( node:\del, arg:\modrate, lo:0.1, hi:10, curve:\exp ),
			help:"Speed of delay time wobble, 0.1 to 10 Hz",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				inst.del.set(\modrate,val.linexp(0,127,0.1,10));
			},

			randomizable:false
	));
	self.mappings.put("KNOB_8",
		(
			group:8,
			order:22,
			name:"reverb send",
			mod:( node:\grain, arg:\sendtwolev, lo:0, hi:1, curve:\lin ),
			help:"Amount sent to this instrument's own reverb.\nThe Reverb tab is a separate, shared reverb",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				inst.grain.set(\sendtwolev,val.linlin(0,127,0,1 ));

			},

			randomizable:true
	));
	self.mappings.put("SHIFT_1+KNOB_8",
		(
			group:8,
			order:23,
			name:"reverb time",
			mod:( node:\rev, arg:\time, lo:1, hi:30, curve:\lin, lag:[ \time_lag, 1 ] ),
			help:"Decay time of this instrument's reverb, 1 to 30 seconds",
			lastval:0,
			matched:false,
			init:64,
			func:{
				|self,val,inst|
				inst.rev.set(\time,val.linlin(0,127,1,30 ));

			},

			randomizable:true
	));
	self.mappings.put("SHIFT_2+KNOB_8",
		(
			group:8,
			order:24,
			name:"reverb damp",
			mod:( node:\rev, arg:\damp, lo:0, hi:1, curve:\lin, lag:[ \damp_lag, 1 ] ),
			help:"Damps the high frequencies of this instrument's reverb",
			lastval:0,
			matched:false,
			init:64,
			func:{
				|self,val,inst|
				inst.rev.set(\damp,val.linlin(0,127,0,1 ));
			},

			randomizable:true
	));
	self.mappings.put("SLIDER_1",
		(
			group:9,
			order:25,
			name:"phaser mix",
			mod:( node:\grain, arg:\phaser_mix, lo:0, hi:1, curve:\lin ),
			help:"Phaser: how much of the swept sound is mixed in.\n0 is off, 127 the deepest notches",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				inst.grain.set(\phaser_mix,val.linlin(0,127,0,1));
			},
			randomizable:true
	));
	self.mappings.put("SHIFT_1+SLIDER_1",
		(
			group:9,
			order:26,
			name:"phaser rate",
			mod:( node:\grain, arg:\phaser_rate, lo:0.02, hi:8, curve:\exp ),
			help:"Speed of the phaser's sweep, 0.02 to 8 Hz",
			lastval:0,
			matched:false,
			init:50,
			func:{
				|self,val,inst|
				inst.grain.set(\phaser_rate,val.linexp(0,127,0.02,8));
			},
			randomizable:true
	));
	self.mappings.put("SHIFT_2+SLIDER_1",
		(
			group:9,
			order:27,
			name:"phaser feedback",
			mod:( node:\grain, arg:\phaser_fb, lo:0, hi:0.85, curve:\lin ),
			help:"Phaser resonance: higher makes the sweep sharper and more ringing",
			lastval:0,
			matched:false,
			init:64,
			func:{
				|self,val,inst|
				inst.grain.set(\phaser_fb,val.linlin(0,127,0,0.85));
			},
			randomizable:true
	));
	self.mappings.put("SLIDER_2",
		(
			group:10,
			order:28,
			name:"posn lfo level",
			mod:( node:\grain, arg:\pos_lfo_level, lo:0, hi:0.1, curve:\lin ),
			help:"How far the position is modulated,\nup to a tenth of the sample either way",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				inst.grain.set(\pos_lfo_level,val.linlin(0,127,0,0.1 ));

			},

			randomizable:true
	));
	self.mappings.put("SHIFT_1+SLIDER_2",
		(
			group:10,
			order:29,
			name:"posn lfo rate",
			mod:( node:\grain, arg:\pos_lfo_rate, lo:0.001, hi:10, curve:\exp ),
			help:"Speed of position modulation, 0.001 to 10 Hz",
			lastval:0,
			matched:false,
			init:65,
			func:{
				|self,val,inst|
				inst.grain.set(\pos_lfo_rate,val.linexp(0,127,0.001,10));
			},
			randomizable:true
	));
	self.mappings.put("SHIFT_2+SLIDER_2",
		(
			group:10,
			order:30,
			name:"posn lfo shape",
			mod:( node:\grain, arg:\pos_lfo_shape, lo:0, hi:1, curve:\lin ),
			help:"Shape of position modulation.\n0 = smooth triangle, 127 = random jumps",
			lastval:0,
			matched:false,
			init:127,
			func:{
				|self,val,inst|
				inst.grain.set(\pos_lfo_shape,val.linlin(0,127,0,1));
			},
			randomizable:true
	));
	self.mappings.put("SLIDER_3",
		(
			group:11,
			order:31,
			name:"disto type",
			// the gui shows a menu of these instead of a bar. see lib/gui/inst_param.scd
			menu:true,
			items:[ "fuzz", "fold", "tube", "crush" ],
			help:"The kind of distortion that the distortion control blends in:\nfuzz, fold ( wavefolder ), tube ( warm overdrive ) or crush ( lo-fi )",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				var types=self[\items];
				inst.grain.set(\disto_type,(val*(types.size-1)/127).round.clip(0,types.size-1));
			},
			randomizable:true
	));
	self.mappings.put("SHIFT_1+SLIDER_3",
		(
			group:11,
			order:32,
			name:"disto tone",
			mod:( node:\grain, arg:\disto_tone, lo:500, hi:18000, curve:\exp ),
			help:"Brightness of the distorted sound, 500 Hz to 18 kHz.\nTurn down to tame fold and crush",
			lastval:0,
			matched:false,
			init:127,
			func:{
				|self,val,inst|
				inst.grain.set(\disto_tone,val.linexp(0,127,500,18000));
			},
			randomizable:true
	));
	self.mappings.put("SHIFT_2+SLIDER_3",
		(
			group:11,
			order:33,
			name:"lpf resonance",
			mod:( node:\grain, arg:\lpf_res, lo:0, hi:1, curve:\lin ),
			help:"Resonance of the lpf: a peak at its cutoff.\n0 is a plain low pass",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				inst.grain.set(\lpf_res,val.linlin(0,127,0,1));
			},
			randomizable:false
	));
	self.mappings.put("SLIDER_4",
		(
			group:12,
			order:34,
			name:"scan rate",
			mod:( node:\grain, arg:\scanrate, lo:0.01, hi:6.0, curve:\exp, mul:\scan_rate_range ),
			help:"How fast playback sweeps through the scan width",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				inst.scan_rate = val.linexp(0,127,0.01,6.0 );
				inst.grain.set(\scanrate,inst.scan_rate*inst.scan_rate_range);

			},

			randomizable:true
	));
	self.mappings.put("SHIFT_1+SLIDER_4",
		(
			group:12,
			order:35,
			name:"scan shape",
			mod:( node:\grain, arg:\scanshape, lo:0, hi:1, curve:\lin ),
			help:"Shape of the scan sweep.\n0 = ramp down, 64 = triangle, 127 = ramp up",
			lastval:0,
			matched:false,
			init:64,
			func:{
				|self,val,inst|
				inst.grain.set(\scanshape,val.linlin(0,127,0,1));
			},
			randomizable:true
	));
	self.mappings.put("SHIFT_2+SLIDER_4",
		(
			group:12,
			order:36,
			name:"scan width",
			mod:( node:\grain, arg:\scanwidth, lo:0, hi:1, curve:\lin, lag:[ \pos_lag, 0.1 ] ),
			help:"How much of the sample the scan sweeps over.\n0 = none, 127 = the whole sample",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				inst.scan_width=val.linlin(0,127,0,1 );
				inst.grain.set(\scanwidth,inst.scan_width);
				MyNotificationCenter.notify(\multi, \grain_window, inst);

			},
			randomizable:true
	));
	self.mappings.put("SLIDER_5",
		(
			group:13,
			order:37,
			name:"duration jitter",
			mod:( node:\grain, arg:\durjitter, lo:0, hi:1, curve:\lin ),
			help:"Randomly lengthens each grain, by up to 0.2 seconds",
			lastval:0,
			matched:false,
			init:64,
			func:{
				|self,val,inst|
				inst.grain.set(\durjitter,val.linlin(0,127,0,1 ));

			},

			randomizable:true
	));
	self.mappings.put("SHIFT_1+SLIDER_5",
		(
			group:13,
			order:38,
			name:"pan jitter",
			mod:( node:\grain, arg:\panwidth, lo:0, hi:1, curve:\lin ),
			help:"Scatters the grains randomly across the stereo field",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				inst.grain.set(\panwidth,val.linlin(0,127,0,1 ));

			},
			randomizable:true

	));
	self.mappings.put("SHIFT_2+SLIDER_5",
		(
			group:13,
			order:39,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil,
			randomizable:false
	));
	self.mappings.put("SLIDER_6",
		(
			group:14,
			order:40,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil,
			randomizable:false


	));
	self.mappings.put("SHIFT_1+SLIDER_6",
		(
			group:14,
			order:41,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil,
			randomizable:false
	));
	self.mappings.put("SHIFT_2+SLIDER_6",
		(
			group:14,
			order:42,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil,
			randomizable:false
	));
	self.mappings.put("SLIDER_7",
		(
			group:15,
			order:43,
			name:"delay time",
			mod:( node:\del, arg:\dtime, lo:0.01, hi:2, curve:\lin, lag:[ \dtime_lag, 1, 0.05 ] ),
			help:"Delay time of the left channel, up to 2 seconds.\nThe right channel is twice as long",
			lastval:0,
			matched:false,
			init:64,
			func:{
				|self,val,inst|
				inst.del.set(\dtime,val.linlin(0,127,0.01,2 ));

			},

			randomizable:true
	));
	self.mappings.put("SHIFT_1+SLIDER_7",
		(
			group:15,
			order:44,
			name:"delay repeats",
			mod:( node:\del, arg:\repeats, lo:1, hi:100, curve:\lin ),
			help:"How long the echoes take to die away, 1 to 100 seconds",
			lastval:0,
			matched:false,
			init:64,
			func:{
				|self,val,inst|
				inst.del.set(\repeats,val.linlin(0,127,1,100 ));
			},

			randomizable:true

	));
	self.mappings.put("SHIFT_2+SLIDER_7",
		(
			group:15,
			order:45,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil,
			randomizable:false
	));
	self.mappings.put("SLIDER_8",
		(
			group:16,
			order:46,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil,
			randomizable:false

	));
	self.mappings.put("SHIFT_1+SLIDER_8",
		(
			group:16,
			order:47,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil,
			randomizable:false
	));
	self.mappings.put("SHIFT_2+SLIDER_8",
		(
			group:16,
			order:48,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil,
			randomizable:false
	));

	self.mappings.keysValuesDo {

		|  k,v | 
		var group,param;

		group = v[\group];
		if ((self.groups.at(group) == nil ),{
			self.groups.put(group,[ v ] );
		},{
			self.groups.at(group).add(v);
		});

		param= v[\name];
		if ((param != nil),{
			self.params.put(param, k);
		});
	};
},
m_clear_all_matches: {
	|  self | 
	self.mappings.do {
		|  mapping | 
		mapping[\matched]=false;
	};
},
m_get_all: {
	|  self,key | 
	self.mappings;
},
m_get_all_params: {
	|  self | 
	self.params;
},
m_get: {
	|  self,key | 
	self.mappings[key];
},
m_get_group: {
	|  self,key | 
	self.groups[key];
},
m_get_param: {
	|  self,key | 
	self.params[key];
}
);
