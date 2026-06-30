import Foundation
import Combine
import CryptoService

@Observable
final class ContentViewModel {
    enum Status {
        case unknown
        case setPasscode
        case enterPasscode
        case loggedIn
    }

    private enum State {
        case registration(userId: String, salt: Data)
        case passcode(userId: String)
        case loggedIn
    }

    var status: Status {
        switch state {
        case .none: .unknown
        case .registration: .setPasscode
        case .passcode: .enterPasscode
        case .loggedIn: .loggedIn
        }
    }

    var error: String?

    private let service: AuthServiceProtocol
    private let cryptoService: CryptoService
    private var state: State?
    private var cancellables: Set<AnyCancellable> = []

    init(service: AuthServiceProtocol = AuthService(), cryptoService: CryptoService = CryptoService()) {
        self.service = service
        self.cryptoService = cryptoService
        if let state = UserState.load() {
            self.state = .passcode(userId: state.userId)
        }
    }

    func authenticate(name: String) {
        service.register(.init(user: name))
            .sink(
                receiveCompletion: { [weak self] in
                    if case .failure = $0 {
                        self?.error = "Some error"
                    }
                },
                receiveValue: { [weak self] response in
                    self?.state = if let salt = response.salt {
                        .registration(userId: response.userId, salt: salt)
                    } else {
                        .passcode(userId: response.userId)
                    }
                }
            )
            .store(in: &cancellables)
    }

    func setPasscode(passcode: String) {
        guard case let .registration(userId, salt) = state else { return }

        guard let key = cryptoService.generatePBKDFKey(from: passcode) else { return }
        let verifier = cryptoService.generateVerifier(password: key, salt: salt)

        service.verifier(.init(userId: userId, verifier: verifier))
            .sink(
                receiveCompletion: { [weak self] in
                    if case .failure = $0 {
                        self?.error = "Some error"
                    }
                },
                receiveValue: { [weak self] response in
                    self?.state = .passcode(userId: userId)
                }
            )
            .store(in: &cancellables)
    }

    func login(login: String, passcode: String) {
        guard case let .passcode(userId) = state else { return }

        guard let passcodeKey = cryptoService.generatePBKDFKey(from: passcode) else {
            state = nil
            return
        }

        let privateKey = cryptoService.generateSmallA()
        let publicKey = cryptoService.generateBigA(from: privateKey)

        service.login(.init(userId: userId, key: publicKey))
            .sink(
                receiveCompletion: { [weak self] in
                    if case .failure = $0 {
                        self?.error = "Some error"
                    }
                },
                receiveValue: { [weak self] response in
                    self?.establishSession(
                        login: login,
                        privateKey: privateKey,
                        passcodeKey: passcodeKey,
                        serverPublicKey: response.key,
                        salt: response.salt
                    )
                }
            )
            .store(in: &cancellables)
    }

    private func establishSession(login: String, privateKey: Data, passcodeKey: Data, serverPublicKey: Data, salt: Data) {
        guard case let .passcode(userId) = state else { return }

        let key = cryptoService.generateSessionKey(
            clientPrivateKey: privateKey,
            serverOpenKey: serverPublicKey,
            salt: salt,
            password: passcodeKey
        )
        let A = cryptoService.generateBigA(from: privateKey)

        let proof = cryptoService.generateSessionProof(
            login: login,
            clientOpenKey: A,
            serverOpenKey: serverPublicKey,
            salt: salt,
            sessionKey: key
        )

        service.establishSession(.init(userId: userId, sessionKey: proof))
            .sink(
                receiveCompletion: { [weak self] in
                    if case .failure = $0 {
                        self?.error = "Some error"
                    }
                },
                receiveValue: { [weak self] response in
                    let userState = UserState(userId: userId)
                    userState.save()
                    self?.state = .loggedIn
                }
            )
            .store(in: &cancellables)
    }

    func logout() {
        UserState.clear()
        state = nil
    }
}

struct UserState: Codable {
    private static let key = "UserStateKey"

    var userId: String

    static func load() -> UserState? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(UserState.self, from: data)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }
}
