//---------------------------------------------------------------------------------------------------------------------------------------------
// prototype for dropdown menu 
{
	| gui |
	(

		view:0,
		ccname:"",
		event:nil,
		addit: {

			|  self,parent,rect,ccname,items,event | 

			self.ccname=ccname;
			self.event=event;
			self.view=PopUpMenu(parent,rect);
			self.view.items = items;
			self.view.value = 0;
			self.view.background = Color.black;
			self.view.stringColor = Color.white;
			self.view.action={
				|   view | 
				MyNotificationCenter.notify(\gui,self.event,Array.with(self.ccname,view.item));
			};
		},
		updateit: {
			|   self,v | 
			{
				self.view.value=self.view.items.indexOfEqual(v);
			}.defer;
		},
	)
};