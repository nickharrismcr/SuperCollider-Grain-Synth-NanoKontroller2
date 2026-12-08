// control mappings for dub echo
Proto({

~mappings=nil;
~mappingsbyname=nil;

~m_init= {
	 
	~mappings=Dictionary.new(80);
	~mappingsbyname=Dictionary.new(80);

	~mappings.put("KNOB_1",
		(
			group:1,
			order:1,
			name:"FX level",
			help:"Output level of the echo",
			lastval:0,
			matched:false,
			init:127,
			func:{
				|self,val,inst|
				inst.set(\level,val.linlin(0,127,0.0,1.0 ));
			}
	));
	~mappings.put("SHIFT_1+KNOB_1",
		(
			group:1,
			order:2,
			name:"length",
			help:"Time between echoes, up to 4 seconds",
			lastval:0,
			matched:false,
			init:60,
			func:{
				|self,val,inst|
				inst.set(\length,val.linlin(0,127,0.0,4.0 ));

			}
	));
	~mappings.put("SHIFT_2+KNOB_1",
		(
			group:1,
			order:3,
			name:"lpf",
			help:"Low pass filter on the echoes.\nTurn down to make each repeat duller",
			lastval:0,
			matched:false,
			init:60,
			func:{
				|self,val,inst|
				inst.set(\lpf,val.linlin(0,127,100,10000 ));

			}
	));

	~mappings.put("KNOB_2",
		(
			group:2,
			order:4,
			name:"feedback",
			help:"How much each echo feeds the next.\nAbove about 64 the echoes build up instead of dying away",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				inst.set(\fb,val.linlin(0,127,0.0,2.0 ));
			}
	));
	~mappings.put("SHIFT_1+KNOB_2",
		(
			group:2,
			order:5,
			name:"sep",
			help:"Stereo spread of the echoes",
			lastval:0,
			matched:false,
			init:2,
			func:{
				|self,val,inst|
				inst.set(\sep,val.linlin(0,127,0.0,0.0012 ));

			}
	));
	~mappings.put("SHIFT_2+KNOB_2",
		(
			group:2,
			order:6,
			name:"hpf",
			help:"High pass filter on the echoes.\nTurn up to make each repeat thinner",
			lastval:0,
			matched:false,
			init:60,
			func:{
				|self,val,inst|
				inst.set(\hpf,val.linlin(0,127,10,2000 ));

			}
	));
	~mappings.put("KNOB_3",
		(
			group:3,
			order:7,
			name:"rev send",
			help:"Amount of echo sent on to the reverb",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				inst.set(\auxlevel,val.linlin(0,127,0.0001,1.0));
			}
	));
	~mappings.put("SHIFT_1+KNOB_3",
		(
			group:3,
			order:8,
			name:"VST fx send",
			help:"Amount of echo sent on to the VST effect",
			lastval:0,
			matched:false,
			init:0,
			func:{
				|self,val,inst|
				inst.set(\aux2level,val.linlin(0,127,0.0001,1.0));
			}
	));
	~mappings.put("SHIFT_2+KNOB_3",
		(
			group:3,
			order:9,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("KNOB_4",
		(
			group:4,
			order:10,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_1+KNOB_4",
		(
			group:4,
			order:11,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_2+KNOB_4",
		(
			group:4,
			order:12,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));

	~mappings.put("KNOB_5",
		(
			group:5,
			order:13,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_1+KNOB_5",
		(
			group:5,
			order:14,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_2+KNOB_5",
		(
			group:5,
			order:15,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("KNOB_6",
		(
			group:6,
			order:16,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_1+KNOB_6",
		(
			group:5,
			order:17,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_2+KNOB_6",
		(
			group:5,
			order:18,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("KNOB_7",
		(
			group:7,
			order:19,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_1+KNOB_7",
		(
			group:5,
			order:20,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_2+KNOB_7",
		(
			group:5,
			order:21,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("KNOB_8",
		(
			group:5,
			order:22,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_1+KNOB_8",
		(
			group:5,
			order:23,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_2+KNOB_8",
		(
			group:5,
			order:24,
			name:nil,
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));

	~mappings.keysValuesDo {
		|  k,v | 
		var mapping;
		mapping=~mappings.at(k);
		~mappingsbyname.put(mapping[\name],v);
	};

};
~m_clear_all_matches= {
	~mappings.do {
		|  mapping | 
		mapping[\matched]=false;
	};
};
~m_get_all= {
	|  key | 
	~mappings;
};
~m_get= {
	|  key | 
	~mappings[key];
};
~m_getbyname= {
	|  key | 
	~mappingsbyname[key];
}
});
