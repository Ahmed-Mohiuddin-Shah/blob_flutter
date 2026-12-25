import 'package:blob_flutter/configs/remote/api/api_call.dart';
import 'package:blob_flutter/data/models/legal/legal_model.dart';

abstract final class LegalRepo {
  static Future<ApiResult<LegalDocument>> get(String slug) => ApiCall.get(
    '/api/legal/$slug',
    (body) => LegalDocument.fromJson(ApiCall.asMap(body)),
  );
}
