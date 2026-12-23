"""Draws the matching dark wallpaper: a quiet snowy night in the colours of the lights. Usage: make_wallpaper.py OUT.png [width height]"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, gaussian_filter1d, zoom
W,H=(int(sys.argv[2]),int(sys.argv[3])) if len(sys.argv)>3 else (3600,2338); s=W/3600; r=np.random.default_rng(24)
y,x=np.mgrid[0:H,0:W].astype(np.float32); u,v=x/W,y/H; mix=lambda a,b,t:a+(b-a)*t[...,None]; C=lambda *c:np.array(c,np.float32)/255
img=mix(np.broadcast_to(C(7,9,20),(H,W,3)),np.broadcast_to(C(27,38,72),(H,W,3)),np.clip(v/.8,0,1)**1.5)
def noise(n,w,sig):  # smooth 1D curve
    a=gaussian_filter1d(r.normal(size=n+400),sig)[200:200+n]; a/=np.abs(a).max(); return np.interp(np.linspace(0,n-1,w),np.arange(n),a)
# aurora in the ice / violet / pink of the bulbs
for col,base,amp,h,st in((C(84,176,255),.44,.07,.26,.30),(C(150,100,255),.36,.08,.24,.30),(C(255,96,182),.29,.06,.17,.13)):
    c=base+amp*noise(400,W,45); ray=.72+.28*noise(900,W,7); fade=.35+.65*(noise(300,W,40)*.5+.5); d=c[None]-v
    k=np.where(d>0,np.exp(-d/h*2.4),np.exp(-(d/.022)**2)); img+=(gaussian_filter(k*ray*fade,(6*s,9*s))*st)[...,None]*col
# stars
st=np.zeros((H,W),np.float32); n=1100; X=r.integers(4,W-4,n); Y=(r.random(n)**1.3*H*.66).astype(int)+4; st[Y,X]=r.random(n)**4*9+.7; img+=(gaussian_filter(st,1.1*s)*1.5+gaussian_filter(st,4*s)*2)[...,None]*C(214,228,255)
# snowy hills with pines, far to near
def pine(d,px,py,h,c):
    d.rectangle([px-h*.025,py-h*.1,px+h*.025,py+h*.05],fill=c)
    for k in range(6):
        a=k/6; top=py-h+h*a*.80; w=h*(.09+.235*a); b=top+h*.29; d.polygon([(px,top),(px+w,b),(px+w*.35,b-h*.025),(px,b+h*.015),(px-w*.35,b-h*.025),(px-w,b)],fill=c)
for i,(base,amp,sig,top,bot,tree,cnt,size) in enumerate(((.70,.055,34,(44,58,102),(32,43,80),(25,35,66),110,(50,95)),(.785,.045,48,(56,74,122),(35,47,84),(17,25,50),60,(95,190)),(.885,.035,60,(84,106,160),(32,43,78),(9,14,31),24,(190,400)))):
    line=(base+amp*noise(400,W,sig))*H; m=np.clip(y-line[None],0,1)
    lay=Image.new('L',(W,H),0); d=ImageDraw.Draw(lay)
    for _ in range(cnt):
        px=r.random()
        if i==2: px=px*.27 if r.random()<.55 else 1-px*.24      # keep the middle calm
        px=int(px*(W-1)); pine(d,px,line[px]+8*s,r.uniform(*size)*s,255)
    t=np.asarray(lay.filter(ImageFilter.GaussianBlur((1.6-.5*i)*s)),np.float32)/255; img=mix(img,np.broadcast_to(C(*tree),img.shape),t)
    dp=np.clip((y-line[None])/(H*.12),0,1); snow=mix(np.broadcast_to(C(*top),img.shape),np.broadcast_to(C(*bot),img.shape),dp**.6); rim=np.exp(-np.clip(y-line[None],0,None)/(9*s))[...,None]*C(70,86,120); img=mix(img,snow+rim,m)
    fog=np.exp(-((y-line[None]-H*.05)/(H*.05))**2)*(.10,.08,.0)[i]; img=mix(img,np.broadcast_to(C(70,92,150),img.shape),fog.astype(np.float32))
img*=(1-.30*np.clip((v-.86)/.14,0,1))[...,None]; img*=(1-.35*np.clip((np.abs(u-.5)-.3)/.4,0,1)**2)[...,None]
img=1-np.exp(-img*1.25); img=img+r.normal(0,.0045,(H,W,1)); Image.fromarray((np.clip(img,0,1)*255+.5).astype(np.uint8)).save(sys.argv[1])
