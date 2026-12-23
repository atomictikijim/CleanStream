import Darwin
import Foundation

enum LocalIPv4Address {
    /// Returns the phone's local IPv4 address for Wi-Fi or a wired adapter.
    static func preferred() -> String? {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return nil }
        defer { freeifaddrs(ifaddr) }

        var preferred: String?
        var fallback: String?

        for pointer in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let interface = pointer.pointee
            let flags = Int32(truncatingIfNeeded: interface.ifa_flags)
            guard flags & IFF_UP != 0,
                  flags & IFF_RUNNING != 0,
                  flags & IFF_LOOPBACK == 0,
                  let address = interface.ifa_addr,
                  address.pointee.sa_family == UInt8(AF_INET)
            else { continue }

            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            let result = getnameinfo(
                address,
                socklen_t(address.pointee.sa_len),
                &host,
                socklen_t(host.count),
                nil,
                0,
                NI_NUMERICHOST
            )
            guard result == 0 else { continue }

            let ip = String(
                decoding: host.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) },
                as: UTF8.self
            )
            let name = String(cString: interface.ifa_name)
            if name.hasPrefix("en") {
                preferred = ip
                break
            }
            if fallback == nil,
               !name.hasPrefix("pdp_ip"),
               !name.hasPrefix("awdl"),
               !name.hasPrefix("llw")
            {
                fallback = ip
            }
        }

        return preferred ?? fallback
    }
}
