import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'me_model.g.dart';

@JsonSerializable(createToJson: false)
class MeModel extends Equatable {
  const MeModel({
    required this.id,
    this.username,
    this.displayName,
    this.email,
    this.role,
    this.accountStatus,
    this.appGroup,
  });

  final String id;
  final String? username;
  final String? displayName;
  final String? email;
  final String? role;
  final String? accountStatus;

  /// App group key (live API sends `{ key, name }`).
  final String? appGroup;

  String get displayTitle =>
      displayName?.isNotEmpty == true ? displayName! : (username ?? '');

  factory MeModel.fromJson(Map<String, dynamic> json) {
    final group = json['appGroup'];
    return _$MeModelFromJson({
      ...json,
      'id': ApiParse.asId(json['id']),
      'appGroup': group is Map ? group['key'] ?? group['name'] : group,
    });
  }

  @override
  List<Object?> get props => [
    id,
    username,
    displayName,
    email,
    role,
    accountStatus,
    appGroup,
  ];
}
