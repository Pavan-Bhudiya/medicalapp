import 'package:encrypt/encrypt.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class EncryptionService {
  static final String _publicKey = dotenv.env['PUBLIC_KEY'] ?? '''
-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA...
(Your actual public key here)
-----END PUBLIC KEY-----
''';

  static String encryptPassword(String password) {
    final publicKey = RSAKeyParser().parse(_publicKey) as RSAPublicKey;
    final encrypter = Encrypter(RSA(publicKey: publicKey));
    final encrypted = encrypter.encrypt(password);
    return encrypted.base64;
  }
}