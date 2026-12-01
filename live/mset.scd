
(
	3.do {
		|i|

		var sym="vol%".format(i).asSymbol;
		Pdef(sym,Pbind(*[
			type: \mset,
			inst: i,
			param: "volume",
			val: Pwhite(0,127,inf),
			dur: Pwhite(1,3,inf) 
		]));
		Pdef(sym).play;

		sym="pan%".format(i).asSymbol;
		Pdef(sym,Pbind(*[
			type: \mpan,
			inst: i,
			val: Pwhite(0,127,inf),
			dur: Pwhite(1,3,inf) 
		]));
		Pdef(sym).play;

		sym="lpf%".format(i).asSymbol;
		Pdef(sym,Pbind(*[
			type: \mset,
			inst: i,
			param: "lpf",
			val: Pwhite(0,127,inf),
			dur: Pwhite(1,3,inf) 
		]));
		Pdef(sym).play;
	}
)


