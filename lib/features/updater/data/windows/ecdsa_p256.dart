// Pure Dart (no Flutter imports, no crypto packages).
import 'dart:convert';
import 'dart:typed_data';

/// Public P-256 key point read from an SPKI PEM file.
class EcdsaP256PublicKey {
  /// 32-byte X and Y coordinates.
  final Uint8List x;
  final Uint8List y;

  const EcdsaP256PublicKey(this.x, this.y);

  /// Fixed SPKI header for id-ecPublicKey + prime256v1 + BIT STRING, followed
  /// by 0x04 (uncompressed point): 27 bytes.
  static const List<int> spkiPrefix = [
    0x30,
    0x59,
    0x30,
    0x13,
    0x06,
    0x07,
    0x2a,
    0x86,
    0x48,
    0xce,
    0x3d,
    0x02,
    0x01,
    0x06,
    0x08,
    0x2a,
    0x86,
    0x48,
    0xce,
    0x3d,
    0x03,
    0x01,
    0x07,
    0x03,
    0x42,
    0x00,
    0x04,
  ];

  /// Parses `-----BEGIN PUBLIC KEY-----` PEM text. Throws [FormatException]
  /// when it is not an uncompressed P-256 SPKI key.
  static EcdsaP256PublicKey fromPem(String pem) {
    final body = pem
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty && !l.startsWith('-----'))
        .join();
    final Uint8List der;
    try {
      der = base64Decode(body);
    } on FormatException {
      throw const FormatException('public key PEM is not valid base64');
    }
    if (der.length != spkiPrefix.length + 64) {
      throw const FormatException('public key is not a P-256 SPKI key');
    }
    for (var i = 0; i < spkiPrefix.length; i++) {
      if (der[i] != spkiPrefix[i]) {
        throw const FormatException('public key is not a P-256 SPKI key');
      }
    }
    final point = der.sublist(spkiPrefix.length);
    return EcdsaP256PublicKey(
      Uint8List.fromList(point.sublist(0, 32)),
      Uint8List.fromList(point.sublist(32, 64)),
    );
  }
}

/// Converts between the DER signature openssl writes and raw `r || s`.
class EcdsaSignatureCodec {
  const EcdsaSignatureCodec._();

  /// DER `SEQUENCE { INTEGER r, INTEGER s }` -> 64 bytes `r || s`.
  static Uint8List derToRaw(List<int> der, {int size = 32}) {
    var i = 0;
    int readLength() {
      if (i >= der.length) throw const FormatException('truncated DER');
      final first = der[i++];
      if (first < 0x80) return first;
      final count = first & 0x7f;
      if (count == 0 || count > 2) {
        throw const FormatException('bad DER length');
      }
      var length = 0;
      for (var k = 0; k < count; k++) {
        if (i >= der.length) throw const FormatException('truncated DER');
        length = (length << 8) | der[i++];
      }
      return length;
    }

    List<int> readInteger() {
      if (i >= der.length || der[i++] != 0x02) {
        throw const FormatException('DER INTEGER expected');
      }
      final length = readLength();
      if (length <= 0 || i + length > der.length) {
        throw const FormatException('bad DER INTEGER');
      }
      var value = der.sublist(i, i + length);
      i += length;
      while (value.length > 1 && value.first == 0) {
        value = value.sublist(1);
      }
      if (value.length > size) {
        throw const FormatException('DER INTEGER too big');
      }
      return value;
    }

    if (der.isEmpty || der[i++] != 0x30) {
      throw const FormatException('DER SEQUENCE expected');
    }
    final total = readLength();
    if (i + total != der.length) {
      throw const FormatException('bad DER SEQUENCE');
    }
    final r = readInteger();
    final s = readInteger();
    if (i != der.length) throw const FormatException('trailing DER bytes');

    final out = Uint8List(size * 2);
    out.setRange(size - r.length, size, r);
    out.setRange(size * 2 - s.length, size * 2, s);
    return out;
  }

  /// Base64 DER (as in `sparkle:ecdsaSignature`) -> base64 raw `r || s`.
  static String derBase64ToRawBase64(String derBase64) =>
      base64Encode(derToRaw(base64Decode(derBase64.trim())));
}
