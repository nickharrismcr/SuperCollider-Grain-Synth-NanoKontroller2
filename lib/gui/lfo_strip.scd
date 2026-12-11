// prototype object for a thin lfo level strip: zero in the middle, the fill runs out to the lfo's current value
{
	|gui|
	(
		view:nil,
		// -1 to 1
		val:0,
		color:gui.orange,
		addit: {
			| self,parent,size,color |
			var strip;
			self.color=color;
			strip=UserView(parent,size);
			strip.background_(Color.black);
			strip.acceptsMouse_(false);
			strip.drawFunc={
				var w=strip.bounds.width, h=strip.bounds.height, mid=(w/2).floor, end;
				end=(mid+(self.val.clip(-1,1)*mid)).round;
				// the 2 pixel line
				Pen.fillColor=self.color;
				Pen.addRect(Rect(min(mid,end),(h/2)-1,(end-mid).abs,2));
				Pen.fill;
				// zero
				Pen.fillColor=Color.gray(0.6);
				Pen.addRect(Rect(mid,0,1,h));
				Pen.fill;
			};
			self.view=strip;
		},
		// call on the AppClock. only redraws when the value has moved a pixel's worth
		updateit: {
			| self,v |
			v=(v ? 0).clip(-1,1);
			if ( (v-self.val).abs > 0.005 ) {
				self.val=v;
				self.view.refresh;
			};
		}
	)
};
