// The Warcamp look's art: draws Media/warcamp-*.blp. Not shipped. From this folder:
//   clang -O3 -ffast-math -Wno-everything -o /tmp/warcamp warcamp.c -lm
//   cd ../Media && seq 0 22 | xargs -n1 -P6 /tmp/warcamp
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
typedef float F; typedef struct{F r,g,b;}V; typedef struct{F h,a;V c;F s,e;}M; // height, alpha, albedo, metal shine, glow
static F cl(F x,F a,F b){return x<a?a:x>b?b:x;} static F mix(F a,F b,F t){return a+(b-a)*t;} static F ss(F a,F b,F x){F t=cl((x-a)/(b-a),0,1);return t*t*(3-2*t);}
static V vm(V a,V b,F t){return (V){mix(a.r,b.r,t),mix(a.g,b.g,t),mix(a.b,b.b,t)};} static V vk(V a,F k){return (V){a.r*k,a.g*k,a.b*k};}
static F hsh(int x,int y,int s){unsigned n=x*374761393u+y*668265263u+s*1274126177u;n=(n^(n>>13))*1274126177u;n^=n>>15;return (n&0xffffff)/(F)0xffffff;}
static int md(int a,int p){if(!p)return a;a%=p;return a<0?a+p:a;}
static F vn(F x,F y,int s,int px){int i=floorf(x),j=floorf(y);F u=x-i,v=y-j;u=u*u*u*(u*(u*6-15)+10);v=v*v*v*(v*(v*6-15)+10);return mix(mix(hsh(md(i,px),j,s),hsh(md(i+1,px),j,s),u),mix(hsh(md(i,px),j+1,s),hsh(md(i+1,px),j+1,s),u),v);}
static int OCT=0; static F fb(F x,F y,int s,int o,int px){o+=OCT;F a=.5,t=0,n=0;for(int i=0;i<o;i++){t+=a*vn(x,y,s+i*17,px);n+=a;a*=.52;x*=2;y*=2;px*=2;}return t/n;}
static M none(){M m;memset(&m,0,sizeof m);return m;}
typedef struct{F ax,ay,bx,by,cx,cy,w,p;}B; // blade: curve, half width, where it is widest
static F prof(F t,F p){return t<p?sqrtf(cl(t/p,0,1))*.55f+.45f*ss(0,p,t):powf(cl(1-(t-p)/(1-p),0,1),.85f);}
static F blade(F x,F y,const B*b,F*tt,F*sd){F best=-1;for(int i=0;i<=110;i++){F t=i/110.f,u=1-t,px=u*u*b->ax+2*u*t*b->bx+t*t*b->cx,py=u*u*b->ay+2*u*t*b->by+t*t*b->cy,w=b->w*prof(t,b->p),q=w-hypotf(x-px,y-py);if(q>best){best=q;*tt=t;F tx=2*u*(b->bx-b->ax)+2*t*(b->cx-b->bx),ty=2*u*(b->by-b->ay)+2*t*(b->cy-b->by);*sd=((x-px)*ty-(y-py)*tx)/(hypotf(tx,ty)*w+.01f);}}return best;}
// blackened steel; e = distance from the edge
static M steel(F x,F y,F h,F e,int s,int px){F n=fb(x/32,y/32,s,5,px/32),f=fb(x/4,y/4,s+3,3,px/4),pit=ss(.62,.80,fb(x/8,y/8,s+7,3,px/8));M m=none();m.a=1;m.h=h+(f-.5)*.55-pit*.7;
 V c=vk((V){.105,.100,.098},.65+.75*n);c=vm(c,(V){.115,.062,.040},ss(.50,.75,fb(x/16,y/16,s+11,4,px/16))*.55);F w=ss(1.7,.2,e)*(.30+.70*ss(.38,.66,f*.5+n*.5));c=vm(c,(V){.50,.475,.44},w*.75);m.c=c;m.s=(.55+.75*n)*(1-.6*pit);return m;}
static M hornm(F x,F y,F h,F e,F t,F sd,int s){M m=none();m.a=1;F st=fb(sd*5+7,t*5,s,3,0),rg=fb(t*22,sd*.8,s+4,2,0),n=fb(x/12,y/12,s+8,4,0);m.h=h+(st-.5)*1.5+(rg-.5)*1.1*(1-t);V c=vm((V){.070,.055,.046},(V){.36,.305,.245},ss(.10,1.05,t+(n-.5)*.3));m.c=vk(c,.62+.7*st*(.6+.8*n));m.s=.30;return m;}
static void over(M*r,M m,F lift){ if(m.a<=0)return;m.h+=lift;*r=m;}
static void put(M*r,F x,F y,B b,F slope,F lift,int horn,int s){F t,sd,e=blade(x,y,&b,&t,&sd);if(e<=0)return;F h=horn?sqrtf(cl(e*(2*b.w*prof(t,b.p)-e),0,1e4))*1.05f:e*slope;over(r,horn?hornm(x,y,h,e,t,sd,s):steel(x,y,h,e,s,0),lift);}
typedef M(*Fn)(F,F);
static void blur(F*a,int w,int h,int r,int wx,int wy){F*t=malloc(sizeof(F)*w*h);for(int p=0;p<2;p++){for(int y=0;y<h;y++){double s=0;
#define AX(i) a[y*w+(wx?((i)%w+w)%w:(i)<0?0:(i)>=w?w-1:(i))]
 for(int i=-r;i<=r;i++)s+=AX(i);for(int x=0;x<w;x++){t[y*w+x]=s/(2*r+1);s+=AX(x+r+1)-AX(x-r);}}
#define AY(i) t[(wy?((i)%h+h)%h:(i)<0?0:(i)>=h?h-1:(i))*w+x]
 for(int x=0;x<w;x++){double s=0;for(int i=-r;i<=r;i++)s+=AY(i);for(int y=0;y<h;y++){a[y*w+x]=s/(2*r+1);s+=AY(y+r+1)-AY(y-r);}}}free(t);}
