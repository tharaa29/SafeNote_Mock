import 'dart:convert';
import 'dart:math';

/// Pure-Dart cryptographic helpers (FIPS 180-4 SHA-256, HMAC-SHA256, and
/// SHA-256 CTR stream encryption with Encrypt-then-MAC integrity verification).
///
/// Works identically on Android, iOS, and Web without external packages.
abstract final class CryptoUtils {
  static const List<int> _k = <int>[
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];

  /// Generates [byteLength] cryptographically random bytes encoded as lowercase hex.
  static String generateRandomHex(int byteLength) {
    final rng = Random.secure();
    final bytes = List<int>.generate(byteLength, (_) => rng.nextInt(256));
    return bytesToHex(bytes);
  }

  /// Generates [byteLength] cryptographically random bytes.
  static List<int> generateRandomBytes(int byteLength) {
    final rng = Random.secure();
    return List<int>.generate(byteLength, (_) => rng.nextInt(256));
  }

  /// Constant-time string comparison to avoid timing side-channels.
  static bool constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  /// Computes a SHA-256 digest over raw [input] bytes.
  static List<int> sha256Bytes(List<int> input) {
    final msg = List<int>.from(input);
    final bitLen = msg.length * 8;
    msg.add(0x80);
    while ((msg.length % 64) != 56) {
      msg.add(0);
    }
    final high = (bitLen ~/ 0x100000000) & 0xFFFFFFFF;
    final low = bitLen & 0xFFFFFFFF;
    for (var s = 24; s >= 0; s -= 8) {
      msg.add((high >> s) & 0xFF);
    }
    for (var s = 24; s >= 0; s -= 8) {
      msg.add((low >> s) & 0xFF);
    }

    var h0 = 0x6a09e667;
    var h1 = 0xbb67ae85;
    var h2 = 0x3c6ef372;
    var h3 = 0xa54ff53a;
    var h4 = 0x510e527f;
    var h5 = 0x9b05688c;
    var h6 = 0x1f83d9ab;
    var h7 = 0x5be0cd19;

    final w = List<int>.filled(64, 0);
    for (var offset = 0; offset < msg.length; offset += 64) {
      for (var i = 0; i < 16; i++) {
        final j = offset + i * 4;
        w[i] = ((msg[j] << 24) | (msg[j + 1] << 16) | (msg[j + 2] << 8) | msg[j + 3]) &
            0xFFFFFFFF;
      }
      for (var i = 16; i < 64; i++) {
        final s0 = _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ (w[i - 15] >> 3);
        final s1 = _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ (w[i - 2] >> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xFFFFFFFF;
      }

      var a = h0;
      var b = h1;
      var c = h2;
      var d = h3;
      var e = h4;
      var f = h5;
      var g = h6;
      var h = h7;

      for (var i = 0; i < 64; i++) {
        final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
        final ch = (e & f) ^ ((~e & 0xFFFFFFFF) & g);
        final temp1 = (h + s1 + ch + _k[i] + w[i]) & 0xFFFFFFFF;
        final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & 0xFFFFFFFF;

        h = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xFFFFFFFF;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xFFFFFFFF;
      }

      h0 = (h0 + a) & 0xFFFFFFFF;
      h1 = (h1 + b) & 0xFFFFFFFF;
      h2 = (h2 + c) & 0xFFFFFFFF;
      h3 = (h3 + d) & 0xFFFFFFFF;
      h4 = (h4 + e) & 0xFFFFFFFF;
      h5 = (h5 + f) & 0xFFFFFFFF;
      h6 = (h6 + g) & 0xFFFFFFFF;
      h7 = (h7 + h) & 0xFFFFFFFF;
    }

    final out = <int>[];
    for (final v in <int>[h0, h1, h2, h3, h4, h5, h6, h7]) {
      out.add((v >> 24) & 0xFF);
      out.add((v >> 16) & 0xFF);
      out.add((v >> 8) & 0xFF);
      out.add(v & 0xFF);
    }
    return out;
  }

  /// Computes RFC 2104 HMAC-SHA256 over [message] using [key].
  static List<int> hmacSha256(List<int> key, List<int> message) {
    const blockSize = 64;
    var k = key.length > blockSize ? sha256Bytes(key) : List<int>.from(key);
    while (k.length < blockSize) {
      k.add(0);
    }
    final oKeyPad = List<int>.generate(blockSize, (i) => k[i] ^ 0x5c);
    final iKeyPad = List<int>.generate(blockSize, (i) => k[i] ^ 0x36);

    final inner = sha256Bytes(<int>[...iKeyPad, ...message]);
    return sha256Bytes(<int>[...oKeyPad, ...inner]);
  }

  /// Encrypts UTF-8 [plaintext] using a SHA-256 CTR keystream and random 16-byte nonce,
  /// then appends an HMAC-SHA256 authentication tag (Encrypt-then-MAC).
  ///
  /// Returns an envelope string formatted as: `v2:<nonceB64>:<cipherB64>:<macHex>`.
  static String encryptText(String plaintext, List<int> masterKey) {
    final encKey = hmacSha256(masterKey, utf8.encode('safenote-enc'));
    final macKey = hmacSha256(masterKey, utf8.encode('safenote-mac'));
    final nonce = generateRandomBytes(16);
    final plainBytes = utf8.encode(plaintext);
    final cipherBytes = _xorKeystream(plainBytes, encKey, nonce);

    final macInput = <int>[...nonce, ...cipherBytes];
    final macHex = bytesToHex(hmacSha256(macKey, macInput));
    return 'v2:${base64Encode(nonce)}:${base64Encode(cipherBytes)}:$macHex';
  }

  /// Verifies the HMAC-SHA256 tag and decrypts an envelope created by [encryptText].
  /// Throws [FormatException] if the envelope is malformed or tampered with.
  static String decryptText(String envelope, List<int> masterKey) {
    final parts = envelope.split(':');
    if (parts.length != 4 || parts[0] != 'v2') {
      throw const FormatException('Invalid encrypted envelope format.');
    }

    final nonce = base64Decode(parts[1]);
    final cipherBytes = base64Decode(parts[2]);
    final providedMacHex = parts[3];

    final macKey = hmacSha256(masterKey, utf8.encode('safenote-mac'));
    final expectedMacHex = bytesToHex(hmacSha256(macKey, <int>[...nonce, ...cipherBytes]));
    if (!constantTimeEquals(providedMacHex, expectedMacHex)) {
      throw const FormatException('Encrypted database integrity check failed.');
    }

    final encKey = hmacSha256(masterKey, utf8.encode('safenote-enc'));
    final plainBytes = _xorKeystream(cipherBytes, encKey, nonce);
    return utf8.decode(plainBytes);
  }

  static List<int> _xorKeystream(List<int> data, List<int> key, List<int> nonce) {
    final out = List<int>.filled(data.length, 0);
    var counter = 0;
    var offset = 0;
    while (offset < data.length) {
      final counterBytes = <int>[
        (counter >> 24) & 0xFF,
        (counter >> 16) & 0xFF,
        (counter >> 8) & 0xFF,
        counter & 0xFF,
      ];
      final block = sha256Bytes(<int>[...key, ...nonce, ...counterBytes]);
      for (var i = 0; i < block.length && offset < data.length; i++, offset++) {
        out[offset] = data[offset] ^ block[i];
      }
      counter++;
    }
    return out;
  }

  static String bytesToHex(List<int> bytes) {
    final buffer = StringBuffer();
    for (final b in bytes) {
      buffer.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  static List<int> hexToBytes(String hex) {
    final result = <int>[];
    for (var i = 0; i < hex.length; i += 2) {
      result.add(int.parse(hex.substring(i, i + 2), radix: 16));
    }
    return result;
  }

  static int _rotr(int x, int n) => ((x & 0xFFFFFFFF) >> n) | ((x << (32 - n)) & 0xFFFFFFFF);
}
