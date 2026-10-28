import math,re,sys,datetime as dt
def jd(y,m,d):
    if m<=2: y-=1;m+=12
    A=y//100;B=2-A+A//4
    return int(365.25*(y+4716))+int(30.6001*(m+1))+d+B-1524.5
def sun(j):
    D=j-2451545.0
    g=math.radians((357.529+0.98560028*D)%360)
    q=(280.459+0.98564736*D)%360
    L=math.radians((q+1.915*math.sin(g)+0.020*math.sin(2*g))%360)
    e=math.radians(23.439-0.00000036*D)
    RA=math.degrees(math.atan2(math.cos(e)*math.sin(L),math.cos(L)))/15
    RA%=24
    decl=math.asin(math.sin(e)*math.sin(L))
    EqT=q/15-RA
    EqT=(EqT+12)%24-12
    return decl,EqT
def times(y,m,d,lat,lon,tz,p):
    j=jd(y,m,d)-lon/(15*24)
    decl,eqt=sun(j+0.5)
    noon=12+tz-lon/15-eqt
    phi=math.radians(lat)
    def T(a):
        c=(-math.sin(math.radians(a))-math.sin(phi)*math.sin(decl))/(math.cos(phi)*math.cos(decl))
        return math.degrees(math.acos(c))/15
    def asr(f):
        a=-math.degrees(math.atan(1/(f+math.tan(abs(phi-decl)))))
        return T(a)
    r={}
    r['fajr']=noon-T(p['fajr'])
    r['sunrise']=noon-T(0.833)
    r['dhuhr']=noon
    r['asr']=noon+asr(p['asr'])
    r['sunset']=noon+T(0.833)
    r['maghrib']=noon+T(p['maghrib'])
    r['isha']=noon+T(p['isha'])
    return r
cols=['midnight','isha','maghrib','asr','dhuhr','sunrise','fajr','imsak']
rows=[]
for line in open(sys.argv[1]):
    m=re.findall(r'(\d+):(\d+)',line); dm=re.search(r'(\d+)/(\d+)/(\d+)',line)
    if len(m)==8 and dm:
        rows.append((int(dm.group(3)),int(dm.group(2)),int(dm.group(1)),{c:int(a)*60+int(b) for c,(a,b) in zip(cols,m)}))
lat,lon=float(sys.argv[2]),float(sys.argv[3])
def tzof(y,m,d):
    # Lebanon DST: last Sun Mar - last Sun Oct
    def lastsun(mm):
        x=dt.date(y,mm,31)
        while x.weekday()!=6: x-=dt.timedelta(1)
        return x
    return 3 if lastsun(3)<=dt.date(y,m,d)<lastsun(10) else 2
best={}
for key,rng in [('fajr',[x/10 for x in range(140,200)]),('maghrib',[x/10 for x in range(20,60)]),('isha',[x/10 for x in range(100,200)]),('asr',[1,2])]:
  for off in range(-3,6):
    err=0
    for y,m,d,v in rows:
        p={'fajr':16,'maghrib':4,'isha':14,'asr':1}
        p[key]=rng[0]
        errs=[]
    res=[]
    for a in rng:
        p={'fajr':a,'maghrib':a,'isha':a,'asr':a}
        e=0
        for y,m,d,v in rows:
            t=times(y,m,d,lat,lon,tzof(y,m,d),p)[key]*60+off
            e+=abs(round(t)-v[key])
        res.append((e,a,off))
    b=min(res)
    if key not in best or b<best[key]: best[key]=b
print(best)
# sunrise, dhuhr offset
for key in ['sunrise','dhuhr']:
  for off in range(-3,6):
    e=sum(abs(round(times(y,m,d,lat,lon,tzof(y,m,d),{'fajr':16,'maghrib':4,'isha':14,'asr':1})[key]*60+off)-v[key]) for y,m,d,v in rows)
    print(key,off,e)
for y,m,d,v in rows[:3]+rows[-3:]:
    print(d,'imsak-fajr',v['fajr']-v['imsak'],'mid',v['midnight'], 'ss',round(times(y,m,d,lat,lon,tzof(y,m,d),{'fajr':16,'maghrib':4,'isha':14,'asr':1})['sunset']*60))
