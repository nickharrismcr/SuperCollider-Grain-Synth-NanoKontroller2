// control mappings for jpverb reverb
(
	mappings:nil,
	mappingsbyname:nil,
	m_init: {
		|  self | 

		self.mappings=Dictionary.new(80);
		self.mappingsbyname=Dictionary.new(80);

		self.mappings.put("KNOB_1",
			(
				group:1,
				order:1,
				name:"FX level",
				help:"Output level of the reverb",
				lastval:0,
				matched:false,
				init:127,
				func:{
					|self,val,inst|
					inst.set(\level,val.linlin(0,127,0.0,1.0 ));
				}
		));
		self.mappings.put("SHIFT_1+KNOB_1",
			(
				group:1,
				order:2,
				name:"low mult",
				help:"Length of the reverb's low frequencies,\nas a fraction of the main length",
				lastval:0,
				matched:false,
				init:0,
				func:{
					|self,val,inst|
					inst.set(\low,val.linlin(0,127,0.0,1.0 ));

				}
		));
		self.mappings.put("SHIFT_2+KNOB_1",
			(
				group:1,
				order:3,
				name:nil,
				lastval:0,
				matched:false,
				init:0,
				func:nil
		));

		self.mappings.put("KNOB_2",
			(
				group:2,
				order:4,
				name:"length",
				help:"Reverb decay time, 0.1 to 60 seconds",
				lastval:0,
				matched:false,
				init:10,
				func:{
					|self,val,inst|
					inst.set(\delayTime,val.linlin(0,127,0.1,60 ));
				}
		));
		self.mappings.put("SHIFT_1+KNOB_2",
			(
				group:2,
				order:5,
				name:"mid mult",
				help:"Length of the reverb's mid frequencies,\nas a fraction of the main length",
				lastval:0,
				matched:false,
				init:0,
				func:{
					|self,val,inst|
					inst.set(\mid,val.linlin(0,127,0.0,1.0 ));

				}
		));
		self.mappings.put("SHIFT_2+KNOB_2",
			(
				group:2,
				order:6,
				name:nil,
				lastval:0,
				matched:false,
				init:0,
				func:nil
		));
		self.mappings.put("KNOB_3",
			(
				group:3,
				order:7,
				name:"damp",
				help:"Damps the high frequencies as the reverb dies away",
				lastval:0,
				matched:false,
				init:67,
				func:{
					|self,val,inst|
					inst.set(\damp, val.linlin(0,127,0.0,1.0));
				}
		));
		self.mappings.put("SHIFT_1+KNOB_3",
			(
				group:3,
				order:8,
				name:"high mult",
				help:"Length of the reverb's high frequencies,\nas a fraction of the main length",
				lastval:0,
				matched:false,
				init:0,
				func:{
					|self,val,inst|
					inst.set(\high,val.linlin(0,127,0.0,1.0 ));

				}
		));
		self.mappings.put("SHIFT_2+KNOB_3",
			(
				group:3,
				order:9,
				name:nil,
				lastval:0,
				matched:false,
				init:0,
				func:nil
		));
		self.mappings.put("KNOB_4",
			(
				group:4,
				order:10,
				name:"size",
				help:"Size of the space",
				lastval:0,
				matched:false,
				init:64,
				func:{
					|self,val,inst|
					inst.set(\size, val.linlin(0,127,0.5,5));
				}
		));
		self.mappings.put("SHIFT_1+KNOB_4",
			(
				group:4,
				order:11,
				name:"low cut",
				help:"Frequency where low mult hands over to mid mult,\n100 Hz to 6 kHz",
				lastval:0,
				matched:false,
				init:0,
				func:{
					|self,val,inst|
					inst.set(\lowcut,val.linlin(0,127,100,6000));

				}
		));
		self.mappings.put("SHIFT_2+KNOB_4",
			(
				group:4,
				order:12,
				name:nil,
				lastval:0,
				matched:false,
				init:0,
				func:nil
		));

		self.mappings.put("KNOB_5",
			(
				group:5,
				order:13,
				name:"diffusion",
				help:"Smears the early reflections.\nLow = distinct echoes, high = smooth",
				lastval:0,
				matched:false,
				init:64,
				func:{
					|self,val,inst|
					inst.set(\diff,val.linlin(0,127,0.0,1.0));
				}
		));
		self.mappings.put("SHIFT_1+KNOB_5",
			(
				group:5,
				order:14,
				name:"high cut",
				help:"Frequency where mid mult hands over to high mult,\n1 to 6 kHz",
				lastval:0,
				matched:false,
				init:0,
				func:{
					|self,val,inst|
					inst.set(\highcut,val.linlin(0,127,1000,6000 ));

				}
		));
		self.mappings.put("SHIFT_2+KNOB_5",
			(
				group:5,
				order:15,
				name:nil,
				lastval:0,
				matched:false,
				init:0,
				func:nil
		));
		self.mappings.put("KNOB_6",
			(
				group:6,
				order:16,
				name:"mod depth",
				help:"Depth of the chorus effect in the reverb",
				lastval:0,
				matched:false,
				init:30,
				func:{
					|self,val,inst|
					inst.set(\modDepth,val.linlin(0,127,0.0,3.0 ));
				}
		));
		self.mappings.put("SHIFT_1+KNOB_6",
			(
				group:6,
				order:17,
				name:"VST fx send",
				help:"Amount of reverb sent on to the VST effect",
				lastval:0,
				matched:false,
				init:0,
				func:{
					|self,val,inst|
					inst.set(\auxlevel,val.linlin(0,127,0.0001,1.0));
				}
		));
		self.mappings.put("SHIFT_2+KNOB_6",
			(
				group:5,
				order:18,
				name:nil,
				lastval:0,
				matched:false,
				init:0,
				func:nil
		));
		self.mappings.put("KNOB_7",
			(
				group:7,
				order:19,
				name:"mod freq",
				help:"Speed of the chorus effect in the reverb, 0.1 to 5 Hz",
				lastval:0,
				matched:false,
				init:0,
				func:{
					|self,val,inst|
					inst.set(\modFreq,val.linlin(0,127,0.1,5.0 ));
				}	
		));
		self.mappings.put("SHIFT_1+KNOB_7",
			(
				group:5,
				order:20,
				name:nil,
				lastval:0,
				matched:false,
				init:0,
				func:nil
		));
		self.mappings.put("SHIFT_2+KNOB_7",
			(
				group:5,
				order:21,
				name:nil,
				lastval:0,
				matched:false,
				init:0,
				func:nil
		));
		self.mappings.put("KNOB_8",
			(
				group:5,
				order:22,
				name:"disk play vol",
				help:"Volume of the file started with the Play button",
				lastval:0,
				matched:false,
				init:0.5,
				func:{ 
					|self,val,inst|
					inst.set(\vol,val.linlin(0,127,0.0,1.0));
				}
		));
		self.mappings.put("SHIFT_1+KNOB_8",
			(
				group:5,
				order:23,
				name:nil,
				lastval:0,
				matched:false,
				init:0,
				func:nil
		));
		self.mappings.put("SHIFT_2+KNOB_8",
			(
				group:5,
				order:24,
				name:nil,
				lastval:0,
				matched:false,
				init:0,
				func:nil
		));

		self.mappings.keysValuesDo {
			|  k,v | 
			var mapping;
			mapping=self.mappings.at(k);
			self.mappingsbyname.put(mapping[\name],v);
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
	m_get: {
		|  self,key | 
		self.mappings[key];
	},
	m_getbyname: {
		|  self,key | 
		self.mappingsbyname[key];
	}
);