static F SHARP=1.25f,GAIN=.07f; // for the smaller versions of the metal

// 256 colors that suit the image best (k-means on a sample)
static void palette(unsigned char*u,int n,unsigned char*pal){enum{K=16384};static int P[K][3],C[256][3];int m=0;for(int i=0;i<K*60&&m<K;i++){int j=(int)(hsh(i,7,77)*(n-1));unsigned char*d=u+4*j;if(d[3]<8)continue;for(int c=0;c<3;c++)P[m][c]=d[c];m++;}
 for(int k=0;k<256;k++)for(int c=0;c<3;c++)C[k][c]=m?P[(int)(hsh(k,9,78)*(m-1))][c]:0;
 for(int it=0;it<10;it++){static long q[256][4];memset(q,0,sizeof q);for(int i=0;i<m;i++){int b=0,bd=1<<30;for(int k=0;k<256;k++){int x=P[i][0]-C[k][0],y=P[i][1]-C[k][1],z=P[i][2]-C[k][2],e=x*x+y*y+z*z;if(e<bd)bd=e,b=k;}for(int c=0;c<3;c++)q[b][c]+=P[i][c];q[b][3]++;}
  for(int k=0;k<256;k++)if(q[k][3])for(int c=0;c<3;c++)C[k][c]=(q[k][c]+q[k][3]/2)/q[k][3];else for(int c=0;c<3;c++)C[k][c]=m?P[(int)(hsh(k,it,79)*(m-1))][c]:0;}
 for(int k=0;k<256;k++){for(int c=0;c<3;c++)pal[4*k+c]=C[k][c];pal[4*k+3]=255;}}
