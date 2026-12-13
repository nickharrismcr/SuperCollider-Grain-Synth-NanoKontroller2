// the instrument's lfos. they run on the server: each lfo synth writes one of 8 control buses, and each parameter an lfo
// targets gets a \parmod synth, which adds the lfos to the parameter's value, applies the parameter's curve ( its
// mapping's mod spec ) and writes a bus that the parameter's synth argument is mapped to. sclang only reads the buses
// for the gui, 20 times a second
(
    lfos:nil,
    // the 8 lfo buses, one after another, so a parmod reads them all with one In
    lfo_buses:nil,
    // target parameter name -> ( spec, bus, parmod, amts ) for each parameter an lfo moves. amts has a 1 for each lfo that does
    mods:nil,
    // moved parameter name -> its value ( 0-127 ) when m_update_display last read the lfos
    shown:nil,
    // parameters the waveform's selection shows
    window_params:[ "position", "fine position", "scan width" ],
    // settings that have been changed from the defaults, name -> value. copy, paste and patches carry only these
    settings:nil,
    parent_inst:nil,
    // what every lfo starts with: no parameter, a sine, about one cycle every 3 seconds, not synced, no effect.
    // the synths start like this, and the instrument shows these until a setting changes
    defaults:( par:"", wave:"sine", rate:64, lev:0, sync:"off" ),
    // the default for a setting name like "lfo1rate"
    m_default:{
        |self,name|
        case
        { name.contains("par") } { self.defaults[\par] }
        { name.contains("wave") } { self.defaults[\wave] }
        { name.contains("rate") } { self.defaults[\rate] }
        { name.contains("sync") } { self.defaults[\sync] }
        { name.contains("lev") } { self.defaults[\lev] };
    },
    m_init:{
        |self,parent_inst|
        Log(\modulator).debug("init inst id %",parent_inst.id);
        self.settings=Dictionary.new();
        self.mods=Dictionary.new();
        self.shown=Dictionary.new();
        self.parent_inst=parent_inst;
        self.lfo_buses=Bus.control(s,8);
        self.lfos=Array.fill(8,{
            |i|
            var cbus=Bus.new(\control,self.lfo_buses.index+i,1,s);
            (
                lfo_bus:cbus,
                lfo_synth:Synth(\lfo,[ \out: cbus,
                    \rate: self.m_rate(self.defaults[\rate]),
                    \level: self.m_level(self.defaults[\lev]),
                    \select: self.m_wave_index(self.defaults[\wave]) ]),
                target_inst:self.parent_inst.id,
                target_param:"",
                wave:0,
                // the rate setting ( 0-127 ), used while not synced
                rate_val:self.defaults[\rate],
                // the cycle length in sequencer clock ticks while synced, else nil. sync_gen is bumped to stop the scheduled restarts
                sync_ticks:nil,
                sync_gen:0,
                // the lfo's output when m_update_display last read it, -1 to 1, for the gui's level strip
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
        { name.contains("sync");} { self.m_set_sync(which,val); }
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
        self.lfos[index].rate_val=rate;
        // a synced lfo keeps the rate of its sync length, and goes back to this one when unsynced
        if ( self.lfos[index].sync_ticks == nil ) { self.lfos[index].lfo_synth.set(\rate,self.m_rate(rate)); };
    },
    // lock the lfo's rate to the BPM, one cycle per sync length ( a name from the instrument's lfo_sync_lengths ), or "off".
    // each cycle starts on a multiple of its length on the sequencer clock, so synced lfos line up with each other and the sequencers
    m_set_sync:{
        |self,index,name|
        var lfo=self.lfos[index], entry, ticks, gen;
        if ( name.isKindOf(Symbol) ) { name=name.asString };
        entry=self.parent_inst.lfo_sync_lengths.detect { |l| l[0] == name };
        if ( entry == nil ) { Log(\modulator).warning("Unknown lfo sync length [%]",name); entry=[ "off", nil ]; };
        ticks=entry[1];
        // a scene or a paste can set the same length again: leave the lfo running in step
        if ( ticks != lfo.sync_ticks ) {
            Log(\modulator).debug("Sync [%] [%]",index,entry[0]);
            lfo.sync_ticks=ticks;
            lfo.sync_gen=lfo.sync_gen+1;
            case
            { ticks == nil } { lfo.lfo_synth.set(\rate,self.m_rate(lfo.rate_val)); }
            { t.isKindOf(TempoClock).not } { Log(\modulator).warning("No sequencer clock in t, so lfo % can't sync",index+1); }
            {
                gen=lfo.sync_gen;
                lfo.lfo_synth.set(\rate,t.tempo/ticks);
                // restart the cycle at each multiple of its length. the rate is set again too, in case the BPM changed
                t.schedAbs(((t.beats/ticks).floor+1)*ticks,{
                    if ( gen == lfo.sync_gen ) { lfo.lfo_synth.set(\rate,t.tempo/ticks,\t_reset,1); ticks } { nil };
                });
            };
        };
    },
    // the BPM changed: synced lfos take the new rate now, not at the next restart
    m_tempo_changed:{
        |self|
        if ( t.isKindOf(TempoClock) ) {
            self.lfos.do { |lfo| if ( lfo.sync_ticks != nil ) { lfo.lfo_synth.set(\rate,t.tempo/lfo.sync_ticks); }; };
        };
    },
    m_set_level:{
        |self,index,level|
        Log(\modulator).debug("Level [%] [%]",index,level);
        self.lfos[index].lfo_synth.set(\level,self.m_level(level));
    },
    m_set_target_param:{
        |self,index,target_param|
        var old;
        Log(\modulator).debug("Target param [%] [%]".format(index,target_param));
        // the blank menu entry (or a blank patch value) means no target
        if ( target_param.isKindOf(Symbol) ) { target_param=target_param.asString };
        if ( target_param.isString.not or: { target_param == " " } ) { target_param="" };
        old=self.lfos[index].target_param;
        if ( old != target_param ) {
            self.lfos[index].target_param=target_param;
            // the old target goes back to its own value if no other lfo moves it
            self.m_rebuild_mod(old);
            self.m_rebuild_mod(target_param);
        };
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
        var olds=self.lfos.collect(_.target_param).asSet;
        self.lfos.do { |lfo| lfo.target_param="" };
        olds.do { |name| self.m_rebuild_mod(name) };
    },
    // free the lfo and parmod synths and their buses. the targets are left as they are: their synths are going too
    m_free:{
        |self|
        self.lfos.do {
            |lfo|
            // stop the scheduled restarts first, so they don't set a freed synth
            lfo.sync_gen=lfo.sync_gen+1;
            lfo.lfo_synth.free;
        };
        self.mods.do { |mod| mod.parmod.free; mod.bus.free; };
        self.mods=Dictionary.new();
        self.lfo_buses.free;
    },
    //------------------------------------------------------------------------------------------------------------------------
    // what an lfo needs to move a parameter on the server: the instrument mapping's mod spec, or a mixer setting's
    // from the instrument's mix_mod_specs. nil if it can't be moved ( scan sync, whose menu only sclang acts on )
    m_mod_spec:{
        |self,name|
        var inst=self.parent_inst, mapping=self.m_mapping(name);
        if ( mapping != nil ) { mapping[\mod] } { inst.mix_mod_specs[name] };
    },
    // the instrument mapping for a parameter name, or nil for a mixer setting
    m_mapping:{
        |self,name|
        var mappings=self.parent_inst.mappings, control=mappings.m_get_param(name);
        control !? { mappings.m_get(control) };
    },
    // the parameter's own value, 0-127, that the lfos move about
    m_mod_base:{
        |self,name|
        var mapping=self.m_mapping(name);
        if ( mapping != nil ) { mapping[\lastval] } { self.parent_inst.at(self.m_mod_spec(name)[\base]) };
    },
    // start, change or stop the parmod for a parameter, to match the lfos that target it
    m_rebuild_mod:{
        |self,name|
        var amts, mod, spec, multi=self.parent_inst.multi;
        if ( name != "" ) {
            amts=self.lfos.collect { |lfo| if ( lfo.target_param == name ) { 1 } { 0 } };
            mod=self.mods[name];
            case
            { amts.sum == 0 } {
                if ( mod != nil ) {
                    Log(\modulator).debug("inst id % : stop moving [%]",self.parent_inst.id,name);
                    self.mods.removeAt(name);
                    self.shown.removeAt(name);
                    // in one bundle, so the argument goes straight from the lfo's value to its own
                    s.makeBundle(nil,{
                        mod.parmod.free;
                        self.m_unmap(name,mod.spec);
                    });
                    mod.bus.free;
                };
            }
            { mod != nil } { mod.amts=amts; mod.parmod.set(\amts,amts); }
            {
                spec=self.m_mod_spec(name);
                if ( spec == nil ) {
                    Log(\modulator).warning("inst id % : an lfo can't move [%]",self.parent_inst.id,name);
                } {
                    Log(\modulator).debug("inst id % : start moving [%]",self.parent_inst.id,name);
                    mod=( spec:spec, bus:Bus.control(s), amts:amts, parmod:nil );
                    self.mods.put(name,mod);
                    // at the head, so it runs before the synth whose argument it sets
                    s.makeBundle(nil,{
                        mod.parmod=Synth(\parmod,[
                            \out, mod.bus, \lfos, self.lfo_buses.index, \amts, amts,
                            \lo, spec[\lo] ? 0, \hi, spec[\hi] ? 1, \curve, [ \lin, \exp, \ratio ].indexOf(spec[\curve]) ? 0,
                            \offset, if ( spec[\offset] == true ) { 1 } { 0 }, \ratios, multi.ratio_buf ? 0
                        ]);
                        self.m_refresh_mod(name);
                    });
                };
            };
        };
    },
    // send the parmod the parameter's value ( base, or its own ) and mul, and map the synth argument to it again.
    // setting the argument unmaps it, so this follows every change to the parameter. see the instrument's m_init
    m_refresh_mod:{
        |self,name,base|
        var mod=self.mods[name], spec, node, inst=self.parent_inst, ratios=inst.multi.scale_ratios;
        if ( mod != nil ) {
            spec=mod.spec;
            node=inst.at(spec[\node]);
            s.makeBundle(nil,{
                mod.parmod.set(\base, base ? self.m_mod_base(name), \mul, (spec[\mul] !? { inst.at(spec[\mul]) }) ? 1,
                    \nratios, (ratios !? { ratios.size }) ? 1);
                node !? { node.map(spec[\arg],mod.bus) };
            });
        };
    },
    // put a parameter's synth argument back to its own value
    m_unmap:{
        |self,name,spec|
        var mapping=self.m_mapping(name), node=self.parent_inst.at(spec[\node]);
        case
        // an offset input of the out synth: no offset
        { spec[\offset] == true } { node !? { node.set(spec[\arg],0) } }
        // the parameter's func sets the argument from its value. mods no longer has it, so the func doesn't map it again
        { mapping != nil } { mapping.func(mapping[\lastval],self.parent_inst) };
        if ( self.parent_inst.active && (mapping != nil) ) {
            MyNotificationCenter.notify(\inst,\cc_change,Array.with(name,mapping[\lastval],mapping[\matched]));
        };
    },
    // an instrument parameter's func just ran with val. called inside the func's bundle
    m_param_changed:{
        |self,name,val|
        var inst=self.parent_inst;
        self.m_refresh_mod(name,val);
        // grain attack and release are fractions of grain duration: their parmods multiply by its latest value
        self.mods.keysValuesDo { |other,mod|
            if ( (other != name) && (mod.spec[\mul] != nil) ) { mod.parmod.set(\mul,inst.at(mod.spec[\mul])) };
        };
    },
    // the mixer settings changed: the parmods of mixer settings work out their offsets from the new values
    m_mix_changed:{
        |self|
        self.mods.do { |mod| if ( mod.spec[\base] != nil ) { mod.parmod.set(\base,self.parent_inst.at(mod.spec[\base])) } };
    },
    // read the lfos for the gui, 20 times a second: the level strips' values, and for the selected instrument,
    // what each moved parameter's bar and number show. called on the AppClock
    m_update_display:{
        |self|
        var vals=self.lfo_buses.getnSynchronous(8), mapping, val;
        self.lfos.do { |lfo,i| lfo.last_val=vals[i] };
        self.mods.keysValuesDo {
            |name,mod|
            mapping=self.m_mapping(name);
            if ( mapping != nil ) {
                val=(mapping[\lastval]+((vals*mod.amts).sum*63)).clip(0,127);
                self.shown.put(name,val);
                if ( self.parent_inst.active ) {
                    MyNotificationCenter.notify(\inst,\cc_change,Array.with(name,val,mapping[\matched]));
                };
            };
        };
        if ( self.window_params.any { |name| self.mods[name] != nil } ) {
            MyNotificationCenter.notify(\multi,\grain_window,self.parent_inst);
        };
    },
    // a parameter in synth units as the lfos last moved it, as its spec's curve gives it, or own_value if no lfo moves it.
    // for the waveform's selection
    m_shown_value:{
        |self,name,own_value|
        var val=self.shown[name], spec=self.m_mod_spec(name);
        case
        { (val == nil) or: { spec == nil } } { own_value }
        { spec[\curve] == \exp } { val.linexp(0,127,spec[\lo],spec[\hi]) }
        { val.linlin(0,127,spec[\lo],spec[\hi]) };
    }
);