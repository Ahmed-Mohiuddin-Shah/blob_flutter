import 'package:blob_flutter/configs/remote/api/api_call.dart';
import 'package:blob_flutter/data/models/me/me_model.dart';

abstract final class MeRepo {
  static Future<ApiResult<MeModel>> getMe() =>
      ApiCall.get('/api/me', (body) => MeModel.fromJson(ApiCall.asMap(body)));

  static Future<ApiResult<void>> patchUsername(String username) =>
      ApiCall.run((dio) async {
        await dio.patch<dynamic>('/api/me', data: {'username': username});
      });
}
