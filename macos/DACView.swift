import SwiftUI
import Foundation
import AppKit

// Profiles ported from the Apache-2.0 Tonal Android reference.
let hardwareProfiles: [(String,[Band])] = [
    ("Flat", [Band(id: 0, frequency: 60.0, gain: 0.0, q: 0.85),Band(id: 1, frequency: 150.0, gain: 0.0, q: 0.9),Band(id: 2, frequency: 600.0, gain: 0.0, q: 1.0),Band(id: 3, frequency: 2500.0, gain: 0.0, q: 1.0),Band(id: 4, frequency: 8000.0, gain: 0.0, q: 1.0)]),
    ("Deep bass", [Band(id: 0, frequency: 45.0, gain: 2.0, q: 0.65),Band(id: 1, frequency: 90.0, gain: 1.0, q: 0.9),Band(id: 2, frequency: 300.0, gain: -1.7, q: 1.0),Band(id: 3, frequency: 2400.0, gain: -1.0, q: 0.9),Band(id: 4, frequency: 8500.0, gain: -1.0, q: 1.3)]),
    ("Bass punch", [Band(id: 0, frequency: 70.0, gain: 1.0, q: 0.9),Band(id: 1, frequency: 140.0, gain: 2.0, q: 1.0),Band(id: 2, frequency: 450.0, gain: -2.0, q: 1.1),Band(id: 3, frequency: 2500.0, gain: -1.0, q: 1.0),Band(id: 4, frequency: 8000.0, gain: -0.7, q: 1.1)]),
    ("Warm", [Band(id: 0, frequency: 100.0, gain: 1.0, q: 0.7),Band(id: 1, frequency: 230.0, gain: 1.5, q: 0.75),Band(id: 2, frequency: 700.0, gain: -0.4, q: 1.0),Band(id: 3, frequency: 3000.0, gain: -1.0, q: 1.0),Band(id: 4, frequency: 8000.0, gain: -2.5, q: 1.2)]),
    ("V-shape", [Band(id: 0, frequency: 65.0, gain: 1.5, q: 0.8),Band(id: 1, frequency: 180.0, gain: 0.4, q: 0.9),Band(id: 2, frequency: 800.0, gain: -2.0, q: 0.85),Band(id: 3, frequency: 3000.0, gain: -0.5, q: 1.0),Band(id: 4, frequency: 9000.0, gain: 1.1, q: 0.9)]),
    ("Vocals", [Band(id: 0, frequency: 80.0, gain: -1.8, q: 0.75),Band(id: 1, frequency: 240.0, gain: -1.5, q: 1.0),Band(id: 2, frequency: 1100.0, gain: 1.0, q: 0.9),Band(id: 3, frequency: 2600.0, gain: 2.0, q: 1.1),Band(id: 4, frequency: 7000.0, gain: -1.0, q: 1.2)]),
    ("Pop", [Band(id: 0, frequency: 75.0, gain: 1.0, q: 0.85),Band(id: 1, frequency: 230.0, gain: -1.0, q: 1.0),Band(id: 2, frequency: 900.0, gain: 0.0, q: 0.9),Band(id: 3, frequency: 2400.0, gain: 1.0, q: 1.1),Band(id: 4, frequency: 8500.0, gain: 1.0, q: 1.1)]),
    ("Rock", [Band(id: 0, frequency: 85.0, gain: 1.3, q: 0.9),Band(id: 1, frequency: 220.0, gain: -1.0, q: 1.0),Band(id: 2, frequency: 850.0, gain: -1.5, q: 1.0),Band(id: 3, frequency: 2500.0, gain: 1.7, q: 1.2),Band(id: 4, frequency: 6500.0, gain: -0.5, q: 1.5)]),
    ("Classical", [Band(id: 0, frequency: 70.0, gain: 0.0, q: 0.8),Band(id: 1, frequency: 220.0, gain: -0.8, q: 0.9),Band(id: 2, frequency: 850.0, gain: 0.5, q: 1.0),Band(id: 3, frequency: 3300.0, gain: 0.8, q: 0.9),Band(id: 4, frequency: 8500.0, gain: 1.6, q: 0.8)]),
    ("Soft treble", [Band(id: 0, frequency: 70.0, gain: 0.5, q: 0.85),Band(id: 1, frequency: 250.0, gain: 0.0, q: 0.9),Band(id: 2, frequency: 1000.0, gain: 0.0, q: 1.0),Band(id: 3, frequency: 4500.0, gain: -1.5, q: 1.1),Band(id: 4, frequency: 8000.0, gain: -3.0, q: 1.2)]),
    ("Skyline 3D-style", [Band(id: 0, frequency: 100.0, gain: -1.0, q: 0.8),Band(id: 1, frequency: 420.0, gain: -3.5, q: 0.8),Band(id: 2, frequency: 2200.0, gain: 1.4, q: 1.0),Band(id: 3, frequency: 6500.0, gain: 1.2, q: 1.1),Band(id: 4, frequency: 8000.0, gain: -4.0, q: 1.5)]),
    ("Cinema Rumble", [Band(id: 0, frequency: 55.0, gain: 2.0, q: 0.7),Band(id: 1, frequency: 160.0, gain: -0.8, q: 0.9),Band(id: 2, frequency: 650.0, gain: -2.5, q: 0.8),Band(id: 3, frequency: 2500.0, gain: 1.0, q: 1.1),Band(id: 4, frequency: 8000.0, gain: -4.0, q: 1.5)]),
    ("Club Drop", [Band(id: 0, frequency: 60.0, gain: 1.8, q: 0.75),Band(id: 1, frequency: 115.0, gain: 1.2, q: 0.9),Band(id: 2, frequency: 320.0, gain: -4.0, q: 0.85),Band(id: 3, frequency: 1400.0, gain: -3.0, q: 1.0),Band(id: 4, frequency: 8000.0, gain: -3.8, q: 1.5)]),
    ("Live Stage", [Band(id: 0, frequency: 120.0, gain: -1.0, q: 0.8),Band(id: 1, frequency: 350.0, gain: -2.7, q: 0.85),Band(id: 2, frequency: 1100.0, gain: 0.6, q: 1.0),Band(id: 3, frequency: 3300.0, gain: 1.8, q: 1.0),Band(id: 4, frequency: 8000.0, gain: -4.0, q: 1.5)]),
    ("Vocal Spotlight", [Band(id: 0, frequency: 100.0, gain: -4.0, q: 0.7),Band(id: 1, frequency: 250.0, gain: -2.5, q: 0.85),Band(id: 2, frequency: 1200.0, gain: 1.0, q: 1.0),Band(id: 3, frequency: 2600.0, gain: 2.0, q: 1.1),Band(id: 4, frequency: 8000.0, gain: -4.8, q: 1.5)]),
    ("Retro Radio", [Band(id: 0, frequency: 90.0, gain: -12.0, q: 0.65),Band(id: 1, frequency: 280.0, gain: -7.0, q: 0.7),Band(id: 2, frequency: 1100.0, gain: 2.5, q: 1.2),Band(id: 3, frequency: 5000.0, gain: -8.0, q: 0.7),Band(id: 4, frequency: 10000.0, gain: -12.0, q: 0.8)]),
    ("Night Drift", [Band(id: 0, frequency: 110.0, gain: 0.8, q: 0.75),Band(id: 1, frequency: 300.0, gain: -0.6, q: 0.9),Band(id: 2, frequency: 2000.0, gain: -2.0, q: 1.0),Band(id: 3, frequency: 4500.0, gain: -3.0, q: 1.0),Band(id: 4, frequency: 8000.0, gain: -5.5, q: 1.5)]),
    ("Air Detail", [Band(id: 0, frequency: 100.0, gain: -1.8, q: 0.8),Band(id: 1, frequency: 400.0, gain: -1.2, q: 0.9),Band(id: 2, frequency: 1600.0, gain: 0.6, q: 1.2),Band(id: 3, frequency: 5000.0, gain: 1.8, q: 1.1),Band(id: 4, frequency: 8000.0, gain: -3.5, q: 1.5)]),
    ("Game Focus", [Band(id: 0, frequency: 80.0, gain: -5.0, q: 0.75),Band(id: 1, frequency: 300.0, gain: -3.5, q: 0.9),Band(id: 2, frequency: 1500.0, gain: 1.1, q: 1.3),Band(id: 3, frequency: 3500.0, gain: 1.9, q: 1.1),Band(id: 4, frequency: 8000.0, gain: -4.6, q: 1.5)]),
]

