// Independent verifier: explicit adjacency table for each state; two
// priority paths first, then reachable graph and iterative sink elimination.
#include <array>
#include <fstream>
#include <iostream>
#include <vector>
using namespace std;
struct Graph {
    array<int,7> w;
    // Location labels encoded independently as 0..8. A state number is
    // (phase*2+data)*81 + helper*9 + control.
    int goal;
    int status(int v){
        int c=v%9,h=v/9%9,d=v/81%2;
        if(h>=6)return -1;
        if(c>=6)return c==8&&d==goal?1:-1;
        if(c==1)return -1;
        return 0;
    }
    vector<int> children(int v) {
        int c=v%9,h=v/9%9,d=v/81%2,p=v/162;
        if(!c&&!h)return {v+10*w[0]};
        vector<int> a;
        for(int j=0;j<2;++j){
            int loc=j?h:c, factor=j?9:1, next=-1,z=v;
            switch(loc){
                case 0:continue;
                case 1:next=2+d;z+=(1-2*d)*81;break;
                case 2:next=j?w[3]:6;break;
                case 3:next=j?w[4]:7;break;
                case 4:next=w[j+1];break;
                case 5:next=w[5+p];z+=(1-2*p)*162;break;
            }
            a.push_back(z+(next-loc)*factor);
        }
        return a;
    }
    bool priority(int start,bool reverse){
        array<bool,324> seen{};
        int v=start;
        while(true){
            int s=status(v);if(s)return s>0;
            if(seen[v])return false;
            seen[v]=true;
            auto a=children(v);if(a.empty())return false;
            v=reverse?a.back():a.front();
        }
    }
    bool verify(int bit){
        goal=1-bit;int start=bit*81;
        if(!priority(start,false)||!priority(start,true))return false;
        array<bool,324> seen{},removed{};
        array<vector<int>,324> edges;
        vector<int> todo{start};seen[start]=true;
        for(size_t k=0;k<todo.size();++k){
            int v=todo[k],st=status(v);if(st<0)return false;
            if(st>0)continue;
            edges[v]=children(v);if(edges[v].empty())return false;
            for(int x:edges[v])if(!seen[x]){seen[x]=true;todo.push_back(x);}
        }
        size_t n=0;bool changed=true;
        while(changed){
            changed=false;
            for(int v:todo)if(!removed[v]){
                bool sink=true;for(int t:edges[v])if(!removed[t])sink=false;
                if(sink){removed[v]=true;changed=true;++n;}
            }
        }
        return n==todo.size();
    }
};
int main(int argc,char **argv){
    if(argc!=2)return 1;
    ifstream in(argv[1],ios::binary); Graph g;long long accepted=0;
    for(int i=0;i<4782969;++i){
        int code=in.get();if(code<0||code>6)return 2;
        int x=i;for(auto &v:g.w){v=x%9;x/=9;}
        bool ok=g.verify(0)&&g.verify(1);
        if(ok!=(code==0)){cerr<<"disagreement "<<i<<"\n";return 3;}
        accepted+=ok;
    }
    if(in.get()!=EOF)return 4;
    cout<<"Independent agreement: 4782969 wirings; "<<accepted<<" accepted.\n";
}
