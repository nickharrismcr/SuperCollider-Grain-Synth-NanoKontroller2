(
    lfos:nil,
    // settings that have been changed from the defaults, name -> value. copy, paste and patches carry only these
    settings:nil,
    parent_inst:nil,
    // what every lfo starts with: no parameter, a sine, about one cycle every 3 seconds, no effect.
    // the synths start like this, and the instrument shows these until a setting changes
    defaults:( par:"", wave:"sine", rate:64, lev:0 ),
    // the default for a setting name like "lfo1rate"
    m_default:{
        |self,name|
        case
        { name.contains("par") } { self.defaults[\par] }
        { name.contains("wave") } { self.defaults[\wave] }
        { name.contains("rate") } { self.defaults[\rate] }
        { name.contains("lev") } { self.defaults[\lev] };
    },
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
                lfo_synth:Synth(\lfo,[ \out: cbus,
                    \rate: self.m_rate(self.defaults[\rate]),
                    \level: self.m_level(self.defaults[\lev]),
                    \select: self.m_wave_index(self.defaults[\wave]) ]),
                target_inst:self.parent_inst.id,
                target_param:"",
                wave:0,
                // the lfo's output when m_update last read it, -1 to 1, for the gui's level strip
                last_val:0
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
    // a 0-127 setting in synth units
    m_rate:{ |self,rate| rate.linexp(0,127,0.01,10) },
    m_level:{ |self,level| level.linlin(0,127,0,1) },
    m_wave_index:{ |self,wave| [ "sine","ramp up","ramp down","rand","snh"].indexOfEqual(wave) },
    m_set_rate:{
        |self,index,rate|
        Log(\modulator).debug("Rate [%] [%]",index,rate);
        self.lfos[index].lfo_synth.set(\rate,self.m_rate(rate));
    },
    m_set_level:{
        |self,index,level|
        Log(\modulator).debug("Level [%] [%]",index,level);
        self.lfos[index].lfo_synth.set(\level,self.m_level(level));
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
        var select=self.m_wave_index(wave);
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
    // called 100 times a second. update_gui false: move the targets but don't redraw them
    m_update:{
        |self,update_gui=true|
        self.lfos.do {
            |lfo|
            var inst;
            var val=lfo.lfo_bus.getSynchronous();
            lfo.last_val=val;
            //Log(\modulator).debug("lfo % % %".format(lfo.target_inst,lfo.target_param,lfo.wave));    
            if ( lfo.target_param != "" ){
                self.parent_inst.m_add_lfo(lfo.target_param,val.linlin(-1,1,-63,63),update_gui);
            };
        };
    }
);