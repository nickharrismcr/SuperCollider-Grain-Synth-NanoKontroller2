(
    lfos:nil,
    // settings that have been changed, name -> value
    settings:nil,
    parent_inst:nil,
    m_init:{
        |self,parent_inst|
        Log(\modulator).debug("init inst id %",parent_inst.id);
        self.settings=Dictionary.new();
        self.lfos=Array.fill(8,{
            |i|
            var cbus=Bus.control(s);
            self.parent_inst=parent_inst;
            (
                lfo_bus:cbus,
                lfo_synth:Synth(\lfo,[ \out: cbus ]),
                target_inst:self.parent_inst.id,
                target_param:"",
                wave:0
            );
        });
    },
    m_cc_change:{
        |  self,name,val | 
       
        var which;
        Log(\modulator).debug("CC change [%] [%]".format(name,val));
        self.settings.put(name,val);
        which=name.copyRange(3,3).asInteger-1;
        case 
        { name.contains("par");} { self.m_set_target_param(which,val);  }
        { name.contains("rate");} { self.m_set_rate(which,val); }
        { name.contains("lev");} { self.m_set_level(which, val); }
        { name.contains("wave");} { self.m_set_wave(which, val); };
    },
    m_set_rate:{
        |self,index,rate|
        Log(\modulator).debug("Rate [%] [%]",index,rate);
        self.lfos[index].lfo_synth.set(\rate,rate.linlin(0,127,0.001,0.5));
    },
    m_set_level:{
        |self,index,level|
        Log(\modulator).debug("Level [%] [%]",index,level);
        self.lfos[index].lfo_synth.set(\level,level.linlin(0,127,0,1));
    },
    m_set_target_param:{
        |self,index,target_param|
        Log(\modulator).debug("Target param [%] [%]".format(index,target_param));
        // the blank menu entry (or a blank patch value) means no target
        if ( target_param.isKindOf(Symbol) ) { target_param=target_param.asString };
        if ( target_param.isString.not or: { target_param == " " } ) { target_param="" };
        // put the old target back to its own value, instead of leaving it at the last offset
        if ( (self.lfos[index].target_param != "") && (self.lfos[index].target_param != target_param) ) {
            self.parent_inst.m_add_lfo(self.lfos[index].target_param,0);
        };
        self.lfos[index].target_param=target_param;
    },
    m_set_wave:{
        |self,index,wave|
        var select=[ "sine","ramp up","ramp down","rand","snh"].indexOfEqual(wave);
        Log(\modulator).debug("Wave [%] [%] [%]".format(index,wave,select));
        if ( select == nil ) { Log(\modulator).warning("Unknown lfo wave [%]",wave); };
        self.lfos[index].wave=select;
        self.lfos[index].lfo_synth.set(\select,select);
    },
    // stop every lfo moving its target, and put the targets back to their own values
    m_clear_targets:{
        |self|
        self.lfos.do {
            |lfo|
            if ( lfo.target_param != "" ) {
                self.parent_inst.m_add_lfo(lfo.target_param,0);
                lfo.target_param="";
            };
        };
    },
    // free the lfo synths and buses
    m_free:{
        |self|
        self.lfos.do {
            |lfo|
            lfo.lfo_synth.free;
            lfo.lfo_bus.free;
        };
    },
    m_update:{
        |self|
        self.lfos.do {
            |lfo|
            var inst;
            var val=lfo.lfo_bus.getSynchronous();
            //Log(\modulator).debug("lfo % % %".format(lfo.target_inst,lfo.target_param,lfo.wave));    
            if ( lfo.target_param != "" ){
                self.parent_inst.m_add_lfo(lfo.target_param,val.linlin(-1,1,-63,63));
            };
        };
    }
);