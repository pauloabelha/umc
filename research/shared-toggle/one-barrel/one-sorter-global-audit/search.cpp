// Exhaustively test all wirings of one sorter and one barrel, with a designated data lever.
#include <array>
#include <cstdint>
#include <cstdlib>
#include <iostream>
#include <vector>
using namespace std;
enum {B,X,D};
enum Fault {pass, lost, wrongExit, wrongDataActor, excessData, missingData, cycle, deadlock};
struct State {int c,h,bits,seen;};
struct Checker {
    int k,n,a,none,kind,old;
    array<array<int,2>,8> w{};
    array<uint32_t,16384> active{},done{};
    uint32_t epoch=0;
    bool collect=false;
    array<bool,512> queued{};
    vector<pair<int,int>> boundaries;
    Checker(int q):k(q),n(3+q),a(6+q),none(a) {

    }
    int code(State s) const {return (((s.c*(a+1)+s.h)*(1<<(k+1))+s.bits)<<1)|s.seen;}
    void enqueue(int h,int bits) {
        int ix=h*(1<<(k+1))+bits;
        if (!queued[ix]){queued[ix]=true;boundaries.emplace_back(h,bits);}
    }
    int check(State s) {
        if(s.h>=n)return lost;
        if(s.c>=n && s.c<none) {
            if(kind==0||s.c!=(kind==1?n+old:n+2))return wrongExit;
            if(!s.seen || (s.bits&1)==old)return missingData;
            if(collect)enqueue(s.h,s.bits);
            return pass;
        }
        if(kind==0) {
            if(collect)enqueue(s.h,s.bits);
            if(s.h==B)return pass;
        }
        int id=code(s);
        if(done[id]==epoch)return pass;
        if(active[id]==epoch)return cycle;
        active[id]=epoch;
        if(s.c==B&&s.h==B) {
            State t=s;t.c=t.h=w[B][0];
            if(int f=check(t))return f;
        } else {
            bool moved=false;
            for(int who=0;who<2;++who) {
                State t=s;
                int &p=who?t.h:t.c;
                if(p==B||p==none)continue;
                moved=true;
                int i=p;
                if(i==X)p=w[i][who];
                else {
                    if(i==D) {
                        if((kind==1&&who!=0)||(kind==2&&who!=1)||kind==0)return wrongDataActor;
                        if(s.seen)return excessData;
                        t.seen=1;
                    }
                    int bit=i-D;
                    p=w[i][(s.bits>>bit)&1];
                    t.bits^=1<<bit;
                }
                if(int f=check(t))return f;
            }
            if(!moved)return deadlock;
        }
        done[id]=epoch;return pass;
    }
    int call(int kind_,int h,int bits) {
        kind=kind_;old=bits&1;++epoch;
        return check({kind==0?none:kind==1?D:B,h,bits,0});
    }
    int fresh(int kind) {if(int f=call(kind,B,0))return f;return call(kind,B,1);}
    int closure() {
        collect=true;queued.fill(false);boundaries.clear();
        enqueue(B,0);enqueue(B,1);
        for(size_t j=0;j<boundaries.size();++j) {
            auto [h,bits]=boundaries[j];
            for(int kind=0;kind<3;++kind) if(int f=call(kind,h,bits)){collect=false;return f;}
        }
        collect=false;return pass;
    }
};
int main(int argc,char**argv) {
    if(argc<2)return 1;
    int k=atoi(argv[1]);
    if(k<0||k>2)return 2;
    Checker c(k); uint64_t total=1;for(int j=0;j<5+2*k;++j)total*=c.a;
    if(argc>2 && string(argv[2])=="--classify") {
        uint64_t i;
        while(cin>>i) {
            if(i>=total)return 4;
            uint64_t x=i;
            c.w[B][0]=x%c.a;x/=c.a; for(int p=X;p<c.n;++p)for(auto &d:c.w[p]){d=x%c.a;x/=c.a;}
            int f=c.fresh(1);
            if(f){cout<<i<<" 0\n";continue;}
            f=c.fresh(2);
            if(f){cout<<i<<" 1\n";continue;}
            f=c.closure();
            cout<<i<<" "<<(f?2:3)<<"\n";
        }
        return 0;
    }
    uint64_t first=argc>2?strtoull(argv[2],nullptr,10):0,last=argc>3?strtoull(argv[3],nullptr,10):total;
    if(last>total||first>last)return 3;
    array<array<uint64_t,8>,3> rejects{};
    uint64_t survivors=0;
    for(uint64_t i=first;i<last;++i) {
        uint64_t x=i;
        c.w[B][0]=x%c.a;x/=c.a; for(int p=X;p<c.n;++p)for(auto &d:c.w[p]){d=x%c.a;x/=c.a;}
        int f=c.fresh(1);
        if(f){++rejects[0][f];continue;}
        f=c.fresh(2);
        if(f){++rejects[1][f];continue;}
        f=c.closure();
        if(f){++rejects[2][f];cout<<"FRESH "<<i<<" failed closure "<<f<<"\n";continue;}
        ++survivors;cout<<"PASS "<<i<<" boundaries "<<c.boundaries.size()<<" wires ";
        cout<<c.w[B][0]<<" ";for(int p=X;p<c.n;++p)for(int d:c.w[p])cout<<d<<" ";
        cout<<"\n";
    }
    cout<<"k "<<k<<" range "<<first<<" "<<last<<" survivors "<<survivors<<"\n";
    for(int stage=0;stage<3;++stage){cout<<"reject "<<stage;for(int j=1;j<=7;++j)cout<<" "<<rejects[stage][j];cout<<"\n";}
}
