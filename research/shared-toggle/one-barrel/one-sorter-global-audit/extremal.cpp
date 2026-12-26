// Independent deterministic witness screen; no DFS, no boundary closure.
// An unsuccessful admissible schedule refutes the all-schedules contract.
#include <array>
#include <cstdint>
#include <iostream>
#include <cstdlib>
using W=std::array<std::array<int,2>,5>;
struct S {int c,h,b,seen;};
struct Screen{
 int n,d,k;
 W w{};
 std::array<unsigned,2048> visited{};
 unsigned epoch=0;
 bool run(int cmd,int b,int priority){
  ++epoch; S s{cmd==0?2:0,0,b,0}; const int old=b&1;
  while(true){
   if(s.h>=n)return false;
   if(s.c>=n)return s.c==(cmd==0?n+old:n+2)&&s.seen==1&&(s.b&1)!=old;
   auto id=(((s.c*n+s.h)*(1<<(k+1))+s.b)<<1)|s.seen;
   if(visited[id]==epoch)return false;
   visited[id]=epoch;
   if(s.c==0&&s.h==0){s.c=s.h=w[0][0];continue;}
   int who=priority;
   if((who==0?s.c:s.h)==0)who=1-who;
   int &p=(who==0?s.c:s.h);int site=p;
   if(site==1){p=w[1][who];continue;}
   if(site<2)return false;
   int i=site-2;
   if(i==0){if(who!=cmd||s.seen)return false;s.seen=1;}
   p=w[site][(s.b>>i)&1];s.b^=1<<i;
  }
 }
};
int main(int argc,char**argv){if(argc!=2)return 1;int k=std::atoi(argv[1]);if(k<0||k>2)return 2;Screen z{k+3,k+6,k};uint64_t total=1;
 for(int j=0;j<5+2*k;j++)total*=z.d;
 uint64_t survive[4]={0,0,0,0};
 for(uint64_t index=0;index<total;++index){uint64_t x=index;z.w[0][0]=x%z.d;x/=z.d;for(int p=1;p<z.n;++p)for(int &dest:z.w[p]){dest=x%z.d;x/=z.d;}
  if(!z.run(0,0,0)||!z.run(0,1,0))continue;
  ++survive[0];
  if(!z.run(1,0,0)||!z.run(1,1,0))continue;
  ++survive[1];
  if(!z.run(0,0,1)||!z.run(0,1,1))continue;
  ++survive[2];
  if(!z.run(1,0,1)||!z.run(1,1,1))continue;
  ++survive[3];
  std::cout<<"SURVIVE "<<index<<'\n';
 }
 std::cout<<"k "<<k<<" total "<<total<<" after S control-first "<<survive[0]<<" after T control-first "<<survive[1]<<" after S helper-first "<<survive[2]<<" after T helper-first "<<survive[3]<<'\n';
}
