#!/usr/bin/env python3
import subprocess, re, json, socket, time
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
    return {'moyen':float(m.group(2)),'max':float(m.group(4)),'p95':float(m.group(3)),'perte':float(p.group(1)) if p else 0.0} if m else None
def iperf():
    d=json.loads(subprocess.run(['iperf3','-c','127.0.0.1','-u','-b','4M','-t','5','--json'],capture_output=True,text=True).stdout)
    s=d['end']['sum']; return {'debit':s['bits_per_second']/1e6,'gigue':s['jitter_ms'],'perte':s['lost_packets']/s['packets']*100}
r=ping('8.8.8.8'); print('PING',r)
if r: c.write_points([{'measurement':'monitoring','time':datetime.now(timezone.utc).isoformat(),'tags':{'slice':'monitoring','scenario':'A'},'fields':{'rtt_moyen_ms':r['moyen'],'rtt_max_ms':r['max'],'rtt_p95_ms':r['p95'],'perte_pct':r['perte']}}])
i=iperf(); print('IPERF',i)
c.write_points([{'measurement':'imagerie','time':datetime.now(timezone.utc).isoformat(),'tags':{'slice':'imagerie','scenario':'B'},'fields':{'debit_mbps':i['debit'],'gigue_ms':i['gigue'],'perte_pct':i['perte']}}])
print('OK -> InfluxDB')