static int nearest(unsigned char*d,unsigned char*pal){static int key[65536],val[65536];unsigned v=d[0]|d[1]<<8|d[2]<<16,h=(v*2654435761u)>>16;if(key[h]==(int)v+1)return val[h];int b=0,bd=1<<30;for(int k=0;k<256;k++){int x=d[0]-pal[4*k],y=d[1]-pal[4*k+1],z=d[2]-pal[4*k+2],e=x*x+y*y+z*z;if(e<bd)bd=e,b=k;}key[h]=v+1;val[h]=b;return b;}
// res: output pixels per art pixel (.5, 1, 2). Written as BLP2, 256 colors and separate alpha, with
// all its smaller versions: the client shows most of this at a third of its size.
static void out(const char*name,int W,int H,F res,Fn f,int wx,int wy,F shadow,int flat){int S=res>1?8:4,z=S/4,w=W*S,h=H*S;size_t N=(size_t)w*h;M*b=malloc(sizeof(M)*N);F*hb=malloc(4*N),*hs=malloc(4*N),*al=malloc(4*N);
 for(int y=0;y<h;y++)for(int x=0;x<w;x++){M m=f((x+.5f)/S,(y+.5f)/S);b[y*w+x]=m;hb[y*w+x]=hs[y*w+x]=m.a>0?m.h:0;al[y*w+x]=m.a>.5;}
 blur(hs,w,h,res>1?2:2,wx,wy);if(!flat){blur(hb,w,h,16*z,wx,wy);blur(al,w,h,9*z,wx,wy);}
 int D=S/res,OW=W*res,OH=H*res,up=6*z;F*o=malloc(16*(size_t)OW*OH);for(int Y=0;Y<OH;Y++)for(int X=0;X<OW;X++){F r=0,g=0,bl=0,a=0;for(int j=0;j<D;j++)for(int i=0;i<D;i++){int x=X*D+i,y=Y*D+j,I=y*w+x;M*m=&b[I];
  F sh=0;if(shadow>0){int sy=y-up<0?(wy?y-up+h:0):y-up;sh=cl(al[sy*w+x]*1.35f,0,1)*shadow;}
  if(m->a<=0){a+=sh;continue;}
  F R,G,Bb;if(flat){R=m->c.r;G=m->c.g;Bb=m->c.b;}else{int xa=wx?(x-1+w)%w:x>0?x-1:x,xb=wx?(x+1)%w:x<w-1?x+1:x,ya=wy?(y-1+h)%h:y>0?y-1:y,yb=wy?(y+1)%h:y<h-1?y+1:y;
  F nx=-(hs[y*w+xb]-hs[y*w+xa])*S*.5f*.85f,ny=-(hs[yb*w+x]-hs[ya*w+x])*S*.5f*.85f,l=1/sqrtf(nx*nx+ny*ny+1);nx*=l;ny*=l;F nz=l;
  F d=cl(nx*-.42f+ny*-.70f+nz*.40f,0,1),nh=cl(nx*-.24f+ny*-.42f+nz*.875f,0,1),ao=cl(1+(m->h-hb[I])*.045f,.35,1.15);
  F sky=ss(.05,.95,-ny*.8f-nx*.35f)*.17f,sp=(powf(nh,9)*.10f+powf(nh,48)*.34f+sky)*m->s,rim=ss(.35,.95,ny*.9f+nx*.3f)*.045f*m->s;
  F k=(.42f+1.75f*d);R=(m->c.r*k+sp*.98f)*ao+rim*1.5f;G=(m->c.g*k+sp*.96f)*ao+rim*.55f;Bb=(m->c.b*k+sp*.93f)*ao+rim*.2f;
  R+=m->e*1.0f;G+=m->e*.34f;Bb+=m->e*.07f;}
  F q=m->a+(1-m->a)*sh;r+=m->a*cl(R,0,1);g+=m->a*cl(G,0,1);bl+=m->a*cl(Bb,0,1);a+=q;}
  F*p=o+4*(Y*OW+X),n=D*D;p[0]=bl/n;p[1]=g/n;p[2]=r/n;p[3]=a/n;}
 int solid=1;for(int i=0;i<OW*OH;i++)if(o[4*i+3]<.999f){solid=0;break;}int bp=solid?1:2;
 char fn[99];sprintf(fn,"warcamp-%s.blp",name);FILE*q=fopen(fn,"wb");unsigned hd[37]={0x32504c42,1,1|(solid?0:8)<<8|8<<16|1<<24,OW,OH},pos=148+1024;int mw=OW,mh=OH,n=0;
 for(;;n++){hd[5+n]=pos;hd[21+n]=mw*mh*bp;pos+=mw*mh*bp;if(mw==1&&mh==1)break;mw=mw>1?mw/2:1;mh=mh>1?mh/2:1;}
 fwrite(hd,1,148,q);unsigned char pal[1024]={0};mw=OW;mh=OH;
 for(int lv=0;;lv++){unsigned char*u=malloc(mw*mh*4);for(int y=0;y<mh;y++)for(int x=0;x<mw;x++){F*p=o+4*(y*mw+x),v[4];
   // shrunk ones are sharpened a little: thin edges stay edges
   for(int c=0;c<4;c++){v[c]=p[c];if(lv&&c<3&&mw>8&&mh>8){F t=0;for(int k=0;k<4;k++){int X=x+(k==0)-(k==1),Y=y+(k==2)-(k==3);X=wx?(X+mw)%mw:X<0?0:X>=mw?mw-1:X;Y=wy?(Y+mh)%mh:Y<0?0:Y>=mh?mh-1:Y;t+=o[4*(Y*mw+X)+c];}v[c]=cl((p[c]+SHARP*(p[c]-t/4))*(1+GAIN*(lv<2?lv:2)),0,p[3]);}}
   F a=v[3];unsigned char*d=u+4*(y*mw+x);if(a<=0){// nothing here: the color next to it, so edges don't darken
     F t[3]={0},ta=0;for(int j=-2;j<=2;j++)for(int i=-2;i<=2;i++){int X=x+i,Y=y+j;if(X<0||Y<0||X>=mw||Y>=mh)continue;F*g=o+4*(Y*mw+X);ta+=g[3];for(int c=0;c<3;c++)t[c]+=g[c];}for(int c=0;c<3;c++)d[c]=ta>0?cl(t[c]/ta,0,1)*255:0;d[3]=0;}
   else{for(int c=0;c<3;c++)d[c]=cl(v[c]/a,0,1)*255+.5f;d[3]=cl(a,0,1)*255+.5f;}}
  if(!lv){palette(u,mw*mh,pal);fwrite(pal,1,1024,q);}unsigned char*ix=malloc(mw*mh);for(int i=0;i<mw*mh;i++)ix[i]=nearest(u+4*i,pal);fwrite(ix,1,mw*mh,q);if(!solid){for(int i=0;i<mw*mh;i++)ix[i]=u[4*i+3];fwrite(ix,1,mw*mh,q);}free(ix);free(u);if(mw==1&&mh==1)break;int nw=mw>1?mw/2:1,nh=mh>1?mh/2:1;F*t=malloc(16*nw*nh);
  for(int y=0;y<nh;y++)for(int x=0;x<nw;x++)for(int c=0;c<4;c++){int x1=mw>1?2*x+1:x*2%mw,y1=mh>1?2*y+1:0,x0=mw>1?2*x:0,y0=mh>1?2*y:0;t[4*(y*nw+x)+c]=(o[4*(y0*mw+x0)+c]+o[4*(y0*mw+x1)+c]+o[4*(y1*mw+x0)+c]+o[4*(y1*mw+x1)+c])/4;}
  free(o);o=t;mw=nw;mh=nh;}
 fclose(q);free(b);free(o);free(hb);free(hs);free(al);}
