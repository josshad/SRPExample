import Foundation
import CommonCrypto
import BigNum

protocol RandomProvider {
    func generateRandomBytes(length: Int) -> Data?
}

struct DefaultRandomProvider: RandomProvider {
    func generateRandomBytes(length: Int) -> Data? {
        var bytes = Data(count: length)
        let result: OSStatus = bytes.withUnsafeMutableBytes {
            guard let baseAddress = $0.baseAddress else {
                return errSecNotAvailable
            }
            return SecRandomCopyBytes(kSecRandomDefault, length, baseAddress)
        }
        guard result == errSecSuccess else {
            assertionFailure()
            return nil
        }
        return bytes
    }
}

public final class CryptoService {
    private enum Const {
        static let passwordLength = CC_SHA512_DIGEST_LENGTH
        static let predefinedSalt = Data([
            0x01, 0x02, 0x03, 0x04, 0x05, 0x06, 0x07, 0x08, 0x09, 0x0a, 0x0b, 0x0c, 0x0d, 0x0e, 0x0f, 0x10,
            0x11, 0x12, 0x13, 0x14, 0x15, 0x16, 0x17, 0x18, 0x19, 0x1a, 0x1b, 0x1c, 0x1d, 0x1e, 0x1f, 0x20,
            0x21, 0x22, 0x23, 0x24, 0x25, 0x26, 0x27, 0x28, 0x29, 0x2a, 0x2b, 0x2c, 0x2d, 0x2e, 0x2f, 0x30,
            0x31, 0x32, 0x33, 0x34, 0x35, 0x36, 0x37, 0x38, 0x39, 0x3a, 0x3b, 0x3c, 0x3d, 0x3e, 0x3f, 0x40,
        ])
        static let rounds = 4096

        static let g = BigNum(bytes: [0x02])

        // openssl dhparam -text 2048
        static let N = BigNum(bytes: [
            0xef, 0x87, 0x9b, 0x25, 0xa8, 0x3f, 0x19, 0x95, 0x2a, 0x3f, 0x71, 0xca, 0xd2, 0xa2, 0x68, 0x48,
            0xdd, 0x0c, 0x19, 0xc7, 0xc6, 0x2d, 0x2f, 0xd2, 0x8f, 0x32, 0x83, 0x96, 0x78, 0xa3, 0xc0, 0x04,
            0x2e, 0x4e, 0x56, 0x6b, 0xc9, 0x52, 0xd3, 0x7c, 0x26, 0xcf, 0xfc, 0x0b, 0x16, 0x7a, 0x6c, 0x5d,
            0x26, 0xcb, 0xf2, 0x03, 0xbe, 0x27, 0xdd, 0xfe, 0x2d, 0x34, 0xfd, 0x4c, 0xf5, 0x62, 0xc3, 0xaa,
            0x77, 0x91, 0xcc, 0xb7, 0x83, 0x2d, 0xf7, 0xff, 0x32, 0x61, 0x9b, 0x0c, 0x63, 0x42, 0x98, 0xbb,
            0xf7, 0x98, 0xfe, 0x22, 0x4f, 0xc6, 0xe8, 0xb8, 0xc2, 0x69, 0xb4, 0x20, 0x09, 0x98, 0x97, 0xeb,
            0xde, 0xf2, 0xe7, 0x5d, 0x80, 0x69, 0xda, 0x2d, 0xdc, 0x89, 0xa6, 0x23, 0xcb, 0xb5, 0xda, 0x76,
            0xcf, 0x7a, 0x18, 0xd9, 0xec, 0x8b, 0x3c, 0x0c, 0x0f, 0xa1, 0xaa, 0x2c, 0x4b, 0x33, 0x93, 0x10,
            0x4e, 0xce, 0xe3, 0xd8, 0xac, 0xd3, 0x70, 0x48, 0x56, 0x75, 0x19, 0x2b, 0xa9, 0x49, 0x13, 0xe3,
            0xbf, 0xce, 0x0d, 0x7d, 0xcb, 0x97, 0xaf, 0x10, 0x52, 0x5a, 0x8b, 0xe7, 0xf8, 0x2d, 0x28, 0xe7,
            0xc9, 0x2d, 0x54, 0x12, 0x81, 0xc2, 0x71, 0xc3, 0x3f, 0x02, 0x96, 0x15, 0x8c, 0xbc, 0xa3, 0xb1,
            0x0f, 0x1d, 0xfe, 0xdc, 0x46, 0xd5, 0x1f, 0x77, 0x7b, 0x89, 0x6c, 0xe4, 0x02, 0xfd, 0x29, 0x98,
            0xb3, 0x4d, 0x0b, 0x69, 0x43, 0x22, 0x91, 0x06, 0x1f, 0xee, 0x35, 0x3b, 0xcc, 0xd9, 0x2e, 0x9e,
            0x35, 0x5d, 0x19, 0x36, 0x68, 0xa1, 0x25, 0x63, 0xff, 0x52, 0x34, 0x08, 0x3d, 0xea, 0xa7, 0xda,
            0x9f, 0x74, 0x17, 0xec, 0x6b, 0x79, 0x94, 0xef, 0xdb, 0x59, 0x33, 0xc8, 0x3f, 0x39, 0xf7, 0xb9,
            0xf5, 0x63, 0x99, 0xf6, 0xb2, 0x44, 0xbb, 0xa9, 0x61, 0xa0, 0xb2, 0x04, 0x7a, 0x1e, 0x1e, 0x27
        ])

        // H(N, g)
        static let k =  BigNum(bytes: CryptoService.generateHash(from: [g.data, N.data]))

