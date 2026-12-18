"""Independent numerical oracle for OB-218–232 (iteration 184)."""
import argparse
import math as m
from pathlib import Path

R, AU, LY, C = 6378100, 149597870700, 9460730472580800, 299792458
PC, YEAR = 648000 * AU / m.pi, 31557600
GM, SUN = 3.986004418e14, 1.3271244e20
Z = (1.05 * 695700000 * C)**2 / (4 * SUN)
RS = 20 * SUN / C**2
FALL = 13617733 * RS
MAS = m.pi / 648000000
T = 90 * 86400
# U.S. Standard Atmosphere, 1976 (NOAA/NASA/USAF), Table I,
# geometric altitude, metric units, mass density kg/m³. Opened via
# https://braeunig.us/space/pdf/USSA1976.pdf on 2026-12-18:
# 100 km 5.604e-7; 110 km 9.708e-8; 400 km 2.803e-12; 1000 km 3.561e-15.
RHO100, RHO110, RHO400, RHO1000 = 5.604e-7, 9.708e-8, 2.803e-12, 3.561e-15


def simpson(f, a, b, panels):
    step = (b-a)/panels
    return step/3 * (f(a)+f(b)+m.fsum((4 if i%2 else 2)*f(a+i*step)
                                      for i in range(1, panels)))


def bessel(k, x, panels):
    return simpson(lambda th: m.cos(k*th-x*m.sin(th)), 0, m.pi, panels)/m.pi


def diameter(z, distance):
    return 2*R*z/distance


def corona(z, d, distance):
    r = z/(650*AU)
    return 1.68*d**1.5*(30*PC/distance)*r**1.7/m.sqrt(1+.79/r**5.1+.05*r**2.65)


def penalty(D, n, d):
    return .891*D/(n*n*d)


def image_time(n, D, S, d, target):
    return n*n*(target/penalty(D,n,d)/S)**2


def uncapped(t, D, S, d, target=5):
    return (t*(.891*D*S/(target*d))**2)**(1/6)


def pixels(t, D, S, d, target=5):
    return min(D/d, uncapped(t,D,S,d,target))


def classification(t, D, S, d):
    return "WholeDisc" if t == 0 or D/d < 1 else "Resolved"


