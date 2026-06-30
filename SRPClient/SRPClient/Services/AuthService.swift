import Combine

protocol AuthServiceProtocol {
    func register(_ request: RegistrationRequest) -> AnyPublisher<RegistrationResponse, Error>
    func verifier(_ request: VerifierRequest) -> AnyPublisher<EmptyResponse, Error>

    func login(_ request: LoginRequest) -> AnyPublisher<LoginResponse, Error>
    func establishSession(_ request: SessionRequest) -> AnyPublisher<EmptyResponse, Error>
}

final class AuthService: AuthServiceProtocol {
    private enum Path: String {
        case register
        case verify
        case login
        case establishSession
    }

    private let client: RestClient
    init(client: RestClient = RestClientImpl()) {
        self.client = client
    }

    func register(_ request: RegistrationRequest) -> AnyPublisher<RegistrationResponse, Error> {
        client.post(Path.register.rawValue, body: request)
    }

    func verifier(_ request: VerifierRequest) -> AnyPublisher<EmptyResponse, Error> {
        client.post(Path.verify.rawValue, body: request)
    }

    func login(_ request: LoginRequest) -> AnyPublisher<LoginResponse, Error> {
        client.post(Path.login.rawValue, body: request)
    }

    func establishSession(_ request: SessionRequest) -> AnyPublisher<EmptyResponse, Error> {
        client.post(Path.establishSession.rawValue, body: request)
    }
}
