import SwiftUI
import AppKit
import Foundation

// Original contour glyph family ported from Tonal Android. Drawing uses a 24-point grid.
struct StudioTheme {
    let dark:Bool
    func c(_ n:UInt32)->Color{Color(red:Double((n>>16)&255)/255,green:Double((n>>8)&255)/255,blue:Double(n&255)/255)}
    var bg:Color{c(dark ? 0x181A19:0xFAF9F6)}
    var panel:Color{c(dark ? 0x222522:0xF2F0EB)}
    var nav:Color{c(dark ? 0x1E211E:0xF0EEE8)}
    var ink:Color{c(dark ? 0xEEEBE2:0x282722)}
    var muted:Color{c(dark ? 0xA9AAA0:0x777368)}
    var accent:Color{c(dark ? 0xD6B681:0x87683F)}
    var tonal:Color{c(dark ? 0x43392B:0xEFE0CB)}
    var line:Color{c(dark ? 0x393E38:0xDCD7CD)}
    var grid:Color{c(dark ? 0x303531:0xE4E0D8)}
    var good:Color{c(dark ? 0x263C2E:0xE5EEE5)}
    var green:Color{c(dark ? 0x9AC8A7:0x39694F)}
    var warning:Color{c(dark ? 0xDBA97C:0x9A5F35)}
}
struct Contour:View{
    let name:String
    let color:Color
    var size:CGFloat=22
    var body:some View{
        Canvas{ctx,sz in
            var p=Path()
            func m(_ x:CGFloat,_ y:CGFloat){p.move(to:CGPoint(x:x,y:y))}
            func l(_ x:CGFloat,_ y:CGFloat){p.addLine(to:CGPoint(x:x,y:y))}
            func q(_ x:CGFloat,_ y:CGFloat,_ a:CGFloat,_ b:CGFloat){p.addQuadCurve(to:CGPoint(x:x,y:y),control:CGPoint(x:a,y:b))}
            func curve(_ x:CGFloat,_ y:CGFloat,_ a:CGFloat,_ b:CGFloat,_ c:CGFloat,_ d:CGFloat){p.addCurve(to:CGPoint(x:x,y:y),control1:CGPoint(x:a,y:b),control2:CGPoint(x:c,y:d))}
            func dot(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat){p.addEllipse(in:CGRect(x:x-r,y:y-r,width:2*r,height:2*r))}
            func box(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ r:CGFloat){p.addRoundedRect(in:CGRect(x:x,y:y,width:w,height:h),cornerSize:CGSize(width:r,height:r))}
            switch name{
            case "tune":
                m(2.5,16.5);curve(9.1,8.2,5.3,16.5,5.8,8.2);curve(16,15.9,12.5,8.2,12.6,15.9);curve(21.5,6.4,18.5,15.9,19.7,6.4);dot(9.1,8.2,1.7);dot(16,15.9,1.7)
            case "device":
                m(3,10.8);curve(7.1,7.2,3,8.6,4.8,6.7);l(10.1,8.1);curve(11,11.6,12,8.7,12.1,10.1);l(8.3,15.4);curve(3.3,14.5,7,17.3,3.8,16.8);p.closeSubpath()
                m(13.3,9.9);l(16.2,7.3);q(20.1,7.5,18.3,5.4);l(21.2,9.1);q(20.4,13.2,22.5,11.3);l(17.9,15.7);q(14.1,15.3,15.6,17.6);l(12.9,13.7);q(13.3,9.9,11.8,11.8);m(6,7.2);q(8.5,3.3,5.2,3.5);m(18.6,6.8);q(16,3.2,19.1,3.4)
            case "bookmark":
                box(4,4,16,16,2);m(4,9.4);curve(10.4,8.3,7,9.4,7.5,6.8);curve(20,8.1,14.5,11.8,17,10.5);m(4,14.8);curve(12.2,14.1,7,15.4,9,12.2);curve(20,13.4,16.8,17.1,18,15)
            case "pulse":
                box(3.5,4.3,17,15.4,3);m(5.7,12);l(8.7,12);l(10.9,7.4);l(13.5,16.6);l(15.3,12);l(18.4,12)
            case "eye":
                m(3,12);curve(21,12,7.4,6,16.6,6);curve(3,12,16.6,18,7.4,18);dot(12,12,2)
            case "restore":
                m(6.4,7.2);curve(19.6,12,12,1,19.6,6);curve(5,15.5,19.6,21,9,23);m(5.1,4.7);l(5.1,9.4);l(9.8,9.4);m(10,12);l(14.3,12)
            case "shield":
                m(12,3.1);q(19.4,6.4,14.5,5.2);l(19.4,12.5);q(12,20.9,19.4,17.5);q(4.6,12.5,4.6,17.5);l(4.6,6.4);q(12,3.1,9.5,5.2);m(8.8,12.3);l(11.1,14.8);l(15.6,9.8)
            case "wave":
                m(3.3,8.5);curve(9,5.3,6.4,8.5,6.1,5.3);curve(15.1,10.8,12,5.3,12,10.8);q(20.7,8.5,18,10.8);m(3.3,15.5);curve(9,12.3,6.4,15.5,6.1,12.3);curve(15.1,17.8,12,12.3,12,17.8);q(20.7,15.5,18,17.8)
            case "layers":
                dot(12,12,7);m(2.4,10.4);curve(10.2,18.6,2,13.3,5.6,16.9);curve(21.6,16.7,18,20,21.5,19);curve(14,8.1,20.8,11,18,9);curve(2.4,10.4,8,5,3,7);dot(12,12,1.2)
            case "vocals":
                box(8,4,8,12.2,4);m(5.4,10.7);q(12,19,5.4,19);q(18.6,10.7,18.6,19);m(12,19);l(12,21)
            case "live":
                m(4.5,17.8);q(12,6.3,4.5,6.3);q(19.5,17.8,19.5,6.3);m(7.5,17.8);q(12,9.6,7.5,9.6);q(16.5,17.8,16.5,9.6)
            case "moon":
                m(16.7,4.5);curve(19.6,17.1,5,1,1,21);curve(9.7,9.4,13,19,9,14);q(13,4.2,9.4,6.1)
            case "search":dot(10.2,10.2,6);m(14.7,14.7);l(20,20)
            case "check":m(4.5,12.3);l(9.4,16.9);l(19.5,6.7)
            case "plus":m(12,5.5);l(12,18.5);m(5.5,12);l(18.5,12)
            case "chevron":m(9,6.2);l(14.8,12);l(9,17.8)
            case "down":m(5,13);l(5,19);l(19,19);l(19,13);m(12,3);l(12,15);m(8,11);l(12,15);l(16,11)
            case "up":m(5,13);l(5,19);l(19,19);l(19,13);m(12,15);l(12,3);m(8,7);l(12,3);l(16,7)
            case "more":dot(5.5,12,0.6);dot(12,12,0.6);dot(18.5,12,0.6)
            case "info":dot(12,12,8.3);m(12,10.7);l(12,16.6);dot(12,7.6,0.35)
            default:m(3,14);l(6,14);l(9,6);l(13,18);l(16,10);l(19,14);l(21,14)
            }
            ctx.stroke(p.applying(CGAffineTransform(scaleX:sz.width/24,y:sz.height/24)),with:.color(color),style:StrokeStyle(lineWidth:max(0.85,size/24*1.15),lineCap:.round,lineJoin:.round))
        }.frame(width:size,height:size).accessibilityHidden(true)
    }
}
struct StudioButton:View{
    let t:StudioTheme
    let label:String
    var icon:String?=nil
    var primary=false
    var compact=false
    let action:()->Void
    @Environment(\.isEnabled) private var enabled
    var body:some View{
        Button(action:action){
            HStack(spacing:7){Text(label).font(.system(size:12)).lineLimit(1);if let icon=icon{Contour(name:icon,color:t.accent,size:17)}}
                .padding(.horizontal,12).frame(minHeight:compact ? 29:36)
                .foregroundStyle(enabled ? t.accent:t.muted)
                .background(primary && enabled ? t.tonal:t.bg,in:RoundedRectangle(cornerRadius:8))
                .overlay(RoundedRectangle(cornerRadius:8).stroke(primary && enabled ? Color.clear:t.line,lineWidth:0.75))
        }.buttonStyle(.plain).opacity(enabled ? 1:0.6)
    }
}
struct StudioStatus:View{
    let t:StudioTheme;let title:String;var positive=false
    var body:some View{
        HStack(spacing:6){Circle().fill(positive ? t.green:t.muted).frame(width:6,height:6);Text(title).font(.system(size:11)).lineLimit(1)}
        .foregroundStyle(positive ? t.green:t.muted).padding(.horizontal,10).padding(.vertical,8)
        .background(positive ? t.good:t.panel,in:RoundedRectangle(cornerRadius:7))
    }
}
extension View{
    func studioCard(_ t:StudioTheme,filled:Bool=false)->some View{
        self.padding(14).background(filled ? t.panel:t.bg,in:RoundedRectangle(cornerRadius:12))
          .overlay(RoundedRectangle(cornerRadius:12).stroke(filled ? Color.clear:t.line,lineWidth:0.8))
    }
}
struct StudioGraph:View,Equatable{
    let t:StudioTheme
    let bands:[Band],reference:[Band]
    let selected:Int
    let hardware:Bool
    let rate:Double
    var editable:Bool=true
    var dawn:Bool=false
    let choose:(Int)->Void
    let move:(Int,Double,Double)->Void
    let dragEnd:()->Void
    private var topGain:Double{hardware ? 3:6}
    private var high:Double{dawn ? 20000:hardware ? 12000:20000}
    static func ==(a:StudioGraph,b:StudioGraph)->Bool{
        a.t.dark==b.t.dark && a.bands==b.bands && a.reference==b.reference && a.selected==b.selected &&
        a.hardware==b.hardware && a.rate==b.rate && a.editable==b.editable && a.dawn==b.dawn
    }
    private struct CurveSection {let a:Double,alpha:Double,co:Double}
    private func sections(_ list:[Band])->[CurveSection]{
        let sr=dawn ? 96000:hardware ? 48000:max(32000,rate)
        return list.compactMap{b in
            if abs(b.gain)<1e-12{return nil}
            let w0=2*Double.pi*min(b.frequency,sr*0.45)/sr
            return CurveSection(a:pow(10,b.gain/40),alpha:sin(w0)/(2*max(0.2,b.q)),co:cos(w0))
        }
    }
    private func magnitude(_ f:Double,_ list:[CurveSection])->Double{
        if list.isEmpty{return 0}
        let sr=dawn ? 96000:hardware ? 48000:max(32000,rate),w=2*Double.pi*f/sr
        let cw=cos(w),sw=sin(w),c2=2*cw*cw-1,s2=2*sw*cw
        return list.reduce(0.0){total,b in
            let a=b.a,alpha=b.alpha,co=b.co
            let nr=1+alpha*a-2*co*cw+(1-alpha*a)*c2,ni=2*co*sw-(1-alpha*a)*s2
            let dr=1+alpha/a-2*co*cw+(1-alpha/a)*c2,di=2*co*sw-(1-alpha/a)*s2
            return total+10*log10(max(1e-12,(nr*nr+ni*ni)/max(1e-12,dr*dr+di*di)))
        }
    }
    var body:some View{
        GeometryReader{geo in
            let left=32.0,top=10.0,width=max(1,geo.size.width-47),height=max(1,geo.size.height-35)
            let fx:(Double)->Double={left+width*log(max(20,min(high,$0))/20)/log(high/20)}
            let fy:(Double)->Double={top+height*(topGain-max(-12,min(topGain,$0)))/(topGain+12)}
            let nearest:(CGPoint)->Int?={a in bands.min{ hypot(fx($0.frequency)-a.x,fy($0.gain)-a.y)<hypot(fx($1.frequency)-a.x,fy($1.gain)-a.y) }?.id}
            Canvas{ctx,size in
                for g in [-12.0,-6,0,topGain]{
                    var line=Path();line.move(to:CGPoint(x:left,y:fy(g)));line.addLine(to:CGPoint(x:left+width,y:fy(g)))
                    ctx.stroke(line,with:.color(g==0 ? t.line:t.grid),lineWidth:0.7)
                    ctx.draw(Text(g>0 ? "+\(Int(g))":"\(Int(g))").font(.system(size:10)).foregroundColor(t.muted),at:CGPoint(x:left-15,y:fy(g)))
                }
                let ticks:[Double]=hardware && !dawn ? [20,50,100,200,500,1000,2000,5000,12000]:[20,50,100,200,500,1000,2000,5000,10000,20000]
                for f in ticks{
                    let x=fx(f);var line=Path();line.move(to:CGPoint(x:x,y:top));line.addLine(to:CGPoint(x:x,y:top+height))
                    ctx.stroke(line,with:.color(t.grid),lineWidth:0.7)
                    let label=f>=1000 ? "\(Int(f/1000))k":"\(Int(f))"
                    if width>430 || ![50,200,2000,10000].contains(f){ctx.draw(Text(label).font(.system(size:10)).foregroundColor(t.muted),at:CGPoint(x:x,y:top+height+13))}
                }
                func lineFor(_ list:[Band])->Path{
                    let coeff=sections(list)
                    var p=Path()
                    if coeff.isEmpty{p.move(to:CGPoint(x:left,y:fy(0)));p.addLine(to:CGPoint(x:left+width,y:fy(0)));return p}
                    for i in 0...230{let f=20*pow(high/20,Double(i)/230),point=CGPoint(x:fx(f),y:fy(magnitude(f,coeff)));if i==0{p.move(to:point)}else{p.addLine(to:point)}};return p
                }
                if !bands.isEmpty{
                    let curve=lineFor(bands);var area=curve;area.addLine(to:CGPoint(x:left+width,y:fy(0)));area.addLine(to:CGPoint(x:left,y:fy(0)));area.closeSubpath()
                    ctx.fill(area,with:.color(t.tonal.opacity(0.8)))
                    if !reference.isEmpty{ctx.stroke(lineFor(reference),with:.color(t.muted),style:StrokeStyle(lineWidth:1,dash:[4,4]))}
                    ctx.stroke(curve,with:.color(t.accent),style:StrokeStyle(lineWidth:1.65,lineCap:.round))
                    for b in bands{
                        let point=CGPoint(x:fx(b.frequency),y:fy(b.gain)),sel=b.id==selected,r=sel ? 10.0:8.0
                        let dot=Path(ellipseIn:CGRect(x:point.x-r,y:point.y-r,width:r*2,height:r*2));if sel{let halo=Path(ellipseIn:CGRect(x:point.x-13,y:point.y-13,width:26,height:26));ctx.stroke(halo,with:.color(t.accent.opacity(0.7)),lineWidth:0.65)}
                        ctx.fill(dot,with:.color(sel ? t.accent:t.bg));ctx.stroke(dot,with:.color(t.accent),lineWidth:0.9)
                        ctx.draw(Text("\(b.id+1)").font(.system(size:9)).foregroundColor(sel ? t.bg:t.accent),at:point)
                    }
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance:2).onChanged{v in
                guard editable,let i=nearest(v.startLocation) else{return}
                let f=20*pow(high/20,max(0,min(1,(v.location.x-left)/width)))
                let g=topGain-(topGain+12)*max(0,min(1,(v.location.y-top)/height))
                move(i,f.rounded(),(g*10).rounded()/10)
            }.onEnded{_ in dragEnd()})
            .simultaneousGesture(SpatialTapGesture().onEnded{v in if let i=nearest(v.location){choose(i)}})
        }.accessibilityLabel("Nominal equalizer response. Select and adjust numbered bands with the controls below.")
    }
}
struct StudioSlider:View{
    let t:StudioTheme
    let name:String,value:String
    let binding:Binding<Double>
    let range:ClosedRange<Double>
    var body:some View{
        VStack(alignment:.leading,spacing:7){
            HStack{Text(name).font(.system(size:11)).foregroundStyle(t.muted);Spacer();Text(value).font(.system(size:13)).monospacedDigit().foregroundStyle(t.ink)}
            Slider(value:binding,in:range).opacity(0.03).overlay{
                GeometryReader{g in
                    let ratio=max(0,min(1,(binding.wrappedValue-range.lowerBound)/(range.upperBound-range.lowerBound)))
                    let w=max(1,g.size.width-12)
                    ZStack(alignment:.leading){
                        Capsule().fill(t.line).frame(width:w,height:2)
                        Capsule().fill(t.accent).frame(width:w*ratio,height:2)
                        Circle().fill(t.accent).frame(width:10,height:10).offset(x:w*ratio-5)
                    }.frame(width:w,height:g.size.height,alignment:.leading).padding(.horizontal,6)
                }.allowsHitTesting(false)
            }.accessibilityLabel(name)
        }.frame(maxWidth:.infinity)
    }
}
struct BandControls:View{
    let t:StudioTheme
    let band:Band
    let count:Int
    let hardware:Bool
    let choose:(Int)->Void
    let edit:(Int,Double)->Void
    var reset:(()->Void)?=nil
    var enabled=true
    var dawn=false
    var speaker=false
    var body:some View{
        VStack(alignment:.leading,spacing:13){
            HStack{Text("Band \(band.id+1)").font(.system(size:18,weight:.light));Spacer();Text("Peak filter").font(.system(size:11)).foregroundStyle(t.muted)}
            ViewThatFits(in:.horizontal){
                HStack{numbers;Spacer(minLength:6);if let reset=reset{StudioButton(t:t,label:"Reset filters",icon:"restore",compact:true,action:reset)}}
                VStack(alignment:.leading){numbers;if let reset=reset{StudioButton(t:t,label:"Reset filters",icon:"restore",compact:true,action:reset)}}
            }
            ViewThatFits(in:.horizontal){
                HStack(spacing:18){frequency.frame(minWidth:125);gain.frame(minWidth:115);quality.frame(minWidth:115)}
                VStack(spacing:12){frequency;gain;quality}
            }
        }.foregroundStyle(t.ink).disabled(!enabled)
    }
    var numbers:some View{
        HStack(spacing:5){
            ForEach(0..<count,id:\.self){i in
                Button{choose(i)}label:{
                    Text("\(i+1)").font(.system(size:12)).frame(width:32,height:29)
                        .foregroundStyle(i==band.id ? t.accent:t.muted)
                        .background(i==band.id ? t.tonal:t.bg,in:RoundedRectangle(cornerRadius:6))
                        .overlay(RoundedRectangle(cornerRadius:6).stroke(i==band.id ? Color.clear:t.line,lineWidth:0.7))
                }.buttonStyle(.plain).accessibilityLabel("Band \(i+1)")
            }
        }
    }
    var frequency:some View{StudioSlider(t:t,name:"Frequency",value:String(format:"%.0f Hz",band.frequency),binding:Binding(get:{log10(max(20,band.frequency))},set:{edit(0,pow(10,$0))}),range:log10(20.0)...log10(hardware && !dawn ? 12000:20000))}
    var gain:some View{StudioSlider(t:t,name:"Gain",value:String(format:"%+0.1f dB",band.gain),binding:Binding(get:{max(speaker ? -8:-12,min(speaker ? 1.5:hardware ? 3:6,band.gain))},set:{edit(1,$0)}),range:(speaker ? -8.0:-12.0)...(speaker ? 1.5:hardware ? 3.0:6.0))}
    var quality:some View{StudioSlider(t:t,name:"Q",value:String(format:"%.2f",band.q),binding:Binding(get:{max(speaker ? 0.3:dawn ? 0.25:0.2,min(speaker ? 3:hardware ? 5:8,band.q))},set:{edit(2,$0)}),range:(speaker ? 0.3:dawn ? 0.25:0.2)...(speaker ? 3.0:hardware ? 5.0:8.0))}
}
func dbText(_ v:Double)->String{v>0.00001 ? String(format:"%.0f dBFS",20*log10(v)):"—"}
struct StudioMeter:View{
    let t:StudioTheme
    let label:String,value:String
    let level:Double
    var body:some View{
        VStack(alignment:.leading,spacing:5){
            HStack{Text(label).foregroundStyle(t.muted);Spacer();Text(value).monospacedDigit().foregroundStyle(t.ink)}.font(.system(size:10))
            GeometryReader{g in
                ZStack(alignment:.leading){Capsule().fill(t.line);Capsule().fill(t.green).frame(width:g.size.width*max(0,min(1,level)))}
            }.frame(height:5)
        }.frame(maxWidth:.infinity)
    }
}
struct SignalCard:View{
    @ObservedObject var m:Model
    let t:StudioTheme
    var condensed=false
    func fraction(_ v:Double)->Double{v>0.00001 ? max(0,min(1,(20*log10(v)+60)/60)):0}
    var body:some View{
        VStack(alignment:.leading,spacing:12){
            HStack{Text("Signal path").font(.system(size:16));Spacer();Text(m.active ? "\(Int(m.rate)) Hz · stereo":"EQ disabled").font(.system(size:11)).foregroundStyle(m.active ? t.green:t.muted)}
            if !condensed{
                ViewThatFits(in:.horizontal){
                    HStack(spacing:7){node("System audio","Input","wave");Contour(name:"chevron",color:t.muted,size:14);node("10-band EQ","Processing","tune");Contour(name:"chevron",color:t.muted,size:14);node(m.device,"Output","device")}
                    HStack{node("Input","","wave");Contour(name:"chevron",color:t.muted,size:12);node("EQ","","tune");Contour(name:"chevron",color:t.muted,size:12);node("Output","","device")}
                }
            }
            HStack(spacing:13){
                StudioMeter(t:t,label:"Input peak",value:m.active ? dbText(m.input):"—",level:fraction(m.input))
                StudioMeter(t:t,label:"Output peak",value:m.active ? dbText(m.level):"—",level:fraction(m.level))
                StudioMeter(t:t,label:"EQ delta",value:m.active ? (m.delta>0.00001 ? "Nonzero":"Zero"):"—",level:fraction(m.delta))
            }
            if !condensed{Text("Tap frames \(m.received) · rendered \(m.rendered) · underruns \(m.drops)").font(.system(size:10)).foregroundStyle(t.muted)}
        }.studioCard(t,filled:true)
    }
    func node(_ title:String,_ subtitle:String,_ icon:String)->some View{
        HStack(spacing:8){
            Contour(name:icon,color:t.accent,size:23)
            VStack(alignment:.leading,spacing:3){Text(title).font(.system(size:12)).lineLimit(1);if !subtitle.isEmpty{Text(subtitle).font(.system(size:10)).foregroundStyle(t.muted)}}
            Spacer(minLength:0)
        }.padding(9).frame(maxWidth:.infinity,minHeight:43).background(t.bg,in:RoundedRectangle(cornerRadius:7)).overlay(RoundedRectangle(cornerRadius:7).stroke(t.line,lineWidth:0.7))
    }
}
struct HeadroomCard:View{
    @ObservedObject var m:Model
    let t:StudioTheme
    var compact=false
    var body:some View{
        VStack(alignment:.leading,spacing:11){
            HStack{Text("Headroom").font(.system(size:16));Spacer();if compact{Text(String(format:"−%.1f dB",m.headroom)).foregroundStyle(t.accent).monospacedDigit()}}
            StudioSlider(t:t,name:"Preamp",value:String(format:"%.1f dB",m.preamp),binding:Binding(get:{m.preamp},set:{m.setPreamp($0)}),range:-24...0)
            HStack{Text(m.active ? "Live peak protection":"Potential peak headroom").foregroundStyle(t.muted);Spacer();Text(String(format:"−%.1f dB",m.headroom)).foregroundStyle(t.accent).monospacedDigit()}.font(.system(size:11))
            Toggle("Level-matched comparison",isOn:Binding(get:{m.match},set:{m.match=$0;tonal_set_match($0)})).toggleStyle(.checkbox).tint(t.accent).font(.system(size:11)).foregroundStyle(t.muted)
            if m.bypass && m.match && m.active{Text(String(format:"Original attenuation: −%.1f dB",m.referenceCut)).font(.system(size:10)).foregroundStyle(t.muted)}
        }.studioCard(t,filled:true)
    }
}
struct CompactHeadroom:View{
    @ObservedObject var m:Model
    let t:StudioTheme
    var body:some View{
        VStack(alignment:.leading,spacing:10){
            ViewThatFits(in:.horizontal){
                HStack(spacing:10){summary;Spacer(minLength:4);matched;StudioButton(t:t,label:m.showMore ? "Less":"More controls",icon:"chevron",compact:true){m.showMore.toggle()}}
                VStack(alignment:.leading,spacing:7){HStack{summary;Spacer();StudioButton(t:t,label:m.showMore ? "Less":"More",icon:"chevron",compact:true){m.showMore.toggle()}};matched}
            }
            if m.showMore{
                StudioSlider(t:t,name:"Preamp",value:String(format:"%.1f dB",m.preamp),binding:Binding(get:{m.preamp},set:{m.setPreamp($0)}),range:-24...0)
                if m.bypass && m.match && m.active{Text(String(format:"Original attenuation: −%.1f dB",m.referenceCut)).font(.system(size:10)).foregroundStyle(t.muted)}
            }
        }.studioCard(t,filled:true)
    }
    var summary:some View{
        HStack(spacing:7){Contour(name:"shield",color:t.accent,size:21);VStack(alignment:.leading,spacing:3){Text("Headroom").font(.system(size:13));Text(String(format:"−%.1f dB · peak protection",m.headroom)).font(.system(size:10)).foregroundStyle(t.muted)}}
    }
    var matched:some View{Toggle("Level-matched comparison",isOn:Binding(get:{m.match},set:{m.match=$0;tonal_set_match($0)})).toggleStyle(.checkbox).tint(t.accent).font(.system(size:11)).foregroundStyle(t.muted)}
}
struct StudioNavigation:View{
    @ObservedObject var m:Model
    @ObservedObject var dac:DACModel
    let t:StudioTheme
    let compact:Bool
    let width:CGFloat
    let pages=[("System EQ","tune","Tune"),("USB DAC","device","DAC"),("Profiles","bookmark","Profiles"),("Diagnostics","pulse","Status")]
    var body:some View{
        VStack(alignment:compact ? .center:.leading,spacing:14){
            if !compact{HStack(spacing:8){Contour(name:"tune",color:t.accent,size:26);Text("Tonal").font(.system(size:23,weight:.light))};Text("WORKSPACE").font(.system(size:10)).foregroundStyle(t.muted)}
            ForEach(0..<4,id:\.self){i in
                Button{m.navigate(i)}label:{
                    if compact{
                        VStack(spacing:5){Contour(name:pages[i].1,color:m.mode==i ? t.accent:t.muted,size:23).frame(width:46,height:40).background(m.mode==i ? t.tonal:Color.clear,in:RoundedRectangle(cornerRadius:8));Text(pages[i].2).font(.system(size:9)).foregroundStyle(t.muted)}
                    }else{
                        HStack(spacing:10){Contour(name:pages[i].1,color:m.mode==i ? t.accent:t.muted,size:21);Text(pages[i].0).font(.system(size:13));Spacer(minLength:0)}
                        .padding(.horizontal,10).frame(height:37).foregroundStyle(m.mode==i ? t.accent:t.ink)
                        .background(m.mode==i ? t.tonal:Color.clear,in:RoundedRectangle(cornerRadius:8))
                    }
                }.buttonStyle(.plain).help(pages[i].0)
            }
            if !compact{
                Rectangle().fill(t.line).frame(height:0.7)
                Text("SOUND OUTPUT").font(.system(size:10)).foregroundStyle(t.muted)
                Text("Click a device to switch").font(.system(size:10)).foregroundStyle(t.muted)
                ScrollView{
                    VStack(spacing:7){
                        ForEach(m.outputs){out in
                            Button{m.selectOutput(out)}label:{VStack(alignment:.leading,spacing:4){
                                HStack(alignment:.top,spacing:7){Contour(name:out.transport=="USB" ? "device":"wave",color:out.isDefault ? t.accent:t.muted,size:20);Text(out.name).font(.system(size:12)).lineLimit(2);Spacer(minLength:0);if !out.isDefault{Contour(name:"chevron",color:t.muted,size:13)}}
                                Text(out.transport+" · "+(out.rate>0 ? "\(Int(out.rate/1000)) kHz":"Unknown")).font(.system(size:10)).foregroundStyle(t.muted)
                                if out.isDefault{HStack(spacing:4){Circle().fill(t.green).frame(width:5,height:5);Text("Current output").font(.system(size:10)).foregroundStyle(t.green)}}
                            }.padding(8).frame(maxWidth:.infinity,alignment:.leading).background(out.isDefault ? t.bg:Color.clear,in:RoundedRectangle(cornerRadius:8))
                               .overlay(RoundedRectangle(cornerRadius:8).stroke(out.isDefault ? t.line:Color.clear,lineWidth:0.7))
                            }.buttonStyle(.plain).disabled(out.isDefault || out.uid?.isEmpty != false).help(out.isDefault ? "Current macOS output":"Switch macOS output to "+out.name)
                        }
                    }
                }.frame(maxHeight:210)
                StudioButton(t:t,label:"Refresh devices",icon:"restore",compact:true){m.refreshOutputs();dac.scan()}
                Rectangle().fill(t.line).frame(height:0.7)
                Text("ACTIVE MODE").font(.system(size:10)).foregroundStyle(t.muted)
                Text(m.active ? "System processing":m.lastMode==1 ? "Direct hardware workspace":"EQ disabled").font(.system(size:12)).foregroundStyle(m.active ? t.green:t.ink)
                Text("Local audio only\nNo recording or upload").font(.system(size:10)).foregroundStyle(t.muted)
            }else{
                Rectangle().fill(t.line).frame(height:0.7)
                Menu{
                    ForEach(m.outputs){out in Button{m.selectOutput(out)}label:{Text(out.name+(out.isDefault ? " ✓":""))}.disabled(out.isDefault || out.uid?.isEmpty != false)}
                    Divider();Button("Refresh devices"){m.refreshOutputs();dac.scan()}
                }label:{VStack(spacing:5){Contour(name:"wave",color:t.accent,size:23);Text("Output").font(.system(size:9))}}.menuStyle(.borderlessButton).fixedSize().help("Choose macOS sound output")
            }
            Spacer(minLength:5)
            Menu{
                ForEach(["System","Light","Dark"],id:\.self){a in Button{m.setAppearance(a)}label:{Text(a+(m.appearance==a ? " ✓":""))}}
            }label:{HStack{Contour(name:"more",color:t.muted,size:20);if !compact{Text("Appearance").font(.system(size:12))}}}.menuStyle(.borderlessButton).help("Appearance")
        }.padding(compact ? 9:15).frame(width:width).frame(maxHeight:.infinity,alignment:.top).background(t.nav).foregroundStyle(t.ink)
    }
}
struct ProfileInspector:View,Equatable{
    let m:Model
    let d:DACModel
    let t:StudioTheme
    let hardware:Bool
    let includeHeadroom:Bool
    private struct ProfileIdentity:Equatable {
        let selected,search,name,notice:String;let tab:Int;let saved:[Saved]
        let usable,valid,m2:Bool
    }
    private let identity:ProfileIdentity
    init(m:Model,d:DACModel,t:StudioTheme,hardware:Bool,includeHeadroom:Bool=true){
        self.m=m;self.d=d;self.t=t;self.hardware=hardware;self.includeHeadroom=includeHeadroom
        identity=ProfileIdentity(selected:hardware ? d.profile:m.current,search:hardware ? d.profileSearch:m.search,name:hardware ? d.name:m.profileName,notice:hardware ? "":m.notice,tab:hardware ? d.profileTab:m.profileTab,saved:hardware ? d.saved:m.saved,usable:!hardware || (d.snapshot?.eligible==true && d.snapshot?.pending==false && !d.busy),valid:!hardware || d.valid,m2:!hardware && m.airM2Available)
    }
    static func ==(a:ProfileInspector,b:ProfileInspector)->Bool{
        a.m===b.m && a.d===b.d && a.t.dark==b.t.dark && a.hardware==b.hardware && a.includeHeadroom==b.includeHeadroom && a.identity==b.identity
    }
    var search:Binding<String>{Binding(get:{hardware ? d.profileSearch:m.search},set:{if hardware{d.profileSearch=$0}else{m.search=$0}})}
    var tab:Binding<Int>{Binding(get:{hardware ? d.profileTab:m.profileTab},set:{if hardware{d.profileTab=$0}else{m.profileTab=$0}})}
    var name:Binding<String>{Binding(get:{hardware ? d.name:m.profileName},set:{if hardware{d.name=$0}else{m.profileName=$0}})}
    var selected:String{identity.selected}
    var saved:[Saved]{identity.saved}
    var usable:Bool{identity.usable}
    var names:[String]{
        let all=hardware ? hardwareProfiles.map{$0.0}:presets.map{$0.0}
        let filtered=tab.wrappedValue==0 ? Array(all.prefix(10)):Array(all.dropFirst(10))
        return filtered.filter{search.wrappedValue.isEmpty || $0.localizedCaseInsensitiveContains(search.wrappedValue)}
    }
    func glyph(_ n:String)->String{
        if n.contains("bass") || n.contains("Bass"){return "layers"}
        if n.contains("Vocal"){return "vocals"}
        if n.contains("Night") || n.contains("Soft"){return "moon"}
        if n.contains("Live") || n=="Rock"{return "live"}
        if n=="Warm"{return "tune"}
        if n.contains("Focus") || n=="Pop"{return "pulse"}
        return "wave"
    }
    var body:some View{
        VStack(alignment:.leading,spacing:11){
            Text(hardware ? "Hardware profiles":"Sound profiles").font(.system(size:20,weight:.light))
            HStack{
                Contour(name:"search",color:t.muted,size:17)
                TextField("Search profiles",text:search).textFieldStyle(.plain).font(.system(size:12))
            }.padding(9).background(t.panel,in:RoundedRectangle(cornerRadius:8))
            HStack(spacing:1){
                ForEach(Array(["Built-in","Fun","My profiles"].enumerated()),id:\.offset){i,label in
                    Button{tab.wrappedValue=i}label:{VStack(spacing:6){Text(label).font(.system(size:11)).lineLimit(1).foregroundStyle(tab.wrappedValue==i ? t.accent:t.muted);Rectangle().fill(tab.wrappedValue==i ? t.accent:t.line).frame(height:tab.wrappedValue==i ? 1.3:0.6)}}.buttonStyle(.plain).frame(maxWidth:.infinity)
                }
            }
            ScrollView{
                LazyVStack(alignment:.leading,spacing:2){
                    if tab.wrappedValue==2{
                        let list=saved.filter{search.wrappedValue.isEmpty || $0.name.localizedCaseInsensitiveContains(search.wrappedValue)}
                        if list.isEmpty{Text("No saved profiles yet").font(.system(size:12)).foregroundStyle(t.muted).padding(.vertical,15)}
                        ForEach(list){p in
                            HStack(spacing:2){
                                row(p.name,"bookmark"){if hardware{d.selectProfile(p.name,p.bands)}else{m.apply(p)}}
                                Button{if hardware{d.remove(p)}else{m.saved.removeAll{$0.id==p.id};m.saveLibrary()}}label:{Contour(name:"more",color:t.muted,size:17)}.buttonStyle(.plain).help("Delete saved profile")
                            }
                        }
                    }else{
                        if !hardware && tab.wrappedValue==0 && m.airM2Available{
                            let air=airM2Profiles.filter{search.wrappedValue.isEmpty || $0.name.localizedCaseInsensitiveContains(search.wrappedValue) || $0.purpose.localizedCaseInsensitiveContains(search.wrappedValue)}
                            if !air.isEmpty{
                                Text("MACBOOK AIR · M2").font(.system(size:10)).foregroundStyle(t.muted).padding(.top,8).padding(.bottom,4)
                                ForEach(air){p in row(p.name,glyph(p.name)){m.selectAirProfile(p.name)}.help(p.purpose)}
                                if !names.isEmpty{Text("BUILT-IN").font(.system(size:10)).foregroundStyle(t.muted).padding(.top,10).padding(.bottom,4)}
                            }
                        }
                        ForEach(names,id:\.self){n in
                            row(n,glyph(n)){
                                if hardware,let p=hardwareProfiles.first(where:{$0.0==n}){d.selectProfile(p.0,p.1)}
                                else if !hardware,let p=presets.first(where:{$0.0==n}){m.preset(p.0,p.1)}
                            }
                        }
                    }
                }
            }.frame(minHeight:115,maxHeight:hardware ? 180:350)
            HStack(spacing:5){
                TextField("Save current tuning",text:name).font(.system(size:12)).textFieldStyle(.plain).padding(7).background(t.panel,in:RoundedRectangle(cornerRadius:6))
                StudioButton(t:t,label:"Save",icon:"plus",compact:true){if hardware{d.saveProfile()}else{m.saveProfile()}}
                    .disabled(name.wrappedValue.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || (hardware && !d.valid) || saved.count>=50)
            }
            if !hardware && includeHeadroom{HeadroomCard(m:m,t:t)}
            if !hardware{
                HStack{
                    StudioButton(t:t,label:"Import",icon:"down",compact:true){m.importProfile()}
                    StudioButton(t:t,label:"Export",icon:"up",compact:true){m.exportProfile()}
                }
                if !m.notice.isEmpty{Text(m.notice).font(.caption2).foregroundStyle(t.muted).lineLimit(2)}
            }
        }.disabled(!usable).foregroundStyle(t.ink)
    }
    func row(_ name:String,_ icon:String,action:@escaping()->Void)->some View{
        Button(action:action){
            HStack(spacing:9){Contour(name:icon,color:selected==name ? t.accent:t.muted,size:19);Text(name).font(.system(size:12)).lineLimit(1);Spacer(minLength:0);if selected==name{Contour(name:"check",color:t.accent,size:16)}}
            .padding(.horizontal,7).frame(minHeight:31)
            .foregroundStyle(selected==name ? t.accent:t.ink).background(selected==name ? t.tonal:Color.clear,in:RoundedRectangle(cornerRadius:7))
        }.buttonStyle(.plain)
    }
}
struct HardwareInspector:View{
    @ObservedObject var m:Model;@ObservedObject var d:DACModel;let t:StudioTheme
    var body:some View{
        VStack(alignment:.leading,spacing:14){
            if d.connected,let url=Bundle.main.url(forResource:"device_art",withExtension:"png"),let image=NSImage(contentsOf:url){
                Image(nsImage:image).resizable().scaledToFit().frame(maxWidth:.infinity,maxHeight:145).padding(9).background(t.panel,in:RoundedRectangle(cornerRadius:12)).accessibilityLabel("Illustrative EW300 DSP artwork")
            }
            ProfileInspector(m:m,d:d,t:t,hardware:true).equatable()
            Rectangle().fill(t.line).frame(height:0.7)
            Text("Hardware safety").font(.system(size:17,weight:.light))
            ForEach(Array([("pulse","Diagnostics","Device identity · readback"),("restore","Backup & recovery","Original · interrupted write"),("shield","Safe bounds","20–12k Hz · +3 dB total")].enumerated()),id:\.offset){_,x in
                Button{m.navigate(3)}label:{
                    HStack(spacing:8){Contour(name:x.0,color:t.accent,size:23);VStack(alignment:.leading,spacing:3){Text(x.1).font(.system(size:13));Text(x.2).font(.system(size:10)).foregroundStyle(t.muted)};Spacer();Contour(name:"chevron",color:t.muted,size:17)}.padding(.vertical,5)
                }.buttonStyle(.plain)
            }
        }
    }
}
struct SystemWorkspace:View{
    @ObservedObject var m:Model
    let t:StudioTheme
    let wide:Bool,compact:Bool
    let graphHeight:CGFloat
    var body:some View{
        ScrollView{
            VStack(alignment:.leading,spacing:compact ? 11:17){
                ViewThatFits(in:.horizontal){
                    HStack(alignment:.center){heading;Spacer(minLength:8);actions}
                    VStack(alignment:.leading,spacing:9){heading;actions}
                }
                VStack(alignment:.leading,spacing:9){
                    HStack{VStack(alignment:.leading,spacing:4){Text(m.current).font(.system(size:16));Text("10 parametric filters").font(.system(size:11)).foregroundStyle(t.muted)};Spacer()
                        StudioButton(t:t,label:m.bypass ? "Hear EQ":"Compare original",icon:"eye",primary:m.bypass,compact:true){m.bypass.toggle();tonal_set_bypass(m.bypass)}.disabled(!m.active)
                    }
                    StudioGraph(t:t,bands:m.bands,reference:m.bands.map{Band(id:$0.id,frequency:$0.frequency,gain:0,q:$0.q)},selected:m.selected,hardware:false,rate:m.rate>0 ? m.rate:48000,choose:{m.selected=$0},move:{i,f,g in
                        if m.dragBand==nil{m.dragBand=i};let index=m.dragBand ?? i;if m.selected != index{m.selected=index};m.editGraph(index,f,max(-12,min(6,g)))
                    },dragEnd:{m.dragBand=nil;m.persistDevice()}).equatable().frame(height:graphHeight)
                    Text("Drag a filter · nominal response, not measured acoustics").font(.system(size:10)).foregroundStyle(t.muted)
                }.studioCard(t)
                if m.bands.indices.contains(m.selected){
                    BandControls(t:t,band:m.bands[m.selected],count:10,hardware:false,choose:{m.selected=$0},edit:{field,v in m.edit(field==0 ? "frequency":field==1 ? "gain":"q",v)},reset:{m.preset("Flat",presets[0].1)},speaker:m.airM2Available)
                }
                if wide{SignalCard(m:m,t:t)}
                else if compact{
                    CompactHeadroom(m:m,t:t)
                    SignalCard(m:m,t:t,condensed:true)
                }else{
                    HStack(alignment:.top,spacing:12){SignalCard(m:m,t:t).frame(maxWidth:.infinity);HeadroomCard(m:m,t:t).frame(width:275)}
                }
                Text(m.status).font(.system(size:11)).foregroundStyle(t.muted).lineLimit(3)
            }.padding(compact ? 15:22)
        }.foregroundStyle(t.ink)
    }
    var heading:some View{
        VStack(alignment:.leading,spacing:5){Text("Equalizer").font(.system(size:30,weight:.light));HStack(spacing:5){Contour(name:"device",color:t.muted,size:17);Text(m.device.isEmpty ? "Current system output":m.device).font(.system(size:12)).foregroundStyle(t.muted).lineLimit(1)}}
    }
    var actions:some View{
        HStack(spacing:8){
            StudioStatus(t:t,title:m.active ? (m.input>0.00001 ? "Audio flowing":"Waiting for signal"):"EQ disabled",positive:m.active && m.input>0.00001)
            StudioButton(t:t,label:m.active ? "Stop EQ":"Enable EQ",icon:"check",primary:true){if m.active{m.stop()}else{m.confirm=true}}
            if !wide{StudioButton(t:t,label:"Profiles",icon:"bookmark"){m.showProfiles=true}}
        }
    }
}
struct HardwareWorkspace:View{
    @ObservedObject var m:Model
    @ObservedObject var d:DACModel
    let t:StudioTheme
    let wide:Bool
    let graphHeight:CGFloat
    var canEdit:Bool{d.snapshot?.eligible==true && d.snapshot?.pending==false && !d.busy}
    var body:some View{
        ScrollView{
            VStack(alignment:.leading,spacing:15){
                ViewThatFits(in:.horizontal){
                    HStack{heading;Spacer();actions}
                    VStack(alignment:.leading){heading;actions}
                }
                if m.active{
                    HStack{Text("System EQ is active. Stop before any hardware write.").font(.system(size:12)).foregroundStyle(t.warning);Spacer();StudioButton(t:t,label:"Stop system EQ",icon:"check"){m.stop()}}.studioCard(t,filled:true)
                }
                if d.hasDawn{
                    HStack(alignment:.top,spacing:12){
                        Contour(name:"device",color:t.accent,size:40)
                        VStack(alignment:.leading,spacing:9){
                            Text("MOONDROP DAWN PRO2").font(.system(size:20,weight:.light))
                            Text("USB DAC detected · local hardware tuning").font(.system(size:12)).foregroundStyle(t.green)
                            ForEach(d.devices.filter{$0.dawn}){out in
                                Text((out.rate>0 ? "\(Int(out.rate/1000)) kHz · ":"") + (out.isDefault ? "Current output":"Not selected for output")).font(.system(size:11)).foregroundStyle(t.muted)
                            }
                            Text("Read hardware EQ directly over USB. No browser, network, or account.").font(.system(size:12)).foregroundStyle(t.muted)
                            StudioButton(t:t,label:"Read Dawn Pro 2",icon:"device",primary:true){d.readDawn()}.disabled(d.busy)
                            Text(d.dawnStatus).font(.system(size:11)).foregroundStyle(t.muted)
                            if let dawn=d.dawnSnapshot{
                                HStack{metric("Firmware",dawn.firmware);Spacer();metric("Stored slot",String(dawn.profile));Spacer();metric("Pre-gain",String(format:"%+.1f dB",dawn.preGain))}
                                HStack(alignment:.top,spacing:8){
                                    Contour(name:dawn.physicalMode==9 ? "check":"shield",color:dawn.physicalMode==9 ? t.green:t.warning,size:20)
                                    VStack(alignment:.leading,spacing:4){
                                        Text(dawn.physicalMode==9 ? "Custom EQ active":dawn.physicalMode==8 ? "Normal mode · hardware EQ bypassed":"Hardware EQ mode not verified").font(.system(size:14,weight:.medium)).foregroundStyle(dawn.physicalMode==9 ? t.green:t.warning)
                                        if dawn.physicalMode != 9{Text("Pause playback and remove IEMs. Hold both physical volume buttons to switch to Custom EQ (yellow), then tap Read Dawn Pro 2. Draft changes are not audible in Normal mode.").font(.system(size:11)).foregroundStyle(t.muted)}
                                    }
                                }.studioCard(t,filled:true)
                                Text(dawn.pending ? "Recovery required":dawn.verified ? "Reversible test passed":dawn.eligible ? "First Apply includes a reversible test":"Read only · unsupported baseline").font(.system(size:12)).foregroundStyle(t.accent)
                                if dawn.eligible && d.dawnDraft.count==8{
                                    StudioGraph(t:t,bands:d.dawnDraft,reference:dawn.bands.map{Band(id:$0.id,frequency:Double($0.frequency),gain:$0.gain,q:$0.q)},selected:d.dawnSelected,hardware:true,rate:96000,editable:!d.busy && !dawn.pending,dawn:true,choose:{d.dawnSelected=$0},move:{i,f,g in d.dawnSelected=i;d.editDawn(i,0,f);d.editDawn(i,1,g)},dragEnd:{}).frame(height:max(135,graphHeight-40))
                                    BandControls(t:t,band:d.dawnDraft[d.dawnSelected],count:8,hardware:true,choose:{d.dawnSelected=$0},edit:{field,v in d.editDawn(d.dawnSelected,field,v)},enabled:!d.busy && !dawn.pending,dawn:true)
                                    if !d.dawnValid{
                                        Text("Existing curve exceeds new-edit safety limits. Prepare a safe draft; your original stays untouched until you explicitly apply.").font(.system(size:11)).foregroundStyle(t.warning)
                                        StudioButton(t:t,label:"Prepare safe draft",icon:"shield"){d.prepareDawnDraft()}.disabled(d.busy || dawn.pending)
                                    }
                                    StudioSlider(t:t,name:"Draft pre-gain",value:String(format:"%.1f dB",d.dawnPreGain),binding:Binding(get:{d.dawnPreGain},set:{d.dawnPreGain=($0*256).rounded()/256}),range:-24...max(-23.99,dawn.preGain)).disabled(d.busy || dawn.pending || dawn.preGain<=(-24))
                                    Text(String(format:"Positive boost %.1f / %.1f dB · constrained by draft pre-gain",d.dawnDraft.reduce(0){$0+max(0,$1.gain)},min(3,max(0,-d.dawnPreGain)))).font(.system(size:11)).foregroundStyle(d.dawnValid ? t.green:t.warning)
                                    ViewThatFits(in:.horizontal){
                                        HStack{dawnButtons(dawn)}
                                        VStack(alignment:.leading){dawnButtons(dawn)}
                                    }
                                    Text("Draft only until Apply. First Apply automatically tests and restores the original before writing. Only peak filters and attenuation-only pre-gain. No flash, volume or mode changes. If EQ is inaudible, use the DAC’s physical custom-EQ mode.").font(.system(size:11)).foregroundStyle(t.muted)
                                }else{
                                    ForEach(dawn.bands){band in
                                        HStack{Text(String(band.id+1)).foregroundStyle(t.accent);Text(band.kind);Spacer();Text("\(band.frequency) Hz");Text(String(format:"%+.1f dB",band.gain))}.font(.system(size:11))
                                    }
                                }
                            }
                        }
                        Spacer(minLength:0)
                    }.studioCard(t,filled:true)
                }
                if let s=d.snapshot{
                    metrics(s)
                    VStack(alignment:.leading,spacing:9){
                        HStack{VStack(alignment:.leading,spacing:4){Text(d.profile+" · preview").font(.system(size:15)).foregroundStyle(t.accent);Text(d.compare ? "Draft · original backup":"Draft · DAC readback").font(.system(size:11)).foregroundStyle(t.muted)};Spacer()
                           StudioButton(t:t,label:d.compare ? "Show readback":"Compare original",icon:"eye",primary:d.compare,compact:true){d.compare.toggle()}.disabled((s.originalBands ?? []).isEmpty)}
                        StudioGraph(t:t,bands:d.draft,reference:d.compare ? (s.originalBands ?? s.bands):s.bands,selected:d.selected,hardware:true,rate:48000,editable:canEdit,choose:{d.selected=$0},move:{i,f,g in
                            guard canEdit else{return};if d.dragBand==nil{d.dragBand=i};d.selected=d.dragBand ?? i;d.edit(d.selected,0,f);d.edit(d.selected,1,max(-12,min(3,g)))
                        },dragEnd:{d.dragBand=nil}).frame(height:max(150,graphHeight-36))
                        Text("Stored Hz · nominal control curve").font(.system(size:10)).foregroundStyle(t.muted)
                    }.studioCard(t)
                    if d.draft.indices.contains(d.selected){
                        BandControls(t:t,band:d.draft[d.selected],count:5,hardware:true,choose:{d.selected=$0},edit:{field,v in d.edit(d.selected,field,v)},enabled:canEdit)
                    }
                    safety(s)
                }else if d.connected || !d.hasDawn{
                    HStack(alignment:.top,spacing:12){Contour(name:"device",color:t.accent,size:40);VStack(alignment:.leading,spacing:9){Text(d.connected ? "Ready to read EW300 DSP":"No supported hardware DSP detected").font(.system(size:20,weight:.light));Text(d.status).font(.system(size:12)).foregroundStyle(t.muted);Text("Other USB DACs are discovered as audio outputs. Direct native tuning is available only for the exact supported EW300.").font(.system(size:12)).foregroundStyle(t.muted)}}.studioCard(t,filled:true)
                }
                Text("Pause playback and remove IEMs before a hardware write. Do not disconnect until verification completes.").font(.system(size:11)).foregroundStyle(t.muted)
            }.padding(22)
        }.foregroundStyle(t.ink)
    }
    @ViewBuilder func dawnButtons(_ s:DawnSnapshot)->some View{
        StudioButton(t:t,label:"Test & restore",icon:"restore"){d.ask("Test Dawn & restore")}.disabled(!s.eligible || s.physicalMode != 9 || s.pending || d.busy || m.active)
        StudioButton(t:t,label:s.verified ? "Apply to DAC":"Test & apply",icon:"check",primary:true){d.ask("Apply Dawn EQ")}.disabled(!s.eligible || s.physicalMode != 9 || !d.dawnValid || s.pending || d.busy || m.active)
        if s.pending{StudioButton(t:t,label:"Recover pending",icon:"restore"){d.ask("Recover Dawn")}.disabled(d.busy || m.active)}
        else if s.original{StudioButton(t:t,label:"Restore original",icon:"restore"){d.ask("Restore original Dawn")}.disabled(!s.verified || d.busy || m.active)}
    }
    var heading:some View{VStack(alignment:.leading,spacing:5){Text("Hardware equalizer").font(.system(size:29,weight:.light));Text(d.hasDawn ? "USB device tuning · local native interface":"Direct control · five filters on the connected DSP").font(.system(size:12)).foregroundStyle(t.muted)}}
    var actions:some View{
        HStack{if d.busy{ProgressView().controlSize(.small)}
            StudioButton(t:t,label:"Read DAC",icon:"device",primary:true){d.execute("Read DAC")}.disabled(!d.connected || d.busy)
            if !wide && d.connected{StudioButton(t:t,label:"Profiles",icon:"bookmark"){m.showProfiles=true}}
        }
    }
    func metrics(_ s:DACSnapshot)->some View{
        ViewThatFits(in:.horizontal){
            HStack(spacing:15){VStack(alignment:.leading,spacing:4){Text("SIMGOT EW300 DSP").font(.system(size:15));Text("Connected · readback available").font(.system(size:11)).foregroundStyle(t.green)};Spacer(minLength:0);metric("Firmware",s.firmware);metric("Hardware EQ",s.eqOn ? "5 bands":"Off");metric("DAC gain · read-only",String(format:"%+0.1f dB",s.leftGain))}
            VStack(alignment:.leading,spacing:10){Text("SIMGOT EW300 DSP").font(.system(size:15));HStack{metric("Firmware",s.firmware);Spacer();metric("Hardware EQ",s.eqOn ? "5 bands":"Off");Spacer();metric("DAC gain",String(format:"%+0.1f dB",s.leftGain))}}
        }.studioCard(t,filled:true)
    }
    func metric(_ label:String,_ v:String)->some View{VStack(alignment:.leading,spacing:5){Text(v).font(.system(size:19,weight:.light));Text(label).font(.system(size:10)).foregroundStyle(t.muted)}}
    func safety(_ s:DACSnapshot)->some View{
        VStack(alignment:.leading,spacing:12){
            HStack(alignment:.top){Contour(name:"shield",color:s.verified ? t.green:t.accent,size:25)
                VStack(alignment:.leading,spacing:6){Text(s.pending ? "Recovery required":s.verified ? "Hardware test passed":s.eligible ? "Hardware test required":"Read only").font(.system(size:14)).foregroundStyle(s.verified ? t.green:t.accent)
                Text(d.status).font(.system(size:11)).foregroundStyle(t.muted).lineLimit(3);Text(String(format:"Total positive gain +%.1f / +3 dB",d.boost)).font(.system(size:11)).foregroundStyle(d.valid ? t.green:t.warning)}
                Spacer(minLength:0)
            }
            ViewThatFits(in:.horizontal){
                HStack{hardwareButtons;Spacer(minLength:0)}
                VStack(alignment:.leading){hardwareButtons}
            }
        }.studioCard(t,filled:true)
    }
    @ViewBuilder var hardwareButtons:some View{
        if let s=d.snapshot{
            StudioButton(t:t,label:"Test & restore",icon:"restore"){d.ask("Test & restore")}.disabled(!s.eligible || s.pending || d.busy || m.active)
            StudioButton(t:t,label:"Apply to DAC",icon:"check",primary:true){d.ask("Apply to DAC")}.disabled(!s.verified || !d.valid || s.pending || d.busy || m.active)
            if s.pending{StudioButton(t:t,label:"Recover pending",icon:"restore"){d.ask("Recover interrupted write")}.disabled(d.busy || m.active)}
        }
    }
}
struct DiagnosticsWorkspace:View{
    @ObservedObject var m:Model;@ObservedObject var d:DACModel;let t:StudioTheme
    var body:some View{
        ScrollView{
            VStack(alignment:.leading,spacing:17){
                Text("Diagnostics").font(.system(size:30,weight:.light))
                SignalCard(m:m,t:t)
                VStack(alignment:.leading,spacing:12){
                    HStack{Text("Tonal change").font(.system(size:18,weight:.light));Spacer();StudioStatus(t:t,title:m.active && m.toneValid ? "Rendered signal measured":"Waiting for audio",positive:m.active && m.toneValid)}
                    HStack(spacing:22){
                        metric("Bass vs mids",m.active && m.toneValid ? String(format:"%+.1f dB",m.bassDelta):"—")
                        Spacer()
                        metric("Mid reference",m.active && m.toneValid ? "0.0 dB":"—")
                        Spacer()
                        metric("Treble vs mids",m.active && m.toneValid ? String(format:"%+.1f dB",m.trebleDelta):"—")
                    }
                    Text("Relative band-energy change from input to software output, independent of overall preamp attenuation. These are broad-band render metrics, not headphone acoustic measurements. Play broadband audio and wait a second; no recording is stored.").font(.system(size:11)).foregroundStyle(t.muted)
                }.studioCard(t,filled:true)
                VStack(alignment:.leading,spacing:12){
                    HStack{Text("Hardware status").font(.system(size:19,weight:.light));Spacer();StudioButton(t:t,label:"Read DAC",icon:"device"){d.execute("Read DAC")}.disabled(!d.connected || d.busy)}
                    Text(d.status).font(.system(size:12)).foregroundStyle(t.muted)
                    if let s=d.snapshot{
                        HStack{metric("Firmware",s.firmware);Spacer();metric("EQ",s.eqOn ? "Enabled":"Off");Spacer();metric("DAC gain",String(format:"%+0.1f / %+0.1f dB",s.leftGain,s.rightGain));Spacer();metric("Validation",s.verified ? "Passed":"Not tested")}
                        Rectangle().fill(t.line).frame(height:0.7)
                        Text("Original tuning & recovery").font(.system(size:16,weight:.light))
                        ViewThatFits(in:.horizontal){
                            HStack{restore(s)}
                            VStack(alignment:.leading){restore(s)}
                        }
                        if s.pending{Text("Pending hardware write: recover before another write.").foregroundStyle(t.warning).font(.system(size:12))}
                    }
                }.studioCard(t,filled:true)
                VStack(alignment:.leading,spacing:10){
                    Text("Safe bounds").font(.system(size:18,weight:.light))
                    Text("Five peak filters · 20–12,000 stored Hz · −12 to +3 dB per band · Q 0.2–5 · +3 dB total positive gain.").font(.system(size:12)).foregroundStyle(t.muted)
                    Text("These are conservative app bounds, not the physical maximum or a hearing-safety guarantee.").font(.system(size:12)).foregroundStyle(t.muted)
                    StudioButton(t:t,label:"Copy diagnostics",icon:"up"){
                        let details="Tonal 0.9.2 | output \(m.device) | \(m.status) | tap \(m.received), rendered \(m.rendered), underruns \(m.drops) | DAC \(d.status)"
                        NSPasteboard.general.clearContents();NSPasteboard.general.setString(details,forType:.string)
                    }
                }.studioCard(t)
            }.padding(22)
        }.foregroundStyle(t.ink)
    }
    func metric(_ label:String,_ v:String)->some View{VStack(alignment:.leading,spacing:5){Text(v).font(.system(size:14));Text(label).font(.system(size:10)).foregroundStyle(t.muted)}}
    @ViewBuilder func restore(_ s:DACSnapshot)->some View{
        StudioButton(t:t,label:"Test & restore",icon:"restore"){d.ask("Test & restore")}.disabled(!s.eligible || s.pending || m.active || d.busy)
        StudioButton(t:t,label:"Restore original tuning",icon:"restore"){d.ask("Restore original tuning")}.disabled(!s.original || !s.verified || s.pending || d.busy || m.active)
        StudioButton(t:t,label:"Recover interrupted write",icon:"shield"){d.ask("Recover interrupted write")}.disabled(!s.pending || m.active || d.busy)
    }
}
struct TonalRoot:View{
    @ObservedObject var m:Model
    @StateObject private var dac:DACModel
    init(m:Model,dac:DACModel?=nil){self.m=m;_dac=StateObject(wrappedValue:dac ?? DACModel())}
    @Environment(\.colorScheme) private var scheme
    var t:StudioTheme{StudioTheme(dark:scheme == .dark)}
    var body:some View{
        GeometryReader{g in
            let wide=g.size.width>=1300
            let compact=g.size.width<1080
            let navWidth:CGFloat=compact ? 70:wide ? 205:180
            let gh:CGFloat=compact ? max(120,min(181,g.size.height*0.24)):max(150,min(290,g.size.height*(wide ? 0.30:0.32)))
            HStack(spacing:0){
                StudioNavigation(m:m,dac:dac,t:t,compact:compact,width:navWidth)
                Rectangle().fill(t.line).frame(width:0.7)
                switch m.mode{
                case 0:SystemWorkspace(m:m,t:t,wide:wide,compact:compact,graphHeight:gh).frame(maxWidth:.infinity)
        .alert("Enable system EQ?",isPresented:$m.confirm){
            Button("Enable"){m.start()};Button("Cancel",role:.cancel){}
        }message:{Text("Pause playback and set a low listening volume before enabling. macOS may request system audio permission. No audio is recorded or stored.")}

                case 1:HardwareWorkspace(m:m,d:dac,t:t,wide:wide,graphHeight:gh).frame(maxWidth:.infinity)
                case 2:ScrollView{VStack(alignment:.leading,spacing:15){HStack{Text(m.lastMode==1 ? "Hardware profiles":"Sound profiles").font(.system(size:29,weight:.light));Spacer();StudioButton(t:t,label:"Back to tuning",icon:"chevron"){m.navigate(m.lastMode)}};ProfileInspector(m:m,d:dac,t:t,hardware:m.lastMode==1).equatable()}.padding(24)}.frame(maxWidth:.infinity)
                default:DiagnosticsWorkspace(m:m,d:dac,t:t).frame(maxWidth:.infinity)
                }
                if wide && m.mode<2{
                    Rectangle().fill(t.line).frame(width:0.7)
                    ScrollView{
                        if m.mode==0{ProfileInspector(m:m,d:dac,t:t,hardware:false).equatable().padding(18)}
                        else if dac.connected || !dac.hasDawn{HardwareInspector(m:m,d:dac,t:t).padding(18)}
                        else{VStack(alignment:.leading,spacing:10){Text("Local hardware EQ").font(.system(size:18,weight:.light));Text("Dawn Pro 2 uses eight filters and a different protocol. Tonal’s five-band EW300 hardware profiles do not apply. System EQ remains available locally.").font(.system(size:12)).foregroundStyle(t.muted)}.padding(18)}
                    }.frame(width:292).background(t.bg)
                }
            }.background(t.bg).foregroundStyle(t.ink).tint(t.accent)
        }
        .frame(minWidth:760,minHeight:500)
        .alert(dac.confirmAction ?? "Hardware action",isPresented:$dac.showConfirmation){
            Button("Confirm"){if let op=dac.confirmAction,!m.active{dac.execute(op)}};Button("Cancel",role:.cancel){}
        }message:{Text("Pause playback, remove the IEMs and keep the DAC connected. For the first Dawn Apply, Tonal runs a reversible test, restores the exact original, then applies only if the test passes. Recovery snapshots and readback remain local.")}
        .sheet(isPresented:$m.showProfiles){
            VStack(alignment:.leading,spacing:10){HStack{Text("Profiles").font(.system(size:20,weight:.light));Spacer();StudioButton(t:t,label:"Done",icon:"check"){m.showProfiles=false}}
                ScrollView{if m.lastMode==1{HardwareInspector(m:m,d:dac,t:t)}else{ProfileInspector(m:m,d:dac,t:t,hardware:false).equatable()}}.frame(maxHeight:.infinity)
            }.padding(20).frame(width:350,height:640).background(t.bg).foregroundStyle(t.ink).tint(t.accent)
        }
    }
}


