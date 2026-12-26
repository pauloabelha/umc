// Exhaustive ideal port-graph checker for one and two Libbey rockers.
// Inlet = 2*rocker + target bit. Terminal = 2*n + (0,1,through).
// Outlet order C,D,F,E. A visit sets the retained bit to the inlet bit.
#include <array>
#include <cassert>
#include <cstdint>
#include <iostream>
#include <vector>

struct Result { int terminal, state, visits; };
Result run(int n, const std::vector<int>& wire, int port, int state) {
    uint64_t seen = 0;
    int visits = 0;
    while (port < 2*n) {
        const int idx = port + 2*n*state;
        const uint64_t mark = uint64_t{1} << idx;
        if (seen & mark) return {-1, state, visits};
        seen |= mark;
        const int m = port / 2, target = port % 2;
        const int old = (state >> m) & 1;
        state = (state & ~(1 << m)) | (target << m);
        port = wire[4*m + 2*target + old];
        ++visits;
    }
    return {port - 2*n, state, visits};
}
void exhaustive(int n) {
    const int base = 2*n+3;
    uint64_t total = 1;
    for(int k=0;k<4*n;++k) total *= base;
    uint64_t firstS=0, bothS=0, firstT=0, solutions=0;
    std::vector<int> wire(4*n);
    for(uint64_t code=0;code<total;++code) {
        uint64_t v=code;
        for(int k=0;k<4*n;++k){wire[k]=v%base; v/=base;}
        for(int s=0;s<2*n;++s) {
            auto a=run(n,wire,s,0);
            if(a.terminal!=0 || a.state==0) continue;
            ++firstS;
            auto b=run(n,wire,s,a.state);
            if(b.terminal!=1 || b.state!=0) continue;
            ++bothS;
            for(int t=0;t<2*n;++t) {
                if(t==s) continue;
                auto c=run(n,wire,t,0);
                if(c.terminal!=2 || c.state!=a.state) continue;
                ++firstT;
                auto d=run(n,wire,t,a.state);
                if(d.terminal==2 && d.state==0) ++solutions;
            }
        }
    }
    std::cout<<"n="<<n<<" wirings="<<total<<" firstS="<<firstS
             <<" bothS="<<bothS<<" firstT="<<firstT<<" solutions="<<solutions<<"\n";
    assert(solutions==0);
}
int main() {
    std::vector<int> witness{3,4,2,0,5,6,0,1,7,8,1,4};
    for(int p: {0,2}) for(int s:{0,1}) {
        auto r=run(3,witness,p,s);
        int terminal=p==0?s:2;
        assert(r.terminal==terminal && r.state==1-s);
        std::cout<<"witness input="<<p<<" bit="<<s<<" terminal="<<r.terminal
                 <<" state="<<r.state<<" visits="<<r.visits<<"\n";
    }
    exhaustive(1);
    exhaustive(2);
}