        static let keyLength = N.data.count
        static let saltLength = 64
    }

    private static func generateHash(from datas: [Data]) -> Data {
        var ctx = CC_SHA512_CTX()
        CC_SHA512_Init(&ctx)
        for data in datas {
            _ = data.withUnsafeBytes {
                CC_SHA512_Update(&ctx, $0.baseAddress, UInt32(data.count))
            }
        }

        var resultData = Data(repeating: 0, count: Int(Const.passwordLength))
        _ = resultData.withUnsafeMutableBytes {
            CC_SHA512_Final($0.baseAddress, &ctx)
        }

        return resultData
    }

    private let randomProvider: RandomProvider

    public convenience init() {
        self.init(randomProvider: DefaultRandomProvider())
    }

    init(randomProvider: RandomProvider) {
        self.randomProvider = randomProvider
    }

    // H( (B - k•g^x) ^ (a + u•x) )
    public func generateSessionKey(clientPrivateKey: Data, serverOpenKey: Data, salt: Data, password: Data) -> Data {
        let A = generateBigA(from: clientPrivateKey)
        let B = BigNum(bytes: serverOpenKey)

        // H(s, P)
        let x = BigNum(bytes: Self.generateHash(from: [salt, password]))

        // k•g^x
        let v = Const.k.mul(Const.g.power(x, modulus: Const.N), modulus: Const.N)

        // u = H(A,B)
        let u = BigNum(bytes: Self.generateHash(from: [A, serverOpenKey]))

        // a + u•x
        let p = BigNum(bytes: clientPrivateKey) + u.mul(x, modulus: Const.N)

        // (B - k•g^x) ^ (a + u•x)
        let S = (B - v).power(p, modulus: Const.N)

        // K = H(S)
        return Self.generateHash(from: [S.data])
    }

    // H( (A•v^u)^b )
    public func generateSessionKey(serverPrivateKey: Data, clientOpenKey: Data, verifier: Data) -> Data {
        let b = BigNum(bytes: serverPrivateKey)
        let B = generateBigB(with: serverPrivateKey, verifier: verifier)
        let A = BigNum(bytes: clientOpenKey)
        let v = BigNum(bytes: verifier)

        // u = H(A,B)
        let u = BigNum(bytes: Self.generateHash(from: [clientOpenKey, B]))

        let vu = v.power(u, modulus: Const.N)
        let S = A.mul(vu, modulus: Const.N).power(b, modulus: Const.N)

        return Self.generateHash(from: [S.data])
    }

    // M = H(H(N) xor H(g), H(login), s, A, B, K)
    public func generateSessionProof(
        login: String,
        clientOpenKey: Data,
        serverOpenKey: Data,
        salt: Data,
        sessionKey: Data
    ) -> Data {
        let hN = Self.generateHash(from: [Const.N.data])
        let hG = Self.generateHash(from: [Const.g.data])

        var xor = Data(repeating: 0, count: hN.count)
        xor.withUnsafeMutableBytes {
            let resultBytes = $0.bindMemory(to: UInt8.self)
            hN.withUnsafeBytes {
                let nBytes = $0.bindMemory(to: UInt8.self)
                hG.withUnsafeBytes {
                    let gBytes = $0.bindMemory(to: UInt8.self)
                    for i in 0..<hN.count {
                        resultBytes[i] = nBytes[i] ^ gBytes[i]
                    }
                }
            }
        }

        let hLogin = Self.generateHash(from: [login.data(using: .utf8) ?? Data()])

        let M = Self.generateHash(from: [xor, hLogin, salt, clientOpenKey, serverOpenKey, salt, sessionKey])
        return M
    }

    public func generatePBKDFKey(from password: String) -> Data? {
        let passwordData = password.data(using: .utf8) ?? Data()
        var keyData = Data(repeating: 0, count: Const.keyLength)
        let status = keyData.withUnsafeMutableBytes { derivedKeyBytes in
            Const.predefinedSalt.withUnsafeBytes { saltBytes in
                CCKeyDerivationPBKDF(
                    CCPBKDFAlgorithm(kCCPBKDF2),
                    password,
                    passwordData.count,
                    saltBytes.baseAddress,
                    Int(Const.passwordLength),
                    UInt32(kCCPRFHmacAlgSHA512),
                    UInt32(Const.rounds),
                    derivedKeyBytes.baseAddress,
                    Const.keyLength
                )
            }
        }

        guard status == kCCSuccess else {
            return nil
        }

        return keyData
    }

    public func generateSalt() -> Data {
        guard let data = randomProvider.generateRandomBytes(length: Const.saltLength) else {
            fatalError()
        }
        return data
    }

    /// g^(H(p,S))
    public func generateVerifier(password: Data, salt: Data) -> Data {
        let x = BigNum(bytes: Self.generateHash(from: [salt, password]))
        let result = Const.g.power(x, modulus: Const.N)
        return result.data
    }

    public func generateSmallA() -> Data {
        guard let data = randomProvider.generateRandomBytes(length: Const.keyLength) else {
            fatalError()
        }
        return data
    }

    /// g^a
    public func generateBigA(from smallA: Data) -> Data {
        let a = BigNum(bytes: smallA)
        let A = Const.g.power(a, modulus: Const.N)
        return A.data
    }

    /// k•v + g^b
    public func generateBigB(with smallB: Data, verifier: Data) -> Data {
        let b = BigNum(bytes: smallB)
        let v = BigNum(bytes: verifier)
        let B = Const.k.mul(v, modulus: Const.N) + Const.g.power(b, modulus: Const.N)
        return B.data
    }
}
