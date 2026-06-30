import Foundation

@Observable
final class ContentViewModel {
    enum Status {
        case idle
        case started
        case failure
    }

    private(set) var status: Status
    private(set) var statusText: String = ""
    private(set) var acceptedRequests: [(String, String)] = []

    private let service: CommonService

    init(service: CommonService = CommonService()) {
        self.service = service

        status = .idle
        service.configure(onRequest: { [weak self] in
            self?.acceptedRequests.append($0)
        })
    }

    func toggleConnection() {
        guard !service.operating else {
            service.stop()
            status = .idle
            return
        }

        do {
            try service.start()
            status = .started
            statusText = "Connected"
        } catch {
            status = .failure
            statusText = error.localizedDescription
        }
    }
}
