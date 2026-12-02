import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart';

class EncryptionService {
    static final AesGcm _aes = AesGcm.with256bits();

    // Génère une clé AES-256 à partir d'un mot de pass
    static SecretKey _createKey(String password) {
        final hash = sha256.convert(utf8.encode(password));

        return SecretKey(Uint8List.fromList(hash.bytes));
    }

    // Chiffrement
    static Future<String> encrypt(
        String text,
        String password,
    ) async {
        final key = _createKey(password);

        // Nonce aléatoire
        final nonce = _aes.newNonce();

        // Chiffrement AES-256-GCM
        final SecretBox = await _aes.encrypt(
            utf8.encode(text), 
            secretKey: key,
            nonce: nonce,
            );

        // Résultat à enregistrer dans le fichier
        final result = {
            'version': 1,
            'nonce': base64Encode(SecretBox.nonce),
            'cipherText': base64Encode(SecretBox.cipherText),
            'mac': base64Encode(SecretBox.mac.bytes),
        };

        return jsonEncode(result);
    }

    static Future<String> decrypt(
        String encryptedText,
        String password,
    ) async {
        final key = _createKey(password);

        final Map<String, dynamic> data = jsonDecode(encryptedText);

        final nonce = base64Decode(data['nonce']);
        final cipherText = base64Decode(data['cipherText']);
        final mac = Mac(base64Decode(data['mac']));

        final secretBox = SecretBox(cipherText, nonce: nonce, mac: mac);

        final decrypte = await _aes.decrypt(secretBox, secretKey: key,);

        return utf8.decode(decrypte);
    }
 
}