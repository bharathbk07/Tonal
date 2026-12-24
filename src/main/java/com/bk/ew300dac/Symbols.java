package com.bk.ew300dac;

import android.content.Context;
import android.graphics.*;
import android.graphics.drawable.Drawable;

/** Small, original, theme-neutral outline symbols. 24-unit grid, round 1.45-unit stroke. */
final class Symbols extends Drawable {
    private final Paint p=new Paint(Paint.ANTI_ALIAS_FLAG);
    private final String name; private final int color,size;
    Symbols(Context context,String name,int color,int dp){this.name=name;this.color=color;size=(int)(dp*context.getResources().getDisplayMetrics().density+.5f);}
    @Override public int getIntrinsicWidth(){return size;} @Override public int getIntrinsicHeight(){return size;}
    @Override public void setAlpha(int alpha){p.setAlpha(alpha);invalidateSelf();}
    @Override public void setColorFilter(ColorFilter f){p.setColorFilter(f);invalidateSelf();}
    @Override public int getOpacity(){return PixelFormat.TRANSLUCENT;}
    private void line(Canvas c,float... a){Path q=new Path();q.moveTo(a[0],a[1]);for(int i=2;i<a.length;i+=2)q.lineTo(a[i],a[i+1]);c.drawPath(q,p);}
    private void arc(Canvas c,float l,float t,float r,float b,float a,float angle){c.drawArc(l,t,r,b,a,angle,false,p);}
    private void wave(Canvas c,float y){Path q=new Path();q.moveTo(3,y);q.cubicTo(6,y-5,9,y-5,12,y);q.cubicTo(15,y+5,18,y+5,21,y);c.drawPath(q,p);}
    @Override public void draw(Canvas c){c.save();Rect b=getBounds();c.translate(b.left,b.top);c.scale(b.width()/24f,b.height()/24f);
        p.setStyle(Paint.Style.STROKE);p.setColor(color);p.setStrokeWidth(1.45f);p.setStrokeCap(Paint.Cap.ROUND);p.setStrokeJoin(Paint.Join.ROUND);
        switch(name){
            case "tune":for(int i=0;i<3;i++){float x=5+i*7,y=new float[]{8,15,10}[i];line(c,x,3,x,y-2);line(c,x,y+2,x,21);c.drawCircle(x,y,2,p);}break;
            case "profiles":line(c,6,3,18,3,18,21,12,16,6,21,6,3);break;
            case "device":c.drawRoundRect(6,6,18,18,2,2,p);for(int i=0;i<3;i++){float x=8+i*4;line(c,x,3,x,6);line(c,x,18,x,21);line(c,3,x,6,x);line(c,18,x,21,x);}break;
            case "check":line(c,5,12,10,17,19,7);break;
            case "plus":line(c,12,5,12,19);line(c,5,12,19,12);break;
            case "up":line(c,12,16,12,3,7,8);line(c,12,3,17,8);line(c,4,13,4,21,20,21,20,13);break;
            case "down":line(c,12,3,12,16,7,11);line(c,12,16,17,11);line(c,4,14,4,21,20,21,20,14);break;
            case "restore":arc(c,4,4,20,20,-135,310);line(c,4,4,4,10,10,10);break;
            case "backup":line(c,12,3,20,6,19,14,16,18,12,21,8,18,5,14,4,6,12,3);line(c,8,12,11,15,16,10);break;
            case "pulse":line(c,2,12,7,12,10,5,14,20,17,12,22,12);break;
            case "flat":for(int i=0;i<5;i++){float h=new float[]{4,7,9,6,3}[i];line(c,4+i*4,12-h,4+i*4,12+h);}break;
            case "bass":c.drawCircle(12,12,9,p);c.drawCircle(12,12,5,p);c.drawCircle(12,12,1,p);break;
            case "punch":c.drawOval(4,7,20,13,p);line(c,4,10,4,18);line(c,20,10,20,18);arc(c,4,15,20,21,0,180);line(c,9,13,9,20);line(c,15,13,15,20);line(c,4,3,11,8);line(c,20,3,13,8);break;
            case "warm":wave(c,6);wave(c,12);wave(c,18);break;
            case "vshape":{Path q=new Path();q.moveTo(3,5);q.cubicTo(8,5,8,19,12,19);q.cubicTo(16,19,16,5,21,5);c.drawPath(q,p);}break;
            case "vocals":c.drawRoundRect(9,2,15,15,3,3,p);arc(c,5,6,19,19,0,180);line(c,12,19,12,22);line(c,8,22,16,22);break;
            case "pop":c.drawCircle(12,12,9,p);c.drawCircle(12,12,2,p);arc(c,5,5,19,19,180,65);break;
            case "rock":{Path q=new Path();q.moveTo(11,10);q.cubicTo(3,4,0,18,8,21);q.cubicTo(14,23,17,13,13,13);q.lineTo(21,5);q.lineTo(19,3);q.lineTo(11,10);c.drawPath(q,p);line(c,7,17,10,14);}break;
            case "classical":{Path q=new Path();q.moveTo(14,3);q.lineTo(12,8);q.cubicTo(7,6,6,11,8,13);q.cubicTo(1,14,3,22,8,22);q.cubicTo(13,22,17,17,14,13);q.cubicTo(18,11,17,8,14,8);q.lineTo(17,2);c.drawPath(q,p);line(c,13,7,8,18);line(c,9,15,13,16);}break;
            case "soft":{Path q=new Path();q.moveTo(4,20);q.cubicTo(2,10,13,3,21,3);q.cubicTo(20,14,13,20,4,20);c.drawPath(q,p);line(c,3,22,18,6);line(c,8,15,7,11);line(c,13,10,17,11);}break;
            case "more":p.setStyle(Paint.Style.FILL);for(int y=5;y<=19;y+=7)c.drawCircle(12,y,1.2f,p);break;
            case "eye":{Path q=new Path();q.moveTo(2,12);q.cubicTo(8,3,16,3,22,12);q.cubicTo(16,21,8,21,2,12);c.drawPath(q,p);c.drawCircle(12,12,3,p);}break;
            default:wave(c,12);
        }c.restore();
    }
}
