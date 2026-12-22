#!/usr/bin/env python3
import subprocess, re, json, csv, socket, time
from datetime import datetime, timezone
from influxdb import InfluxDBClient
c = InfluxDBClient('localhost',8086,'root','root','hopital5g')
def open_(h,p):
    s=socket.socket(); s.settimeout(.5)
    try: return s.connect_ex((h,p))==0
    finally: s.close()
if not open_('127.0.0.1',5201):
    subprocess.Popen(['iperf3','-s']); time.sleep(1)
def ping(dest,n=10):
    o=subprocess.run(['ping','-c',str(n),dest],capture_output=True,text=True).stdout
    m=re.search(r'= ([\d.]+)/([\d.]+)/([\d.]+)/([\d.]+)',o); p=re.search(r'([\d.]+)% packet loss',o)
    return {'moyen':float(m.group(2)),'max':float(m.group(3)),'gigue':float(m.group(4)),'perte':float(p.group(1)) if p else 0.0} if m else None
def iperf():
    d=json.loads(subprocess.run(['iperf3','-c','127.0.0.1','-u','-b','4M','-t','5','--json'],capture_output=True,text=True).stdout)
    s=d['end']['sum']; return {'debit':s['bits_per_second']/1e6,'gigue':s['jitter_ms'],'perte':s['lost_packets']/s['packets']*100}
rows=[]
for slicing in ['sans','avec']:
    for rep in range(1,6):
        r=ping('8.8.8.8'); i=iperf(); t=datetime.now(timezone.utc).isoformat()
        c.write_points([{'measurement':'monitoring','time':t,'tags':{'slice':'monitoring','scenario':'C','slicing':slicing,'rep':str(rep)},'fields':{'rtt_moyen_ms':r['moyen'],'rtt_max_ms':r['max'],'gigue_ms':r['gigue'],'perte_pct':r['perte'],'nb_ue':50}}])
        c.write_points([{'measurement':'imagerie','time':t,'tags':{'slice':'imagerie','scenario':'C','slicing':slicing,'rep':str(rep)},'fields':{'debit_mbps':i['debit'],'gigue_ms':i['gigue'],'perte_pct':i['perte']}}])
        rows.append([slicing,rep,round(r['moyen'],2),round(r['max'],2),round(r['gigue'],3),r['perte'],round(i['debit'],2)])
        print(slicing,rep,'rtt=',round(r['moyen'],2),'ms | debit=',round(i['debit'],2),'Mbit/s')
with open('resultats.csv','w',newline='') as f:
    w=csv.writer(f); w.writerow(['slicing','rep','rtt_moyen_ms','rtt_max_ms','gigue_ms','perte_pct','debit_mbps']); w.writerows(rows)
print('CSV + InfluxDB OK')