def lens_rows():
    rows = {}
    angle = 1.22*550e-9/10
    for ly in (4,20,100):
        L = ly*LY
        arc = 2*R/L/MAS
        sep = AU/L/MAS
        rows[f"OB-218 sky{ly}"] = (arc/1000, arc/250, arc, 2*R/L/angle, sep, sep >= 3.5*550e-9/10/MAS)
    rows["OB-218 angles"] = (angle/MAS, 3.5*550e-9/10/MAS, 3.5e-6/10/MAS)
    at_au = 2*R/AU/angle
    rows["OB-218 approach"] = tuple(at_au/a for a in (1,1270.8,173.1,50,10,1.2410)) + (at_au/1024, 2*R/(C*86400)/angle)
    rows["OB-219 sampled"] = (penalty(10240,1024,10),)
    D = diameter(650*AU,30*PC)
    S = corona(650*AU,1,30*PC)
    rows["OB-220 fig4"] = (D,S,image_time(128,D,S,1,3.5)/YEAR)
    S = corona(650*AU,2,30*PC)
    target = 50*penalty(D,512,2)
    rows["OB-220 fig5"] = (S,target,image_time(512,D,S,2,target)/YEAR,512**2*(50/S)**2/YEAR)
    for ly in (4,8.3,20,100):
        L = ly*LY
        D,S = diameter(Z,L),corona(Z,10,L)
        short,long = pixels(600,D,S,10),pixels(T,D,S,10)
        values = (D/10,short,2*R/1000/short,uncapped(T,D,S,10),long,2*R/1000/long)
        rows["OB-221 sun"+str(ly).replace(".","p")] = ((Z/AU,corona(Z,10,30*PC))+values if ly==4 else values)
    D = diameter(Z,100*LY)
    optical = 1.22e-6*100*LY/(2.1*695700000)
    rows["OB-221 optics"] = (D,pixels(T,D,corona(Z,1,100*LY),1),optical,2*R/optical)
    rows["OB-221 dwarf"] = (Z/5/AU,)+tuple(pixels(T,diameter(Z/5,l*LY),corona(Z,10,l*LY)*(5772/3100)**2,10) for l in (4,20,100))
    for label,t,D,S in (("zero",0,20,10),("below",600,9.99,10),("equal",600,10,10),("above",600,10.01,10),("faint",1,10,1)):
        rows["OB-221 "+label] = (pixels(t,D,S,10),classification(t,D,S,10))
    dark = []
    for ly in (4,20,100):
        S = m.sqrt(80100*100*m.sqrt(10/(Z/(650*AU)))*30*PC/(ly*LY))
        dark.extend((S,pixels(T,diameter(Z,ly*LY),S,10)))
    rows["OB-222 dark"] = tuple(dark)
    dv = 10*SUN/Z**2*T
    rows["OB-222 hold"] = (dv,dv/C)
    for label,z in (("fall",FALL),("printed geometry",2.685*AU)):
        geom = tuple(v for l in (4,20,100) for v in (diameter(z,l*LY),diameter(z,l*LY)/10))
        rows["OB-223 "+label] = (z/AU,)+geom if label=="fall" else geom
    D = diameter(FALL,100*LY)
    x = m.pi*10*m.sqrt(2*RS/FALL)/1e-6
    def point(panels):
        return .0354*100*(30*PC/(100*LY))**2*4*m.pi**2*RS/1e-6*sum(bessel(k,x,panels)**2 for k in (0,1))
    photon = point(65536)
    assert m.isclose(photon,point(32768),rel_tol=1e-9)
    blur = 80100*100*m.sqrt(10*650*AU/FALL)*30*PC/(100*LY)
    S = m.sqrt(min(photon,blur))
    rows["OB-223 ratio"] = (D/10,pixels(T,D,S,10))
    rows["OB-223 spectrum"] = (D/2,min(photon,blur),S,classification(T,D,S,10))
    return rows


def budget(distance_m, centre_m, width_m):
    def star(L):
        integral = simpson(lambda w: 2*C/(w**4*m.expm1(6.62607015e-34*C/(w*1.380649e-23*5772))),
                           centre_m-width_m/2,centre_m+width_m/2,512)
        return integral*m.pi*(695700000/L)**2*m.pi*25*.04
    P = star(distance_m)
    omega = m.pi*(.7*centre_m/(10*m.pi/648000))**2
    return P*.2*(R/AU)**2/m.pi, 1e-10*P+star(10*PC)*10**1.924*omega*(10**-9.2+4.5*10**-8.8), .00576


def curve(ly):
    S,B,dark = budget(ly*LY,551e-9,88e-9)
    snr = 60*S/m.sqrt(S+B+dark)
    turns = (50/snr)**2
    return S,B,snr,turns,max(3,m.ceil(turns))


def ground(h):
    delta = 1.22*550e-9*h/10
    return delta, m.hypot(delta,.046)


