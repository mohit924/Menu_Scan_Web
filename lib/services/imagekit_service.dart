import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Handles image upload, optimized URL generation, and deletion via ImageKit.
class ImageKitService {
  ImageKitService._();

  static const String imageKitId = 'sfqj9hfwx';
  static const String urlEndpoint = 'https://ik.imagekit.io/$imageKitId';

  static const String publicKey = 'public_ttIgy/XI28gVbzkZx6FYW246U/8=';

  static const String authEndpoint =
      'https://imagekit-auth.mohitchhabriya0310.workers.dev';

  static bool get isConfigured =>
      !publicKey.startsWith('YOUR_') && !authEndpoint.startsWith('YOUR_');

  /// Uploads [bytes] to ImageKit and returns `{url, fileId}`.
  static Future<Map<String, String>> uploadImage(
    Uint8List bytes, {
    required String fileName,
    String folder = '/items',
  }) async {
    if (!isConfigured) {
      throw Exception(
        'ImageKit is not configured. Set publicKey and authEndpoint in lib/services/imagekit_service.dart',
      );
    }

    // 1. Fetch short-lived signature from Cloudflare Worker
    final authRes = await http.get(Uri.parse(authEndpoint));
    if (authRes.statusCode != 200) {
      throw Exception('Failed to get ImageKit auth (${authRes.statusCode})');
    }
    final authData = jsonDecode(authRes.body) as Map<String, dynamic>;

    // 2. Upload directly to ImageKit Upload API
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('https://upload.imagekit.io/api/v1/files/upload'),
    );

    request.fields['publicKey'] = publicKey;
    request.fields['signature'] = authData['signature'].toString();
    request.fields['expire'] = authData['expire'].toString();
    request.fields['token'] = authData['token'].toString();
    request.fields['fileName'] = fileName;
    request.fields['folder'] = folder;
    request.fields['useUniqueFileName'] = 'true';

    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: fileName),
    );

    final streamedRes = await request.send();
    final body = await streamedRes.stream.bytesToString();
    if (streamedRes.statusCode != 200) {
      throw Exception('ImageKit upload failed (${streamedRes.statusCode}): $body');
    }

    final json = jsonDecode(body) as Map<String, dynamic>;
    return {
      'url': json['url']?.toString() ?? '',
      'fileId': json['fileId']?.toString() ?? '',
    };
  }

  /// Resolves a stored ImageKit URL or relative path into an optimized URL.
  static String? resolveImageUrl(String? imagePathOrUrl, {int width = 500}) {
    if (imagePathOrUrl == null || imagePathOrUrl.trim().isEmpty) return null;

    final trimmed = imagePathOrUrl.trim();
    final String baseUrl = trimmed.startsWith('http://') || trimmed.startsWith('https://')
        ? trimmed
        : '$urlEndpoint/${trimmed.startsWith('/') ? trimmed.substring(1) : trimmed}';

    if (baseUrl.contains('ik.imagekit.io') && !baseUrl.contains('tr=')) {
      final separator = baseUrl.contains('?') ? '&' : '?';
      return '${baseUrl}${separator}tr=w-$width,f-auto,q-75';
    }
    return baseUrl;
  }

  /// Deletes an image from ImageKit via the Cloudflare Worker `/delete` route.
  static Future<void> deleteImage({String? fileId}) async {
    if (fileId == null || fileId.trim().isEmpty) return;
    if (authEndpoint.startsWith('YOUR_')) return;

    try {
      final base = authEndpoint.endsWith('/')
          ? authEndpoint.substring(0, authEndpoint.length - 1)
          : authEndpoint;
      await http.post(
        Uri.parse('$base/delete'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'fileId': fileId}),
      );
    } catch (e) {
      debugPrint('ImageKit delete skipped/failed: $e');
    }
  }
}

