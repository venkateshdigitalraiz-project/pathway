import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/carpool_status.dart';
import '../../data/repositories/carpool_ride_review_repository_impl.dart';
import '../../domain/entities/carpool_ride_review_entity.dart';
import '../../domain/usecases/submit_ride_review_usecase.dart';
import '../bloc/carpool_ride_review_bloc.dart';

/// Screen 1 (Left in design): "Ride Completed!"
/// Clean Architecture powered by [CarpoolRideReviewBloc].
/// All ride & participant details are passed dynamically via [rideInfo] or [bloc].
class CarpoolRideCompletedPage extends StatelessWidget {
  final CarpoolRideReviewInfoEntity? rideInfo;
  final CarpoolRideReviewBloc? bloc;
  final VoidCallback? onGoHome;

  const CarpoolRideCompletedPage({
    super.key,
    this.rideInfo,
    this.bloc,
    this.onGoHome,
  }) : assert(
          rideInfo != null || bloc != null,
          'Either rideInfo or bloc must be provided to CarpoolRideCompletedPage',
        );

  @override
  Widget build(BuildContext context) {
    if (bloc != null) {
      return BlocProvider.value(
        value: bloc!,
        child: _RideCompletedView(onGoHome: onGoHome),
      );
    }

    return BlocProvider<CarpoolRideReviewBloc>(
      create: (_) => CarpoolRideReviewBloc(
        submitReview: SubmitRideReviewUseCase(
          CarpoolRideReviewRepositoryImpl(),
        ),
        initialRideInfo: rideInfo,
      ),
      child: _RideCompletedView(onGoHome: onGoHome),
    );
  }
}

class _RideCompletedView extends StatelessWidget {
  final VoidCallback? onGoHome;

  const _RideCompletedView({this.onGoHome});