// ---- bands: one flat strap of hammered iron, its edges worn bright; a shadow inside
static F dent(F x,F y,int s,int px){F b=99;int i=floorf(x/(px?512.f/px:26)),j=floorf(y/20);for(int q=-1;q<=1;q++)for(int p=-1;p<=1;p++){int X=i+p,W=px?md(X,px):X;F cx=(X+.2f+.6f*hsh(W,j+q,s))*(px?512.f/px:26),cy=(j+q+.2f+.6f*hsh(W,j+q,s+1))*20,d=hypotf((x-cx)*.8f,y-cy);if(d<b)b=d;}return fminf(b,14)*fminf(b,14)*.006f;} // hammer marks: shallow bowls
static M strap(F x,F y,F e,int s,int px){M m=steel(x,y,0,e,s,px);m.h+=fminf(e,2.1f)*1.5f+fminf(dent(x,y,s+60,px),1.6f);m.c=vm(m.c,(V){.175,.168,.160},.55f);m.c=vm(m.c,(V){.58,.55,.51},ss(2.4,.3,e)*.7f);m.s*=.8f;return m;}
static M band(F u,F v,int s){F j=(fb(u/32,s,s+1,2,16)-.5)*1.1;F e=fminf(v-(4+j),15.5f+j*.5f-v);if(e>0)return strap(u,v,e,s,20);M m=none();if(v>10&&v<20.5f){m.a=ss(20.5f,15.5f,v)*.8f;m.c=(V){.012,.011,.010};m.h=-2;}return m;}
static M edgeh(F x,F y){return y<64?band(x,y,11):band(x,128-y,23);} static M edgev(F x,F y){return x<64?band(y,x,31):band(y,128-x,47);}
static void rivet(M*r,F x,F y,F cx,F cy,F R,int s){F d=hypotf(x-cx,y-cy);if(d<R+1.6f&&d>=R)r->c=vk(r->c,.35f);if(d<R){M m=steel(x,y,0,R-d,s,0);m.h=r->h+sqrtf(R*R-d*d)*1.1f;m.c=vm(m.c,(V){.34,.325,.30},.6f);r->h=m.h;r->c=m.c;r->s=m.s;}}
// ---- corner: a cut plate over the two straps, one rivet
static M cornq(F x,F y,int s){M r=none();F X=x-48,Y=y-48,v=fminf(X,Y),u=fmaxf(X,Y);if(v>=0&&u<=80)r=band(u+s*37,v,s);
 F e=fminf(v-.6f,35-u);e=fminf(e,(X+Y-7)*.7071f);e=fminf(e,(47-X-Y)*.7071f);
 if(e>0){r=strap(x,y,e,s+90,0);r.c=vk(r.c,.86f);r.h+=4;rivet(&r,x,y,61.5f,61.5f,6.6f,s+95);}
 else if(e>-3.2f&&r.a>0)r.c=vk(r.c,.40f);
 return r;}
static M corner(F x,F y){int q=(x>=128)+2*(y>=128);return cornq(x>=128?256-x:x,y>=128?256-y:y,91+q*13);}
// ---- small frames: the same strap, pale so they can be tinted
static M thin(F x,F y){F X=fminf(x,128-x),Y=fminf(y,128-y),v=fminf(X,Y);M m=none();if(X+Y<7)return m;F e=fminf(fminf(v-1.5f,9.4f-v),(X+Y-6.5f)*.7071f);if(v>13.5f||v<=1.5f)return m;m.a=1;
 if(v>9.4f){m.c=(V){.03,.029,.028};m.h=-1;m.a=ss(13.5,9.4,v)*.9;return m;}if(e<=0)return none();F n=fb(x/14,y/14,80,3,0);m.h=fminf(e*1.25f,3.2f);m.c=vk((V){.37,.36,.345},.72+.56*n);m.c=vm(m.c,(V){.66,.64,.61},ss(1.9,.3,e)*.6);m.s=.5;return m;}
// ---- title cloth: dark oxblood, worn towards the lower edge
static V oxb(F x,F y,F*h){F q=(fb(x/32,y/30,221,3,16)-.5f)*2.2f,n=fb(x/32+q,y/24+q*.7f,201,6,16)*.75f+.25f*fb(x/8,y/5,231,3,64),f=fb(x/32,y/170+3,211,3,16),w=(sinf(x*2.945243f)*sinf(y*2.9f));*h=f*7+n*2.4+w*.10f;V c=vm((V){.050,.017,.016},(V){.150,.032,.027},ss(.28,.74,n));c=vm(c,(V){.036,.025,.022},ss(.50,.80,fb(x/16+q,y/13+q,207,5,32))*.55);return vk(c,.88+.10*w+.24*(f-.5));}
static M cloth(F x,F y){M m=none();F h;m.c=oxb(x,y,&h);m.h=h;m.a=1;m.c=vk(m.c,mix(.5,1.12,ss(0,30,y))*mix(.55,1,ss(64,40,y)));return m;}
static M hem(F x,F y){F L=9+fb(x/16,0,301,4,32)*17-9*powf(ss(.52,.86,fb(x/8,2,303,3,64)),1.3);F fr=fb(x/2,y/14,310,2,256);L-=fr*5;if(y>L)return none();M m=none();F h;m.c=vk(oxb(x,y+58,&h),.72);m.h=h+fminf(L-y,3)*.4;m.a=ss(0,2.2,L-y)*.97;return m;}
// ---- panel: dark worn leather. Repeats both ways, shown at its own size
static F vp(F x,F y,int s,int p){int i=floorf(x),j=floorf(y);F u=x-i,v=y-j;u=u*u*(3-2*u);v=v*v*(3-2*v);
#define Q(a,b) hsh(md(a,p),md(b,p),s)
 return mix(mix(Q(i,j),Q(i+1,j),u),mix(Q(i,j+1),Q(i+1,j+1),u),v);}
