// prototype object for horizontal slider
{
	|gui|
	(

		view:0,
		val:0.5,
		color:gui.blue,
		ccname:"",
		event:nil,
		addit: {

			| self,parent,rect,ccname,color,event | 
			var bar;

			self.ccname=ccname;
			self.event=event;
			// (1) create a UserView
			bar = UserView(parent,rect) ;
			bar.background_(Color.black);
			// (2) define a drawing function using Pen
			bar.drawFunc={
				// Draw the fill

				Pen.fillColor = self.color;
				Pen.addRect(Rect(1,1, (bar.bounds.width*self.val)-2,bar.bounds.height-2));
				Pen.fill;

				// Draw the frame
				Pen.strokeColor = self.blue;
				Pen.width=2;
				Pen.addRect(Rect(0,0, bar.bounds.width,bar.bounds.height));
				Pen.stroke;
			};
			bar.refresh;
			self.view=bar;
			self.view.mouseMoveAction={
				|  v,x,y | 
				var ccval;
				if (( (x >= 0) && (x <= self.view.bounds.width) && (y >= 0) && (y <= self.view.bounds.height) ), {
					ccval=x.linlin(0,self.view.bounds.width,0,127).floor;
					MyNotificationCenter.notify(\gui,self.event,Array.with(self.ccname,ccval));
					Log(\gui).debug("bar move % % %".format(self.ccname,ccval,self.event));
				});
			};
		},
		updateit: {
			|   self,v | 
			{
				self.val=v;
				self.view.refresh;
			}.defer;
		},
		setcolor: {
			|   self,v | 
			{
				self.color=v;
				self.view.refresh;
			}.defer;
		}
	)
};