#include <array>
#include <cstdint>
#include <iostream>
using namespace std;
// Exhaustive for ideal Branch/Blind switches with fixed wire and ports.
// -1 common normal, -2 positive wrap, -3 negative wrap.
// No auxiliary runtime state except all N bits and inlet cursor.
// Any reachable relation of logical numbers to physical boundary states is allowed.
struct Result{int state,exit;};
template<int N> Result walk(const array<int,3*N>&w,int cursor,int state){
 uint64_t seen=0;
 while(cursor>=0){int config=cursor*(1<<N)+state;
   if(seen&(uint64_t(1)<<config))return {state,0}; // repeated config never exits
   seen|=uint64_t(1)<<config;
   int site=cursor/2;state^=1<<site;
   cursor=w[3*site+(cursor%2?2:((state>>site)&1))];
 }
 return {state,cursor};
}
template<int N> void search(){
 constexpr int S=1<<N,K=2*N+3;
 uint64_t count=1;for(int j=0;j<3*N;j++)count*=K;
 uint64_t eligible=0,seeds=0,checks=0,witness=0;
 array<int,3*N>w{};
 for(uint64_t i=0;i<count;i++){
  uint64_t v=i;unsigned terminals=0;for(auto &x:w){x=int(v%K)-3;v/=K;if(x<0)terminals|=1u<<(-x-1);}
  if(terminals!=7)continue;++eligible;
  // By permuting the N indistinguishable switch identities, the INC
  // entry's switch can be 0. No restriction on old bits, wiring, or encoding.
  for(int p=0;p<2;p++){
    array<Result,S> r{};for(int s=0;s<S;s++)r[s]=walk<N>(w,p,s);
    for(int start=0;start<S;start++){
      // Any closed reusable representation has an increment cycle.
      // Pick any state on that cycle decoding to 0. Period divides S? not
      // necessarily; it is a positive multiple of four, and at most S.
      int a=start;array<int,S> base; base.fill(-1);bool valid=false;
      for(int k=0;k<S;k++){
       int n=k%4;
       if(base[a]>=0)break;
       base[a]=n;
       auto o=r[a];if(o.exit!=(n==3?-2:-1))break;
       a=o.state;
       if(a==start){valid=(n==3);break;}
      }
      if(!valid)continue;++seeds;
      for(int d=0;d<2*N;d++)if(d!=p){
        ++checks;
        array<int,S> label=base;array<Result,S> dec{};
        for(int s=0;s<S;s++)dec[s]=walk<N>(w,d,s);
        // Least reachable closure of the cycle under INC and DEC.
        // Equality of the decoded value is the only boundary condition.
        bool good=true,change=true;
        while(good&&change){change=false;
          for(int s=0;s<S&&good;s++)if(label[s]>=0){
            int n=label[s];
            for(int op=0;op<2;op++){
              auto o=op?dec[s]:r[s];
              int expectedExit=op?(n==0?-3:-1):(n==3?-2:-1);
              int expectedNext=(n+(op?3:1))%4;
              if(o.exit!=expectedExit){good=false;break;}
              if(label[o.state]<0){label[o.state]=expectedNext;change=true;}
              else if(label[o.state]!=expectedNext){good=false;break;}
            }
          }
        }
        if(good){++witness;cout<<"WITNESS N="<<N<<" index="<<i<<" p="<<p<<" d="<<d<<" labels";for(int x:label)cout<<" "<<x;cout<<" wire";for(int x:w)cout<<" "<<x;cout<<endl;}
      }
    }
  }
 }
 cout<<"N="<<N<<" netlists="<<count<<" eligible="<<eligible<<" viable_inc_cycle_seeds="<<seeds<<" candidate_dec_entries="<<checks<<" witnesses="<<witness<<endl;
}
int main(){search<1>();search<2>();search<3>();}
