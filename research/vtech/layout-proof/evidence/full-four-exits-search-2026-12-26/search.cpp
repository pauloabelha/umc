#include <array>
#include <bitset>
#include <cstdint>
#include <iostream>
#include <random>
#include <algorithm>
using namespace std;
// Positive-witness search, one boundary pose per value. No lower-bound claim.
#ifndef NSITES
#define NSITES 4
#endif
constexpr int N=NSITES,S=1<<N,K=2*N;
array<int,3*N>w;array<int,4>e;
uint64_t nodes=0,limit=100000000;int ip,dp;mt19937 rng(20261227);
// Separate incremented, overflow, decremented and zero exits.
int required(int task){int n=task/2;return task%2?(n==3?-4:-1):(n==0?-2:-3);}
bool solve(int task);
bool trace(int task,int p,int s,bitset<K*S> seen) {
 if(++nodes>limit)return false;
 if(p<0){
   int n=task/2;bool dec=(task%2==0);
   if(p!=required(task))return false;
   int target=dec?(n?n-1:0):(n+1)%4;
   if(e[target]>=0)return e[target]==s && solve(task+1);
   for(int a:e)if(a==s)return false;
   e[target]=s;bool ok=solve(task+1);if(!ok)e[target]=-1;return ok;
 }
 int key=p*S+s;if(seen[key])return false;seen.set(key);
 int i=p/2;s^=1<<i;int o=3*i+(p%2?2:(s>>i&1));
 if(w[o]!=-5)return trace(task,w[o],s,seen);
 array<int,K+4>options;for(int j=0;j<K+4;j++)options[j]=j-4;
 shuffle(options.begin(),options.end(),rng);
 // Try required terminal first (if its output state can satisfy this request).
 int n=task/2;bool dec=task%2==0;int terminal=required(task);
 iter_swap(options.begin(),find(options.begin(),options.end(),terminal));
 for(int q:options){w[o]=q;if(trace(task,q,s,seen))return true;if(nodes>limit)break;}
 w[o]=-5;return false;
}
bool solve(int task){
 if(task==8)return true;
 return trace(task,task%2?ip:dp,e[task/2],{});
}
int main(){
 for(int i=0;i<2;i++)for(int d=0;d<K;d++)if(i!=d){
  ip=i;dp=d;nodes=0;w.fill(-5);e.fill(-1);e[0]=0;
  bool ok=solve(0);
  cerr<<"INC "<<ip<<" DEC "<<dp<<" nodes "<<nodes<<" found "<<ok<<endl;
  if(ok){cout<<"entry "<<ip<<" "<<dp<<" enc";for(int x:e)cout<<" "<<x;cout<<" wire";for(int x:w)cout<<" "<<(x==-5?-1:x);cout<<endl;return 0;}
 }
 return 1;
}
