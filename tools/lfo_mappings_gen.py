template="""    ~mappings.put("%s",
		(
			group:%s,
			order:%s,
			name:"%s",
			type:"%s",
			lastval:0,
			matched:false,
			init:127,
			func:nil,
	));"""

row=0
col=1
c=0
for i in range(1,31):


    order=str(i)
    name="lfo%s%s" % (col,["inst","par","wave","rate","lev"][row])
    type_="menu" if "inst" in name or "par" in name or "wave" in name else ""

    print (template % (i,col,order,name,type_))

    row+=1
    if row > 4:
        row=0
        col+=1


    