@MainActor func runUIChecks()->Bool{
    // Renderer operates on synthetic states only. No system tap, HID queries or writes are started.
    let app=NSApplication.shared
    app.setActivationPolicy(.prohibited)
    let folder=URL(fileURLWithPath:FileManager.default.currentDirectoryPath).appendingPathComponent("build/ui-checks")
    do{try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)}catch{print(error);return false}
    let m=Model(preview:true),d=DACModel(preview:true)
    let selected=m.selected,gain=m.bands[m.selected].gain,compare=m.bypass
    let cases:[(String,CGFloat,CGFloat,ColorScheme,Int)]=[
        ("system-light-wide",1360,780,.light,0),("system-dark-wide",1360,780,.dark,0),
        ("dac-light-wide",1360,780,.light,1),("dac-dark-wide",1360,780,.dark,1),
        ("profiles-light",1024,640,.light,2),("profiles-dark",1024,640,.dark,2),("system-standard",1248,760,.dark,0),("system-compact",1024,640,.light,0),("system-short",800,500,.dark,0),("dawn-light-wide",1360,780,.light,1),("dawn-dark-compact",900,640,.dark,1)]
    for (name,w,h,look,mode) in cases{
        m.mode=mode;m.lastMode=mode==2 ? 0:mode;m.active=(mode==0 || mode==2)
        if name.hasPrefix("dawn-"){
            d.devices=[USBOutput(name:"DAWN PRO2",rate:48000,isDefault:false,supported:false,dawn:true)]
            d.snapshot=nil;d.draft=[];d.status="MOONDROP DAWN PRO2 detected • local EQ"
            let fixture=(0..<8).map{DawnBand(id:$0,frequency:[60,150,350,800,1700,3500,8000,16000][$0],gain:0,q:1,type:2)}
            d.dawnSnapshot=DawnSnapshot(firmware:"1.5",physicalMode:9,profile:9,preGain:-3,offset:0,bands:fixture,eligible:true,verified:false,pending:false,original:false)
            d.dawnPreGain = -3
            d.dawnDraft=fixture.map{Band(id:$0.id,frequency:Double($0.frequency),gain:$0.gain,q:$0.q)}
            guard d.hasDawn && !d.connected else{return false}
        }
        let window=NSWindow(contentRect:NSRect(x:-15000,y:-15000,width:w,height:h),styleMask:[.borderless],backing:.buffered,defer:false)
        window.isReleasedWhenClosed=false
        let host=NSHostingView(rootView:TonalRoot(m:m,dac:d).environment(\.colorScheme,look).frame(width:w,height:h))
        window.contentView=host
        host.frame=NSRect(x:0,y:0,width:w,height:h);host.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        RunLoop.current.run(until:Date().addingTimeInterval(0.15))
        host.layoutSubtreeIfNeeded();host.displayIfNeeded()
        guard let rep=host.bitmapImageRepForCachingDisplay(in:host.bounds) else{print("Layout bitmap unavailable: "+name);return false}
        host.cacheDisplay(in:host.bounds,to:rep)
        guard let png=rep.representation(using:.png,properties:[:]) else{print("Render failed: "+name);return false}
        window.close()
        do{try png.write(to:folder.appendingPathComponent(name+".png"),options:.atomic)}catch{print(error);return false}
        guard m.selected==selected,m.bands[m.selected].gain==gain,m.bypass==compare else{print("State changed during resize");return false}
        print("Layout rendered: "+name+" \(Int(w))x\(Int(h))")
    }
    return true
}
