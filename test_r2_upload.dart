import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

void main() {
  // R2 credentials
  const accountId = '8eecd8f11a8321a29d236f70c6aa7f6a';
  const accessKey = '0e8939289f5ea1f6e4dd99c901706488';
  const secretKey = '1e0c1ccc18129863976b454b68c38ca9d777e16a0a94a45960fbf102bb495735';
  const bucket = 'zealchat';
  const region = 'auto';
  const endpoint = 'https://8eecd8f11a8321a29d236f70c6aa7f6a.r2.cloudflarestorage.com';

  // Test data
  final testContent = Uint8List.fromList(utf8.encode('Test file content'));
  final testPath = '/products/status/test-user/test.txt';
  final contentType = 'text/plain';

  print('=== R2 Upload Signature Test ===');
  print('Account ID: $accountId');
  print('Bucket: $bucket');
  print('Region: $region');
  print('Endpoint: $endpoint');
  print('Path: $testPath');
  print('Content Type: $contentType');
  print('Content Size: ${testContent.length} bytes');
  print('');

  // Calculate payload hash
  final payloadHash = sha256.convert(testContent).toString();
  print('Payload Hash (SHA256): $payloadHash');
  print('');

  // Generate signature
  final now = DateTime.now().toUtc();
  final amzDate = _getAmzDate(now);
  final datestamp = amzDate.substring(0, 8);

  print('AMZ Date: $amzDate');
  print('Datestamp: $datestamp');
  print('');

  // Build canonical request
  final host = '$bucket.$accountId.r2.cloudflarestorage.com';
  final canonicalUri = testPath;
  final canonicalHeaders = 'host:$host\nx-amz-content-sha256:$payloadHash\nx-amz-date:$amzDate\n';
  const signedHeaders = 'host;x-amz-content-sha256;x-amz-date';

  final canonicalRequest = 'PUT\n$canonicalUri\n\n$canonicalHeaders\n$signedHeaders\n$payloadHash';

  print('=== Canonical Request ===');
  print(canonicalRequest);
  print('');

  // Calculate canonical request hash
  final canonicalRequestHash = sha256.convert(utf8.encode(canonicalRequest)).toString();
  print('Canonical Request Hash: $canonicalRequestHash');
  print('');

  // Build string to sign
  const algorithm = 'AWS4-HMAC-SHA256';
  const service = 's3';
  const aws4Request = 'aws4_request';
  final credentialScope = '$datestamp/$region/$service/$aws4Request';
  final stringToSign = '$algorithm\n$amzDate\n$credentialScope\n$canonicalRequestHash';

  print('=== String to Sign ===');
  print(stringToSign);
  print('');

  // Calculate signature
  final signature = _calculateSignature(
    stringToSign: stringToSign,
    secretKey: secretKey,
    datestamp: datestamp,
    region: region,
  );

  print('Signature: $signature');
  print('');

  // Build Authorization header
  final authHeader = '$algorithm Credential=$accessKey/$credentialScope, SignedHeaders=$signedHeaders, Signature=$signature';

  print('=== Authorization Header ===');
  print(authHeader);
  print('');

  print('=== Upload URL ===');
  print('$endpoint$testPath');
  print('');

  print('=== Request Headers ===');
  print('Authorization: $authHeader');
  print('X-Amz-Date: $amzDate');
  print('X-Amz-Content-Sha256: $payloadHash');
  print('Content-Type: $contentType');
  print('Host: $host');
}

String _calculateSignature({
  required String stringToSign,
  required String secretKey,
  required String datestamp,
  required String region,
}) {
  const service = 's3';
  const aws4Request = 'aws4_request';

  // kDate = HMAC-SHA256("AWS4" + secretAccessKey, dateStamp)
  final kDate = _hmacSha256('AWS4$secretKey', datestamp);

  // kRegion = HMAC-SHA256(kDate, region)
  final kRegion = _hmacSha256Bytes(kDate, region);

  // kService = HMAC-SHA256(kRegion, service)
  final kService = _hmacSha256Bytes(kRegion, service);

  // kSigning = HMAC-SHA256(kService, "aws4_request")
  final kSigning = _hmacSha256Bytes(kService, aws4Request);

  // signature = HexEncode(HMAC-SHA256(kSigning, stringToSign))
  final signatureBytes = _hmacSha256Bytes(kSigning, stringToSign);
  
  return signatureBytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
}

List<int> _hmacSha256(String key, String message) {
  return Hmac(sha256, utf8.encode(key)).convert(utf8.encode(message)).bytes;
}

List<int> _hmacSha256Bytes(List<int> keyBytes, String message) {
  return Hmac(sha256, keyBytes).convert(utf8.encode(message)).bytes;
}

String _getAmzDate(DateTime timestamp) {
  final iso = timestamp.toUtc().toIso8601String();
  // Remove dashes, colons, and fractional seconds, but keep the Z
  // ISO8601 is: 2026-09-10T16:55:18.123456Z
  // We want:    20260910T165518Z
  return iso
      .replaceAll(RegExp(r'[-:]'), '')
      .replaceAll(RegExp(r'\.\d+Z'), 'Z');
}
