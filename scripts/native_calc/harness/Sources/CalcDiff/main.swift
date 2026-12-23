import Foundation
import NurseVaultCore

// Usage: CalcDiff <vectors.json>
// vectors: [{"id": "<spec id>", "inputs": {"field": "value", ...}}, ...]
// stdout:  [{"id": ..., "ok": bool, "rows": [[label, value], ...]}, ...]

guard CommandLine.arguments.count >= 2 else {
    FileHandle.standardError.write(Data("usage: CalcDiff <vectors.json>\n".utf8))
    exit(2)
}
let url = URL(fileURLWithPath: CommandLine.arguments[1])
guard let data = try? Data(contentsOf: url),
      let vectors = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
    FileHandle.standardError.write(Data("cannot read vectors\n".utf8))
    exit(2)
}

FileHandle.standardError.write(Data("DEBUG catalog count=\(WatchCalculatorCatalog.all.count) peldcrMatches=\(WatchCalculatorCatalog.all.filter { $0.id == "peldcr" }.count)\n".utf8))
let byID = Dictionary(uniqueKeysWithValues: WatchCalculatorCatalog.all.map { ($0.id.lowercased(), $0) })
var out: [[String: Any]] = []
for vector in vectors {
    guard let id = vector["id"] as? String else { continue }
    let inputs = (vector["inputs"] as? [String: String]) ?? [:]
    guard let spec = byID[id.lowercased()] else {
        out.append(["id": id, "ok": false, "error": "spec not found"])
        continue
    }
    do {
        FileHandle.standardError.write(Data("DEBUG id=\(id) spec=\(spec.id) inputs=\(inputs)\n".utf8))
        let rows = spec.compute(inputs)
        if let rows {
            out.append(["id": id, "ok": true,
                        "rows": rows.map { [$0.label, $0.value] }])
        } else {
            out.append(["id": id, "ok": false, "rows": [] as [[String]]])
        }
    } catch {
        out.append(["id": id, "ok": false, "error": "\(error)"])
    }
}
let jsonData = try JSONSerialization.data(withJSONObject: out, options: [.sortedKeys])
print(String(decoding: jsonData, as: UTF8.self))