  void _openReviewRide(BuildContext context) {
    final bloc = context.read<CarpoolRideReviewBloc>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CarpoolReviewRidePage(
          bloc: bloc,
          onReviewSubmitted: onGoHome,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: BlocBuilder<CarpoolRideReviewBloc, CarpoolRideReviewState>(
          builder: (context, state) {
            final info = state.rideInfo;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 1. Top Purple Checkmark + Confetti + Skyline + Car Illustration
                  SizedBox(
                    height: 185,
                    width: double.infinity,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _RideCompletedIllustrationPainter(),
                          ),
                        ),
                        Positioned(
                          top: 4,
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: const Color(0xFF622CEA),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF622CEA)
                                      .withOpacity(0.28),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 6),

                  // 2. Title & Subtitle
                  const Text(
                    'Ride Completed!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF140D43),
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Your ride has been successfully\ncompleted.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF64748B),
                      height: 1.35,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 3. White Ride Summary Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFEBE6FA),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF140D43).withOpacity(0.04),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.directions_car_filled_rounded,
                              color: Color(0xFF5D24F7),
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Ride Summary',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF140D43),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Left: Origin & Destination
                            Expanded(
                              flex: 6,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.location_on_rounded,
                                        color: Color(0xFF10B981),
                                        size: 18,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          info.fromAddress,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF334155),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.location_on_rounded,
                                        color: Color(0xFFEF4444),
                                        size: 18,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          info.toAddress,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF334155),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),

                            // Right: Date & Time
                            Expanded(
                              flex: 5,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.calendar_today_rounded,
                                        color: Color(0xFF94A3B8),
                                        size: 16,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          info.rideDate,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF334155),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.access_time_rounded,
                                        color: Color(0xFF94A3B8),
                                        size: 17,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          info.rideTime,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF334155),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 4. Lavender "How was your ride?" Rating Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEEAFC),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.star_rounded,
                              color: Color(0xFFF59E0B),
                              size: 20,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'How was your ride?',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF140D43),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Share your experience with your riders',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(5, (index) {
                            final starValue = index + 1;
                            final isSelected = starValue <= state.rating;
                            return GestureDetector(
                              onTap: () {
                                context.read<CarpoolRideReviewBloc>().add(
                                      CarpoolRideReviewRatingChanged(starValue),
                                    );
                              },
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 5),
                                child: Icon(
                                  Icons.star_rounded,
                                  size: 32,
                                  color: isSelected
                                      ? const Color(0xFF9171F8)
                                      : const Color(0xFFCBBDFB),
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 5. Primary "Submit Review" Purple Pill Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF622CEA),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shadowColor:
                            const Color(0xFF622CEA).withOpacity(0.35),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                      onPressed: () => _openReviewRide(context),
                      child: const Text(
                        'Submit Review',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 6. Secondary "Go to Home" Outlined Pill Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: const Color(0xFFF7F5FE),
                        foregroundColor: const Color(0xFF622CEA),
                        side: const BorderSide(
                          color: Color(0xFFC4B5FD),
                          width: 1.2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                      onPressed: () {
                        if (onGoHome != null) {
                          onGoHome!();
                        } else {
                          Navigator.of(context).popUntil((r) => r.isFirst);
                        }
                      },
                      child: const Text(
                        'Go to Home',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Screen 2 (Right in design): "Review Ride"
/// Clean Architecture powered by [CarpoolRideReviewBloc].
class CarpoolReviewRidePage extends StatelessWidget {
  final CarpoolRideReviewInfoEntity? rideInfo;
  final CarpoolRideReviewBloc? bloc;
  final VoidCallback? onReviewSubmitted;

  const CarpoolReviewRidePage({
    super.key,
    this.rideInfo,
    this.bloc,
    this.onReviewSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    if (bloc != null) {
      return BlocProvider.value(
        value: bloc!,
        child: _ReviewRideView(onReviewSubmitted: onReviewSubmitted),
      );
    }

    return BlocProvider<CarpoolRideReviewBloc>(
      create: (_) => CarpoolRideReviewBloc(
        submitReview: SubmitRideReviewUseCase(
          CarpoolRideReviewRepositoryImpl(),
        ),
        initialRideInfo: rideInfo,
      ),
      child: _ReviewRideView(onReviewSubmitted: onReviewSubmitted),
    );
  }
}

class _ReviewRideView extends StatefulWidget {
  final VoidCallback? onReviewSubmitted;

  const _ReviewRideView({this.onReviewSubmitted});

  @override
  State<_ReviewRideView> createState() => _ReviewRideViewState();
}

class _ReviewRideViewState extends State<_ReviewRideView> {
  final TextEditingController _commentController = TextEditingController();

  static const _feedbackTags = [
    (label: 'Safe Ride', icon: Icons.thumb_up_rounded),
    (label: 'Friendly', icon: Icons.sentiment_satisfied_alt_rounded),
    (label: 'On Time', icon: Icons.directions_car_filled_rounded),
  ];

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: BlocConsumer<CarpoolRideReviewBloc, CarpoolRideReviewState>(
        listenWhen: (prev, curr) => prev.status != curr.status,
        listener: (context, state) {
          if (state.status == CarpoolStatus.success) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Thank you! Your review has been submitted.'),
                backgroundColor: Color(0xFF10B981),
                behavior: SnackBarBehavior.floating,
              ),
            );
            if (widget.onReviewSubmitted != null) {
              widget.onReviewSubmitted!();
            } else {
              Navigator.of(context).popUntil((r) => r.isFirst);
            }
          } else if (state.status == CarpoolStatus.failure &&
              state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: const Color(0xFFEF4444),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        builder: (context, state) {
          final info = state.rideInfo;
          final bool isSubmitting = state.status == CarpoolStatus.loading;

          return Column(
            children: [
              // 1. Curved Royal Purple Header
              SizedBox(
                height: 118,
                width: double.infinity,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _CurvedPurpleHeaderPainter(),
                      ),
                    ),
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.arrow_back_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                            const Expanded(
                              child: Center(
                                child: Padding(
                                  padding: EdgeInsets.only(right: 40),
                                  child: Text(
                                    'Review Ride',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 2. Scrollable Body Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Driver Profile Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F0FD),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            _DriverAvatar(
                              avatarUrl: info.personAvatar,
                              name: info.personName,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    info.personName,
                                    style: const TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF140D43),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Text(
                                        info.personRole,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                      if (info.isVerified) ...[
                                        const SizedBox(width: 5),
                                        const Icon(
                                          Icons.verified_rounded,
                                          color: Color(0xFF2563EB),
                                          size: 16,
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (info.personRating > 0) ...[
                                    const SizedBox(height: 5),
                                    Row(
                                      children: [
                                        ...List.generate(
                                          5,
                                          (idx) => Icon(
                                            Icons.star_rounded,
                                            color: (idx + 1) <=
                                                    info.personRating.round()
                                                ? const Color(0xFFF59E0B)
                                                : const Color(0xFFCBD5E1),
                                            size: 18,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          info.personRating.toStringAsFixed(1),
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF140D43),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Carpool Ride Summary Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F0FD),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.directions_car_filled_rounded,
                                  color: Color(0xFF5D24F7),
                                  size: 20,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Carpool Ride',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF140D43),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.location_on_rounded,
                                      color: Color(0xFF10B981),
                                      size: 17,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      info.fromAddress,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF334155),
                                      ),
                                    ),
                                  ],
                                ),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 15,
                                  color: Color(0xFF64748B),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.location_on_rounded,
                                      color: Color(0xFFEF4444),
                                      size: 17,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      info.toAddress,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF334155),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_rounded,
                                  color: Color(0xFF94A3B8),
                                  size: 15,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${info.rideDate}  •  ${info.rideTime}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Your Rating Section
                      const Center(
                        child: Text(
                          'Your Rating',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF140D43),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (index) {
                          final starValue = index + 1;
                          final isSelected = starValue <= state.rating;
                          return GestureDetector(
                            onTap: () {
                              context.read<CarpoolRideReviewBloc>().add(
                                    CarpoolRideReviewRatingChanged(starValue),
                                  );
                            },
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 5),
                              child: Icon(
                                Icons.star_rounded,
                                size: 40,
                                color: isSelected
                                    ? const Color(0xFFF59E0B)
                                    : const Color(0xFFCBD5E1),
                              ),
                            ),
                          );
                        }),
                      ),

                      const SizedBox(height: 20),

                      // Your Review (Optional)
                      const Text(
                        'Your Review (Optional)',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF140D43),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFD5DCE6),
                            width: 1.2,
                          ),
                        ),
                        child: TextField(
                          controller: _commentController,
                          maxLines: 3,
                          onChanged: (val) {
                            context.read<CarpoolRideReviewBloc>().add(
                                  CarpoolRideReviewCommentChanged(val),
                                );
                          },
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF140D43),
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Share your feedback...',
                            hintStyle: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 14,
                            ),
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.all(14),
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Quick Feedback Tag Pills ("Safe Ride", "Friendly", "On Time")
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: _feedbackTags.map((tag) {
                          final isSelected =
                              state.selectedTags.contains(tag.label);
                          return GestureDetector(
                            onTap: () {
                              context.read<CarpoolRideReviewBloc>().add(
                                    CarpoolRideReviewTagToggled(tag.label),
                                  );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFFEAE3FD)
                                    : const Color(0xFFF3F0FD),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFF5D24F7)
                                      : const Color(0xFFE3DCFA),
                                  width: 1.1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    tag.icon,
                                    size: 15,
                                    color: const Color(0xFF5D24F7),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    tag.label,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w600,
                                      color: const Color(0xFF1E1B4B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 22),

                      // Submit Review Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF622CEA),
                            foregroundColor: Colors.white,
                            elevation: 2,
                            shadowColor:
                                const Color(0xFF622CEA).withOpacity(0.35),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(26),
                            ),
                          ),
                          onPressed: isSubmitting
                              ? null
                              : () {
                                  context.read<CarpoolRideReviewBloc>().add(
                                        const CarpoolRideReviewSubmitted(),
                                      );
                                },
                          child: isSubmitting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Submit Review',
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DriverAvatar extends StatelessWidget {
  final String? avatarUrl;
  final String name;

  const _DriverAvatar({this.avatarUrl, required this.name});

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'D';
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          avatarUrl!,
          width: 60,
          height: 60,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallback(initial),
        ),
      );
    }
    return _fallback(initial);
  }

  Widget _fallback(String initial) {
    return Container(
      width: 60,
      height: 60,
      decoration: const BoxDecoration(
        color: Color(0xFFE0D7FD),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: Color(0xFF5D24F7),
        ),
      ),
    );
  }
}

