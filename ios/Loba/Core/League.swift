import Foundation
import Observation

@Observable final class League {
    private(set) var local=LeagueWeek(week:LeagueWeek.monday(Date()))
    private(set) var reply:LeagueReply?
    private(set) var busy=false
    private(set) var error:String?
    private var key=""
    private var owner=""
    private var lang=""
    private var generation=UUID()
    private var pending:Task<Void,Never>?
    func select(_ email:String?,_ language:String){
        let id=PlayCheckpoint.key(owner:email,language:language,activity:"league")
        let week=LeagueWeek.monday(Date())
        guard key != id || local.week != week else{return}
        pending?.cancel()
        generation=UUID(); busy=false;reply=nil;error=nil
        key=id;lang=language;owner=email.map(LeagueEvent.digest) ?? ""
        let saved=PlayCheckpoint.load(LeagueWeek.self,key:id)
        local=saved?.week==week ? saved! : LeagueWeek(week:week)
    }
    func reset(){ pending?.cancel();generation=UUID();key="";owner="";busy=false;reply=nil;error=nil;local=LeagueWeek(week:LeagueWeek.monday(Date())) }
    func record(_ kind:String,term:String?=nil){
        guard !key.isEmpty, ["ln","sw"].contains(lang),local.add(kind,term:term) else{return}
        PlayCheckpoint.save(local,key:key)
        guard local.joined else{return}
        pending?.cancel()
        pending=Task { @MainActor [weak self] in
            try? await Task.sleep(for:.seconds(2))
            if !Task.isCancelled { await self?.sync() }
        }
    }
    @MainActor func sync(_ action:String="sync",code:String="") async {
        guard !busy,!owner.isEmpty,local.joined || action=="join",["ln","sw"].contains(lang) else{return}
        let token=generation
        busy=true;error=nil
        defer { if generation==token {busy=false} }
        do{
            let result=try await API.league(lang:lang,owner:owner,week:local.week,events:action=="leave" ? [] : local.events,action:action,code:code)
            guard token==generation else{return}
            reply=result;local.joined=result != nil
            PlayCheckpoint.save(local,key:key)
        }catch{
            guard token==generation,!Task.isCancelled else{return}
            let status=(error as? APIError)?.status
            if status==403 {local.joined=false;reply=nil;PlayCheckpoint.save(local,key:key)}
            self.error = action=="accept" && [400,404].contains(status ?? 0)
                ? L("Code expiré ou autre langue.","Check the code, language and week.")
                : L("Classement indisponible. Tes points restent sur cet appareil.","League unavailable. Your points are saved on this device.")
        }
    }
}
