import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:audioplayers/audioplayers.dart';
import '../core/theme.dart';
import '../models/routine.dart';

class RoutineCard extends StatefulWidget {
  final Routine routine;
  final Animation<double>? animation;
  final VoidCallback onComplete;
  final bool isForExitAnimation;

  const RoutineCard({
    super.key,
    required this.routine,
    this.animation,
    required this.onComplete,
    this.isForExitAnimation = false,
  });

  @override
  State<RoutineCard> createState() => _RoutineCardState();
}

class _RoutineCardState extends State<RoutineCard>
    with SingleTickerProviderStateMixin {
  late AudioPlayer _audioPlayer;
  late AnimationController _checkController;
  late Animation<double> _checkScale;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _checkScale = Tween<double>(begin: 1.0, end: 1.35).animate(
      CurvedAnimation(parent: _checkController, curve: Curves.elasticOut),
    );
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _checkController.dispose();
    super.dispose();
  }

  void _handleComplete() async {
    if (widget.routine.isCompleted) return;

    setState(() => widget.routine.isCompleted = true);

    _checkController.forward().then((_) => _checkController.reverse());

    try {
      await _audioPlayer.play(AssetSource('sounds/ding.mp3'));
    } catch (e) {
      debugPrint("Gagal memutar suara: $e");
    }

    await Future.delayed(const Duration(milliseconds: 650));
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDone = widget.isForExitAnimation || widget.routine.isCompleted;

    Widget cardContent = Container(
      margin: EdgeInsets.only(bottom: 10.h),
      decoration: BoxDecoration(
        color: isDone
            ? AppColors.backgroundGreen.withValues(alpha: 0.55)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: isDone ? AppColors.accentLight : AppColors.borderLight,
          width: 1.2,
        ),
        boxShadow: isDone ? [] : AppStyles.subtleShadow,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 13.h),
        child: Row(
          children: [
            // --- ICON BADGE ---
            Container(
              width: 44.w,
              height: 44.w,
              decoration: BoxDecoration(
                gradient: isDone
                    ? null
                    : AppColors.mintGradient,
                color: isDone ? AppColors.accentLight.withValues(alpha: 0.5) : null,
                borderRadius: BorderRadius.circular(13.r),
              ),
              child: Icon(
                widget.routine.icon,
                color: isDone ? AppColors.primaryMid : AppColors.primaryDark,
                size: 22.sp,
              ),
            ),
            SizedBox(width: 14.w),

            // --- TEXT ---
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.routine.title,
                    style: AppTypography.heading3.copyWith(
                      decoration: isDone ? TextDecoration.lineThrough : null,
                      decorationColor: AppColors.primaryMid,
                      color: isDone
                          ? AppColors.textSecondary
                          : AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    widget.routine.subtitle,
                    style: AppTypography.bodySmall,
                  ),
                ],
              ),
            ),

            // --- CHECK BUTTON ---
            if (!widget.isForExitAnimation)
              GestureDetector(
                onTap: isDone ? null : _handleComplete,
                child: ScaleTransition(
                  scale: _checkScale,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    width: 30.w,
                    height: 30.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: isDone ? AppColors.cardGradient : null,
                      color: isDone ? null : Colors.transparent,
                      border: isDone
                          ? null
                          : Border.all(
                              color: AppColors.borderLight,
                              width: 2,
                            ),
                    ),
                    child: isDone
                        ? Icon(Icons.check, color: Colors.white, size: 16.sp)
                        : null,
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    if (widget.animation != null) {
      return FadeTransition(
        opacity: widget.animation!,
        child: SizeTransition(
          sizeFactor: widget.animation!,
          axisAlignment: 0.0,
          child: cardContent,
        ),
      );
    }

    return cardContent;
  }
}