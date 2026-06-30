import Foundation
import Swifter
import CryptoService

final class CommonService {
    enum Path: String {
        case register
        case verify
        case login
        case establishSession
    }

    private enum Const {
        static let defaultPort: in_port_t = 51235
    }

    private let server: HttpServer
    private let cryptoService: CryptoService
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()

    struct UserData {
        let login: String
        let salt: Data
        var verifier: Data?
    }

    struct DeviceData {
        let userData: UserData
        var verifier: Data?
    }

    struct SessionData {
        let privateKey: Data
        let publicKey: Data
    }

    private var users: [String: UserData] = [:]
    private var devices: [String: String] = [:]
    private var sessions: [String: SessionData] = [:]

    init(server: HttpServer = HttpServer(), cryptoService: CryptoService = CryptoService()) {
        self.server = server
        self.cryptoService = cryptoService
    }

    func start() throws {
        try server.start(Const.defaultPort, forceIPv4: true)
    }

    func stop() {
        server.stop()
    }

    var operating: Bool {
        server.operating
    }

    func configure(onRequest: @escaping ((String, String)) -> Void) {
        configureEndpoints(onRequest: onRequest)
    }

    private func configureEndpoints(onRequest: @escaping ((String, String)) -> Void) {
        server["/*"] = { [weak self] request in
            DispatchQueue.main.async {
                onRequest((request.method, request.path))
            }

            guard let self else { return .internalServerError }
            let data = Data(request.body)

            return switch Path(rawValue: request.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))) {
            case .none:
                .notFound
            case .login:
                login(data: data)
            case .register:
                register(data: data)
            case .verify:
                verify(data: data)
            case .establishSession:
                establishSession(data: data)
            }
        }
    }

    func register(data: Data) -> HttpResponse {
        guard let request = try? decoder.decode(RegistrationRequest.self, from: data) else {
            return .badRequest(nil)
        }

        let uid = UUID().uuidString
        if let userData = users[request.user], userData.verifier != nil {
            devices[uid] = userData.login
            return .ok(.json(["userId": uid]))
        } else {
            let salt = cryptoService.generateSalt()
            let data = UserData(login: request.user, salt: salt)
            users[data.login] = data
            devices[uid] = data.login
            return .ok(.json(["userId": uid, "salt": salt.base64EncodedString()]))
        }
    }

    func verify(data: Data) -> HttpResponse {
        guard let object = try? decoder.decode(VerifierRequest.self, from: data) else {
            return .badRequest(nil)
        }

        guard let device = devices[object.userId] else {
            return .badRequest(nil)
        }

        users[device]?.verifier = Data(base64Encoded: object.verifier)
        return .ok(.json([]))
    }

    func login(data: Data) -> HttpResponse {
        guard let object = try? decoder.decode(LoginRequest.self, from: data) else {
            return .badRequest(nil)
        }

        guard
            let device = devices[object.userId],
            let user = users[device],
            let verifier = user.verifier,
            let clientPublicKey = Data(base64Encoded: object.key)
        else {
            return .badRequest(nil)
        }

        let privateKey = cryptoService.generateSmallA()
        sessions[object.userId] = SessionData(privateKey: privateKey, publicKey: clientPublicKey)
        let serverPublicKey = cryptoService.generateBigB(with: privateKey, verifier: verifier)
        return .ok(.json(["key": serverPublicKey.base64EncodedString(), "salt": user.salt.base64EncodedString()]))
    }

    func establishSession(data: Data) -> HttpResponse {
        guard let object = try? decoder.decode(SessionRequest.self, from: data) else {
            return .badRequest(nil)
        }

        guard
            let device = devices[object.userId],
            let user = users[device],
            let verifier = user.verifier,
            let session = sessions[object.userId]
        else {
            return .badRequest(nil)
        }

        let B = cryptoService.generateBigB(with: session.privateKey, verifier: verifier)
        let hash = cryptoService.generateSessionKey(serverPrivateKey: session.privateKey, clientOpenKey: session.publicKey, verifier: verifier)

        let proof = cryptoService.generateSessionProof(
            login: user.login,
            clientOpenKey: session.publicKey,
            serverOpenKey: B,
            salt: user.salt,
            sessionKey: hash
        )

        if object.sessionKey == proof.base64EncodedString() {
            return .ok(.json([]))
        } else {
            return .forbidden
        }
    }
}

