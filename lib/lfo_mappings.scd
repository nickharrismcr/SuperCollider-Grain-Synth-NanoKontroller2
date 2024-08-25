// control mappings for lfos 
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
			name:"lfo1inst",
			type:"menu",
			lastval:0,
			matched:false,
			init:127,
			func:nil,
	));
	~mappings.put("SHIFT_1+KNOB_1",
		(
			group:1,
			order:2,
			name:"lfo1par",
			type:"menu",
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
			name:"lfo1rate",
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
			name:"lfo1lev",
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
			name:"lfo2inst",
			type:"menu",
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
			name:"lfo2par",
			type:"menu",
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
			name:"lfo2rate",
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
			name:"lfo2lev",
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_2+KNOB_3",
		(
			group:3,
			order:9,
			name:"lfo3inst",
			type:"menu",
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("KNOB_4",
		(
			group:4,
			order:10,
			name:"lfo3par",
			type:"menu",
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_1+KNOB_4",
		(
			group:4,
			order:11,
			name:"lfo3rate",
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_2+KNOB_4",
		(
			group:4,
			order:12,
			name:"lfo3lev",
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));

	~mappings.put("KNOB_5",
		(
			group:5,
			order:13,
			name:"lfo4inst",
			type:"menu",
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_1+KNOB_5",
		(
			group:5,
			order:14,
			name:"lfo4par",
			type:"menu",
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_2+KNOB_5",
		(
			group:5,
			order:15,
			name:"lfo4rate",
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("KNOB_6",
		(
			group:6,
			order:16,
			name:"lfo4lev",
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_1+KNOB_6",
		(
			group:5,
			order:17,
			name:"lfo5inst",
			type:"menu",
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_2+KNOB_6",
		(
			group:5,
			order:18,
			name:"lfo5par",
			type:"menu",
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("KNOB_7",
		(
			group:7,
			order:19,
			name:"lfo5rate",
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_1+KNOB_7",
		(
			group:5,
			order:20,
			name:"lfo5lev",
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_2+KNOB_7",
		(
			group:5,
			order:21,
			name:"lfo6inst",
			type:"menu",
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("KNOB_8",
		(
			group:5,
			order:22,
			name:"lfo6par",
			type:"menu",
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_1+KNOB_8",
		(
			group:5,
			order:23,
			name:"lfo6rate",
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));
	~mappings.put("SHIFT_2+KNOB_8",
		(
			group:5,
			order:24,
			name:"lfo6lev",
			lastval:0,
			matched:false,
			init:0,
			func:nil
	));

	~mappings.keysValuesDo {
		arg k,v;
		var mapping;
		mapping=~mappings.at(k);
		~mappingsbyname.put(mapping[\name],v);
	};

};
~m_clear_all_matches= {
	~mappings.do {
		arg mapping;
		mapping[\matched]=false;
	};
};
~m_get_all= {
	arg key;
	~mappings;
};
~m_get= {
	arg key;
	~mappings[key];
};
~m_getbyname= {
	arg key;
	~mappingsbyname[key];
}
});
