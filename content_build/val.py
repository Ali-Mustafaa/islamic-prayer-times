exec(open('fit.py').read().split('best={}')[0])
p={'fajr':17.5,'maghrib':4.5,'isha':15.0,'asr':1}
off={'fajr':7,'maghrib':0,'isha':0,'asr':0,'dhuhr':0,'sunrise':0}
err={}
for i,(y,m,d,v) in enumerate(rows):
    tz=tzof(y,m,d); r=times(y,m,d,lat,lon,tz,p)
    import datetime as dt
    n=dt.date(y,m,d)+dt.timedelta(1); rn=times(n.year,n.month,n.day,lat,lon,tz,p)
    calc={k:round(r[k]*60+off[k]) for k in off}
    calc['imsak']=calc['fajr']-8
    calc['midnight']=round(((r['maghrib']+24+rn['fajr'])/2)*60-11)
    for k in calc: err.setdefault(k,[]).append(calc[k]-v[k])
for k,e in err.items(): print(k,'maxabs',max(map(abs,e)),'mean',round(sum(e)/len(e),2))
