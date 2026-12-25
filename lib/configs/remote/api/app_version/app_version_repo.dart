import 'dart:io';

import 'package:blob_flutter/configs/remote/api/api_call.dart';
import 'package:blob_flutter/data/models/app_version/app_version_check_model.dart';
import 'package:package_info_plus/package_info_plus.dart';

abstract final class AppVersionRepo {
  static Future<ApiResult<AppVersionCheckModel>> check() =>
      ApiCall.run((dio) async {
        final info = await PackageInfo.fromPlatform();
        final res = await dio.get<dynamic>(
          '/api/app-version/check',
          queryParameters: {
            'platform': Platform.isIOS ? 'ios' : 'android',
            'version': '${info.version}+${info.buildNumber}',
          },
        );
        return AppVersionCheckModel.fromJson(ApiCall.asMap(res.data));
      });
}