def surface_rows():
    S,B,dark = budget(10*PC,760e-9,760e-9/140)
    rows = {"OB-224 controls": (.2*(R/AU)**2/m.pi,S,25*(S+B+dark)/S**2/3600)}
    for ly in (4,10,20,50):
        vals = curve(ly)
        rows[f"OB-224 at{ly}"] = vals+(vals[2]*m.sqrt(219),) if ly==50 else vals
    def reach(turns):
        lo,hi = 1,100
        for _ in range(40):
            mid=(lo+hi)/2
            if curve(mid)[3] < turns: lo=mid
            else: hi=mid
        return (lo+hi)/2
    iwa=3.5*551e-9/10
    sep=.059*AU/(5.96*LY)
    rows["OB-224 reach"] = tuple(reach(t) for t in (3,30,365.25))+(iwa/MAS,AU/iwa/LY,sep/MAS,sep>=iwa)
    def weight(phi,alpha):
        return max(0,m.cos(phi))*max(0,m.cos(phi-alpha))
    for deg in (57,77,90):
        a=m.radians(deg)
        width=m.degrees(m.acos((1-m.cos(a))/2))
        rows[f"OB-225 width{deg}"] = (width,) + ((weight(a/2,a),) if deg!=77 else ()) + ((weight(3*m.pi/4,a),weight(-m.pi/4,a)) if deg==90 else ())
    low,high=ground(400000),ground(1000000)
    rows["OB-226 low"] = (low[0]*100,low[1]*100,550e-9*400000/10*100)
    rows["OB-226 high"] = (high[0]*100,high[1]*100,550e-9*1000000/10*100,ground(1000000)[0]*100)
    rows["OB-227 orbit"] = (2*R/1024/1000,12756/1024,2*R/(2*R/1024))
    rows["OB-227 region"] = (1e6/1024,)
    rows["OB-227 landscape"] = (1e4/1024,)
    p=100/1024
    rows["OB-227 ground"] = (p*100,p>high[1],p>low[1])
    p=11/1024
    rows["OB-227 individual"] = (p*100,high[1]/p,low[1]/p,high[0]>p,low[0]>p)
    return rows


def density(mass,r):
    return mass/(4*m.pi*r**3/3)


def altitude(rho):
    return 100000+10000*m.log(RHO100/rho)/m.log(RHO100/RHO110)


def load(rho,v,r):
    F=rho*v*v*m.pi*r*r
    return F,F/C,F*C