struct USBOutput: Decodable, Identifiable {
    var id: String { name + String(rate) }
    let name: String
    let rate: Double
    let isDefault: Bool
    let supported: Bool
    let dawn: Bool
}
struct DawnBand: Decodable, Identifiable {
    let id: Int
    let frequency: Int
    let gain: Double
    let q: Double
    let type: Int
    var kind: String { ["Disabled","Low shelf","Peaking","High shelf","Low pass","High pass"].indices.contains(type) ? ["Disabled","Low shelf","Peaking","High shelf","Low pass","High pass"][type] : "Unknown" }
}
struct DawnSnapshot: Decodable {
    let firmware: String
    let physicalMode: Int
    let profile: Int
    let preGain: Double
    let offset: Double
    let bands: [DawnBand]
    let eligible: Bool
    let verified: Bool
    let pending: Bool
    let original: Bool
}
struct DACSnapshot: Decodable {
    let bands: [Band]
    let firmware: String
    let eqOn: Bool
    let leftGain: Double
    let rightGain: Double
    let eligible: Bool
    let verified: Bool
    let pending: Bool
    let original: Bool
    let originalBands: [Band]?
}
final class DACModel: ObservableObject {
    @Published var devices: [USBOutput] = []
    @Published var snapshot: DACSnapshot?
    @Published var dawnSnapshot: DawnSnapshot?
    @Published var dawnDraft:[Band]=[]
    @Published var dawnSelected=0
    @Published var dawnPreGain=0.0
    @Published var dawnStatus="Read Dawn Pro 2 to start"
    @Published var draft: [Band] = []
    @Published var status = "Checking connected USB audio devices"
    @Published var busy = false
    @Published var profile = "Current DAC"
    @Published var confirmAction: String? = nil
    @Published var showConfirmation = false
    @Published var selected = 0
    @Published var compare = false
    @Published var profileTab = 0
    @Published var profileSearch = ""
    @Published var name = ""
    @Published var saved: [Saved] = []
    var dragBand: Int? = nil
    private let queue=DispatchQueue(label:"com.bk.tonal.dac")
    private var timer:Timer?
    init(preview:Bool=false){
        if preview {
            devices=[USBOutput(name:"SIMGOT EW300 DSP",rate:48000,isDefault:true,supported:true,dawn:false)]
            let sample=[Band(id:0,frequency:100,gain:-1.1,q:0.8),Band(id:1,frequency:200,gain:-0.9,q:0.8),Band(id:2,frequency:300,gain:-0.4,q:1),Band(id:3,frequency:8000,gain:-4.8,q:1.5),Band(id:4,frequency:7000,gain:0.5,q:0.5)]
            snapshot=DACSnapshot(bands:sample,firmware:"1.0.",eqOn:true,leftGain:-4,rightGain:-4,eligible:true,verified:false,pending:false,original:false,originalBands:[])
            draft=hardwareProfiles[3].1;profile="Warm";selected=1;status="Hardware test required • illustrative readback"
            return
        }
        if let data=UserDefaults.standard.data(forKey:"Tonal.hardwareProfiles"),let saved=try? JSONDecoder().decode([Saved].self,from:data){self.saved=saved.filter{ Self.validBands($0.bands)}}
        scan()
        timer=Timer.scheduledTimer(withTimeInterval:2,repeats:true){[weak self] _ in self?.scan()}
    }
    deinit{timer?.invalidate()}
    var connected:Bool {devices.contains{$0.supported}}
    var hasDawn:Bool{devices.contains{$0.dawn}}
    var boost:Double{draft.reduce(0){$0+max(0,$1.gain)}}
    static func validBands(_ b:[Band])->Bool{
        b.count==5 && b.enumerated().allSatisfy{i,x in x.id==i && (20...12000).contains(x.frequency)&&(-12...3).contains(x.gain)&&(0.2...5).contains(x.q)} && b.reduce(0){$0+max(0,$1.gain)}<=3.00001
    }
    var valid:Bool{Self.validBands(draft)}
    func selectProfile(_ title:String,_ b:[Band]){guard Self.validBands(b),snapshot?.eligible==true,snapshot?.pending==false,!busy else{return};draft=b;profile=title;selected=min(selected,4)}
    func saveProfile(){let n=name.trimmingCharacters(in:.whitespacesAndNewlines);guard valid,!n.isEmpty,saved.count<50 else{return};saved.append(Saved(name:String(n.prefix(40)),bands:draft,preamp:0));name="";persistProfiles()}
    func persistProfiles(){if let data=try? JSONEncoder().encode(saved){UserDefaults.standard.set(data,forKey:"Tonal.hardwareProfiles")}}
    func remove(_ p:Saved){saved.removeAll{$0.id==p.id};persistProfiles()}
    func scan(){
        guard !busy else{return}
        queue.async{[weak self] in
            let json=String(cString:dac_inventory())
            let list=(try? JSONDecoder().decode([USBOutput].self,from:Data(json.utf8))) ?? []
            DispatchQueue.main.async{
                guard let self=self,!self.busy else{return}
                let was=self.connected
                self.devices=list
                if !self.hasDawn{self.dawnSnapshot=nil;self.dawnDraft=[];self.dawnStatus="Read Dawn Pro 2 to start"}
                if !self.connected {
                    self.snapshot=nil;self.draft=[]
                    self.status=list.isEmpty ? "No USB audio output detected":self.hasDawn ? (self.dawnSnapshot == nil ? "MOONDROP DAWN PRO2 detected • local hardware read available":"Dawn Pro 2 readback verified · 8 bands"):"USB DAC detected • system EQ available"
                }else if !was {self.status="Verified EW300 descriptor • read DAC to get its current tuning"}
            }
        }
    }
    var dawnValid:Bool{
        guard let s=dawnSnapshot,s.eligible,s.preGain>=(-24),dawnDraft.count==8 else{return false}
        return dawnDraft.allSatisfy{(20...20000).contains($0.frequency) && (-12...3).contains($0.gain) && (0.25...5).contains($0.q)} && (-24...s.preGain).contains(dawnPreGain) && dawnDraft.reduce(0){$0+max(0,$1.gain)} <= min(3,max(0,-dawnPreGain))+0.00001
    }
    func editDawn(_ i:Int,_ field:Int,_ v:Double){
        guard dawnDraft.indices.contains(i),dawnSnapshot?.eligible==true,dawnSnapshot?.pending==false,!busy else{return}
        if field==0{dawnDraft[i].frequency=max(20,min(20000,v.rounded()))}
        else if field==1{dawnDraft[i].gain=(max(-12,min(3,v))*256).rounded()/256}
        else{dawnDraft[i].q=(max(0.25,min(5,v))*256).rounded()/256}
    }
    func prepareDawnDraft(){
        guard let s=dawnSnapshot,s.eligible,!s.pending,!busy,dawnDraft.count==8 else{return}
        for i in dawnDraft.indices{
            dawnDraft[i].frequency=max(20,min(20000,dawnDraft[i].frequency.rounded()))
            dawnDraft[i].gain=max(-12,min(3,dawnDraft[i].gain))
            dawnDraft[i].q=(max(0.25,min(5,dawnDraft[i].q))*256).rounded()/256
        }
        let boost=dawnDraft.reduce(0){$0+max(0,$1.gain)}
        if boost>3{for i in dawnDraft.indices where dawnDraft[i].gain>0{dawnDraft[i].gain=floor(dawnDraft[i].gain*3/boost*256)/256}}
        let adjusted=dawnDraft.reduce(0){$0+max(0,$1.gain)}
        dawnPreGain=min(s.preGain,-adjusted)
        dawnStatus="Safe draft prepared · DAC unchanged"
    }
    func readDawn(){executeDawn("Read Dawn Pro 2")}
    func executeDawn(_ op:String){
        guard hasDawn,!busy else{return}
        busy=true;dawnStatus="Working locally • keep DAC connected"
        let values=dawnDraft.flatMap{[$0.frequency,$0.gain,$0.q]}
        let pre=dawnPreGain
        let alreadyTested=dawnSnapshot?.verified==true
        queue.async{[weak self] in
            let ok:Bool
            switch op{
            case "Read Dawn Pro 2":ok=dawn_read()
            case "Test Dawn & restore":ok=dawn_test()
            case "Apply Dawn EQ":
                // Applying for the first time includes the exact same reversible
                // hardware test; stop rather than apply if restoration fails.
                ok=values.count==24 && (alreadyTested || dawn_test()) && values.withUnsafeBufferPointer{dawn_apply($0.baseAddress,pre)}
            case "Recover Dawn":ok=dawn_recover()
            case "Restore original Dawn":ok=dawn_restore_original()
            default:ok=false
            }
            let details=String(cString:dac_error())
            let snap=ok ? try? JSONDecoder().decode(DawnSnapshot.self,from:Data(String(cString:dawn_snapshot()).utf8)):nil
            DispatchQueue.main.async{
                guard let self=self else{return}
                self.dawnSnapshot=snap;self.busy=false
                if let s=snap{
                    if op != "Test Dawn & restore" || self.dawnDraft.count != 8 { self.dawnDraft=s.bands.map{Band(id:$0.id,frequency:Double($0.frequency),gain:$0.gain,q:$0.q)};self.dawnPreGain=s.preGain }
                    self.dawnStatus=op=="Read Dawn Pro 2" ? "Exact hardware readback · 8 bands":op=="Test Dawn & restore" ? "Test passed · original restored":"Exact hardware readback verified"
                    if op=="Read Dawn Pro 2" && s.eligible && !s.pending && !self.dawnValid {
                        self.prepareDawnDraft()
                        self.dawnStatus="Device read · safe draft prepared · DAC unchanged"
                    }
                }else{self.dawnDraft=[];self.dawnStatus=details.isEmpty ? "Read Dawn Pro 2 again":details}
                self.scan()
            }
        }
    }
    func execute(_ op:String){
        if ["Test Dawn & restore","Apply Dawn EQ","Recover Dawn","Restore original Dawn"].contains(op){executeDawn(op);return}
        guard !busy,connected else{return}
        busy=true;status="Working • keep DAC connected"
        let values=draft.flatMap{[$0.frequency,$0.gain,$0.q]}
        queue.async{[weak self] in
            let ok:Bool
            switch op{
            case "Read DAC":ok=dac_read()
            case "Test & restore":ok=dac_test()
            case "Apply to DAC":ok=values.count==15 && values.withUnsafeBufferPointer{dac_apply($0.baseAddress)}
            case "Recover interrupted write":ok=dac_recover()
            case "Restore original tuning":ok=dac_restore_original()
            default:ok=false
            }
            let details=String(cString:dac_error())
            let snap=ok ? try? JSONDecoder().decode(DACSnapshot.self,from:Data(String(cString:dac_snapshot()).utf8)):nil
            DispatchQueue.main.async{
                guard let self=self else{return}
                self.busy=false
                if let s=snap { self.snapshot=s;if op != "Test & restore" || self.draft.count != 5{self.draft=s.bands;self.profile="Current DAC"};self.status=op=="Test & restore" ? "Test passed • original restored":op=="Read DAC" ? "Hardware readback verified":"\(op) • exact readback verified" }
                else {self.status=details.isEmpty ? "Operation failed • read DAC again":details;self.snapshot=nil;self.draft=[]}
                self.scan()
            }
        }
    }
    func ask(_ op:String){confirmAction=op;showConfirmation=true}
    func edit(_ index:Int,_ field:Int,_ value:Double){
        guard draft.indices.contains(index) else{return}
        if field==0{draft[index].frequency=value.rounded()}
        else if field==1{draft[index].gain=(value*10).rounded()/10}
        else{draft[index].q=(value*1000).rounded()/1000}
        profile="Custom"
    }
}
