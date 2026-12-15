# prints the ~mappings.put entries of lib/mappings/lfo_mappings.scd : eleven rows for each of 6 lfos.
# the first row of each has no name, and leaves a gap above the lfo's panel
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

rows=["","par","wave","width","slew","pol","rate","sync","phase","retrig","lev"]
i=0
for col in range(1,7):
    for row in rows:
        i+=1
        name="lfo%s%s" % (col,row) if row else ""
        type_="menu" if row in ("par","wave","pol","sync","retrig") else ""
        print (template % (i,col,i,name,type_))
