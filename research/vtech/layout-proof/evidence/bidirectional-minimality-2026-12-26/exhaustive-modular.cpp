#include <array>
#include <iostream>
using namespace std;
int run(const array<int,6>&w,int p,int s){
 unsigned seen=0;while(p>=0){int i=p*4+s;if(seen&(1u<<i))return -1;seen|=1u<<i;int j=p/2;s^=1<<j;p=w[3*j+(p%2?2:(s>>j)&1)];}return s;
}
int main(){
 array<int,6>w{};int witnesses=0,binary=0;
 for(int v=0;v<15625;v++){int k=v;for(auto &x:w){x=k%5-1;k/=5;}
  for(int p=0;p<4;p++)for(int d=0;d<4;d++)if(p!=d){
   for(int s=0;s<4;s++){
    int a=s;array<int,4>e{};int mask=0;bool ok=true;
    for(int i=0;i<4;i++){if(a<0||(mask&(1<<a))){ok=false;break;}mask|=1<<a;e[i]=a;a=run(w,p,a);}
    if(!ok||a!=s)continue;
    for(int i=0;i<4;i++)if(run(w,d,e[i])!=e[(i+3)%4]){ok=false;break;}
    if(ok){if(e==array<int,4>{0,1,2,3}){if(binary==0){cout<<"first binary witness entries "<<p<<","<<d<<" wires";for(int x:w)cout<<" "<<x;cout<<"\n";}binary++;}if(witnesses==0){cout<<"first witness entries "<<p<<","<<d<<" encoding";for(int x:e)cout<<" "<<x;cout<<" wires";for(int x:w)cout<<" "<<x;cout<<"\n";}witnesses++;}
   }
  }
 }cout<<"witness count "<<witnesses<<", binary witness count "<<binary<<"\n";
}
