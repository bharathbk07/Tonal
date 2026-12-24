package com.bk.ew300dac;

/** Independent illustrative PEQ starter curves, not SIMGOT/Moondrop factory calibration.
 * Coordinates are DAC register frequencies. All positive gains together <= 3 dB. */
final class Presets {
    static final String[] NAMES={"Flat","Deep bass","Bass punch","Warm","V-shape","Vocals","Pop","Rock","Classical","Soft treble","Skyline 3D-style","Cinema Rumble","Club Drop","Live Stage","Vocal Spotlight","Retro Radio","Night Drift","Air Detail","Game Focus"};
    private static final int[][] FREQUENCY={
        {60,150,600,2500,8000},
        {45,90,300,2400,8500},
        {70,140,450,2500,8000},
        {100,230,700,3000,8000},
        {65,180,800,3000,9000},
        {80,240,1100,2600,7000},
        {75,230,900,2400,8500},
        {85,220,850,2500,6500},
        {70,220,850,3300,8500},
        {70,250,1000,4500,8000},
        {100,420,2200,6500,8000},{55,160,650,2500,8000},{60,115,320,1400,8000},{120,350,1100,3300,8000},{100,250,1200,2600,8000},{90,280,1100,5000,10000},{110,300,2000,4500,8000},{100,400,1600,5000,8000},{80,300,1500,3500,8000}
    };
    private static final double[][] GAIN={
        {0,0,0,0,0},
        {2,1,-1.7,-1,-1},
        {1,2,-2,-1,-0.7},
        {1,1.5,-0.4,-1,-2.5},
        {1.5,.4,-2.0,-.5,1.1},
        {-1.8,-1.5,1,2,-1},
        {1,-1,0,1,1},
        {1.3,-1,-1.5,1.7,-.5},
        {0,-.8,.5,.8,1.6},
        {.5,0,0,-1.5,-3},
        {-1,-3.5,1.4,1.2,-4},{2,-.8,-2.5,1,-4},{1.8,1.2,-4,-3,-3.8},{-1,-2.7,.6,1.8,-4},{-4,-2.5,1,2,-4.8},{-12,-7,2.5,-8,-12},{.8,-.6,-2,-3,-5.5},{-1.8,-1.2,.6,1.8,-3.5},{-5,-3.5,1.1,1.9,-4.6}
    };
    private static final double[][] Q={
        {.85,.9,1,1,1}, {.65,.9,1,.9,1.3}, {.9,1,1.1,1,1.1}, {.7,.75,1,1,1.2},
        {.8,.9,.85,1,.9}, {.75,1,.9,1.1,1.2}, {.85,1,.9,1.1,1.1}, {.9,1,1,1.2,1.5},
        {.8,.9,1,.9,.8}, {.85,.9,1,1.1,1.2},
        {.8,.8,1,1.1,1.5},{.7,.9,.8,1.1,1.5},{.75,.9,.85,1,1.5},{.8,.85,1,1,1.5},{.7,.85,1,1.1,1.5},{.65,.7,1.2,.7,.8},{.75,.9,1,1,1.5},{.8,.9,1.2,1.1,1.5},{.75,.9,1.3,1.1,1.5}
    };
    static Protocol.Band[] bands(int i){if(i<0||i>=NAMES.length)throw new IllegalArgumentException("Preset index");Protocol.Band[] b=new Protocol.Band[5];
        for(int j=0;j<5;j++)b[j]=Protocol.edit(FREQUENCY[i][j],GAIN[i][j],Q[i][j]);Protocol.checkNew(b);return b;}
}
