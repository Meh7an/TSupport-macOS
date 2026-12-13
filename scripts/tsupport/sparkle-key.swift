import CryptoKit
import Foundation
import Security

let keychainService = "tech.mehran.tsupport.sparkle-ed25519"
let keychainAccount = "ed25519"
let trailerPrefix = Data("<!-- sparkle-signatures:\n".utf8)

func fail(_ text: String) -> Never {
    FileHandle.standardError.write(Data((text + "\n").utf8))
    exit(1)
}

func storedSeed() -> Data? {
    let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: keychainService,
        kSecAttrAccount as String: keychainAccount,
        kSecReturnData as String: true,
        kSecMatchLimit as String: kSecMatchLimitOne
    ]
    var item: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &item)
    if status == errSecItemNotFound {
        return nil
    }
    guard status == errSecSuccess, let data = item as? Data else {
        fail("can't read the update key from the Keychain (\(status))")
    }
    return data
}

func privateKey() -> Curve25519.Signing.PrivateKey {
    guard let stored = storedSeed() else {
        fail("the Keychain has no \(keychainService) item; run generate first")
    }
    guard let text = String(data: stored, encoding: .utf8),
          let seed = Data(base64Encoded: text.trimmingCharacters(in: .whitespacesAndNewlines)), seed.count == 32,
          let key = try? Curve25519.Signing.PrivateKey(rawRepresentation: seed) else {
        fail("the Keychain item \(keychainService) is not an Ed25519 private key")
    }
    return key
}

func publicKey(_ text: String) -> Curve25519.Signing.PublicKey {
    guard let data = Data(base64Encoded: text.trimmingCharacters(in: .whitespacesAndNewlines)), data.count == 32,
          let key = try? Curve25519.Signing.PublicKey(rawRepresentation: data) else {
        fail("\(text) is not an Ed25519 public key")
    }
    return key
}

func read(_ path: String) -> Data {
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe) else {
        fail("can't read \(path)")
    }
    return data
}

func trailerLines(_ data: Data) -> (marker: Range<Data.Index>, lines: [String])? {
    guard let marker = data.range(of: trailerPrefix, options: .backwards),
          let trailer = String(data: data[marker.upperBound...], encoding: .utf8) else {
        return nil
    }
    let lines = trailer.components(separatedBy: "\n")
    guard lines.count == 4, lines[0].hasPrefix("edSignature: "), lines[1].hasPrefix("length: "), lines[2] == "-->", lines[3].isEmpty else {
        return nil
    }
    return (marker, lines)
}

func unsignedFeed(_ data: Data) -> Data {
    guard let trailer = trailerLines(data) else {
        return data
    }
    return data.subdata(in: data.startIndex ..< trailer.marker.lowerBound)
}

func feedIsSigned(_ data: Data, by key: Curve25519.Signing.PublicKey) -> Bool {
    guard data.count <= 8 << 20, let trailer = trailerLines(data),
          let signature = Data(base64Encoded: String(trailer.lines[0].dropFirst("edSignature: ".count))), signature.count == 64,
          let length = Int(trailer.lines[1].dropFirst("length: ".count)), length == trailer.marker.lowerBound - data.startIndex else {
        return false
    }
    return key.isValidSignature(signature, for: data.subdata(in: data.startIndex ..< data.startIndex + length))
}

let usage = "usage: sparkle-key.swift generate | public | sign <archive> | sign-feed <appcast.xml> | verify <archive> <signature> <public key> | verify-feed <appcast.xml> <public key>"
let arguments = Array(CommandLine.arguments.dropFirst())

switch arguments.first {
case "generate" where arguments.count == 1:
    guard storedSeed() == nil else {
        fail("the Keychain already has \(keychainService); a new key would make every installed build refuse updates signed with the old one")
    }
    let key = Curve25519.Signing.PrivateKey()
    let attributes: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: keychainService,
        kSecAttrAccount as String: keychainAccount,
        kSecAttrLabel as String: "TSupport update signing key",
        kSecValueData as String: Data(key.rawRepresentation.base64EncodedString().utf8)
    ]
    let status = SecItemAdd(attributes as CFDictionary, nil)
    guard status == errSecSuccess else {
        fail("can't store the update key in the Keychain (\(status))")
    }
    print(key.publicKey.rawRepresentation.base64EncodedString())
case "public" where arguments.count == 1:
    print(privateKey().publicKey.rawRepresentation.base64EncodedString())
case "sign" where arguments.count == 2:
    guard let signature = try? privateKey().signature(for: read(arguments[1])) else {
        fail("signing failed")
    }
    print(signature.base64EncodedString())
case "sign-feed" where arguments.count == 2:
    let path = arguments[1]
    var content = unsignedFeed(read(path))
    guard XMLParser(data: content).parse() else {
        fail("\(path) is not a valid XML feed")
    }
    if content.last != 10 {
        content.append(10)
    }
    guard let signature = try? privateKey().signature(for: content) else {
        fail("signing failed")
    }
    var signed = content
    signed.append(Data("<!-- sparkle-signatures:\nedSignature: \(signature.base64EncodedString())\nlength: \(content.count)\n-->\n".utf8))
    do {
        try signed.write(to: URL(fileURLWithPath: path), options: .atomic)
    } catch {
        fail("can't write \(path): \(error.localizedDescription)")
    }
case "verify" where arguments.count == 4:
    guard let signature = Data(base64Encoded: arguments[2]), signature.count == 64,
          publicKey(arguments[3]).isValidSignature(signature, for: read(arguments[1])) else {
        fail("the signature of \(arguments[1]) doesn't match")
    }
    print("Verified OK")
case "verify-feed" where arguments.count == 3:
    guard feedIsSigned(read(arguments[1]), by: publicKey(arguments[2])) else {
        fail("the feed signature of \(arguments[1]) doesn't match")
    }
    print("Verified OK")
default:
    fail(usage)
}
