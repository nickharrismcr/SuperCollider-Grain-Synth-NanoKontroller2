{
	SynthDef( \grain,
		{
			|out,
			sendone=999,
			sendonelev=0,
			sendtwo=999,
			sendtwolev=0,
			id=0,
			leftbuf,
			rightbuf,
			envbuf,
			master_amp=1,
			amp=1,
			lpf=400,
			hpf=30,
			trate=1,
			rate=0.1,
			// fine pitch and fine position, added to rate and pos. apart so an lfo can move each on its own
			finerate=0,
			pos=0.5,
			posfine=0,
			dur=0.5,
			scanwidth=0,
			scanrate=0.1,
			scanshape=0.5,
			panwidth=0,
			durjitter=0,
			pos_lfo_rate=0.01,
			pos_lfo_level=0.5,
			pos_lfo_shape=0,
			grain_att=0.5,
			grain_rel=0.5,
			grate_jit=0,
			pitch_jit=0,
			ringmod_lev=0,
			ringmod_freq=440,
			vol_lfo_amt=0.0,
			vol_lfo_freq=0.0,
			disto_amt=0.0,
			// 0 fuzz, 1 fold, 2 tube, 3 crush. tone is the cutoff of a low pass on the distorted sound only
			disto_type=0,
			disto_tone=18000,
			// 0 is a plain low pass, 1 the most resonant
			lpf_res=0,
			// phaser: dry/wet 0-1, sweep rate in Hz, feedback 0-0.85
			phaser_mix=0,
			phaser_rate=0.2,
			phaser_fb=0.4,
			mute_level=1.0,
			mute_time_up=0.01,
			mute_time_down=0.01,
			t_sync=0,
			// how long these glide to a new value. the modulator shortens them while an lfo moves the parameter, so the lfo's
			// jumps stay sharp, and its parmod smooths changes to the parameter's own value instead. see the mappings' mod specs
			trate_lag=0.1,
			lpf_lag=0.1,
			hpf_lag=0.1,
			pos_lag=0.1
			|

			var mix, clk, durmod,slowclk, l_sig,r_sig,length,frames,spos, scan, linscan, lfoscan,pitch;
			var lpfsig, hpfsig,tratemod,panleft,panright, pos_lforand, pos_lfosaw;
			var ring, ringmix, lpff, lag_mute_level, disto, outmix, sendonesig,sendtwosig;
			var scanphase, scanwid, poslag, rq, phin, phsig, phfreq, phcoef;

			tratemod=Lag.kr(trate,trate_lag)+LFNoise2.kr(trate).range(0,grate_jit*6);
			clk = Impulse.kr(tratemod);
			slowclk = Impulse.kr(5);

			durmod=Lag.kr(dur,0.02)+TRand.kr(0,0.2*durjitter,clk);
			pitch=(rate+finerate)*TRand.kr( 1-(0.5*pitch_jit),1+(2*pitch_jit),clk);
			length=BufDur.kr(leftbuf);
			frames=BufFrames.kr(rightbuf);
			// the scan sweep, shaped like VarSaw( scanrate, 0, scanshape ), but a sync trigger restarts it
			scanphase=Phasor.kr(t_sync,scanrate*ControlDur.ir,0,1,0);
			scanwid=scanshape.clip(0,1);
			linscan=Select.kr(scanphase < scanwid,[ (1-scanphase)/(1-scanwid).max(0.0001), scanphase/scanwid.max(0.0001) ]);
			linscan=(linscan*2-1)*(scanwidth/2);
			// the position glides between changes, but jumps straight back on a sync
			poslag=pos_lag*(1-Trig1.kr(t_sync,ControlDur.ir*2));
			pos_lforand=TRand.kr(-0.5,0.5,Dust.kr(pos_lfo_rate));
			pos_lfosaw=VarSaw.kr(pos_lfo_rate,0,0.5);
			lfoscan=SelectX.kr(pos_lfo_shape, [ pos_lfosaw, pos_lforand ] )*pos_lfo_level;
			scan= pos + posfine + linscan + lfoscan;
			spos= scan * length;
			panleft= -1 + (TRand.kr(0,2,clk)*panwidth);
			panright= 1 - (TRand.kr(0,2,clk)*panwidth);
			SendTrig.kr(slowclk,id,scan*frames);
			// the posn lfo's output, -1 to 1 at full level, for the gui's level strip
			SendReply.kr(Impulse.kr(20),'/lfolev',[ lfoscan/0.1 ],id);

			l_sig=TGrains2.ar(2,
				clk,
				leftbuf,
				pitch,
				Lag.kr(spos,poslag),
				durmod,
				panleft,
				1,
				grain_att,
				grain_rel
			);
			r_sig=TGrains2.ar(2,
				clk,
				rightbuf,
				pitch,
				Lag.kr(spos,poslag),
				durmod,
				panright,
				1,
				grain_att,
				grain_rel
			);
			// distortion, blended in by disto_amt. the types are scaled to be roughly as loud as fuzz at full amount
			disto={
				|sig|
				var types=[
					// fuzz: hard limited, then normalized
					Normalizer.ar(Limiter.ar(sig*20.0*disto_amt,0.1,0.001).distort,0.5)*3,
					// fold: an oversampled wavefolder, folding more as the amount goes up
					OSFold4.ar(sig*(1+(disto_amt*12)),-1,1)*1.3,
					// tube: asymmetric soft clipping, warm overdrive
					LeakDC.ar(((sig*(1+(disto_amt*30)))+0.3).tanh-0.3.tanh)*0.85,
					// crush: fewer samples a second and fewer bits as the amount goes up. at few bits it adds a dc offset
					LeakDC.ar(Decimator.ar(sig,disto_amt.linexp(0,1,44100,1500),disto_amt.linlin(0,1,16,3)))*1.5
				];
				SelectX.ar(disto_amt,[ sig, LPF.ar(Select.ar(disto_type,types),Lag.kr(disto_tone,0.05)) ]);
			};
			l_sig=disto.(l_sig);
			r_sig=disto.(r_sig);

			mix=Mix.ar([ l_sig, r_sig ]);
			ring=DiodeRingMod.ar(mix,SinOsc.ar(ringmod_freq));
			ringmix=SelectX.ar(ringmod_lev,[ mix, ring ]);
			lpff=Clip.kr(2*Lag.kr(lpf,lpf_lag),1,20000);
			// a resonant low pass. at lpf_res 0 its rq of 1.414 makes it the same as a plain LPF; the resonant
			// peak is partly made up for by turning the rest down, like an analogue filter. BLowPass, not RLPF,
			// which runs away near the top of the range
			rq=1.414*((0.1/1.414)**Lag.kr(lpf_res.clip(0,1),0.05));
			lpfsig=BLowPass.ar(ringmix,Lag.kr(lpff,lpf_lag).min(SampleRate.ir*0.45),rq)*(rq/1.414).sqrt;
			hpfsig=HPF.ar(lpfsig,Lag.kr(hpf,hpf_lag));
			// phaser: 6 allpass stages swept by an lfo, a quarter cycle apart left and right, with feedback, mixed
			// with the dry sound to make moving notches
			phin=hpfsig+(LocalIn.ar(2)*Lag.kr(phaser_fb,0.05));
			phfreq=SinOsc.kr(phaser_rate,[ 0,pi/2 ]).range(0,1).linexp(0,1,150,5000);
			phcoef=((pi*phfreq/SampleRate.ir).tan-1)/((pi*phfreq/SampleRate.ir).tan+1);
			phsig=phin;
			6.do { phsig=FOS.ar(phsig,phcoef,1,phcoef.neg) };
			LocalOut.ar(phsig);
			hpfsig=(hpfsig+(phsig*Lag.kr(phaser_mix,0.05)))/(1+Lag.kr(phaser_mix,0.05));
			lag_mute_level=LagUD.kr(mute_level,mute_time_up,mute_time_down);

			outmix=hpfsig*amp*master_amp*lag_mute_level;
			sendonesig=hpfsig*sendonelev*master_amp*lag_mute_level;
			sendtwosig=hpfsig*sendtwolev*master_amp*lag_mute_level;

			Out.ar(out,outmix);
			Out.ar(sendone,sendonesig);
			Out.ar(sendtwo,sendtwosig);

	}).add;

	SynthDef( \rev,
		{
			// changes glide over a second. an lfo moving time or damp shortens its lag, as the grain synth's
			|in,out,room=50,time=5,damp=0.9,tail=0.5,time_lag=1,damp_lag=1|
			var inp,verb;

			inp=In.ar(in,1)/2;
			verb=GVerb.ar(inp,Lag.kr(room,1),Lag.kr(time,time_lag),damping:Lag.kr(damp,damp_lag),taillevel:Lag.kr(tail,1), earlyreflevel:0.1,drylevel:0);

			Out.ar(out,verb);
		}).add;

	SynthDef( \grey,
		{
			|  in, out, level=1.0, delayTime=2.0, damp= 0.0, size= 1.0, diff= 0.707, feedback= 0.9, modDepth= 0.1, modFreq= 2.0 | 
			var inp,verb;

			inp=In.ar(in,2);
			verb=Greyhole.ar(inp,delayTime:delayTime, damp:damp, size:size, diff: diff, feedback: feedback, modDepth: modDepth, modFreq: modFreq);
			Out.ar(out,verb*level);
	}).add;


	SynthDef( \vst,
		{
			|in,out|
			var inp,sig;
			inp=In.ar(in,2);
			sig=VSTPlugin.ar(inp,2);
			Out.ar(out,sig);
		}).add;

	SynthDef( \jpv,
		{
			arg in, out, aux, level=1.0, auxlevel=0.0, delayTime=2.0, damp= 0.0, size= 1.0, diff= 0.707, modDepth= 0.1,
			modFreq= 2.0, low=1.0,mid=1.0,high=1.0,lowcut=500.0,highcut=2000.0;
			var inp,verb;

			inp=In.ar(in,2);
			verb=JPverb.ar(inp,t60:delayTime, damp:damp, size:size, earlyDiff: diff, modDepth: modDepth,
				modFreq: modFreq, low: low, mid: mid, high: high, lowcut: lowcut, highcut: highcut);
			Out.ar(out,verb*level);
			Out.ar(aux,verb*level*auxlevel);
	}).add;

	SynthDef(\out, {

		|in,out,aux,vol,pan=0.0,auxlev=0.0,id=0,aux2,aux2lev=0.0,aux3,aux3lev=0.0,lpfreq=20000,muteramp=2,
		volmod=0.0,mvolmod=0.0,auxmod=0.0,aux2mod=0.0,aux3mod=0.0,panmod=0.0,lpfmod=0.0,modgate=1.0,
		auxpre=0,aux2pre=0,aux3pre=0|
		var inp,nl,nr,bal;
		var rampvol,rampaux,rampaux2,rampaux3,lev_imp,lev_delimp,lev_amp,lev_peak,lpf;
		var rampgate,fade,post,metersig,sendgain;
		inp=In.ar(in,2)/2 ;
		// move to a new level over muteramp seconds, evenly in dB, with -60 dB as silence.
		// ( Lag got most of the way in the first tenth of the time, so long ramps sounded immediate )
		fade={ |level|
			var db=VarLag.kr(level.max(0).ampdb.max(-60),muteramp);
			db.dbamp*(db > -59.9);
		};
		// the *mod inputs are lfo offsets, mapped to the buses of the modulator's parmod synths. they skip the mute ramp,
		// and are lagged only enough to take the click out of an lfo's jumps.
		// volmod is the mixer level's, mvolmod the master vol parameter's. modgate is 0 when muted, and ramps like
		// the levels so the offsets fade out with them
		rampgate=fade.(modgate);
		rampvol=(fade.(vol)+(Lag.kr(volmod+mvolmod,0.005)*rampgate)).max(0);
		rampaux=(fade.(auxlev)+(Lag.kr(auxmod,0.005)*rampgate)).max(0);
		rampaux2=(fade.(aux2lev)+(Lag.kr(aux2mod,0.005)*rampgate)).max(0);
		rampaux3=(fade.(aux3lev)+(Lag.kr(aux3mod,0.005)*rampgate)).max(0);
		nl=Compander.ar(inp[0],inp[0],thresh:0.7,slopeBelow:1,slopeAbove:0.1,clampTime:0.01,relaxTime:0.1);
		nr=Compander.ar(inp[1],inp[1],thresh:0.7,slopeBelow:1,slopeAbove:0.1,clampTime:0.01,relaxTime:0.1);
		// mixer changes glide so they don't click. the lfo offsets are lagged only enough to take the click out of their jumps
		bal=Balance2.ar(nl,nr,(Lag.kr(pan,0.05)+Lag.kr(panmod,0.005)).clip(-1,1));
		lpf=LPF.ar(bal,(Lag.kr(lpfreq,0.05)+Lag.kr(lpfmod,0.005)).clip(10,20000));
		post=lpf*rampvol;
		// meter what goes to the mix, after pan, lpf, level and mute : the louder channel
		metersig=max(post[0].abs,post[1].abs);
		lev_imp = Impulse.kr(10);
		lev_delimp = Delay1.kr(lev_imp);
		lev_amp=Amplitude.kr(metersig,attackTime: 0.5, releaseTime: 0.5);
		lev_peak=K2A.ar(Peak.ar(metersig, lev_delimp).lag(0, 3));
		SendReply.kr(lev_imp, "/level", [id,lev_amp,lev_peak]);

		// a send is after the level ( post, pre 0 ), so it fades with it, or before it ( pre 1 ), so the level doesn't change
		// it. either way it fades out on mute, as the lfo offsets do. switching crossfades so it doesn't click
		sendgain={ |pre| var p=Lag.kr(pre,0.05); (rampvol*(1-p))+(rampgate*p) };
		Out.ar(out,post);
		Out.ar(aux,sendgain.(auxpre)*lpf*rampaux);
		Out.ar(aux2,sendgain.(aux2pre)*lpf*rampaux2);
		Out.ar(aux3,sendgain.(aux3pre)*lpf*rampaux3);
			

	}).add;

	// one lfo. select is the wave, in the order of the instrument's lfo_waves. width ( 0-1 ) is where the tri peaks and
	// how long the square stays high. polarity 0 swings both ways, 1 only up from zero, 2 only down.
	// oneshot 1 runs one cycle after each t_reset and holds its end, like an envelope.
	// lfos is the first of the instrument's 8 lfo buses: ratemods and levmods have a 1 for each lfo moving this one's rate
	// or level, as an lfo moves a parameter, 63 steps of 127 each way at full level
	SynthDef(\lfo, {|out,lfos=0,rate=1,level=1,select=0,width=0.5,polarity=0,oneshot=0,t_reset=0,phase_offset=0,slew=0,
		ratemods=#[0,0,0,0,0,0,0,0],levmods=#[0,0,0,0,0,0,0,0]|
		
		var ins,effrate,efflevel,phase,wid,sin,rampup,rampdn,tri,square,rand,snh,sel,swing,half,peak,from;
		ins=In.kr(lfos,8);
		// the rate setting's curve spans 3 decades over 127 steps, so the rate is multiplied: this also moves a synced lfo
		effrate=rate*(1000**((ins*ratemods).sum*63/127));
		efflevel=(level+((ins*levmods).sum*63/127)).clip(0,1);
		// every shape follows one phase, 0 to 1 a cycle. t_reset starts a cycle, so a synced lfo keeps in step with the sequencer
		// clock, and a retriggered one with the sequencer's steps. a one shot stops just short of the end of the cycle.
		// phase_offset ( 0 to 1 ) is where in the cycle it starts, so lfos on one sync or retrigger can run out of step
		phase=Select.kr(oneshot,[
			(Phasor.kr(t_reset,effrate*ControlDur.ir,0,1)+phase_offset).wrap(0,1),
			(Sweep.kr(t_reset,effrate)+phase_offset).min(0.99999)
		]);
		wid=width.clip(0.01,0.99);
		sin=sin(phase*2pi);
		rampup=(phase*2)-1;
		rampdn=1-(phase*2);
		tri=(Select.kr(phase < wid,[ (1-phase)/(1-wid), phase/wid ])*2)-1;
		square=((phase < wid)*2)-1;
		// rand swings like the sine, twice a cycle, but each swing goes to a random peak on the other side of the centre.
		// a swing starts as the phase passes the start or the middle of the cycle, and once when the synth starts
		half=(phase*2).wrap(0,1);
		swing=(HPZ1.kr(half) < 0)+Impulse.kr(0);
		peak=Demand.kr(swing,0,Dseq([ 1,-1 ],inf)*Dwhite(0.4,1));
		from=Latch.kr(Delay1.kr(peak),swing);
		rand=from+((peak-from)*(1-cos(pi*Sweep.kr(swing,effrate*2).clip(0,1)))/2);
		// snh steps to a random value twice a cycle
		snh=Latch.kr(WhiteNoise.kr,swing);
		// a short lag takes the click out of the ramps' and square's jumps. the sine, tri and rand are smooth already, and a
		// longer lag would shrink fast lfos ( 0.1 s took a quarter off a 10 Hz sine ). the snh keeps its steps
		sel=Select.kr(select,[ sin, Lag.kr(rampup,0.01), Lag.kr(rampdn,0.01), tri, Lag.kr(square,0.01), rand, snh ]);
		// slew limiting: slew is the time in seconds the output takes to move from -1 to 1 at most, so jumps become
		// ramps and fast lfos get smaller. 0 is no limit
		sel=Select.kr(slew > 0,[ sel, Slew.kr(sel,2/slew.max(0.0001),2/slew.max(0.0001)) ]);
		sel=Select.kr(polarity,[ sel, (sel+1)/2, (sel-1)/2 ]);
		Out.kr(out,sel*efflevel);
	}).add;

	// an lfo-moved parameter: the base value ( 0-127, as the controls ) plus the lfos ( 63 each way at full level ) whose amts
	// are 1, clipped to 0-127, then through the parameter's curve ( 0 lin, 1 exp, 2 a ratio from the scale in the ratios buffer )
	// and times mul. the synth argument is mapped to out. with offset 1 it writes only the change the lfos make, for the *mod
	// inputs of the out synth. lfos is the first of the instrument's 8 lfo buses
	// base glides over baselag, so changes to the parameter's own value stay smooth while the synth's lag is shortened
	SynthDef(\parmod, { |out=0,lfos=0,amts=#[0,0,0,0,0,0,0,0],base=0,lo=0,hi=1,curve=0,mul=1,offset=0,ratios=0,nratios=1,baselag=0|
		var curved, val;
		base=Lag.kr(base,baselag);
		curved={ |x|
			Select.kr(curve,[
				x.linlin(0,127,lo,hi),
				x.linexp(0,127,lo,hi),
				Index.kr(ratios,x.linlin(0,127,0.001,nratios).floor.min(nratios-1))
			])*mul
		};
		val=(base+((In.kr(lfos,8)*amts).sum*63)).clip(0,127);
		Out.kr(out,curved.(val)-(curved.(base)*offset));
	}).add;

	// delay time changes glide over dtime_lag, shortened while an lfo moves it, as the grain synth's lags
	SynthDef(\delay, { |in,out,send,buf1,buf2,repeats=1,dtime=1.0,dlev=0.5, moddepth=0, modrate=1, dtime_lag=1 |

		var  del1a,del1b;
		var  left,right,inp,delmod;

		inp= In.ar(in,2);

		inp=inp/2;

		delmod=SinOsc.kr(modrate,0,moddepth);
		del1a = BufCombC.ar(buf1,inp[0],Lag.kr(dtime,dtime_lag)+delmod,    repeats,dlev);
		del1b = BufCombC.ar(buf2,inp[1],Lag.kr(dtime * 2,dtime_lag)+delmod ,  repeats,dlev);

		left=LPF.ar(del1a,10000);
		right=LPF.ar(del1b,10000);
		//Out.ar(send,[ left,right ]);
		Out.ar(out,[ left,right ] ) ;

	},[0,0,0,1,1,1]).add;

	SynthDef(\disk, { |out, bufnum = 0, vol=0.5|
		Out.ar(out, DiskIn.ar(2, bufnum)*vol);
	}).add;

	SynthDef(\dubecho,{
		|in, out, aux, aux2, level=1.0, length = 1.0, fb = 0.8, sep = 0.00012,lpf=5000,hpf=400, auxlevel=0.0, aux2level=0.0 |
		var lag_length = Lag.kr(length);
		var input = In.ar(in, 2);
		var output = input + Fb({

			|  feedback |  // this will contain the delayed output from the Fb unit

			var left,right;
			var magic = LeakDC.ar(feedback*fb + input);
			magic = HPF.ar(magic, hpf); // filter's on the feedback path
			magic = LPF.ar(magic, lpf);
			magic = magic.tanh; // and some more non-linearity in the form of distortion
			#left, right = magic; // let's have named variables for the left and right channels
			magic = [DelayC.ar(left, 1, LFNoise2.ar(12).range(0,sep)), DelayC.ar(right, 1, LFNoise2.ar(12).range(sep,0))];
			// In addition to the main delay handled by the feedback quark, this adds separately modulated delays to the left and right channels, which with a small "sep" value creates a bit of spatialization

		},4.0,lag_length,2);
		Out.ar(out, output*level*1.5);
		Out.ar(aux,output*level*1.5*auxlevel);
		Out.ar(aux2,output*level*1.5*aux2level);
	}).add;


};
