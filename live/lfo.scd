
// uses ~ variables: single letters like t ( the sequencer clock ) and f belong to the main script
// Define a custom event with a function that accepts parameters
(
	~t=0;
	~c=Pbind(*[
		type: \mpan,
		inst: 0,
		val: Pfunc ({ 
				~t=~t+0.1;
				63+(63*sin(~t));
			}),
		dur: 0.1
	]);
	Pdef(\pan,~c);
	Pdef(\pan).play;
)
(
	~g=Pbind(*[
		type: \mpan,
		inst: 2,
		val: Pfunc ({ 
				63+(63*sin(2*~t));
			}),
		dur: 0.1
	]);
	Pdef(\pan2,~g);
	Pdef(\pan2).play;
)
Pdef(\pan2).stop;

(
	~h=Pbind(*[
		type: \mpan,
		inst: 3,
		val: Pfunc ({ 
				63+(63*sin(0.5*~t));
			}),
		dur: 0.1
	]);
	Pdef(\pan3,~h);
	Pdef(\pan3).play;
)
Pdef(\pan3).stop;

(
	~b=Pbind(*[
		type: \maux2,
		inst: 0,
		val: Prand([0,0,0,0,0,127],inf),
		dur: Prand([1,2],inf)
	]);
	Pdef(\aux,~b);
	Pdef(\aux).play;
)

	Pdef(\aux).stop;

(
	~c=Pbind(*[
		type: \maux,
		inst: 0,
		val: Prand([0,0,0,0,0,127],inf),
		dur: Prand([1,2],inf)
	]);
	Pdef(\aux2,~c);
	Pdef(\aux2).play;
)
(
	~f=Pbind(*[
		type: \maux3,
		inst: 0,
		val: Prand([0,0,0,0,0,127],inf),
		dur: Prand([1,2],inf)
	]);
	Pdef(\aux3,~f);
	Pdef(\aux3).play;
)

(
	~d=Pbind(*[
		type: \mset,
		inst: 2,
		param: "volume",
		val: Prand([0,0,127],inf),
		dur: Pwhite(0.1,2,inf)
	]);
	Pdef(\vol,~d);
	Pdef(\vol).play;
)
Pdef(\vol).stop;

(
	~e=Pbind(*[
		type: \mset,
		inst: 0,
		param: "position",
		val: Pwhite(0,120,inf),
		dur: Pwhite(0.2,3,inf)
	]);
	Pdef(\pit,~e);
	Pdef(\pit).play;
)
Pdef(\vol).stop;
(
	~i=Pbind(*[
		type: \maux3,
		inst: 4,
		val: Prand([0,0,0,0,0,127],inf),
		dur: Prand([0.25,0.5],inf)
	]);
	Pdef(\aux4,~i);
	Pdef(\aux4).play;
)
