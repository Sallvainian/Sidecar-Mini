import Combine
import Foundation
import Network

public struct DiscoveredHost: Identifiable, Hashable {
    public let name: String
    public let endpoint: NWEndpoint
    /// The "id" from the Bonjour TXT record (a Mac's host ID), when advertised.
    public let deviceID: String?
    public var id: String { name }
}

/// Finds devices advertising a Sidecar Mini service over Bonjour on the local network:
/// Macs (`Wire.serviceType`, browsed by phones) or phones (`Wire.phoneServiceType`, browsed by Macs).
public final class HostBrowser: ObservableObject {
    @Published public private(set) var hosts: [DiscoveredHost] = []
    @Published public private(set) var error: String?

    private let serviceType: String
    private var browser: NWBrowser?

    public init(serviceType: String = Wire.serviceType) {
        self.serviceType = serviceType
    }

    public func start() {
        guard browser == nil else { return }
        let browser = NWBrowser(for: .bonjourWithTXTRecord(type: serviceType, domain: nil), using: .tcp)
        browser.browseResultsChangedHandler = { [weak self] results, _ in
            self?.hosts = results.compactMap { result in
                guard case let .service(name, _, _, _) = result.endpoint else { return nil }
                var deviceID: String?
                if case let .bonjour(record) = result.metadata { deviceID = record["id"] }
                return DiscoveredHost(name: name, endpoint: result.endpoint, deviceID: deviceID)
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }
        browser.stateUpdateHandler = { [weak self] state in
            switch state {
            case .failed(let error), .waiting(let error):
                self?.error = "\(error)"
            case .ready:
                self?.error = nil
            default:
                break
            }
        }
        browser.start(queue: .main)
        self.browser = browser
    }

    public func stop() {
        browser?.cancel()
        browser = nil
    }
}
