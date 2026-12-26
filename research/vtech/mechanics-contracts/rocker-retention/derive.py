"""Exact source-model rigid box calculation. Not a measured stock part."""
from fractions import Fraction as Q
from pathlib import Path
import sys,hashlib,subprocess,json
assert __debug__
repo=Path(sys.argv[1]).resolve()
commit='4fac0cf3b1f9212f0f02c173bac342e6f7508ca2'
path='src/components/t-gate-mechanism.js'
raw=(repo/path).read_bytes()
assert raw==subprocess.check_output(['git','-C',str(repo),'show',commit+':'+path])
s=raw.decode()
for needle in ("mass:.001*s**3", "limits:[-.4,.4]", "size:pos([.09,.004,.044])},massFraction:.2", "position:pos([0,.0125,0])", "size:pos([.004,.025,.044])},massFraction:.8"):
    assert needle in s,needle
# Scale=1. Mass and dimensions in SI. Uniform density within each cuboid.
m=Q(1,1000);board=m*Q(1,5);divider=m*Q(4,5)
offset=Q(125,10000)
I=board*(Q(9,100)**2+Q(4,1000)**2)/12+divider*(Q(4,1000)**2+Q(25,1000)**2)/12+divider*offset**2
d=divider*offset/m;g=Q(981,100)
assert I==Q(303,10**9) and d==Q(1,100)
def barrier(theta):
    lower=m*g*d*(theta**2/2-theta**4/24)*10**9
    upper=m*g*d*(theta**2/2-theta**4/24+theta**6/720)*10**9
    return [str(lower),str(upper)]
K=I*6**2/2*10**9
assert K==5454
lo=Q(barrier(Q(35,100))[0]);assert lo>5947>5454+492
print(json.dumps(dict(commit=commit,source=path,sourceSha256=hashlib.sha256(raw).hexdigest(),
                         nominalHingeInertiaKgM2=str(I),nominalCOMHeightM=str(d),
                         barrierAt035NJFence=barrier(Q(35,100)),
                         barrierAt040NJFence=barrier(Q(4,10)),
                         kineticAt6RadPerSecNJ=str(K),conservativeBarrierLowerNJ=5947,
                         allowedFuturePositiveWorkUpperNJ=492,
                         scope='Uniform rigid nominal boxes; Taylor interval conditional on ideal isolated hinge gravity, not actual calibration'),indent=2))
