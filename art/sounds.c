// OxUI's own sounds, made from scratch. Not shipped. From this folder:
//   clang -O2 -o /tmp/sounds sounds.c -lm && cd /tmp && ./sounds
//   for s in slash lubdub drum anvil; do ffmpeg -y -i $s.wav -c:a libmp3lame -q:a 3 $s.mp3; done   (then into ../Media, as sound-*.mp3)
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
#define SR 44100
#define N (SR*3)
typedef double D;
static D b[N];static unsigned sd=1;static D rnd(){sd=sd*1664525u+1013904223u;return (int)sd/2147483648.0;}
static D env(D t,D a,D d){return t<0?0:t<a?t/a:exp(-(t-a)/d);}
// a band of noise that moves: center f0 to f1 over len, width by q
static void whoosh(D at,D len,D f0,D f1,D q,D g,D peak){D lo=0,bp=0;for(int i=0;i<len*SR;i++){D t=i/(D)SR/len,f=f0*pow(f1/f0,t),k=2*sin(M_PI*fmin(f,SR/6.5)/SR),hp=rnd()-lo-bp/q;bp+=k*hp;lo+=k*bp;D e=t<peak?pow(t/peak,2.2):pow(1-(t-peak)/(1-peak),1.7);int n=at*SR+i;if(n<N)b[n]+=bp*e*g;}}
static void tone(D at,D f,D g,D a,D d,D ph){for(int i=0;i<d*9*SR;i++){int n=at*SR+i;D t=i/(D)SR;if(n>=N)break;b[n]+=g*env(t,a,d)*sin(2*M_PI*f*t+ph);}}
// a skin being hit: pitch falls fast, a little drive so small speakers carry it
static void thump(D at,D f0,D f1,D fall,D d,D g,D drive){D ph=0;for(int i=0;i<d*8*SR;i++){int n=at*SR+i;D t=i/(D)SR;if(n>=N)break;ph+=2*M_PI*(f1+(f0-f1)*exp(-t/fall))/SR;b[n]+=g*env(t,.003,d)*tanh(drive*(sin(ph)+.25*sin(2*ph)))/tanh(drive);}}
static void click(D at,D fc,D d,D g){D l=0,a=1-exp(-2*M_PI*fc/SR);for(int i=0;i<d*8*SR;i++){int n=at*SR+i;if(n>=N)break;l+=a*(rnd()-l);b[n]+=g*env(i/(D)SR,.0008,d)*l;}}
static void metal(D at,D f,D g,D d,D bright){static const D r[]={1,1.483,1.932,2.546,2.63,3.374,4.17,4.71,5.43};for(int i=0;i<9;i++){D fr=f*r[i];if(fr>16000)break;tone(at,fr,g*pow(bright,i),.0006,d/(1+.38*i),i*1.7);tone(at,fr*1.0031,g*.55*pow(bright,i),.0006,d/(1+.42*i),i*2.3);}}
// a short room: a few early echoes and a dark tail
static void room(D wet,D dec){static D o[N];memcpy(o,b,sizeof b);static const D dl[]={.0297,.0371,.0411,.0437,.0533,.0617};for(int k=0;k<6;k++){int L=dl[k]*SR;static D c[N];D l=0,g=pow(10,-3*dl[k]/dec);for(int i=0;i<N;i++){D y=i>=L?c[i-L]:0;l+=.35*(y-l);c[i]=o[i]+g*l;b[i]+=wet/6*(i>=L?c[i-L]:0)*(k&1?-1:1);}}}
static void save(const char*nm,D len,D drive){int n=len*SR;D m=0,dc=0,x1=0;for(int i=0;i<N;i++){D x=b[i];dc=.9975*(dc+x-x1);x1=x;b[i]=dc;if(fabs(dc)>m)m=fabs(dc);}
 for(int i=0;i<n;i++){D f=i>n-SR/12?(n-i)/(SR/12.):1;b[i]=tanh(drive*b[i]/m)/tanh(drive)*.93*f;}
 char fn[64];sprintf(fn,"%s.wav",nm);FILE*q=fopen(fn,"wb");int ds=n*2,v;short s;fwrite("RIFF",1,4,q);v=36+ds;fwrite(&v,4,1,q);fwrite("WAVEfmt ",1,8,q);v=16;fwrite(&v,4,1,q);s=1;fwrite(&s,2,1,q);fwrite(&s,2,1,q);v=SR;fwrite(&v,4,1,q);v=SR*2;fwrite(&v,4,1,q);s=2;fwrite(&s,2,1,q);s=16;fwrite(&s,2,1,q);fwrite("data",1,4,q);fwrite(&ds,4,1,q);for(int i=0;i<n;i++){s=b[i]*32767;fwrite(&s,2,1,q);}fclose(q);memset(b,0,sizeof b);}
