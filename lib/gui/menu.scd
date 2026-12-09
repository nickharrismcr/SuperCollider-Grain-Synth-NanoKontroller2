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
				// a value not in the list (e.g. the numeric default 0, or "" from a patch) shows the first entry
				var index=if ( v.isString or: { v.isKindOf(Symbol) } ) { self.view.items.indexOfEqual(v.asString) };
				self.view.value=index ? 0;
			}.defer;
		},
	)
};