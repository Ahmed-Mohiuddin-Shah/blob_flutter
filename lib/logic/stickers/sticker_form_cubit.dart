import 'package:blob_flutter/configs/app/extensions/x_safe_cubit_mixin.dart';
import 'package:blob_flutter/data/models/stickers/sticker_details_form.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class StickerFormCubit extends Cubit<StickerDetailsForm> with XSafeEmitMixin {
  StickerFormCubit([super.initial = const StickerDetailsForm()]);

  void change(StickerDetailsForm form) => xSafeEmit(form);
}
