
// Define a custom event with a function that accepts parameters
(
	~a=Pbind(*[
		type: \mset,
		inst: 2,
		param: "position",
		val: Pwhite(10,110,inf),
		dur: Plet(\dur,Prand([1,2,3],inf))
	]);
	~b=Pbind(*[
		type: \mset,
		inst: 2,
		param: "volume",
		val: Prand([1,100],inf),
		dur: Pget(\dur,repeats:inf)
	]);
	
	~c=Ppar([~a,~b]);
	Pdef(\posvol,Plambda(~c));
	Pdef(\posvol).play;
)

