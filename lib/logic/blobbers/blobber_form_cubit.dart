import 'dart:typed_data';

import 'package:blob_flutter/configs/app/extensions/x_safe_cubit_mixin.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/configs/remote/api/blobbers/blobbers_repo.dart';
import 'package:blob_flutter/data/models/blobbers/blobber_model.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class BlobberFormState extends Equatable {
  const BlobberFormState({
    required this.profile,
    this.uploading = const {},
    this.busy = false,
    this.error,
  });

  final BlobberProfile profile;

  /// `banner` and `avatar`, while their picture is on its way.
  final Set<String> uploading;
  final bool busy;
  final ApiError? error;

  @override
  List<Object?> get props => [profile, uploading, busy, error];
}

/// The user's public blobber page, edited as a whole and sent to review.
class BlobberFormCubit extends Cubit<BlobberFormState> with XSafeEmitMixin {
  BlobberFormCubit(BlobberProfile profile)
    : super(BlobberFormState(profile: profile));

  void _emit({
    BlobberProfile? profile,
    Set<String>? uploading,
    bool? busy,
    ApiError? error,
  }) => xSafeEmit(
    BlobberFormState(
      profile: profile ?? state.profile,
      uploading: uploading ?? state.uploading,
      busy: busy ?? state.busy,
      error: error,
    ),
  );

  void edit(BlobberProfile profile) => _emit(profile: profile);

  void setMedia(String kind, String? id) => _emit(
    profile: kind == 'banner'
        ? state.profile.copyWith(bannerGlassObjectId: () => id)
        : state.profile.copyWith(avatarGlassObjectId: () => id),
  );

  Future<void> upload(String kind, Uint8List bytes, String mime) async {
    if (state.uploading.contains(kind)) return;
    _emit(uploading: {...state.uploading, kind});
    final r = await BlobbersRepo.uploadMedia(kind, bytes, mime);
    _emit(uploading: {...state.uploading}..remove(kind), error: r.error);
    if (r.data != null) setMedia(kind, r.data);
  }

  /// True when the server took it.
  Future<bool> submit() async {
    if (state.busy || state.uploading.isNotEmpty) return false;
    _emit(busy: true);
    final description = state.profile.description?.trim();
    final r = await BlobbersRepo.submitProfile(
      state.profile.copyWith(
        displayName: state.profile.displayName.trim(),
        description: description,
      ),
    );
    _emit(busy: false, error: r.error);
    return r.error == null;
  }
}
