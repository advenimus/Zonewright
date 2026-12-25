// Prints two lines of base64: a signing certificate with its private key, as a PKCS 12 file locked with
// the password in CERTIFICATE_PASSWORD, and the certificate above it, which is public. macOS asks
// before it lets the key out.
//
//   swift scripts/export-certificate.swift <SHA-1 of the certificate> [keychain file]
import CryptoKit
import Foundation
import Security

func stop(_ message: String) -> Never {
  FileHandle.standardError.write(Data((message + "\n").utf8))
  exit(1)
}

func check(_ status: OSStatus, _ action: String) {
  guard status == errSecSuccess else {
    stop("Could not \(action): \(SecCopyErrorMessageString(status, nil) as String? ?? "\(status)")")
  }
}

func fingerprint(_ certificate: SecCertificate) -> String {
  Insecure.SHA1.hash(data: SecCertificateCopyData(certificate) as Data)
    .map { String(format: "%02X", $0) }.joined()
}

let arguments = CommandLine.arguments
guard (2...3).contains(arguments.count),
  let password = ProcessInfo.processInfo.environment["CERTIFICATE_PASSWORD"], !password.isEmpty
else { stop("Give the SHA-1 of the certificate, and set CERTIFICATE_PASSWORD.") }

var query: [CFString: Any] = [
  kSecClass: kSecClassIdentity, kSecMatchLimit: kSecMatchLimitAll, kSecReturnRef: true,
]
if arguments.count == 3 {
  var keychain: SecKeychain?
  check(SecKeychainOpen(arguments[2], &keychain), "open the keychain")
  query[kSecMatchSearchList] = [keychain!]
}
var found: CFTypeRef?
check(SecItemCopyMatching(query as CFDictionary, &found), "read the certificates")

for identity in found as! [SecIdentity] {
  var certificate: SecCertificate?
  check(SecIdentityCopyCertificate(identity, &certificate), "read a certificate")
  guard let certificate, fingerprint(certificate) == arguments[1].uppercased() else { continue }

  var trust: SecTrust?
  check(
    SecTrustCreateWithCertificates(certificate, SecPolicyCreateBasicX509(), &trust),
    "find the certificate above it")
  _ = SecTrustEvaluateWithError(trust!, nil)
  let chain = SecTrustCopyCertificateChain(trust!) as? [SecCertificate] ?? []
  guard let above = chain.dropFirst().first else { stop("The certificate above it is missing.") }

  var parameters = SecItemImportExportKeyParameters()
  let passphrase = password as CFString
  parameters.passphrase = Unmanaged.passUnretained(passphrase)
  var file: CFData?
  check(SecItemExport(identity, .formatPKCS12, [], &parameters, &file), "export it")
  // Not in that file too, as macOS exports only what is in a keychain, and this may not be.
  print((file! as Data).base64EncodedString())
  print((SecCertificateCopyData(above) as Data).base64EncodedString())
  exit(0)
}
stop("The keychain has no such certificate with its private key.")
