// Define a custom event with a function that accepts parameters
(
	e=Pbind(*[
		type: \mset,
		inst: 0,
		param: "pitch",
		val: Pwhite(30,47,inf),
		dur: Plet(\dur,Prand([10,20],inf))
	]);
	f=Pbind(*[
		type: \mset,
		inst: 1,
		param: "pitch",
		val: Pwhite(30,47,inf),
		dur: Pget(\dur,repeats:inf)
	]);
	
	g=Ppar([e,f]);
	Pdef(\pitch,Plambda(g));
	Pdef(\pitch).play;
)

