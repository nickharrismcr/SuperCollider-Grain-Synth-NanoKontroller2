// Define a custom event with a function that accepts parameters
(
	a=Pbind(*[
		type: \mset,
		inst: 0,
		param: "position",
		val: Pwhite(10,110,inf),
		dur: Plet(\dur,Prand([1,6,6,10],inf))
	]);
	b=Pbind(*[
		type: \mset,
		inst: 1,
		param: "position",
		val: Pwhite(10,110,inf),
		dur: Pget(\dur,repeats:inf)
	]);
	
	c=Ppar([a,b]);
	Pdef(\pos,Plambda(c));
	Pdef(\pos).play;
)