/// Curved royal purple header with subtle decorative accent lines
class _CurvedPurpleHeaderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.72)
      ..quadraticBezierTo(w * 0.55, h * 1.06, 0, h * 0.85)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF5B1CE6), Color(0xFF6A2DF5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Subtle celebration dashes near bottom-right curve
    final dashPaint = Paint()
      ..color = const Color(0xFF7C4DFF)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.86, h * 0.88),
      Offset(w * 0.88, h * 0.96),
      dashPaint,
    );
    canvas.drawLine(
      Offset(w * 0.90, h * 0.92),
      Offset(w * 0.94, h * 0.95),
      dashPaint,
    );
    canvas.drawLine(
      Offset(w * 0.89, h * 1.0),
      Offset(w * 0.93, h * 1.01),
      dashPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Celebration skyline, confetti, and purple carpool car illustration
class _RideCompletedIllustrationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Subtle lavender city skyline silhouette
    final skylinePaint = Paint()..color = const Color(0xFFEDE8FB);
    final buildings = [
      Rect.fromLTWH(w * 0.14, h * 0.50, w * 0.08, h * 0.40),
      Rect.fromLTWH(w * 0.23, h * 0.36, w * 0.09, h * 0.54),
      Rect.fromLTWH(w * 0.34, h * 0.42, w * 0.08, h * 0.48),
      Rect.fromLTWH(w * 0.58, h * 0.34, w * 0.10, h * 0.56),
      Rect.fromLTWH(w * 0.70, h * 0.44, w * 0.08, h * 0.46),
      Rect.fromLTWH(w * 0.79, h * 0.54, w * 0.07, h * 0.36),
    ];
    for (final b in buildings) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(b, const Radius.circular(3)),
        skylinePaint,
      );
    }

    // Ground ellipse
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.91),
        width: w * 0.62,
        height: 16,
      ),
      Paint()..color = const Color(0xFFE2D9FB),
    );

    // 2. Confetti ribbons & dots
    final confetti = [
      (Offset(w * 0.18, h * 0.32), const Color(0xFF10B981)),
      (Offset(w * 0.25, h * 0.20), const Color(0xFFEF4444)),
      (Offset(w * 0.33, h * 0.28), const Color(0xFFF59E0B)),
      (Offset(w * 0.68, h * 0.25), const Color(0xFFEC4899)),
      (Offset(w * 0.76, h * 0.18), const Color(0xFF3B82F6)),
      (Offset(w * 0.82, h * 0.34), const Color(0xFF10B981)),
    ];
    for (final c in confetti) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c.$1, width: 8, height: 4),
          const Radius.circular(2),
        ),
        Paint()..color = c.$2,
      );
    }

    // 3. Purple Carpool Car with passengers
    final carW = 148.0;
    final carLeft = (w - carW) / 2;
    final carTop = h * 0.40;

    // Cabin / Windshield
    final cabinPath = Path()
      ..moveTo(carLeft + 20, carTop + 34)
      ..quadraticBezierTo(carLeft + 30, carTop, carLeft + 50, carTop)
      ..lineTo(carLeft + carW - 50, carTop)
      ..quadraticBezierTo(
        carLeft + carW - 30,
        carTop,
        carLeft + carW - 20,
        carTop + 34,
      )
      ..close();
    canvas.drawPath(cabinPath, Paint()..color = const Color(0xFFD6CCFA));
    canvas.drawPath(
      cabinPath,
      Paint()
        ..color = const Color(0xFF622CEA)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Passenger silhouettes
    final skin = Paint()..color = const Color(0xFFFBBF8B);
    final hair = Paint()..color = const Color(0xFF2D1B18);
    for (final dx in [38.0, 62.0, 86.0, 110.0]) {
      final cx = carLeft + dx;
      final cy = carTop + 18;
      canvas.drawCircle(Offset(cx, cy), 8, skin);
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, cy - 2), width: 16, height: 12),
        3.14,
        3.14,
        true,
        hair,
      );
    }

    // Car Body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(carLeft, carTop + 32, carW, 44),
      const Radius.circular(16),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF7943F7), Color(0xFF541CE0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(bodyRect.outerRect),
    );

    // Headlights
    final headlight = Paint()..color = const Color(0xFFF5F3FF);
    canvas.drawCircle(Offset(carLeft + 20, carTop + 52), 8, headlight);
    canvas.drawCircle(Offset(carLeft + carW - 20, carTop + 52), 8, headlight);

    // Grille
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.5, carTop + 58),
          width: 44,
          height: 12,
        ),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF271366),
    );

    // Wheels
    final wheel = Paint()..color = const Color(0xFF1E114B);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(carLeft + 10, carTop + 68, 22, 16),
        const Radius.circular(5),
      ),
      wheel,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(carLeft + carW - 32, carTop + 68, 22, 16),
        const Radius.circular(5),
      ),
      wheel,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
