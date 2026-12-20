import json, math, sys, subprocess
from pathlib import Path
root=Path(sys.argv[1])
r=json.loads((root/'research/shared-toggle/blind-return-dock/receipts.json').read_text())
f=(root/'src/components/ferry.js').read_text()
assert 'target=[.18,.06,0]' in f and 'period=8' in f
a,b=r['entries']
assert a['mouth']==b['mouth'] and a['out'] is None and b['out']
i,o=b['mouth'],b['out']
fixture = """import {makeExperiment} from './src/simulator/catalog.js';
const e=makeExperiment({component:'t-gate',initialState:'left'});
console.log(JSON.stringify(e.marble));"""
marble=json.loads(subprocess.check_output(['node','--input-type=module','-e',fixture],cwd=root))
assert marble['mass']==.005 and marble['radius']==.011
start=marble['position'][1] # the blind docking fixture translates only z
yi,yo=i['position'][1],o['position'][1]
gap=start-yo
gain=yo-yi
port_gain=.06
next_origin=[v-(w-z) for v,w,z in zip(o['position'],i['position'],r['origin'])]
print(json.dumps(dict(start_COM_m=start,input_COM_m=yi,output_COM_m=yo,
   actual_port_COM_gain_m=gain,geometric_port_gain_m=port_gain,
   rotor_contact_to_output_m=yo-b['rotor']['position'][1],
   peak_after_mouth_COM_m=b['maxY'],remaining_height_m=gap,
   optimistic_additional_tiers=math.ceil(gap/port_gain),
   geometric_two_tier_slack_m=2*port_gain-gap,
   nominal_COM_replication_two_tier_slack_m=2*gain-gap,
   outlet_translational_head_m=sum(v*v for v in o['velocity'])/(2*9.81),
   observed_input_matched_nonclearanced_next_origin_m=next_origin,
   arrived_rotor_phase_rad=(-math.tau/8*b['rotor']['time'])%math.tau),indent=2))
