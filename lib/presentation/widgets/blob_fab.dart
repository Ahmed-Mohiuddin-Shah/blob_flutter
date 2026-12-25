import 'package:blob_flutter/configs/app/extensions/context_x.dart';
import 'package:blob_flutter/configs/app/theme/blob_shape.dart';
import 'package:blob_flutter/logic/me/me_cubit.dart';
import 'package:blob_flutter/presentation/widgets/app_icon.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The page's create action, for accounts that may create.
class BlobFab extends StatelessWidget {
  const BlobFab({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.needsUpload = true,
  });

  final SvgGenImage icon;
  final String label;
  final VoidCallback onTap;

  /// Collections are open to every active account; the rest needs a member.
  final bool needsUpload;

  @override
  Widget build(BuildContext context) {
    final can = context.select((MeCubit c) => c.state.can);
    if (!(needsUpload ? can.canUpload : can.isActive)) {
      return const SizedBox.shrink();
    }
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: PressBuilder(
        label: label,
        onTap: () {
          final box = context.findRenderObject();
          if (box is RenderBox && box.hasSize) {
            BlobRevealPage.origin = box.localToGlobal(Offset.zero) & box.size;
          }
          onTap();
        },
        builder: (context, pressed) => AnimatedContainer(
          duration: Motion.of(context, Motion.normal),
          curve: Motion.curve,
          width: 76,
          height: 76,
          decoration: ShapeDecoration(
            shape: pressed ? BlobBorder.c : BlobBorder.a,
            gradient: BlobTokens.gradient,
            shadows: const [
              BoxShadow(
                color: Color(0x40000000),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: AppIcon(icon, size: 30, color: BlobTokens.onGradient),
          ),
        ),
      ),
    );
  }
}
