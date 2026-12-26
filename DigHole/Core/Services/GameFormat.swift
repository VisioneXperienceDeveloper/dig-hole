import Foundation

enum GameFormat {
    /// 한국어 친화적 큰 숫자 포맷 (예: 1.2만, 3.5억, 4.1조)
    static func number(_ value: Double) -> String {
        let absVal = abs(value)
        let sign = value < 0 ? "-" : ""
        switch absVal {
        case 1e16...:
            return "\(sign)\(String(format: "%.2f경", absVal / 1e16))"
        case 1e12...:
            return "\(sign)\(String(format: "%.2f조", absVal / 1e12))"
        case 1e8...:
            return "\(sign)\(String(format: "%.2f억", absVal / 1e8))"
        case 1e4...:
            return "\(sign)\(String(format: "%.1f만", absVal / 1e4))"
        default:
            return "\(sign)\(Int(absVal.rounded()).formatted())"
        }
    }

    static func depth(_ km: Double) -> String {
        if km < 1.0 {
            return "\(Int((km * 1000.0).rounded())) m"
        } else if km < 10 {
            return String(format: "%.2f km", km)
        } else if km < 1_000 {
            return String(format: "%.1f km", km)
        } else {
            return "\(Int(km.rounded()).formatted()) km"
        }
    }

    static func speed(_ kmPerSec: Double) -> String {
        if kmPerSec < 1.0 {
            return "\(Int((kmPerSec * 1000.0).rounded())) m/s"
        } else if kmPerSec < 100 {
            return String(format: "%.1f km/s", kmPerSec)
        } else {
            return "\(Int(kmPerSec.rounded()).formatted()) km/s"
        }
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 {
            return "\(h)시간 \(m)분"
        } else if m > 0 {
            return "\(m)분 \(s)초"
        } else {
            return "\(s)초"
        }
    }
}
