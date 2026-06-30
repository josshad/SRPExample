import Foundation

struct RegistrationRequest: Codable {
    let user: String
}

struct RegistrationResponse: Codable {
    let userId: String
    let salt: Data?

    enum CodingKeys: CodingKey {
        case userId
        case salt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let salt = try container.decodeIfPresent(String.self, forKey: .salt)

        self.salt = if let salt {
            Data(base64Encoded: salt)
        } else {
            nil
        }

        self.userId = try container.decode(String.self, forKey: .userId)
    }
}

struct VerifierRequest: Codable {
    let userId: String
    let verifier: String

    init(userId: String, verifier: Data) {
        self.userId = userId
        self.verifier = verifier.base64EncodedString()
    }
}

struct LoginRequest: Codable {
    let userId: String
    let key: String

    init(userId: String, key: Data) {
        self.userId = userId
        self.key = key.base64EncodedString()
    }
}

struct LoginResponse: Codable {
    let key: Data
    let salt: Data

    enum CodingKeys: CodingKey {
        case key
        case salt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let key = try container.decode(String.self, forKey: .key)
        let salt = try container.decode(String.self, forKey: .salt)

        self.key = Data(base64Encoded: key) ?? Data()
        self.salt = Data(base64Encoded: salt) ?? Data()
    }
}

struct SessionRequest: Codable {
    let userId: String
    let sessionKey: String

    init(userId: String, sessionKey: Data) {
        self.userId = userId
        self.sessionKey = sessionKey.base64EncodedString()
    }
}

struct EmptyResponse: Decodable {}
