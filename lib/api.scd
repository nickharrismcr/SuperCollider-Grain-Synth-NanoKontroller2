/* 
	custom event types:

	mset  : set an instrument parameter ( inst=inst no, param=param name, val=value )
	mpan  : pan an instrument channel ( inst=inst no, val=pan )
	maux  : set instrument channel aux level ( inst=inst no, val=level )
	maux2 : set instrument channel aux2 level ( inst=inst no, val=level )
	maux3 : set instrument channel aux3 level ( inst=inst no, val=level )
	mpre  : take a send before the channel's level or after it ( inst=inst no, send=1 reverb, 2 echo, 3 vst,
	        val=true for pre, false for post )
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
		Log(\api).debug("init");
		self.minit2();
		Event.addEventType(\mset, { x.mset(~inst,~param,~val); });
		Event.addEventType(\mpan, { x.mpan(~inst,~val); });
		Event.addEventType(\maux, { x.maux(~inst,~val); });
		Event.addEventType(\maux2, { x.maux2(~inst,~val); });
		Event.addEventType(\maux3, { x.maux3(~inst,~val); });
		Event.addEventType(\mpre, { x.mpre(~inst,~send,~val); });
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
		Log(\api).debug("mset inst % param [%] val %",inst,param,val);
		self.multi.m_set(inst,param,val);
	},
	mpan: {
		|self,inst,val|
		Log(\api).debug("mpan inst % val %",inst,val);
		self.multi.m_get(inst).m_setpan(val,true);
	},
	maux: {
		|self,inst,val|
		Log(\api).debug("maux inst % val %",inst,val);
		self.multi.m_get(inst).m_setaux(val,true);
	},
	maux2: {
		|self,inst,val|
		Log(\api).debug("maux2 inst % val %",inst,val);
		self.multi.m_get(inst).m_setaux2(val,true);
	},
	maux3: {
		|self,inst,val|
		Log(\api).debug("maux3 inst % val %",inst,val);
		self.multi.m_get(inst).m_setaux3(val,true);
	},
	mpre: {
		|self,inst,send,pre|
		Log(\api).debug("mpre inst % send % pre %",inst,send,pre);
		self.multi.m_get(inst).m_set_send_pre(send,[ true,1,"pre",\pre ].includesEqual(pre));
	},
	mfx2: {
		|self,param,val|
		Log(\api).debug("mfx2 param [%] val %",param,val);
		MyNotificationCenter.notify(\gui,\fx2_change,Array.with(param,val));
	},
	msolo: {
		|self,inst|
		Log(\api).debug("msolo inst %",inst);
		{
			self.multi.m_toggle_solo(inst);
		}.defer;	
	},
	mpat: {
		|self,id,inst,param,pat,steplen|

		var param_str=pat.asStream;
		var steplen_str=steplen.asStream;

		if ( self.routines.includesKey(id) ) {
			Log(\api).debug("mpat replacing pattern %",id);
			self.routines[id].stop;
			self.routines[id].free;
			self.routines[id]=nil;
		};

		Log(\api).info("Start pattern % : inst % param [%]",id,inst,param);

		self.routines[id]={
			loop {
				self.mset(inst,param,param_str.next);
				steplen_str.next.wait;
			};
		}.fork;
	},
	mstop: {
		|self,id|
		if ( self.routines.includesKey(id) ) {
			Log(\api).info("Stop pattern %",id);
		} {
			Log(\api).warning("mstop : no pattern %",id);
		};
		self.routines[id].stop;
	},
	mstopall: {
		|self|
		Log(\api).info("Stop all patterns (%)",self.routines.size);
		self.routines.do {
			|r|
			r.stop;
		};
	},
	mclear: {
		|self| 
		Log(\api).info("Clear all patterns (%)",self.routines.size);
		self.routines.do {
			|r|
			r.stop;
			r.free;
		};
		self.init2();
	},
	mstart: {
		|self,id|
		if ( self.routines.includesKey(id) ) {
			Log(\api).info("Restart pattern %",id);
		} {
			Log(\api).warning("mstart : no pattern %",id);
		};
		self.routines[id].reset;
		self.routines[id].play;
	},
	mlist: {
		|self|
		self.routines.keys.asArray;
	},
	mstore_code: {
		|self,slot,code|
		Log(\api).debug("Store code in slot %",slot);
		self.code.put(slot,code);
	},
	mget_code: {
		|self,slot|
		self.code.at(slot);
	}
);

	
