import 'dart:convert';
import 'dart:typed_data';

import 'package:blob_flutter/configs/remote/api/api_call.dart';
import 'package:blob_flutter/configs/remote/api/api_configs.dart';
import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:blob_flutter/data/models/composition/composition_models.dart';
import 'package:blob_flutter/data/models/stickers/sticker_details_form.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:mime/mime.dart';

abstract final class CompositionRepo {
  static final _slow = Options(
    sendTimeout: ApiManager.longTimeout,
    receiveTimeout: ApiManager.longTimeout,
  );

  static StoredDesign _design(dynamic body) {
    final map = ApiCall.asMap(body);
    return (
      document: Map<String, dynamic>.from(map['document'] as Map),
      compositionId: ApiParse.asId(map['compositionId']),
    );
  }

  /// The user's own design, to change it.
  static Future<ApiResult<StoredDesign>> get(String stickerId) =>
      ApiCall.get('/api/stickers/$stickerId/composition', _design);

  /// Someone's design, to remix. Creates nothing.
  static Future<ApiResult<StoredDesign>> remixSource(String stickerId) =>
      ApiCall.get('/api/stickers/$stickerId/remix-source', _design);

  /// Original file of a design. Throws, so the editor can report it.
  static Future<XFile> asset(String id) async {
    final res = await ApiManager.instance.dio.get<List<int>>(
      '/api/assets/$id',
      options: Options(responseType: ResponseType.bytes),
    );
    return XFile.fromData(
      Uint8List.fromList(res.data!),
      mimeType: res.headers.value(Headers.contentTypeHeader),
    );
  }

  /// Returns the id to use in the document.
  static Future<ApiResult<String>> uploadAsset(DesignFile file) =>
      ApiCall.run((dio) async {
        final bytes = await file.file.readAsBytes();
        final mime =
            lookupMimeType(file.file.name, headerBytes: bytes) ??
            file.file.mimeType ??
            'application/octet-stream';
        final res = await dio.post<dynamic>(
          '/api/assets',
          data: FormData.fromMap({
            'file': MultipartFile.fromBytes(
              bytes,
              filename: '${file.role}.${extensionFromMime(mime) ?? 'bin'}',
              contentType: DioMediaType.parse(mime),
            ),
            'width': ?file.width?.toString(),
            'height': ?file.height?.toString(),
          }),
          options: _slow,
        );
        return ApiParse.asId(ApiCall.asMap(res.data)['id']);
      });

  static Map<String, dynamic> _files(Design design) {
    MultipartFile png(Uint8List bytes, String name) => MultipartFile.fromBytes(
      bytes,
      filename: '$name.png',
      contentType: DioMediaType('image', 'png'),
    );
    return {
      'document': jsonEncode(design.document),
      'chat': png(design.chat, 'chat'),
      'thumbnail': png(design.thumbnail, 'thumbnail'),
      'full': png(design.full, 'full'),
      if (design.mask case final mask?) 'mask': png(mask, 'mask'),
    };
  }

  /// New sticker, or a remix of [remixOf]. Returns its slug, or id.
  static Future<ApiResult<String>> create(
    Design design,
    StickerDetailsForm form, {
    ({String stickerId, String compositionId})? remixOf,
  }) => ApiCall.run((dio) async {
    final res = await dio.post<dynamic>(
      '/api/stickers',
      data: FormData.fromMap({
        ..._files(design),
        ...form.toFields(),
        'remixedFromStickerId': ?remixOf?.stickerId,
        'parentCompositionId': ?remixOf?.compositionId,
      }),
      options: _slow,
    );
    final body = ApiCall.asMap(res.data);
    return ApiParse.pickString(body, ['slug']) ?? ApiParse.asId(body['id']);
  });

  /// New version of the user's own design. Goes back to review.
  static Future<ApiResult<void>> save(String stickerId, Design design) =>
      ApiCall.run((dio) async {
        await dio.post<dynamic>(
          '/api/stickers/$stickerId/composition',
          data: FormData.fromMap(_files(design)),
          options: _slow,
        );
      });
}
