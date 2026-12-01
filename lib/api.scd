/* 
	custom event types:

	mset  : set an instrument parameter ( inst=inst no, param=param name, val=value )
	mpan  : pan an instrument channel ( inst=inst no, val=pan )
	maux  : set instrument channel aux level ( inst=inst no, val=level )
	maux2 : set instrument channel aux2 level ( inst=inst no, val=level )
	maux3 : set instrument channel aux3 level ( inst=inst no, val=level )
	mfx2  : set fx2 parameter ( param=param name, val=value )
	msolo : solo an instrument ( inst = inst no ) 

	x.mpat ( id, inst, param, pat, steplen )

		id=pattern name
		inst=inst no
		param=inst param
		pat=param value pattern
		steplen=step length pattern 

	x.mstop( id ) 
		stop pattern <id> 
	
	x.mstopall 
		stop all patterns 

	x.mclear
		stop and free all patterns 

	x.mstart ( id )
		restart pattern <id> 

*/
(
	multi:nil,
	routines:nil,
	slots:50,
	code:nil,
	minit: {
		|self,multi|
		self.multi=multi;
		self.minit2();
		Event.addEventType(\mset, { x.mset(~inst,~param,~val); });
		Event.addEventType(\mpan, { x.mpan(~inst,~val); });
		Event.addEventType(\maux, { x.maux(~inst,~val); });
		Event.addEventType(\maux2, { x.maux2(~inst,~val); });
		Event.addEventType(\maux3, { x.maux3(~inst,~val); });
		Event.addEventType(\mfx2, { x.mfx2(~param,~val); });
		Event.addEventType(\msolo, { x.msolo(~inst); });
	},
	minit2: {
		|self|
		self.routines=Dictionary.new();
		self.code=Array.newClear(self.slots);
	},
	mset: {
		|self,inst,param,val|
		self.multi.m_set(inst,param,val);
	},
	mpan: {
		|self,inst,val|
		self.multi.m_get(inst).m_setpan(val,true);
	},
	maux: {
		|self,inst,val|
		self.multi.m_get(inst).m_setaux(val,true);
	},
	maux2: {
		|self,inst,val|
		self.multi.m_get(inst).m_setaux2(val,true);
	},
	maux3: {
		|self,inst,val|
		self.multi.m_get(inst).m_setaux3(val,true);
	},
	mfx2: {
		|self,param,val|
		MyNotificationCenter.notify(\gui,\fx2_change,Array.with(param,val));
	},
	msolo: {
		|self,inst|
		{
			self.multi.m_toggle_solo(inst);
		}.defer;	
	},
	mpat: {
		|self,id,inst,param,pat,steplen|

		var param_str=pat.asStream;
		var steplen_str=steplen.asStream;

		if ( self.routines.includesKey(id) ) {
			self.routines[id].stop;
			self.routines[id].free;
			self.routines[id]=nil;
		};

		self.routines[id]={
			loop {
				self.mset(inst,param,param_str.next);
				steplen_str.next.wait;
			};
		}.fork;
	},
	mstop: {
		|self,id|
		self.routines[id].stop;
	},
	mstopall: {
		|self|
		self.routines.do {
			|r|
			r.stop;
		};
	},
	mclear: {
		|self| 
		self.routines.do {
			|r|
			r.stop;
			r.free;
		};
		self.init2();
	},
	mstart: {
		|self,id|
		self.routines[id].reset;
		self.routines[id].play;
	},
	mlist: {
		|self|
		self.routines.keys.asArray;
	},
	mstore_code: {
		|self,slot,code|
		self.code.put(slot,code);
	},
	mget_code: {
		|self,slot|
		self.code.at(slot);
	}
);

	