static F fp(F x,F y,int s,int o,int p){F a=.5,t=0,n=0;for(int i=0;i<o;i++){t+=a*vp(x*p/512,y*p/512,s+i,p);n+=a;a*=.5;p*=2;}return t/n;}
#define Q2(a,b,s) hsh(md(a,P),md(b,P),s)
static M hide(F x,F y){M m=none();m.a=1;F X=x+(fp(x,y,430,3,16)-.5f)*14,Y=y+(fp(x,y,434,3,16)-.5f)*14;int P=108;F c=512.f/P,a=9,b=9;int i=floorf(X/c),j=floorf(Y/c);
 for(int q=-1;q<=1;q++)for(int p=-1;p<=1;p++){F cx=(i+p+.15f+.7f*Q2(i+p,j+q,440))*c,cy=(j+q+.15f+.7f*Q2(i+p,j+q,441))*c,d=hypotf(X-cx,Y-cy)/c;if(d<a){b=a;a=d;}else if(d<b)b=d;}
 F gr=ss(0,.42f,b-a),n=fp(x,y,401,5,4),w=ss(.50,.72,fp(x,y,415,4,8));                          // pebbles, tone, rubbed spots
 m.h=gr*.62f*(1-.6f*w)+n*6;V k=vm((V){.052,.045,.041},(V){.094,.080,.070},ss(.28,.72,n));k=vm(k,(V){.120,.096,.080},w*.45f);k=vk(k,.84f+.16f*gr);
 F sc=0;for(int z=0;z<14;z++){F ax=hsh(z,1,50)*512,ay=hsh(z,2,50)*512,an=-.5+hsh(z,3,50)*.9+(z%5==0?1.4:0),L=40+hsh(z,4,50)*80,dx=cosf(an),dy=sinf(an);F ox=x-ax,oy=y-ay;ox-=512*roundf(ox/512);oy-=512*roundf(oy/512);F t=ox*dx+oy*dy+L/2,d=fabsf(ox*dy-oy*dx+sinf(t*.04)*2);if(t>0&&t<L)sc=fmaxf(sc,ss(1.1,.2,d)*sinf(3.14*t/L)*(.3+.6*hsh(z,5,50)));}
 k=vm(k,(V){.20,.165,.14},sc*.4);m.h-=sc*.7;m.c=k;return m;}
// ---- bar fill: greyscale, thick and slow like blood in glass
static M bar(F x,F y){M m=none();m.a=1;F q=y/32,n=fb(x/42+fb(x/30,y/14,520,2,0)*1.3,y/11,501,5,0);F k=.66+.30*powf(cl(1-fabsf(q-.30)/.42,0,1),1.4)-.24*ss(.55,1,q)+(n-.5)*.42;k+=.16*ss(2.6,1.2,fabsf(y-3.4));if(y<1.6)k*=.7;m.c=(V){k*.92,k*.92,k*.92};return m;}
// ---- casing: the strap again, ending in a riveted plate
static M casey(F x,F y){F v=y<64?40-y:y-88;F j=(fb(x/32,y<64,601,2,16)-.5)*.8;F e=fminf(v-.4f,10.2f+j-v);if(e<=0)return none();return strap(x,y,e,603,20);}
static M cap(F x,F y,int s){M r=none();if(x>=86)r=casey(x,y);F Y=fabsf(y-64),X=fabsf(x-81);
 F e=fminf(11.5f-X,37-Y);e=fminf(e,(11.5f+37-9-X-Y)*.7071f);F n=(24-Y*1.25f-(80-x))*.62f;if(x<80&&n>e)e=n;          // plate, blunt point
 if(e>0){r=strap(x,y,e,s,0);r.h+=3;rivet(&r,x,y,81,40,4.6f,s+3);rivet(&r,x,y,81,88,4.6f,s+4);}
 if(x>91.5&&y>40.4&&y<87.6)return none();return r;}
static M capl(F x,F y){return cap(x,y,611);} static M capr(F x,F y){return cap(128-x,y,633);}
static int BS=500; // which blood: 0, 100, ... all differ
 static F bloodh(F x,F y){F a=(fb(x/70,y/34,801+BS,2,0)-.5f)*80,b=(fb(x/80+7,y/44,802+BS,2,0)-.5f)*44;
 F q=fb((x+a)/54,(y+b)/16,803+BS,2,0),w=2*vn((x+a*1.2f)/80,(y+b*1.3f)/20,804+BS,0)-1,v=1-sqrtf(w*w+.012f);return q*13+powf(cl(v,0,1),3)*4.5f;} // slow swells and the strands between them
