import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/media_compressor.dart';

List<int> bytes(List<Object> parts) => [
      for (final p in parts) ...(p is String ? p.codeUnits : p as List<int>),
    ];

void main() {
  group('sniffContentType', () {
    test('images', () {
      expect(sniffContentType([0xFF, 0xD8, 0xFF, 0xE0, 0, 0]), 'image/jpeg');
      expect(sniffContentType([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A]), 'image/png');
      expect(sniffContentType(bytes(['GIF89a'])), 'image/gif');
      expect(sniffContentType(bytes(['RIFF', [0, 0, 0, 0], 'WEBPVP8 '])), 'image/webp');
      expect(sniffContentType(bytes([[0, 0, 0, 24], 'ftypheic'])), 'image/heic');
    });

    test('ISO-BMFF video/audio by brand', () {
      expect(sniffContentType(bytes([[0, 0, 0, 32], 'ftypisom'])), 'video/mp4');
      expect(sniffContentType(bytes([[0, 0, 0, 32], 'ftypmp42'])), 'video/mp4');
      expect(sniffContentType(bytes([[0, 0, 0, 20], 'ftypqt  '])), 'video/quicktime');
      expect(sniffContentType(bytes([[0, 0, 0, 28], 'ftypM4A '])), 'audio/mp4');
    });

    test('other audio/video containers', () {
      expect(sniffContentType([0x1A, 0x45, 0xDF, 0xA3, 0x9F]), 'video/webm');
      expect(sniffContentType(bytes(['OggS', [0, 2]])), 'audio/ogg');
      expect(sniffContentType(bytes(['RIFF', [0, 0, 0, 0], 'WAVEfmt '])), 'audio/wav');
      expect(sniffContentType(bytes(['ID3', [4, 0]])), 'audio/mpeg');
      expect(sniffContentType([0xFF, 0xF1, 0x50, 0x80]), 'audio/aac'); // ADTS
      expect(sniffContentType([0xFF, 0xFB, 0x90, 0x00]), 'audio/mpeg'); // MP3 frame
    });

    test('unknown or truncated input', () {
      expect(sniffContentType(const []), isNull);
      expect(sniffContentType(bytes(['<html>'])), isNull);
      expect(sniffContentType([0x00, 0x00, 0x00]), isNull);
    });
  });
}