def flight_rows():
    rows={}
    rho=density(1,100)
    hf=altitude(rho)
    f=R+hf
    air=2*m.pi*f/86164
    for label,h,d in (("low",400000,RHO400),("high",1000000,RHO1000)):
        a=R+h
        v=m.sqrt(GM/a)
        F,rate,W=load(d,v,100)
        rows["OB-228 "+label]=(v,F,F,rate,rate*86400,rate*30*86400,rate*YEAR,W)+((2*m.pi*a/v/60,v*R/a/1000) if label=="high" else ())
    # Exact internal reuse relationships; delegation itself is tested in AILANG.
    rows["OB-228 reuse"] = tuple(load(d,m.sqrt(GM/(R+h)),100)==(F,F/C,F*C)
        for h,d in ((400000,RHO400),(1000000,RHO1000)) for F in (d*m.sqrt(GM/(R+h))*m.sqrt(GM/(R+h))*m.pi*100*100,))
    rows["OB-229 buoyancy"]=(rho,hf/1000,hf/1000)
    rows["OB-229 anchors"]=(altitude(RHO100)/1000,altitude(RHO110)/1000)
    rows["OB-229 reuse"] = tuple(density(mass,r)==mass/(4*m.pi*(r*r*r)/3) for mass,r in ((1,100),(1.37,93)))
    for h in (1000000,400000):
        a=R+h
        dv=m.sqrt(GM/a)-m.sqrt(GM*(2/a-2/(a+f)))
        vals=(dv,dv/C,C*dv)
        rows["OB-230 from"+str(h//1000)]=vals+((.5*(m.sqrt(GM*(2/f-2/(a+f)))-air)**2,) if h==1000000 else ())
    for w in (50,20):
        F,rate,W=load(rho,w,100)
        rows[f"OB-231 wind{w}"]=(F,rate,rate*86400,W)
    rows["OB-231 reuse"]=tuple(load(d,w,r)==(F,F/C,F*C) for d,w,r in ((rho,50,100),(rho,20,100),(2.4e-7,-13,93)) for F in (d*w*w*m.pi*r*r,))
    delta,true=ground(hf)
    rows["OB-232 float"]=(delta*1000,true*100,2.7/true,2.7/delta)
    dv=m.sqrt(GM/f)-air
    rows["OB-232 climb"]=(dv,dv/C,C*dv)
    return rows


# Expected values independently specified by the sprint ledger, with A3
# decisions D1–D7 (raw geometry, unrounded inputs, complete turns, 11 m,
# SI mass, interpolated float and sidereal rotation, explicit exposure).
EXPECTED = {
    'OB-218 sky4': (6.953e-05, 0.0002781, 0.06953, 0.005024, 815.4, True),
    'OB-218 sky20': (1.391e-05, 5.562e-05, 0.01391, 0.001005, 163.1, True),
    'OB-218 sky100': (2.781e-06, 1.112e-05, 0.002781, 0.0002009, 32.62, False),
    'OB-218 angles': (13.84, 39.71, 72.19),
    'OB-218 approach': (1271.0, 1.0, 7.341, 25.42, 127.1, 1024.0, 1.241, 7.339),
    'OB-219 sampled': (0.0008701,),
    'OB-220 fig4': (1340.0, 1.239, 0.7808),
    'OB-220 fig5': (3.503, 0.1139, 1.692, 1.692),
    'OB-221 sun4': (603.9, 31.67, 3045.0, 217.6, 58.63, 1054.0, 1054.0, 12.1),
    'OB-221 sun8p3': (1468.0, 133.7, 95.38, 648.2, 648.2, 19.68),
    'OB-221 sun20': (609.1, 74.41, 171.4, 360.6, 360.6, 35.37),
    'OB-221 sun100': (121.8, 25.45, 501.3, 123.3, 121.8, 104.7),
    'OB-221 optics': (1218.0, 84.02, 790.0, 16150.0),
    'OB-221 dwarf': (120.8, 609.1, 121.8, 24.36),
    'OB-221 zero': (0.0, 'WholeDisc'),
    'OB-221 below': (0.999, 'WholeDisc'),
    'OB-221 equal': (1.0, 'Resolved'),
    'OB-221 above': (1.001, 'Resolved'),
    'OB-221 faint': (0.5627, 'Resolved'),
    'OB-222 dark': (25350.0, 3045.0, 11340.0, 609.1, 5071.0, 121.8),
    'OB-222 hold': (1.264, 4.218e-09),
    'OB-223 fall': (2.688, 135.6, 13.56, 27.11, 2.711, 5.423, 0.5423),
    'OB-223 printed geometry': (135.4, 13.54, 27.08, 2.708, 5.416, 0.5416),
    'OB-223 ratio': (0.5423, 0.5423),
    'OB-223 spectrum': (2.711, 208900000.0, 14450.0, 'WholeDisc'),
    'OB-224 controls': (1.157e-10, 0.002215, 20.68),
    'OB-224 at4': (2.411, 2.124, 67.89, 0.5425, 3.0),
    'OB-224 at10': (0.3858, 0.374, 26.46, 3.572, 4.0),
    'OB-224 at20': (0.09644, 0.1239, 12.17, 16.88, 17.0),
    'OB-224 at50': (0.01543, 0.05394, 3.378, 219.1, 220.0, 49.99),
    'OB-224 reach': (9.207, 25.19, 58.36, 39.78, 81.99, 32.29, False),
    'OB-225 width57': (76.84, 0.7723),
    'OB-225 width77': (67.2,),
    'OB-225 width90': (60.0, 0.5, 0.0, 0.0),
    'OB-226 low': (2.684, 5.326, 2.2),
    'OB-226 high': (6.71, 8.135, 5.5, 6.71),
    'OB-227 orbit': (12.46, 12.46, 1024.0),
    'OB-227 region': (976.6,),
    'OB-227 landscape': (9.766,),
    'OB-227 ground': (9.766, True, True),
    'OB-227 individual': (1.074, 7.573, 4.958, True, True),
    'OB-230 from1000': (241.3, 8.049e-07, 72340000000.0, 29010000.0),
    'OB-230 from400': (85.81, 2.862e-07, 25730000000.0),
    'OB-232 float': (7.037, 4.654, 58.02, 383.7),
    'OB-232 climb': (7368.0, 2.458e-05, 2209000000000.0),
    'OB-228 low': (7669.0, 5.178, 5.178, 1.727e-08, 0.001492, 0.04477, 0.5451, 1552000000.0),
    'OB-228 high': (7350.0, 0.006044, 0.006044, 2.016e-11, 1.742e-06, 5.226e-05, 0.0006362, 1812000.0, 105.1, 6.354),
    'OB-228 reuse': (True, True),
    'OB-229 buoyancy': (2.387e-07, 104.9, 104.87),
    'OB-229 anchors': (100.0, 110.0),
    'OB-229 reuse': (True, True),
    'OB-231 wind50': (18.75, 6.254e-08, 0.005404, 5621000000.0),
    'OB-231 wind20': (3.0, 1.001e-08, 0.0008646, 899400000.0),
    'OB-231 reuse': (True, True, True),
}


# Column units in the ledger's order. Dimensionless element counts are
# distinguished from angular scales, physical lengths and class tags.
UNITS = {}
for ly in (4, 20, 100):
    UNITS[f"OB-218 sky{ly}"] = "px px mas elements mas bool"
UNITS.update({
    "OB-218 angles": "mas mas mas",
    "OB-218 approach": "elements elements elements elements elements elements AU elements",
    "OB-219 sampled": "ratio",
    "OB-220 fig4": "m SNR/root-s yr",
    "OB-220 fig5": "SNR/root-s SNR yr yr",
    "OB-221 sun4": "AU SNR/root-s elements elements km/px elements elements km/px",
    "OB-221 optics": "elements elements m elements",
    "OB-221 dwarf": "AU elements elements elements",
    "OB-222 dark": "SNR/root-s elements SNR/root-s elements SNR/root-s elements",
    "OB-222 hold": "m/s kg",
    "OB-223 fall": "AU m ratio m ratio m ratio",
    "OB-223 printed geometry": "m ratio m ratio m ratio",
    "OB-223 ratio": "ratio elements",
    "OB-223 spectrum": "m photons/s SNR/root-s class",
    "OB-224 controls": "ratio photons/s h",
    "OB-224 reach": "ly ly ly mas ly mas bool",
    "OB-225 width57": "deg weight",
    "OB-225 width77": "deg",
    "OB-225 width90": "deg weight weight weight",
    "OB-226 low": "cm cm cm",
    "OB-226 high": "cm cm cm cm",
    "OB-227 orbit": "km/px km/px px",
    "OB-227 region": "m/px",
    "OB-227 landscape": "m/px",
    "OB-227 ground": "cm/px bool bool",
    "OB-227 individual": "cm/px ratio ratio bool bool",
    "OB-228 low": "m/s N m/s² kg/s kg kg kg W",
    "OB-228 high": "m/s N m/s² kg/s kg kg kg W min km/s",
    "OB-228 reuse": "bool bool",
    "OB-229 buoyancy": "kg/m³ km km",
    "OB-229 anchors": "km km",
    "OB-229 reuse": "bool bool",
    "OB-230 from1000": "m/s kg J J/kg",
    "OB-230 from400": "m/s kg J",
    "OB-231 reuse": "bool bool bool",
    "OB-232 float": "mm cm elements elements",
    "OB-232 climb": "m/s kg J",
})
for label in ("sun8p3", "sun20", "sun100"):
    UNITS[f"OB-221 {label}"] = "elements elements km/px elements elements km/px"
for label in ("zero", "below", "equal", "above", "faint"):
    UNITS[f"OB-221 {label}"] = "elements class"
for ly in (4, 10, 20, 50):
    UNITS[f"OB-224 at{ly}"] = "photons/s photons/s SNR turns days" + (" SNR" if ly == 50 else "")
for wind in (50, 20):
    UNITS[f"OB-231 wind{wind}"] = "N kg/s kg W"

# Compatible original table displays, checked at their published precision.
# D2 uses only the full precision checks for OB-218–222. D1, D3–D6 supersede
# discrepant printed entries and SI labels rather than double-rounding them.
DISPLAY = {
    "OB-224 at4": ((2, 67.9, 3), (3, .54, 2)),
    "OB-224 at10": ((0, .386, 3), (1, .374, 3), (2, 26.5, 3), (3, 3.6, 2)),
    "OB-224 at20": ((0, .0964, 3), (1, .124, 3), (2, 12.2, 3), (3, 16.9, 3)),
    "OB-224 at50": ((0, .0154, 3), (1, .0539, 3), (2, 3.38, 3)),
    "OB-224 reach": ((0, 9.2, 2), (1, 25.2, 3), (2, 58.4, 3), (3, 39.8, 3), (4, 82.0, 3)),
    "OB-225 width57": ((0, 76.8, 3),),
    "OB-225 width77": ((0, 67.2, 3),),
    "OB-225 width90": ((0, 60.0, 3),),
    "OB-226 low": ((1, 5.33, 3),),
    "OB-226 high": ((1, 8.14, 3),),
    "OB-227 region": ((0, 977, 3),),
    "OB-227 landscape": ((0, 9.77, 3),),
    "OB-227 ground": ((0, 9.77, 3),),
    "OB-227 individual": ((0, 1.07, 3),),
    "OB-228 low": ((1, 5.18, 3), (4, .00149, 3), (5, .045, 2), (6, .55, 2), (7, 1.55e9, 3)),
    "OB-228 high": ((1, .006, 1), (7, 1.8e6, 2), (8, 105, 3), (9, 6.35, 3)),
    "OB-229 buoyancy": ((1, 104.9, 4),),
}


def rounded_equal(got, want, sf):
    if type(got) not in (float, int) or not m.isfinite(got):
        return False
    if got == 0 or want == 0:
        return got == want
    q = 10**(m.floor(m.log10(abs(got))) - sf + 1)
    rounded = m.copysign(m.floor(abs(got)/q + .5)*q, got)
    return abs(rounded - want) <= 1e-9 * abs(want)


def check(rows):
    failures = 0
    if rows.keys() != EXPECTED.keys() or UNITS.keys() != EXPECTED.keys():
        print("Key mismatch:", rows.keys() ^ EXPECTED.keys(), UNITS.keys() ^ EXPECTED.keys())
        failures += 1
    for name, expected in EXPECTED.items():
        actual = rows.get(name, ())
        units = UNITS.get(name, "").split()
        ok = len(actual) == len(expected) == len(units)
        for i, (got, want, unit) in enumerate(zip(actual, expected, units)):
            if unit == "bool":
                equal = type(got) is bool and got == want
            elif unit == "class":
                equal = type(got) is str and got == want
            elif unit == "days" or want == 0:
                equal = type(got) in (float, int) and got == want
            else:
                sf = 5 if name == "OB-229 buoyancy" and i == 2 else 4
                equal = rounded_equal(got, want, sf)
            ok = ok and equal
        for i, printed, sf in DISPLAY.get(name, ()):
            if i >= len(actual) or not rounded_equal(actual[i], printed, sf):
                print(f"oracle {name}: display FAIL column {i}, expected {printed} ({sf} s.f.)")
                ok = False
        if not ok:
            print(f"oracle {name}: FAIL actual={actual} expected={expected} units={units}")
            failures += 1
    print(f"{len(EXPECTED)} oracle rows, {failures} failed")
    return int(failures != 0)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check",action="store_true")
    parser.add_argument("--root",type=Path,default=Path(__file__).resolve().parents[1],
                        help="game workspace root")
    args=parser.parse_args()
    if not args.root.is_dir():
        parser.error("--root must be an existing directory")
    rows = lens_rows() | surface_rows() | flight_rows()
    if args.check:
        return check(rows)
    for name,values in rows.items():
        print(name, tuple(zip(values, UNITS[name].split())))
    return 0


if __name__=="__main__":
    raise SystemExit(main())
