import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// Pure-Dart cryptographic helpers (FIPS 180-4 SHA-256, HMAC-SHA256, and
/// SHA-256 CTR stream encryption with Encrypt-then-MAC integrity verification).
///
/// Works identically on Android, iOS, and Web without external packages.
abstract final class CryptoUtils {
  static final Uint32List _k = Uint32List.fromList(const <int>[
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ]);

  /// Generates [byteLength] cryptographically random bytes encoded as lowercase hex.
  static String generateRandomHex(int byteLength) {
    return bytesToHex(generateRandomBytes(byteLength));
  }

  /// Generates [byteLength] cryptographically random bytes.
  static List<int> generateRandomBytes(int byteLength) {
    final rng = Random.secure();
    final bytes = Uint8List(byteLength);
    for (var i = 0; i < byteLength; i++) {
      bytes[i] = rng.nextInt(256);
    }
    return bytes;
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

  /// Computes a SHA-256 digest over raw [input] bytes using unboxed typed buffers.
  static List<int> sha256Bytes(List<int> input) {
    final inLen = input.length;
    final padLen = ((inLen + 9 + 63) & ~63);
    final msg = Uint8List(padLen);
    if (input is Uint8List) {
      msg.setRange(0, inLen, input);
    } else {
      for (var i = 0; i < inLen; i++) {
        msg[i] = input[i];
      }
    }
    msg[inLen] = 0x80;

    final bitLen = inLen * 8;
    final high = (bitLen ~/ 0x100000000) & 0xFFFFFFFF;
    final low = bitLen & 0xFFFFFFFF;
    final tail = padLen - 8;
    msg[tail] = (high >>> 24) & 0xFF;
    msg[tail + 1] = (high >>> 16) & 0xFF;
    msg[tail + 2] = (high >>> 8) & 0xFF;
    msg[tail + 3] = high & 0xFF;
    msg[tail + 4] = (low >>> 24) & 0xFF;
    msg[tail + 5] = (low >>> 16) & 0xFF;
    msg[tail + 6] = (low >>> 8) & 0xFF;
    msg[tail + 7] = low & 0xFF;

    var h0 = 0x6a09e667;
    var h1 = 0xbb67ae85;
    var h2 = 0x3c6ef372;
    var h3 = 0xa54ff53a;
    var h4 = 0x510e527f;
    var h5 = 0x9b05688c;
    var h6 = 0x1f83d9ab;
    var h7 = 0x5be0cd19;

    final w = Uint32List(64);
    final k = _k;
    for (var offset = 0; offset < padLen; offset += 64) {
      for (var i = 0; i < 16; i++) {
        final j = offset + (i << 2);
        w[i] = (msg[j] << 24) | (msg[j + 1] << 16) | (msg[j + 2] << 8) | msg[j + 3];
      }
      for (var i = 16; i < 64; i++) {
        final x = w[i - 15];
        final y = w[i - 2];
        final s0 = _rotr32(x, 7) ^ _rotr32(x, 18) ^ (x >>> 3);
        final s1 = _rotr32(y, 17) ^ _rotr32(y, 19) ^ (y >>> 10);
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
        final s1 = _rotr32(e, 6) ^ _rotr32(e, 11) ^ _rotr32(e, 25);
        final ch = (e & f) ^ ((~e) & g);
        final temp1 = (h + s1 + ch + k[i] + w[i]) & 0xFFFFFFFF;
        final s0 = _rotr32(a, 2) ^ _rotr32(a, 13) ^ _rotr32(a, 22);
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

    final out = Uint8List(32);
    final words = <int>[h0, h1, h2, h3, h4, h5, h6, h7];
    for (var i = 0; i < 8; i++) {
      final v = words[i];
      final o = i << 2;
      out[o] = (v >>> 24) & 0xFF;
      out[o + 1] = (v >>> 16) & 0xFF;
      out[o + 2] = (v >>> 8) & 0xFF;
      out[o + 3] = v & 0xFF;
    }
    return out;
  }

  /// Computes RFC 2104 HMAC-SHA256 over [message] using [key].
  static List<int> hmacSha256(List<int> key, List<int> message) {
    const blockSize = 64;
    final keyBytes = key.length > blockSize ? sha256Bytes(key) : key;
    final paddedKey = Uint8List(blockSize);
    for (var i = 0; i < keyBytes.length; i++) {
      paddedKey[i] = keyBytes[i];
    }

    final innerInput = Uint8List(blockSize + message.length);
    for (var i = 0; i < blockSize; i++) {
      innerInput[i] = paddedKey[i] ^ 0x36;
    }
    if (message is Uint8List) {
      innerInput.setRange(blockSize, innerInput.length, message);
    } else {
      for (var i = 0; i < message.length; i++) {
        innerInput[blockSize + i] = message[i];
      }
    }
    final inner = sha256Bytes(innerInput);

    final outerInput = Uint8List(blockSize + 32);
    for (var i = 0; i < blockSize; i++) {
      outerInput[i] = paddedKey[i] ^ 0x5c;
    }
    outerInput.setRange(blockSize, outerInput.length, inner);
    return sha256Bytes(outerInput);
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

    final macInput = Uint8List(nonce.length + cipherBytes.length);
    macInput.setRange(0, nonce.length, nonce);
    macInput.setRange(nonce.length, macInput.length, cipherBytes);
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
    final macInput = Uint8List(nonce.length + cipherBytes.length);
    macInput.setRange(0, nonce.length, nonce);
    macInput.setRange(nonce.length, macInput.length, cipherBytes);
    final expectedMacHex = bytesToHex(hmacSha256(macKey, macInput));
    if (!constantTimeEquals(providedMacHex, expectedMacHex)) {
      throw const FormatException('Encrypted database integrity check failed.');
    }

    final encKey = hmacSha256(masterKey, utf8.encode('safenote-enc'));
    final plainBytes = _xorKeystream(cipherBytes, encKey, nonce);
    return utf8.decode(plainBytes);
  }

  static Uint8List _xorKeystream(List<int> data, List<int> key, List<int> nonce) {
    final dataLen = data.length;
    final out = Uint8List(dataLen);
    final keyLen = key.length;
    final nonceLen = nonce.length;
    final seed = Uint8List(keyLen + nonceLen + 4);
    seed.setRange(0, keyLen, key);
    seed.setRange(keyLen, keyLen + nonceLen, nonce);
    final counterOffset = keyLen + nonceLen;

    var counter = 0;
    var offset = 0;
    while (offset < dataLen) {
      seed[counterOffset] = (counter >>> 24) & 0xFF;
      seed[counterOffset + 1] = (counter >>> 16) & 0xFF;
      seed[counterOffset + 2] = (counter >>> 8) & 0xFF;
      seed[counterOffset + 3] = counter & 0xFF;
      final block = sha256Bytes(seed);
      for (var i = 0; i < 32 && offset < dataLen; i++, offset++) {
        out[offset] = data[offset] ^ block[i];
      }
      counter++;
    }
    return out;
  }

  static String bytesToHex(List<int> bytes) {
    const hexChars = '0123456789abcdef';
    final buffer = StringBuffer();
    for (final b in bytes) {
      buffer.write(hexChars[(b >>> 4) & 0xF]);
      buffer.write(hexChars[b & 0xF]);
    }
    return buffer.toString();
  }

  static List<int> hexToBytes(String hex) {
    final result = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < result.length; i++) {
      result[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return result;
  }

  static int _rotr32(int x, int n) => ((x & 0xFFFFFFFF) >>> n) | ((x << (32 - n)) & 0xFFFFFFFF);
}