static M blood(F x,F y){M m=none();m.a=1;F e=.6f,h=bloodh(x,y),nx=-(bloodh(x+e,y)-bloodh(x-e,y))/(2*e)*.8f,ny=-(bloodh(x,y+e)-bloodh(x,y-e))/(2*e)*.8f,l=1/sqrtf(nx*nx+ny*ny+1);nx*=l;ny*=l;
 F d=cl(nx*-.35f+ny*-.65f+l*.62f,0,1),nh=cl(nx*-.22f+ny*-.45f+l*.866f,0,1),q=y/64;
 F k=.30f+.44f*d*d+powf(nh,30)*.46f;                       // body, wet highlight
 k*=mix(1.12f,.70f,ss(.25f,1,q));k*=mix(.55f,1,ss(0,5,y))*mix(.6f,1,ss(64,58,y));k*=1.2f;m.c=(V){k,k,k};return m;}
// ---- rage: a dark crust split by heat; mana: light rippling through deep water. In their own colors
static F ridge(F x,F y,int s){F a=(fb(x/44,y/22,s,3,0)-.5f)*34,b=(fb(x/44+5,y/22,s+20,3,0)-.5f)*22,w=2*fb((x+a)/30,(y+b)/13,s+40,2,0)-1;return 1-sqrtf(w*w+.0006f);}
static M rage(F x,F y){M m=none();m.a=1;F q=y/32,r1=ridge(x,y,850),r2=ridge(x*1.7f+90,y*1.7f+40,870),n=fb(x/26,y/12,880,4,0),hot=ss(.35f,.7f,fb(x/60,y/26,885,2,0));
 F g=powf(cl(r1,0,1),7),c=powf(cl(r1,0,1),26)*(.55f+.45f*hot)+powf(cl(r2,0,1),30)*.35f*hot;V k=vm((V){.27,.045,.028},(V){.45,.085,.045},n);k=vm(k,(V){.66,.17,.055},g*.8f);k=vm(k,(V){1.,.60,.20},cl(c,0,1));
 k=vk(k,mix(1.10f,.74f,ss(.3f,1,q))*mix(.5f,1,ss(0,3,y))*mix(.6f,1,ss(32,29,y)));m.c=k;return m;}
static M mana(F x,F y){M m=none();m.a=1;F q=y/32,r1=ridge(x*.8f,y*.8f,900),r2=ridge(x*1.4f+50,y*1.4f+20,920),n=fb(x/50,y/18,930,3,0);
 F g=powf(cl(r1,0,1),5)*.55f+powf(cl(r2,0,1),7)*.30f,c=powf(cl(r1,0,1),20)*powf(cl(r2,0,1),2);V k=vm((V){.055,.105,.25},(V){.12,.23,.47},n);k=vm(k,(V){.26,.47,.74},g);k=vm(k,(V){.72,.88,1.},cl(c*.8f,0,1));
 k=vk(k,mix(1.12f,.72f,ss(.25f,1,q))*mix(.5f,1,ss(0,3,y))*mix(.6f,1,ss(32,29,y)));m.c=k;return m;}
// ---- debuffs, by what they are
static M fin(V k,F y){M m=none();m.a=1;F q=y/32;m.c=vk(k,mix(1.12f,.72f,ss(.25f,1,q))*mix(.5f,1,ss(0,3,y))*mix(.6f,1,ss(32,29,y)));return m;}
static void cells(F x,F y,F c,int s,F*a,F*b,F*id){*a=*b=9;int i=floorf(x/c),j=floorf(y/c);for(int q=-1;q<=1;q++)for(int p=-1;p<=1;p++){F d=hypotf(x/c-(i+p+.1f+.8f*hsh(i+p,j+q,s)),y/c-(j+q+.1f+.8f*hsh(i+p,j+q,s+1)));if(d<*a){*b=*a;*a=d;*id=hsh(i+p,j+q,s+2);}else if(d<*b)*b=d;}}
static M poison(F x,F y){F a=(fb(x/50,y/20,950,3,0)-.5f)*30,n=fb((x+a)/40,(y+a*.6f)/13,951,3,0);V k=vm((V){.055,.135,.035},(V){.24,.43,.09},ss(.28f,.72f,n)); // slime and its bubbles
 for(int z=0;z<2;z++){F c=z?9:17;int i=floorf(x/c),j=floorf(y/c);for(int q=-1;q<=1;q++)for(int p=-1;p<=1;p++){int X=i+p,Y=j+q;if(hsh(X,Y,955+z*9)<.70f)continue;F R=c*(.16f+.26f*hsh(X,Y,956+z*9)),cx=(X+.2f+.6f*hsh(X,Y,957+z*9))*c,cy=(Y+.2f+.6f*hsh(X,Y,958+z*9))*c,d=hypotf(x-cx,y-cy);
  if(d<R+.7f){F rim=ss(R*.45f,R,d)*ss(R+.7f,R,d);k=vm(k,(V){.52,.78,.20},rim*.8f);if(d<R*.8f)k=vk(k,.93f);F h=hypotf(x-cx+R*.38f,y-cy+R*.4f);k=vm(k,(V){.90,1.,.62},ss(R*.34f,R*.1f,h)*.9f);}}}return fin(k,y);}
