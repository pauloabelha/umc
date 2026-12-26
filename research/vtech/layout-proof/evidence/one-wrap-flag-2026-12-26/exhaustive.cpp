#include <array>
#include <cstdint>
#include <iostream>
using namespace std;
// Fixed Branch/Blind topology, only two terminal labels: normal (-1)
// and old-zero flag (-2). For a repeated (state, inlet) return 0
// to mark nontermination. No state other than N physical pose bits.
struct Result {int state,exit;};
template<int N> Result walk(const array<int,3*N>&w,int p,int s) {
 uint64_t seen=0;
 while(p>=0) {
  int c=p*(1<<N)+s; uint64_t b=uint64_t(1)<<c;
  if(seen&b)return {s,0};
  seen|=b;
  int i=p/2;s^=1<<i;p=w[3*i+(p%2?2:((s>>i)&1))];
 }
 return {s,p};
}
template<int N>void search(){
 constexpr int S=1<<N,K=2*N+2;
 uint64_t tables=1;for(int i=0;i<3*N;i++)tables*=K;
 uint64_t eligible=0,cycles=0,candidates=0,modular=0,guarded=0;
 array<int,3*N>w{};
 for(uint64_t id=0;id<tables;id++){
  uint64_t v=id;unsigned outputs=0;
  for(auto &x:w){x=int(v%K)-2;v/=K;if(x<0)outputs|=1u<<(-x-1);}
  if(outputs!=3)continue;++eligible;
  // By relabeling site identities, INC enters site zero. Both ports.
  for(int p=0;p<2;p++){
   array<Result,S> inc{};for(int s=0;s<S;s++)inc[s]=walk<N>(w,p,s);
   for(int zero=0;zero<S;zero++){
    array<int,S> base; base.fill(-1);int a=zero;bool ok=false;
    for(int step=0;step<S;step++){
     if(base[a]>=0||inc[a].exit!=-1)break;
     base[a]=step%4;a=inc[a].state;
     if(a==zero){ok=(step%4==3);break;}
    }
    if(!ok)continue;++cycles;
    for(int d=0;d<2*N;d++)if(d!=p){
     ++candidates;array<Result,S> dec{};for(int s=0;s<S;s++)dec[s]=walk<N>(w,d,s);
     for(bool guard:{false,true}){
      array<int,S> label=base;bool good=true,change=true;
      while(good&&change){change=false;
       for(int s=0;s<S&&good;s++)if(label[s]>=0){
        int x=label[s];for(int op=0;op<2;op++){
         auto o=op?dec[s]:inc[s];int e=op&&x==0?-2:-1;
         int y=op?(guard&&x==0?0:(x+3)%4):(x+1)%4;
         if(o.exit!=e){good=false;break;}
         if(label[o.state]<0){label[o.state]=y;change=true;}
         else if(label[o.state]!=y){good=false;break;}
        }
       }
      }
      if(good){auto &n=guard?guarded:modular;if(n++==0){
       cout<<"first witness N="<<N<<" guard="<<guard<<" p="<<p<<" d="<<d<<" labels";
       for(int x:label)cout<<" "<<x;cout<<" wire";for(int x:w)cout<<" "<<x;cout<<"\n";
      }}
     }
    }
   }
  }
 }
 cout<<"N="<<N<<" tables="<<tables<<" eligible="<<eligible<<" viable_inc_cycle_seeds="<<cycles<<" dec_entries="<<candidates<<" wrap_only="<<modular<<" true_decjz="<<guarded<<endl;
}
int main(){search<1>();search<2>();search<3>();}
