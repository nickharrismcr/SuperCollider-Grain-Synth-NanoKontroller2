(
    lfos:nil,
    m_init:{
        |self|
        self.lfos=Array.fill(8,{
            |i|
            var cbus=Bus.control(s);
            (
                lfo_bus:cbus,
                lfo_synth:Synth(\lfo,[ \out: cbus ]),
                target_inst:0,
                target_param:"",
                wave:0
            );
        });
    },
    m_cc_change:{
        arg self,name,val;
       
        var which;
        Log(\modulator).debug("CC change [%] [%]".format(name,val));
        which=name.copyRange(3,3).asInteger-1;
        case 
        { name.contains("inst");} { self.m_set_target_inst(which,val); }
        { name.contains("par");} { self.m_set_target_param(which,val); }
        { name.contains("rate");} { self.m_set_rate(which,val); }
        { name.contains("lev");} { self.m_set_level(which, val); }
        { name.contains("wave");} { self.m_set_wave(which, val); };
    },
    m_set_rate:{
        |self,index,rate|
        self.lfos[index].lfo_synth.set(\rate,rate.linlin(0,127,0.001,0.5));
    },
    m_set_level:{
        |self,index,level|
        self.lfos[index].lfo_synth.set(\level,level.linlin(0,127,0,1));
    },
    m_set_target_inst:{
        |self,index,target_inst|
        Log(\modulator).debug("Target inst [%] [%]".format(index,target_inst));
        self.lfos[index].target_inst=target_inst-1;
    },
    m_set_target_param:{
        
        |self,index,target_param|
        Log(\modulator).debug("Target param [%] [%]".format(index,target_param));
        self.lfos[index].target_param=target_param;
    },
    m_set_wave:{
        |self,index,wave|
        var select=[ "sine","ramp up","ramp down","rand","snh"].indexOfEqual(wave);
        Log(\modulator).debug("Wave [%] [%] [%]".format(index,wave,select));
        self.lfos[index].wave=select;
        self.lfos[index].lfo_synth.set(\select,select);

    },
    m_update:{
        |self|
        self.lfos.do {
            |lfo|
            var inst;
            var val=lfo.lfo_bus.getSynchronous();
            Log(\modulator).debug("lfo % % %".format(lfo.target_inst,lfo.target_param,lfo.wave));   
            if ( lfo.target_param != "" ){
                inst=~multi.m_get(lfo.target_inst);
                if (inst!=nil) {
                    Log(\modulator).debug("Update [%] [%]".format(inst.id,lfo.target_param));
                    inst.m_add_lfo(lfo.target_param,val.linlin(-1,1,-63,63));
                };
            };
        };
    }
);