static M shadow(F x,F y){F a=(fb(x/60,y/26,970,3,0)-.5f)*70,b=(fb(x/60+4,y/26,971,3,0)-.5f)*36,n=fb((x+a)/46,(y+b)/15,972,4,0),w=powf(cl(ridge((x+a*.5f)*.7f,(y+b*.4f)*.8f,975),0,1),4); // smoke
 V k=vm((V){.125,.055,.185},(V){.32,.14,.45},ss(.30f,.72f,n));k=vm(k,(V){.60,.36,.80},w*ss(.35f,.7f,n)*.75f);return fin(k,y);}
static M frost(F x,F y){F X=x+y*.55f,a,b,id;cells(X,y*1.25f,19,980,&a,&b,&id);F e=b-a,n=fb(x/12,y/12,985,3,0),st=fb(x/3+y/5,y/16,986,2,0);V k=vm((V){.13,.27,.41},(V){.36,.58,.73},cl(id*.8f+(n-.5f)*.5f+(.5f-a)*.35f,0,1)); // cracked ice
 k=vk(k,.86f+.28f*st);k=vm(k,(V){.90,.98,1.},ss(.10f,.0f,e)*.85f);k=vm(k,(V){.70,.87,.96},ss(.26f,.08f,e)*.25f);return fin(k,y);}
static M holy(F x,F y){F u=x+y*.7f,r1=fb(u/13,.5f,990,3,0),r2=fb((x-y*.5f)/29,.5f,992,2,0),n=fb(x/40,y/14,994,3,0);F g=ss(.38f,.75f,r1)*.65f+ss(.4f,.75f,r2)*.45f;V k=vm((V){.36,.22,.055},(V){.62,.43,.13},n);k=vm(k,(V){.98,.84,.46},cl(g,0,1)*.75f); // shafts of light, motes
 F c=15;int i=floorf(x/c),j=floorf(y/c);for(int q=-1;q<=1;q++)for(int p=-1;p<=1;p++){if(hsh(i+p,j+q,996)<.6f)continue;F d=hypotf(x-(i+p+hsh(i+p,j+q,997))*c,y-(j+q+hsh(i+p,j+q,998))*c);k=vm(k,(V){1.,.97,.82},ss(2.0f,.4f,d)*.9f);}return fin(k,y);}
static M arcane(F x,F y){F r1=ridge(x*.75f,y*.9f,1000),r2=ridge(x*1.3f+70,y*1.2f,1010),n=fb(x/46,y/16,1015,3,0);V k=vm((V){.17,.06,.28},(V){.40,.17,.55},n);k=vm(k,(V){.80,.42,.86},powf(cl(r1,0,1),7)*.65f);k=vm(k,(V){1.,.80,1.},powf(cl(r1,0,1),30)*.8f+powf(cl(r2,0,1),34)*.35f); // threads and sparks
 F c=17;int i=floorf(x/c),j=floorf(y/c);for(int q=-1;q<=1;q++)for(int p=-1;p<=1;p++){if(hsh(i+p,j+q,1020)<.6f)continue;F X=fabsf(x-(i+p+hsh(i+p,j+q,1021))*c),Y=fabsf(y-(j+q+hsh(i+p,j+q,1022))*c);k=vm(k,(V){1.,.92,1.},cl(ss(3.4f,0,X+Y*5)+ss(3.4f,0,Y+X*5),0,1));}return fin(k,y);}
static F ironh(F x,F y){F r1=ridge(x*.62f+30,y*.7f,1030);return -7*powf(cl(r1,0,1),16)*ss(.40f,.56f,fb(x/50,y/24,1035,2,0))-dent(x*1.2f,y*1.4f,1040,0)*-1.1f+fb(x/3,y/24,1041,2,0)*.5f;}
static M iron(F x,F y){F e=.5f,h=ironh(x,y),nx=-(ironh(x+e,y)-ironh(x-e,y))*.9f,ny=-(ironh(x,y+e)-ironh(x,y-e))*.9f,l=1/sqrtf(nx*nx+ny*ny+1),d=cl((nx*-.42f+ny*-.70f+.58f)*l,0,1),nh=cl((nx*-.24f+ny*-.42f+.875f)*l,0,1); // a plate giving way
 F cr=powf(cl(ridge(x*.62f+30,y*.7f,1030),0,1),16)*ss(.40f,.56f,fb(x/50,y/24,1035,2,0)),n=fb(x/20,y/14,1045,4,0);V k=vm((V){.30,.27,.24},(V){.46,.42,.375},n);k=vm(k,(V){.38,.20,.11},ss(.52f,.75f,fb(x/24+8,y/12,1047,4,0))*.55f);k=vk(k,.45f+.95f*d);F sp=powf(nh,30)*.22f;k.r+=sp;k.g+=sp*.97f;k.b+=sp*.92f;k=vm(k,(V){.035,.028,.024},cl(cr*1.3f,0,1));return fin(k,y);}