// a heart valve closing, heard through the chest: swells in, no edge, no falling pitch; two halves a
// moment apart, never quite steady, with a little dull rumble around it
static void valve(D at,D f,D len,D split,D g){D l1=0,l2=0,l3=0,wob=0,a=1-exp(-2*M_PI*170/SR);for(int h=0;h<2;h++){D p1=h*.9,p2=h*1.7,p3=h*.4,A=h?.62*g:g,F=h?f*1.13:f;l1=l2=l3=0;for(int i=0;i<len*2.6*SR;i++){int n=(at+h*split)*SR+i;if(n>=N)break;D t=i/(D)SR,u=t/len,e=u<.22?.5-.5*cos(M_PI*u/.22):exp(-(u-.22)*3.4);
  wob+=.0009*(rnd()-wob);D k=1+wob*2.2-.10*u;p1+=2*M_PI*F*k/SR;p2+=2*M_PI*F*1.93*k/SR;p3+=2*M_PI*F*3.05*k/SR;l1+=a*(rnd()-l1);l2+=a*(l1-l2);l3+=a*(l2-l3);
  b[n]+=A*e*(sin(p1)+.55*sin(p2)*exp(-u*1.2)+.24*sin(p3)*exp(-u*2.4)+3.2*l3);}}}
static void muffle(D fc){D a=1-exp(-2*M_PI*fc/SR),l=0,m=0;for(int i=0;i<N;i++){l+=a*(b[i]-l);m+=a*(l-m);b[i]=m;}}
int main(){
 // slash: the swing, the edge biting, steel singing after it
 sd=7;whoosh(0,.20,700,5200,1.6,1.5,.62);whoosh(.03,.15,2600,9500,2.2,.8,.6);click(.115,9000,.018,1.7);thump(.115,190,70,.02,.05,.75,1.6);whoosh(.115,.26,7500,1800,1.2,.95,.04);metal(.118,2350,.20,.16,.84);metal(.121,3170,.10,.11,.8);room(.5,.5);save("slash",.95,1.9);
 // heartbeat: one lub-dub, the second shorter, higher and softer
 sd=3;valve(.01,62,.105,.024,1);valve(.31,76,.075,.015,.72);muffle(700);room(.16,.22);muffle(900);save("lubdub",.75,1.7);
 // war drum: one deep hit
 sd=11;thump(0,175,68,.035,.20,1,2.8);thump(0,330,150,.03,.09,.40,2);tone(0,99,.35,.002,.16,0);tone(0,141,.22,.002,.11,1);tone(0,186,.13,.002,.08,2);click(0,2600,.012,1.6);click(.004,700,.03,1.1);room(.6,.8);save("drum",1.3,1.8);
 // anvil: hammer on iron
 sd=5;click(0,8000,.006,1.5);thump(0,240,130,.012,.035,.5,1.4);metal(0,1180,.42,.30,.80);metal(.0015,1790,.20,.22,.78);room(.45,.7);save("anvil",1.3,1.5);}
