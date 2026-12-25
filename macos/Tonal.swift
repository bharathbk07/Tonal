import SwiftUI
import AppKit
import Foundation
import Darwin
import UniformTypeIdentifiers

struct Band: Codable, Identifiable, Equatable {
    var id: Int
    var frequency: Double
    var gain: Double
    var q: Double
}
struct Saved: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var bands: [Band]
    var preamp: Double
}
let frequencies: [Double] = [31, 63, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
let presets: [(String,[Double])] = [
    ("Flat", [0,0,0,0,0,0,0,0,0,0]),
    ("Deep bass", [3,3,1,0,-1,-1,0,0,0,0]),
    ("Bass punch", [0,3,3,1,-1,-1,0,0,0,0]),
    ("Warm", [1,2,2,1,0,0,-1,-1,-2,-1]),
    ("V-shape", [2,2,1,0,-1,-2,-1,1,2,2]),
    ("Vocals", [-2,-2,-1,0,1,2,2,0,-1,-1]),
    ("Pop", [1,1,0,0,-1,0,2,2,0,0]),
    ("Rock", [2,1,0,-1,-1,0,1,2,1,0]),
    ("Classical", [0,0,0,-1,-1,0,1,1,1,1]),
    ("Soft treble", [0,0,0,0,0,0,-1,-2,-3,-3]),
    ("Skyline", [-1,-2,-2,-1,0,1,2,2,0,-1]),
    ("Cinema Rumble", [4,3,1,-1,-2,-1,0,1,0,-1]),
    ("Club Drop", [3,3,2,0,-2,-2,-1,0,0,-1]),
    ("Live Stage", [-1,-1,-2,-1,0,1,2,1,0,-1]),
    ("Vocal Spotlight", [-4,-3,-2,-1,1,2,3,1,-1,-2]),
    ("Retro Radio", [-8,-7,-4,-2,1,2,1,-3,-6,-8]),
    ("Night Drift", [1,1,0,0,-1,-1,-2,-3,-4,-5]),
    ("Air Detail", [-1,-1,0,0,0,1,1,1,2,3]),
    ("Game Focus", [-3,-3,-2,-1,0,1,3,2,0,-1])
]
func bandsFor(_ gains: [Double]) -> [Band] {
    frequencies.enumerated().map { Band(id: $0.offset, frequency: $0.element, gain: gains[$0.offset], q: 0.85) }
}
// v0.4 factory voicings: sparse, targeted peaking filters instead of adjacent boosts.
// Generic tonal starting points, not calibrated correction for any specific speaker or headphone.
struct PresetFilter {
    let band:Int
    let hz:Double
    let db:Double
    let q:Double
    init(_ band:Int,_ hz:Double,_ db:Double,_ q:Double){self.band=band;self.hz=hz;self.db=db;self.q=q}
}
let previousVoicings:[String:[PresetFilter]] = [
    "Flat":[],
    "Deep bass":[.init(1,55,2.6,0.85),.init(3,210,-0.7,1.05)],
    "Bass punch":[.init(2,95,2.5,1.2),.init(3,260,-0.8,1.05)],
    "Warm":[.init(2,170,1.7,0.85),.init(7,4200,-0.85,0.95)],
    "V-shape":[.init(1,82,2.3,0.9),.init(5,800,-1.1,0.9),.init(8,7500,1.6,1.05)],
    "Vocals":[.init(2,180,-1.2,0.95),.init(6,2300,1.9,1.15)],
    "Pop":[.init(2,95,1.5,0.95),.init(3,350,-0.65,1),.init(6,2700,1.4,0.95)],
    "Rock":[.init(2,110,1.8,1),.init(3,360,-1.15,1.1),.init(6,3000,1.8,1.0)],
    "Classical":[.init(3,220,-0.65,0.9),.init(7,3500,0.9,1.05),.init(8,10500,0.9,0.95)],
    "Soft treble":[.init(7,5300,-1.4,1.15),.init(8,9200,-1.7,1.2)],
    "Skyline":[.init(2,160,-0.65,0.8),.init(5,850,-1.15,1.1),.init(7,3700,1.5,1.05),.init(8,9500,1,1.15)],
    "Cinema Rumble":[.init(1,48,3.3,0.9),.init(3,260,-1,1.1)],
    "Club Drop":[.init(1,75,3.0,1.1),.init(3,300,-1.65,1.05),.init(7,4500,1.15,1.1)],
    "Live Stage":[.init(2,150,-0.8,0.9),.init(4,650,-1,1.2),.init(6,2700,1.8,1.05),.init(8,8000,0.9,1.0)],
    "Vocal Spotlight":[.init(2,120,-1.7,0.8),.init(3,350,-1.4,1.15),.init(6,2500,2.7,1.05),.init(8,8500,-0.8,1.1)],
    "Retro Radio":[.init(2,115,-5,0.75),.init(5,750,2.0,1.0),.init(8,7500,-4.8,0.75)],
    "Night Drift":[.init(2,105,0.9,0.9),.init(6,2600,-1,1),.init(8,7800,-2.0,0.95)],
    "Air Detail":[.init(2,140,-0.65,0.9),.init(7,4300,0.6,1.2),.init(8,10800,1.8,1.1)],
    "Game Focus":[.init(2,100,-1.8,0.9),.init(3,260,-0.9,1.05),.init(6,2700,2.3,1.05),.init(8,6500,0.5,1.1)]
]
func previousSoftwareBands(_ name:String,speaker:Bool)->[Band]{
    var bands=bandsFor(Array(repeating:0,count:10))
    for spec in previousVoicings[name] ?? []{
        var f=spec.hz,g=spec.db,q=spec.q
        if speaker {
            // Avoid wasting headroom on low positive gain where small speakers cannot reproduce it well.
            if g>0 && f<110 {f=145;g=min(g,1.35);q=max(0.95,q)}
            else if g>0 && f<250 {g=min(g,1.3)}
            else if g>0 && f>7000 {g=min(g,0.9)}
            else if g>0 {g=min(g,1.85)}
            if name=="Cinema Rumble" || name=="Club Drop",g>0 && f<250{g=min(1.55,g)}
        }
        bands[spec.band]=Band(id:spec.band,frequency:f,gain:g,q:q)
    }
    return bands
}
let voicings:[String:[PresetFilter]] = [
    "Flat":[],
    "Deep bass":[.init(1,52,4.5,0.85),.init(3,225,-1.15,1.05)],
    "Bass punch":[.init(2,95,4.1,1.2),.init(3,280,-1.6,1.0)],
    "Warm":[.init(2,170,2.8,0.85),.init(4,530,-1.35,1.05),.init(7,4500,-0.8,0.95)],
    "V-shape":[.init(1,82,3.8,0.9),.init(5,820,-2.4,1.0),.init(8,7500,2.8,1.05)],
    "Vocals":[.init(2,180,-2.0,0.95),.init(4,520,-1.1,1.1),.init(6,2300,3.5,1.0)],
    "Pop":[.init(2,98,2.8,0.95),.init(3,350,-1.2,1.05),.init(6,2700,2.4,1.05)],
    "Rock":[.init(2,110,3.0,1),.init(3,360,-2.0,1.1),.init(6,3000,3.0,1.0)],
    "Classical":[.init(3,230,-1.15,0.9),.init(7,3500,1.4,1.05),.init(8,10500,1.55,0.95)],
    "Soft treble":[.init(7,5300,-3.2,1.05),.init(8,9300,-2.7,1.15)],
    "Skyline":[.init(2,160,-1.4,0.8),.init(5,850,-2.3,1.1),.init(7,3700,2.8,1.05),.init(8,9500,1.8,1.15)],
    "Cinema Rumble":[.init(1,48,5.0,0.9),.init(3,260,-1.7,1.1)],
    "Club Drop":[.init(1,75,4.6,1.1),.init(3,310,-2.5,1.05),.init(7,4500,1.8,1.1)],
    "Live Stage":[.init(2,150,-1.4,0.9),.init(4,650,-1.6,1.2),.init(6,2700,3,1.05),.init(8,8000,1.5,1.0)],
    "Vocal Spotlight":[.init(2,120,-2.6,0.8),.init(3,350,-2.1,1.15),.init(6,2500,4.0,1.05),.init(8,8500,-1.1,1.1)],
    "Retro Radio":[.init(2,125,-7.6,0.75),.init(5,750,3.0,1.0),.init(8,7500,-7,0.75)],
    "Night Drift":[.init(2,105,1.5,0.9),.init(6,2600,-1.6,1),.init(8,7800,-3.4,0.95)],
    "Air Detail":[.init(2,140,-1.1,0.9),.init(7,4300,1.0,1.2),.init(8,10800,3.0,1.1)],
    "Game Focus":[.init(2,100,-3.0,0.9),.init(3,260,-1.5,1.05),.init(6,2700,3.8,1.05),.init(8,6500,0.9,1.1)]
]
func tunedSoftwareBands(_ name:String,speaker:Bool)->[Band]{
    var bands=bandsFor(Array(repeating:0,count:10))
    for spec in voicings[name] ?? []{
        var f=spec.hz,g=spec.db,q=spec.q
        if speaker {
            // Keep a stronger perceptible upper-bass adjustment rather than chasing deep sub-bass.
            if g>0 && f<120 {f=145;g=min(g,3.4);q=max(0.95,q)}
            else if g>0 && f<250 {g=min(g,3.0)}
            else if g>0 && f>7000 {g=min(g,2.35)}
            else if g>0 {g=min(g,3.4)}
        }
        bands[spec.band]=Band(id:spec.band,frequency:f,gain:g,q:q)
    }
    return bands
}
func factoryVoicingChecks()->Bool{
    let names=presets.map{$0.0}
    guard names.count==19,Set(names).count==19,Set(names)==Set(voicings.keys) else{return false}
    for speaker in [false,true] {
        var fingerprints=Set<String>(),worst=0.0
        for name in names {
            let b=tunedSoftwareBands(name,speaker:speaker)
            guard b.count==10,b.enumerated().allSatisfy({i,x in x.id==i && (20...20000).contains(x.frequency) && (-12...6).contains(x.gain) && (0.2...8).contains(x.q)}) else{return false}
            let active=b.filter{abs($0.gain)>0.01}
            guard active.count<=4,(name=="Flat") == active.isEmpty else{return false}
            if speaker && active.contains(where:{$0.gain>0 && $0.frequency<110}) {return false}
            let key=active.map{"\($0.frequency)/\($0.gain)/\($0.q)"}.joined(separator:";")
            guard fingerprints.insert(key).inserted else{return false}
            let data=b.flatMap{[$0.frequency,$0.gain,$0.q]}
            data.withUnsafeBufferPointer{tonal_set_profile($0.baseAddress,0)}
            let headroom=tonal_headroom()
            if name=="Flat" && abs(headroom)>0.001 {return false}
            if !headroom.isFinite || headroom>(speaker ? 4.8:6.5){return false}
            worst=max(worst,headroom)
        }
        print("Factory voicings: 19 \(speaker ? "speaker" : "headphone") profiles, max auto headroom \(String(format:"%.2f",worst)) dB")
    }
    return true
}
// MacBook Air M2 (Mac14,2) speaker listening profiles. Apple documents the four-speaker
// system, but these are hand-voiced suggestions, not acoustic calibration or spatial DSP.
struct AirProfile:Identifiable {
    let name:String
    let purpose:String
    let filters:[PresetFilter]
    var id:String{name}
    var bands:[Band]{
        var b=bandsFor(Array(repeating:0,count:10))
        for f in filters{b[f.band]=Band(id:f.band,frequency:f.hz,gain:f.db,q:f.q)}
        return b
    }
}
let airM2Profiles:[AirProfile] = [
    .init(name:"EQ Check · Mid Cut",purpose:"Diagnostic only: intentionally obvious, attenuation-only midrange dip",filters:[.init(5,1000,-6.0,0.8),.init(6,2200,-1.0,1.0)]),
    .init(name:"Apple Gentle",purpose:"Experimental, cut-only tuning for the single-clock M2 speaker engine; not measured acoustics",filters:[.init(3,360,-0.8,1.0),.init(6,2700,-0.5,1.1),.init(8,8500,-0.35,1.0)]),
    .init(name:"Air M2 Natural",purpose:"Gentle presence and body, preserve the original character",filters:[.init(2,185,1.25,0.85),.init(4,470,-0.65,1.0),.init(6,2600,0.8,1.0),.init(8,8500,0.35,1.1)]),
    .init(name:"Air M2 Studio",purpose:"Natural, balanced everyday listening",filters:[.init(2,170,1.8,0.9),.init(4,440,-1.4,1.05),.init(6,2500,1.2,1.1),.init(8,8200,-0.6,1.2)]),
    .init(name:"Air M2 Full",purpose:"Stronger upper bass without sub-bass boost",filters:[.init(2,150,3.2,0.95),.init(3,330,-1.6,1.0),.init(6,3000,0.75,1.1),.init(8,9000,0.45,1.1)]),
    .init(name:"Air M2 Dialogue",purpose:"Speech, calls, podcasts and interviews",filters:[.init(2,180,-1.8,1.0),.init(4,480,-2.0,1.15),.init(6,2300,3.3,0.95),.init(8,6500,-0.9,1.15)]),
    .init(name:"Air M2 Music",purpose:"Lively vocals and instruments, gentle V-shape",filters:[.init(2,155,2.6,0.9),.init(4,650,-1.5,1.05),.init(7,3550,1.45,1.1),.init(8,9000,1.35,1.0)]),
    .init(name:"Air M2 Cinema",purpose:"Body for film music and clearer dialogue; tonal only",filters:[.init(2,140,3.4,0.95),.init(4,400,-1.8,1.1),.init(6,2200,1.9,1.15),.init(8,7900,-0.7,1.1)]),
    .init(name:"Air M2 Acoustic",purpose:"Less boxiness, articulate acoustic instruments",filters:[.init(3,230,0.85,0.85),.init(4,425,-1.7,1.3),.init(6,2850,1.9,1.15),.init(8,10500,0.8,1.1)]),
    .init(name:"Air M2 Night",purpose:"Softer presence and treble for late-night listening",filters:[.init(2,170,1.1,0.9),.init(6,2800,-1.2,1.05),.init(7,5800,-2.4,1.15),.init(9,10000,-1.4,1.3)]),
    .init(name:"Air M2 Focus",purpose:"Clearer game and dialogue cues without bass-heavy tuning",filters:[.init(2,180,-2.2,0.9),.init(4,520,-1.5,1.1),.init(6,2800,3.5,1.1),.init(8,7200,0.85,1.25)])
]
func readMacModel()->String{
    var size=0
    guard sysctlbyname("hw.model",nil,&size,nil,0)==0,size>0,size<256 else{return ""}
    var bytes=[CChar](repeating:0,count:size)
    let ok=bytes.withUnsafeMutableBufferPointer{sysctlbyname("hw.model",$0.baseAddress,&size,nil,0)}
    return ok==0 ? String(cString:bytes):""
}
func airProfileEligible(model:String,builtInSpeaker:Bool)->Bool{
    model=="Mac14,2" && builtInSpeaker
}
func airProfileChecks()->Bool{
    guard airM2Profiles.count==11,Set(airM2Profiles.map{$0.name}).count==11,airProfileEligible(model:"Mac14,2",builtInSpeaker:true),!airProfileEligible(model:"Mac14,2",builtInSpeaker:false),!airProfileEligible(model:"Mac14,3",builtInSpeaker:true) else{return false}
    var maxProtection=0.0,signatures=Set<String>()
    for p in airM2Profiles{
        let b=p.bands,active=b.filter{abs($0.gain)>0.01}
        guard b.count==10,active.count>=2,active.count<=4,Set(p.filters.map{$0.band}).count==p.filters.count else{return false}
        guard b.enumerated().allSatisfy({i,x in x.id==i && (20...20000).contains(x.frequency) && (-12...6).contains(x.gain) && (0.2...8).contains(x.q)}),!active.contains(where:{$0.gain>0&&$0.frequency<110}) else{return false}
        let key=active.map{"\($0.frequency):\($0.gain):\($0.q)"}.joined(separator:";")
        guard signatures.insert(key).inserted else{return false}
        b.flatMap{[$0.frequency,$0.gain,$0.q]}.withUnsafeBufferPointer{tonal_set_profile($0.baseAddress,0)}
        let protection=tonal_headroom()
        guard protection.isFinite,protection<=4.5 else{return false}
        maxProtection=max(maxProtection,protection)
    }
    print("Air M2 speaker pack: eleven distinct profiles, output eligibility passed, max headroom \(String(format:"%.2f",maxProtection)) dB")
    return true
}
struct AudioOutput: Codable, Identifiable, Equatable {
    let id: UInt32
    var uid: String? = nil
    let name: String
    let transport: String
    let rate: Double
    let isDefault: Bool
}
final class Model: ObservableObject {
    let macHardwareModel=readMacModel()
    @Published var bands = bandsFor(presets[0].1)
    @Published var selected = 4
    @Published var active = false
    @Published var bypass = false
    @Published var preamp = 0.0
    @Published var current = "Flat"
    @Published var device = ""
    @Published var status = "Ready • EQ disabled"
    @Published var level = 0.0
    @Published var rate = 0.0
    @Published var drops: UInt64 = 0
    @Published var input = 0.0
    @Published var delta = 0.0
    @Published var rendered: UInt64 = 0
    @Published var received: UInt64 = 0
    @Published var saved: [Saved] = []
    @Published var search = ""
    @Published var profileName = ""
    @Published var confirm = false
    @Published var mode = 0
    @Published var lastMode = 0
    @Published var appearance = UserDefaults.standard.string(forKey:"Tonal.appearance") ?? "System"
    @Published var profileTab = 0
    @Published var showProfiles = false
    @Published var showMore = false
    @Published var headroom = 0.0
    @Published var referenceCut = 0.0
    @Published var toneValid = false
    @Published var bassDelta = 0.0
    @Published var trebleDelta = 0.0
    @Published var match = true
    @Published var outputs: [AudioOutput] = []
    @Published var notice = ""
    private var tickCount = 0
    private var isPreview=false
    var dragBand: Int? = nil
    private var timer: Timer?
    private var activation = Date()
    private var lastFrames: UInt64 = 0
    private var lastFrameTime = Date()
    private var cleanupPending = false
    private var lastSynced:[Double]=[]
    private var lastSyncedPreamp=Double.nan
    private var lastSyncedSpeaker=false
    private var pendingPersist:DispatchWorkItem?
    init(preview:Bool=false) {
        if preview {
            isPreview=true
            bands=tunedSoftwareBands("Warm",speaker:false);selected=2;current="Warm";device="EW300 DSP";active=true;rate=48000;headroom=3.5;preamp = -2;input=0.126;level=0.063;delta=0.04;status="Illustrative signal state";received=48000;rendered=48000
            outputs=[AudioOutput(id:1,uid:"demo-dac",name:"EW300 DSP",transport:"USB",rate:48000,isDefault:true),AudioOutput(id:2,uid:"demo-speaker",name:"MacBook speakers",transport:"Built-in",rate:48000,isDefault:false)]
            return
        }
        if let data=UserDefaults.standard.data(forKey:"Tonal.profiles"),let value=try? JSONDecoder().decode([Saved].self,from:data){saved=value.filter{valid($0.bands)}}
        device = String(cString: tonal_output())
        restoreDevice()
        refreshOutputs()
        sync()
        timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in self?.tick() }
    }
    deinit { timer?.invalidate();pendingPersist?.cancel();tonal_stop() }
    func valid(_ b:[Band])->Bool {
        b.count==10 && b.enumerated().allSatisfy{ i,x in x.id==i && x.frequency.isFinite && (20...20000).contains(x.frequency) && x.gain.isFinite && (-12...6).contains(x.gain) && x.q.isFinite && (0.2...8).contains(x.q)}
    }
    func tick() {
        tickCount+=1
        if cleanupPending {
            if tonal_native_reference(){cleanupPending=false;status="Apple Native • audio resources released"}
            else{status="Audio cleanup pending • quit Tonal if it persists"}
            return
        }
        if airM2Available && match {match=false;tonal_set_match(false)}
        if tickCount%8==0{refreshOutputs()}
        let next=tickCount%4==0 ? String(cString:tonal_output()):device
        if next != device {
            if active { stop("Output changed • activate again") }
            persistDevice()
            device=next; restoreDevice();sync()
        }
        if active {
            if !tonal_route_valid(){
                let detail=String(cString:tonal_error())
                stop(detail.isEmpty ? "Audio route changed • Apple Native restored":detail)
                return
            }
            if tonal_is_native_comparison(){
                level=0;input=0;delta=0;headroom=0;referenceCut=0;toneValid=false;status="Apple Native • direct macOS playback · no tap";lastFrameTime=Date();lastFrames=0
                return
            }
            let newLevel=tonal_peak(),newHead=tonal_headroom(),newRef=tonal_reference_attenuation(),newValid=tonal_tone_valid(),newBass=tonal_bass_delta(),newTreble=tonal_treble_delta(),newInput=tonal_input_peak(),newDelta=tonal_delta_peak(),newRendered=tonal_rendered_frames(),newRate=tonal_rate(),newDrops=tonal_underruns()
            if level != newLevel{level=newLevel};if headroom != newHead{headroom=newHead};if referenceCut != newRef{referenceCut=newRef};if toneValid != newValid{toneValid=newValid};if abs(bassDelta-newBass)>0.05{bassDelta=newBass};if abs(trebleDelta-newTreble)>0.05{trebleDelta=newTreble};if input != newInput{input=newInput};if delta != newDelta{delta=newDelta};if rendered != newRendered{rendered=newRendered};if rate != newRate{rate=newRate};if drops != newDrops{drops=newDrops}
            let f=tonal_frames();received=f
            if f != lastFrames { lastFrames=f;lastFrameTime=Date() }
            if f>0 && rendered>0 {
                if tonal_is_single_clock(){status=input>0.00001 ? "Active • M2 single-clock stereo · conservative correction":"M2 single clock • waiting for non-silent signal"}
                else{status=bypass ? "Comparing original (level matched if enabled)" : input>0.00001 ? "Active • system audio flowing" : "Active • waiting for non-silent signal"}
            }
            else { status = "Waiting for audio • check permission" }
            if Date().timeIntervalSince(lastFrameTime)>8 {
                stop("No tap data • EQ disabled; check permission or start playback manually")
            }
        }
    }
    func start() {
        guard !cleanupPending else{return}
        bypass=false
        sync()
        if tonal_start() {
            active=true;activation=Date();lastFrameTime=Date();lastFrames=0;status="Waiting for audio • permission may be required";rate=tonal_rate()
        } else {let error=String(cString:tonal_error());cleanupPending = !tonal_native_reference();status=cleanupPending ? "Audio cleanup pending • quit Tonal if it persists":error;active=false}
    }
    func stop(_ message:String="Ready • Apple Native"){
        let cleaned=tonal_native_reference()
        cleanupPending = !cleaned
        active=false;bypass=false;level=0;input=0;delta=0;toneValid=false;bassDelta=0;trebleDelta=0;rendered=0;received=0;rate=0
        status=cleaned ? message : "Audio cleanup pending • quit Tonal if it persists"
    }
    func toggle(){active ? stop() : start()}
    func sync(){
        var values=bands.flatMap{[$0.frequency,$0.gain,$0.q]}
        let speaker=airM2Available
        if speaker{
            if match{match=false}
            values.withUnsafeMutableBufferPointer{tonal_bound_speaker_profile($0.baseAddress)}
            let bounded=(0..<bands.count).map{i in Band(id:i,frequency:values[3*i],gain:values[3*i+1],q:values[3*i+2])}
            if bands != bounded{bands=bounded}
        }
        if values != lastSynced || preamp != lastSyncedPreamp || speaker != lastSyncedSpeaker{
            values.withUnsafeBufferPointer{buffer in
                if speaker{tonal_set_speaker_profile(buffer.baseAddress,preamp)}
                else{tonal_set_profile(buffer.baseAddress,preamp)}
            }
            lastSynced=values;lastSyncedPreamp=preamp;lastSyncedSpeaker=speaker
        }
        tonal_set_match(match);tonal_set_bypass(bypass)
        let now=tonal_headroom();if headroom != now{headroom=now}
    }
    func editGraph(_ i:Int,_ frequency:Double,_ gain:Double){
        guard bands.indices.contains(i),frequency.isFinite,gain.isFinite else{return}
        var next=bands;next[i].frequency=frequency;next[i].gain=gain;applyEdit(next)
    }
    func edit(_ field:String,_ value:Double){
        guard bands.indices.contains(selected),value.isFinite else{return}
        var next=bands
        switch field{case "frequency":next[selected].frequency=value;case "gain":next[selected].gain=value;default:next[selected].q=value}
        applyEdit(next)
    }
    private func applyEdit(_ candidate:[Band]){
        var next=candidate
        if airM2Available{
            var v=next.flatMap{[$0.frequency,$0.gain,$0.q]}
            v.withUnsafeMutableBufferPointer{tonal_bound_speaker_profile($0.baseAddress)}
            next=(0..<next.count).map{i in Band(id:i,frequency:v[i*3],gain:v[i*3+1],q:v[i*3+2])}
        }
        guard next != bands else{return}
        bands=next;if current != "Custom"{current="Custom"}
        sync();schedulePersistence()
    }
    func setPreamp(_ value:Double){
        guard value.isFinite else{return}
        let v=max(-24,min(0,value));if preamp==v{return}
        preamp=v;sync();schedulePersistence()
    }
    private func schedulePersistence(){
        pendingPersist?.cancel();guard !isPreview else{return}
        let key=deviceProfileKey,snapshot=Saved(name:current,bands:bands,preamp:preamp)
        let work=DispatchWorkItem{if let data=try? JSONEncoder().encode(snapshot){UserDefaults.standard.set(data,forKey:key)}}
        pendingPersist=work;DispatchQueue.main.asyncAfter(deadline:.now()+0.25,execute:work)
    }
    var builtInSpeaker:Bool {
        device.localizedCaseInsensitiveContains("speaker") && (device.localizedCaseInsensitiveContains("MacBook") || outputs.contains{$0.isDefault && $0.transport=="Built-in" && $0.name.localizedCaseInsensitiveContains("speaker")})
    }
    var airM2Available:Bool {airProfileEligible(model:macHardwareModel,builtInSpeaker:builtInSpeaker)}
    func selectAirProfile(_ name:String){
        guard airM2Available,let p=airM2Profiles.first(where:{$0.name==name}) else{return}
        bands=p.bands;current=p.name;preamp=0;sync();schedulePersistence()
    }
    func preset(_ name:String,_ gains:[Double]){
        bands=voicings[name] == nil ? bandsFor(gains) : tunedSoftwareBands(name,speaker:builtInSpeaker)
        current=name;preamp=0;sync();persistDevice()
    }
    func apply(_ p:Saved){guard valid(p.bands) else{return};bands=p.bands;current=p.name;preamp=max(-24,min(0,p.preamp));sync();persistDevice()}
    func saveProfile(){
        let name=profileName.trimmingCharacters(in:.whitespacesAndNewlines);guard !name.isEmpty,saved.count<50 else{return}
        saved.append(Saved(name:String(name.prefix(40)),bands:bands,preamp:preamp));profileName="";saveLibrary()
    }
    func saveLibrary(){if let d=try? JSONEncoder().encode(saved){UserDefaults.standard.set(d,forKey:"Tonal.profiles")}}
    var deviceProfileKey:String {airM2Available ? "Tonal.device.M2.v093" : "Tonal.device."+device}
    func persistDevice(){pendingPersist?.cancel();pendingPersist=nil;guard !isPreview else{return};if let d=try? JSONEncoder().encode(Saved(name:current,bands:bands,preamp:preamp)){UserDefaults.standard.set(d,forKey:deviceProfileKey)}}
    func restoreDevice(){
        if let d=UserDefaults.standard.data(forKey:deviceProfileKey),let p=try? JSONDecoder().decode(Saved.self,from:d),valid(p.bands),p.preamp.isFinite {let legacy=presets.first(where:{$0.0==p.name}).map{bandsFor($0.1)}
            func same(_ a:[Band],_ b:[Band])->Bool{a.count==b.count && zip(a,b).allSatisfy{x,y in x.frequency==y.frequency && x.gain==y.gain && x.q==y.q}}
            let matchesLegacy=legacy.map{same($0,p.bands)} ?? false
            let matchesPrior=voicings[p.name] != nil && (same(previousSoftwareBands(p.name,speaker:true),p.bands) || same(previousSoftwareBands(p.name,speaker:false),p.bands))
            bands=(matchesLegacy || matchesPrior) ? tunedSoftwareBands(p.name,speaker:builtInSpeaker):p.bands
            current=p.name;preamp=max(-24,min(0,p.preamp))}
        else if airM2Available,let gentle=airM2Profiles.first(where:{$0.name=="Apple Gentle"}) {bands=gentle.bands;current=gentle.name;preamp=0}
        else {bands=bandsFor(presets[0].1);current="Flat";preamp=0}
    }
    var automaticHeadroom:Double { headroom }
    func selectOutput(_ out:AudioOutput){
        guard !out.isDefault,let uid=out.uid,!uid.isEmpty else{return}
        if isPreview{return}
        let wasActive=active
        if wasActive{stop("Changing system output")}
        persistDevice()
        let ok=uid.withCString{tonal_select_output(out.id,$0)}
        let reason=ok ? "":String(cString:tonal_error())
        let actual=String(cString:tonal_output())
        device=actual;refreshOutputs();restoreDevice();sync()
        status=ok ? "Output switched • EQ disabled":reason
        if ok{notice="Output: "+actual+(wasActive ? " · Enable EQ again if wanted":"")}
        else{notice=reason}
    }
    func refreshOutputs(){let json=String(cString:tonal_outputs());let next=(try? JSONDecoder().decode([AudioOutput].self,from:Data(json.utf8))) ?? [];if next != outputs{outputs=next}}
    func navigate(_ page:Int){if page<2{lastMode=page};mode=page;showProfiles=false}
    func setAppearance(_ value:String){appearance=value;UserDefaults.standard.set(value,forKey:"Tonal.appearance")}
    func importProfile(){
        let panel=NSOpenPanel();panel.allowedContentTypes=[.json];panel.allowsMultipleSelection=false;panel.canChooseDirectories=false
        guard panel.runModal() == .OK,let url=panel.url else{return}
        do{let size=(try url.resourceValues(forKeys:[.fileSizeKey])).fileSize ?? 0;guard size<=65536 else{notice="Profile too large";return};let p=try JSONDecoder().decode(Saved.self,from:Data(contentsOf:url));guard valid(p.bands),p.preamp.isFinite else{notice="Invalid 10-band profile";return};apply(p);notice="Imported \(p.name)"}catch{notice="Invalid profile: \(error.localizedDescription)"}
    }
    func exportProfile(){
        let panel=NSSavePanel();panel.allowedContentTypes=[.json];panel.nameFieldStringValue="Tonal-\(current).json"
        guard panel.runModal() == .OK,let url=panel.url else{return}
        do{let encoder=JSONEncoder();encoder.outputFormatting=[.prettyPrinted,.sortedKeys];try encoder.encode(Saved(name:current,bands:bands,preamp:preamp)).write(to:url,options:.atomic);notice="Profile exported"}catch{notice=error.localizedDescription}
    }
}
// Synthetic model path; no live tap/HID interaction or preference writes.
func profileResponsivenessCheck()->Bool{
    let m=Model(preview:true)
    m.device="MacBook Air Speakers"
    m.outputs=[AudioOutput(id:1,uid:"fixture",name:m.device,transport:"Built-in",rate:48000,isDefault:true)]
    guard m.airM2Available else{return true}
    var times=[Double]();times.reserveCapacity(300)
    for i in 0..<300{
        let p=airM2Profiles[i%airM2Profiles.count]
        let begin=CFAbsoluteTimeGetCurrent();m.selectAirProfile(p.name)
        times.append((CFAbsoluteTimeGetCurrent()-begin)*1e6)
        if m.current != p.name || m.bands.count != 10{return false}
    }
    m.selectAirProfile("EQ Check · Mid Cut")
    guard m.bands.contains(where:{$0.frequency==1000 && $0.gain == -6}) else{return false}
    times.sort()
    print(String(format:"Profile selection: 300 synthetic changes, p50 %.1f µs / p95 %.1f µs",times[150],times[285]))
    return true
}
final class AppDelegate:NSObject,NSApplicationDelegate{func applicationWillTerminate(_ notification:Notification){tonal_stop()}}
@main struct TonalApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var model=Model()
    init(){if CommandLine.arguments.contains("--output-check"){
        let before=String(cString:tonal_output())
        let outputs=(try? JSONDecoder().decode([AudioOutput].self,from:Data(String(cString:tonal_outputs()).utf8))) ?? []
        let current=outputs.first(where:{$0.isDefault})
        let bad = !tonal_select_output(0,nil)
        let stale=current.map{!tonal_select_output($0.id,"invalid-uid")} ?? false
        let same=current.flatMap{$0.uid}.map{uid in uid.withCString{tonal_select_output(current!.id,$0)}} ?? false
        let unchanged=String(cString:tonal_output())==before
        print("Output inventory: \(outputs.map{$0.name}.joined(separator:", "))")
        print("Invalid ID rejected: \(bad), stale UID rejected: \(stale), current output no-op: \(same), output unchanged: \(unchanged)")
        exit(bad && stale && same && unchanged ? 0:1)
    };if CommandLine.arguments.contains("--dawn-read"){let ok=dawn_read();print(ok ? String(cString:dawn_snapshot()):String(cString:dac_error()));exit(ok ? 0:1)};if CommandLine.arguments.contains("--dac-inventory"){print(String(cString:dac_inventory()));exit(0)};if CommandLine.arguments.contains("--ui-check"){exit(runUIChecks() ? 0:1)};if CommandLine.arguments.contains("--selftest"){let eq=tonal_selftest(), dac=dac_selftest();let factory=factoryVoicingChecks();let mac=airProfileChecks();let transport=tonal_transport_selftest(),enhance=tonal_speaker_enhance_selftest();let responsiveness=profileResponsivenessCheck();let ok=eq && dac && factory && mac && transport && enhance && responsiveness;print("DSP numeric tests: \(eq ? "pass" : "fail") · DAC protocol tests: \(dac ? "pass" : "fail")");exit(ok ? 0:1)}}
    var body:some Scene{
      WindowGroup("Tonal"){TonalRoot(m:model).preferredColorScheme(model.appearance == "Light" ? .light : model.appearance == "Dark" ? .dark : nil)}
      .defaultSize(width:1280,height:780)
      MenuBarExtra("Tonal",systemImage:"waveform.path"){
        Text(model.status);Text(model.device)
        Menu("Sound output"){
            ForEach(model.outputs){out in
                Button{model.selectOutput(out)}label:{Text(out.name+(out.isDefault ? " ✓":""))}.disabled(out.isDefault || out.uid?.isEmpty != false)
            }
            Divider()
            Button("Refresh devices"){model.refreshOutputs()}
        }
        Button(model.active ? "Disable EQ":"Open Tonal"){if model.active{model.stop()}else{NSApplication.shared.activate(ignoringOtherApps:true);NSApplication.shared.windows.first?.makeKeyAndOrderFront(nil)}}
        Button("Quit Tonal"){model.stop();NSApplication.shared.terminate(nil)}
      }
    }
}