// ---- casts: a forged plate, glyphs of our own burning in it. Greyscale: its color tells the cast's state
static F seg(F x,F y,const F*g){F dx=g[2]-g[0],dy=(g[3]-g[1]),t=cl(((x-g[0])*dx+(y-g[1])*dy)/(dx*dx+dy*dy),0,1);return hypotf(x-g[0]-t*dx,y-g[1]-t*dy);}
static const F GL[7][5][4]={{{0,0,3,20},{3,20,11,13},{3,9,11,2}},{{6,0,6,20},{0,6,6,12},{12,6,6,12},{1,20,11,20}},{{0,2,10,2},{10,2,2,11},{2,11,11,19}},{{0,0,0,14},{5,3,5,20},{10,0,10,14},{0,8,10,8}},{{6,0,0,10},{0,10,6,20},{6,20,12,10},{5,10,12,10}},{{0,20,5,0},{5,0,11,20},{8,9,13,3}},{{0,4,12,0},{6,2,6,13},{6,13,0,20},{6,13,12,20}}};
static F glyph(F x,F y){F c=25,best=99;int i=floorf(x/c);for(int p=-1;p<=1;p++){int k=(int)(hsh(i+p,1,1100)*6.99f);if(hsh(i+p,2,1100)<.08f)continue;F X=x-(i+p)*c-5-3*hsh(i+p,3,1100),Y=y-6;for(int g=0;g<5;g++){const F*q=GL[k][g];if(q[0]==q[2]&&q[1]==q[3])continue;F d=seg(X,Y,q);if(d<best)best=d;}}return best;}
static M cast(F x,F y){F d=glyph(x+(fb(x/5,y/5,1110,2,0)-.5f)*1.6f,y+(fb(x/5,y/5,1111,2,0)-.5f)*1.6f),n=fb(x/30,y/10,1115,4,0),st=fb(x/40,y/2.2f,1116,2,0),hot=.82f+.36f*fb(x/36,y/20,1118,2,0);
 F k=.30f+.20f*n+.10f*st;k*=mix(1.15f,.74f,ss(.2f,1,y/32));k*=mix(1,.62f,ss(3.4f,1.7f,d)*ss(.9f,1.7f,d));k+=.17f*ss(8,1,d)*hot;k=mix(k,fminf(1,1.02f*hot),ss(2.0f,.95f,d));k*=mix(.55f,1,ss(0,3,y))*mix(.6f,1,ss(32,29,y));M m=none();m.a=1;m.c=(V){k,k,k};return m;}
static M bar2(F x,F y){return bar(x/2,y);} // status bars can't use the smaller versions: only wider
int main(int c,char**v){if(c>2)BS=atoi(v[2]);switch(atoi(v[1])){
case 0:out("edge-h",512,128,1,edgeh,1,0,0,0);break; case 1:out("edge-v",128,512,1,edgev,0,1,0,0);break;
case 2:out("corner",256,256,1,corner,0,0,0,0);break; 
case 4:out("thin",128,128,1,thin,0,0,0,0);break; case 5:OCT=1;SHARP=.5f;GAIN=0;out("title",512,64,2,cloth,1,0,0,0);break;
case 6:SHARP=.5f;GAIN=0;out("hem",512,32,1,hem,1,0,0,0);break; case 7:SHARP=.5f;GAIN=0;out("panel",512,512,1,hide,1,1,0,0);break;
case 8:OCT=1;SHARP=.5f;GAIN=0;out("bar",512,32,1,bar2,0,0,0,1);break; case 9:out("mid",512,128,1,casey,1,0,.4,0);break;
case 10:out("cap-left",128,128,1,capl,0,0,.45,0);break; case 11:out("cap-right",128,128,1,capr,0,0,.45,0);break;
case 13:SHARP=.6f;GAIN=0;out("blood",512,64,1,blood,0,0,0,1);break;
case 14:SHARP=.6f;GAIN=0;out("rage",512,32,1,rage,0,0,0,1);break; case 15:SHARP=.6f;GAIN=0;out("mana",512,32,1,mana,0,0,0,1);break;
case 16:SHARP=.6f;GAIN=0;out("poison",512,32,1,poison,0,0,0,1);break; case 17:SHARP=.6f;GAIN=0;out("shadow",512,32,1,shadow,0,0,0,1);break; case 18:SHARP=.6f;GAIN=0;out("frost",512,32,1,frost,0,0,0,1);break; case 19:SHARP=.6f;GAIN=0;out("holy",512,32,1,holy,0,0,0,1);break; case 20:SHARP=.6f;GAIN=0;out("arcane",512,32,1,arcane,0,0,0,1);break; case 21:SHARP=.6f;GAIN=0;out("iron",512,32,1,iron,0,0,0,1);break; case 22:SHARP=.8f;GAIN=.05f;out("cast",512,32,1,cast,0,0,0,1);break;}}
