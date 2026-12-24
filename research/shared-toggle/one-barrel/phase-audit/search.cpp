// Enumerate every seven-outlet wiring. DFS checks all schedules for fresh T.
#include <array>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <vector>
using namespace std;
enum {B,D,L,R,X,P,E0,E1,E2};
enum Result {pass, dataControl, helperLost, badExit, badData, deadlock, cycle};
struct State {int c,h,d,p;};
int id(State s) {return ((s.c*9+s.h)*2+s.d)*2+s.p;}
struct Checker {
    array<int,7> w;
    array<uint32_t,324> stamp{}, done{};
    uint32_t epoch=0;
    int old;
    int dfs(State s) {
        if(s.h>=E0) return helperLost;
        if(s.c>=E0) return s.c!=E2?badExit:(s.d==old?badData:pass);
        if(s.c==D) return dataControl;
        int k=id(s);
        if(done[k]==epoch) return pass;
        if(stamp[k]==epoch) return cycle;
        stamp[k]=epoch;
        if(s.c==B && s.h==B) {
            State t=s; t.c=t.h=w[0];
            if(int f=dfs(t))return f;
        } else {
            bool moved=false;
            for(int who=0;who<2;++who) {
                State t=s;
                int &at=who?t.h:t.c;
                if(at==B)continue;
                moved=true;
                switch(at) {
                    case D: at=s.d?R:L;t.d^=1;break;
                    case L: at=who?w[3]:E0;break;
                    case R: at=who?w[4]:E1;break;
                    case X: at=w[1+who];break;
                    case P: at=w[5+s.p];t.p^=1;break;
                }
                if(int f=dfs(t))return f;
            }
            if(!moved)return deadlock;
        }
        done[k]=epoch;return pass;
    }
    int run(int bit){old=bit;++epoch;return dfs({B,B,bit,0});}
};
int main(int argc,char **argv){
    if(argc!=2)return 1;
    ofstream out(argv[1],ios::binary); if(!out)return 2;
    Checker c; array<long long,7> counts{};
    constexpr int total=4782969;
    for(int i=0;i<total;++i){
        int x=i;for(auto &v:c.w){v=x%9;x/=9;}
        int f=c.run(0);if(!f)f=c.run(1);
        out.put(char(f));++counts[f];
        if(!f){cout<<"survivor "<<i<<'\n';}
    }
    for(int k=0;k<7;++k)cout<<k<<" "<<counts[k]<<'\n';
    return out?0:3;
}
