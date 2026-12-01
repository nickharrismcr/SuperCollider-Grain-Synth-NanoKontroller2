
(
	a=Pbind(*[
		type: \msolo,
		inst: Pxrand([0,1,2,3,4],inf),
		dur: Pwhite(4,8,inf)
	]);
	Pdef(\solo,a);
	Pdef(\solo).play;

)
Pdef(\solo).stop;
