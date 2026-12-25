#include "Engine.h"
#include <algorithm>
#include <chrono>
#include <cstdio>
#include <vector>
int main(){
 constexpr int reps=600; double p[30]={};
 for(int i=0;i<10;i++){p[i*3]=100.0+500*i;p[i*3+1]=(i%2?0.75:-1.25);p[i*3+2]=1;}
 std::vector<double> timings;timings.reserve(reps);
 for(int i=0;i<reps;i++){
  p[4]=-.5-(i%100)*.005;
  auto start=std::chrono::steady_clock::now();
#ifdef FAST_M2
  tonal_set_speaker_profile(p,0);
#else
  tonal_set_profile(p,0);
#endif
  auto elapsed=std::chrono::duration<double,std::micro>(std::chrono::steady_clock::now()-start).count();
  timings.push_back(elapsed);
 }
 std::sort(timings.begin(),timings.end());printf("600 edits: p50 %.1f µs | p95 %.1f µs | max %.1f µs\n",timings[reps/2],timings[reps*95/100],timings.back());return 0;
}
