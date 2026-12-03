import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/carpool_status.dart';
import '../../data/repositories/carpool_ride_review_repository_impl.dart';
import '../../domain/entities/carpool_ride_review_entity.dart';
import '../../domain/entities/my_publish_ride_details_entity.dart';
import '../../domain/usecases/submit_ride_review_usecase.dart';
import '../bloc/carpool_ride_review_bloc.dart';

/// Bottom sheet matching the "Review Passengers" UI design with
/// Individual Review & Group Review tabs, powered by [CarpoolRideReviewBloc].
class CarpoolReviewPassengersBottomSheet extends StatelessWidget {
  final MyPublishRideDetailsEntity ride;
  final List<MyPublishRidePassengerEntity> passengers;
  final void Function(String passengerName, int score) onReviewSubmitted;

  const CarpoolReviewPassengersBottomSheet({
    super.key,
    required this.ride,
    required this.passengers,
    required this.onReviewSubmitted,
  });

  static Future<void> show(
    BuildContext context, {
    required MyPublishRideDetailsEntity ride,
    List<MyPublishRidePassengerEntity>? passengers,
    required void Function(String passengerName, int score) onReviewSubmitted,
  }) {
    final resolvedPassengers = (passengers != null && passengers.isNotEmpty)
        ? passengers
        : _eligiblePassengers(ride);
    final first = resolvedPassengers.isNotEmpty
        ? resolvedPassengers.first
        : null;
    final fromCity = ride.originCity.isNotEmpty
        ? ride.originCity
        : ride.originAddress;
    final toCity = ride.destinationCity.isNotEmpty
        ? ride.destinationCity
        : ride.destinationAddress;

    final initialInfo = CarpoolRideReviewInfoEntity(
      rideId: ride.id,
      bookingId: first?.id ?? '',
      fromAddress: fromCity,
      toAddress: toCity,
      rideDate: '',
      rideTime: '',
      personName: first?.passengerName ?? 'Passenger',
      personRole: 'Passenger',
      personAvatar: first?.passengerAvatar,
    );

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider<CarpoolRideReviewBloc>(
        create: (_) =>
            CarpoolRideReviewBloc(
                submitReview: SubmitRideReviewUseCase(
                  CarpoolRideReviewRepositoryImpl(),
                ),
                initialRideInfo: initialInfo,
              )
              ..add(const CarpoolRideReviewTagToggled('On time'))
              ..add(const CarpoolRideReviewTagToggled('Friendly')),
        child: CarpoolReviewPassengersBottomSheet(
          ride: ride,
          passengers: resolvedPassengers,
          onReviewSubmitted: onReviewSubmitted,
        ),
      ),
    );
  }

  static List<MyPublishRidePassengerEntity> _eligiblePassengers(
    MyPublishRideDetailsEntity ride,
  ) {
    final nonCancelled = ride.bookings.where((b) => !b.isCancelled).toList();
    return nonCancelled.isNotEmpty ? nonCancelled : ride.bookings;
  }

  @override
  Widget build(BuildContext context) {
    return _ReviewPassengersView(
      ride: ride,
      passengers: passengers,
      onReviewSubmitted: onReviewSubmitted,
    );
  }
}

class _ReviewPassengersView extends StatefulWidget {
  final MyPublishRideDetailsEntity ride;
  final List<MyPublishRidePassengerEntity> passengers;
  final void Function(String passengerName, int score) onReviewSubmitted;

  const _ReviewPassengersView({
    required this.ride,
    required this.passengers,
    required this.onReviewSubmitted,
  });

  @override
  State<_ReviewPassengersView> createState() => _ReviewPassengersViewState();
}

class _ReviewPassengersViewState extends State<_ReviewPassengersView> {
  int _selectedPassengerIndex = 0;

  static const List<String> _individualTags = [
    'On time',
    'Friendly',
    'Comfortable',
    'Polite',
    'Good communication',
  ];

  String _routeLabel() {
    final from = widget.ride.originCity.isNotEmpty
        ? widget.ride.originCity
        : widget.ride.originAddress;
    final to = widget.ride.destinationCity.isNotEmpty
        ? widget.ride.destinationCity
        : widget.ride.destinationAddress;
    return '$from → $to';
  }

  void _selectPassenger(int index) {
    if (index < 0 || index >= widget.passengers.length) return;
    setState(() => _selectedPassengerIndex = index);
    final p = widget.passengers[index];
    context.read<CarpoolRideReviewBloc>().add(
      CarpoolRideReviewInitialized(
        CarpoolRideReviewInfoEntity(
          rideId: widget.ride.id,
          bookingId: p.id,
          fromAddress: widget.ride.originCity,
          toAddress: widget.ride.destinationCity,
          rideDate: '',
          rideTime: '',
          personName: p.passengerName,
          personRole: 'Passenger',
          personAvatar: p.passengerAvatar,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return BlocConsumer<CarpoolRideReviewBloc, CarpoolRideReviewState>(
      listener: (context, state) {
        if (state.status == CarpoolStatus.success) {
          widget.onReviewSubmitted(state.rideInfo.personName, state.rating);
        }
      },
      builder: (context, state) {
        final isSubmitting = state.status == CarpoolStatus.loading;

        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.90,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFF5C37C5),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 1. Purple Top Header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(8, 12, 16, 14),
                    color: const Color(0xFF5C37C5),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'Review Passengers',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 2. Curved White Body matching attached design
                  Flexible(
                    child: Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(22),
                        ),
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Ride Completed Banner
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1EFF9),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF22C55E),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.check_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Ride completed!',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF111827),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _routeLabel(),
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w500,
                                            color: Color(0xFF374151),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 12),

                            // Inline Status Indicator Banner (Success / Failure)
                            if (state.status == CarpoolStatus.success) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFECFDF5),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFA7F3D0),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      size: 18,
                                      color: Color(0xFF059669),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Review submitted for ${state.rideInfo.personName.trim().isNotEmpty ? state.rideInfo.personName.trim() : "Passenger"} • Score: ${state.rating}/5',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF065F46),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                            ] else if (state.status == CarpoolStatus.failure &&
                                state.errorMessage != null &&
                                state.errorMessage!.isNotEmpty) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFFECACA),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.error_rounded,
                                      size: 18,
                                      color: Color(0xFFDC2626),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        state.errorMessage!,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF991B1B),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                            ] else
                              const SizedBox(height: 4),

                            if (widget.passengers.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                  'No passengers found for this ride.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF6B7280),
                                  ),
                                ),
                              )
                            else
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: widget.passengers.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final item = widget.passengers[index];
                                  final bool itemSubmitting = isSubmitting &&
                                      state.submittingBookingId == item.id;
                                  final bool itemReviewed = state
                                      .reviewedBookingIds
                                      .contains(item.id);
                                  return _IndividualPassengerReviewCard(
                                    key: ValueKey('review_card_${item.id}'),
                                    ride: widget.ride,
                                    passenger: item,
                                    isSelected:
                                        index == _selectedPassengerIndex,
                                    isSubmitting: itemSubmitting,
                                    isAnySubmitting: isSubmitting,
                                    isReviewed: itemReviewed,
                                    tags: _individualTags,
                                    onTapCard: () => _selectPassenger(index),
                                    onSubmit: (rating, selectedTags, comment) {
                                      final bloc = context
                                          .read<CarpoolRideReviewBloc>();
                                      bloc.add(
                                        CarpoolRideReviewInitialized(
                                          CarpoolRideReviewInfoEntity(
                                            rideId: widget.ride.id,
                                            bookingId: item.id,
                                            fromAddress: widget.ride.originCity,
                                            toAddress:
                                                widget.ride.destinationCity,
                                            rideDate: '',
                                            rideTime: '',
                                            personName: item.passengerName,
                                            personRole: 'Passenger',
                                            personAvatar: item.passengerAvatar,
                                          ),
                                        ),
                                      );
                                      bloc.add(
                                        CarpoolRideReviewRatingChanged(rating),
                                      );
                                      bloc.add(
                                        CarpoolRideReviewCommentChanged(
                                          comment,
                                        ),
                                      );
                                      bloc.add(
                                        CarpoolRideReviewTagsSet(selectedTags),
                                      );
                                      bloc.add(
                                        const CarpoolRideReviewSubmitted(),
                                      );
                                    },
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PassengerAvatar extends StatelessWidget {
  final String name;
  final String? avatarUrl;

  const _PassengerAvatar({required this.name, this.avatarUrl});

  @override
  Widget build(BuildContext context) {
    final hasUrl = avatarUrl != null && avatarUrl!.trim().isNotEmpty;
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'P';
    return CircleAvatar(
      radius: 23,
      backgroundColor: const Color(0xFFEDE9FE),
      backgroundImage: hasUrl ? NetworkImage(avatarUrl!) : null,
      child: hasUrl
          ? null
          : Text(
              initial,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Color(0xFF5D24F7),
              ),
            ),
    );
  }
}

class _IndividualPassengerReviewCard extends StatefulWidget {
  final MyPublishRideDetailsEntity ride;
  final MyPublishRidePassengerEntity passenger;
  final bool isSelected;
  final bool isSubmitting;
  final bool isAnySubmitting;
  final bool isReviewed;
  final List<String> tags;
  final VoidCallback onTapCard;
  final void Function(int rating, List<String> tags, String comment) onSubmit;

  const _IndividualPassengerReviewCard({
    super.key,
    required this.ride,
    required this.passenger,
    required this.isSelected,
    required this.isSubmitting,
    required this.isAnySubmitting,
    required this.isReviewed,
    required this.tags,
    required this.onTapCard,
    required this.onSubmit,
  });

  @override
  State<_IndividualPassengerReviewCard> createState() =>
      _IndividualPassengerReviewCardState();
}

class _IndividualPassengerReviewCardState
    extends State<_IndividualPassengerReviewCard> {
  int _rating = 4;
  final Set<String> _selectedTags = {'On time', 'Friendly'};
  final TextEditingController _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String _firstName(String fullName) {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'Passenger';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.isSelected
              ? const Color(0xFF5C37C5)
              : const Color(0xFFE5E1F2),
          width: widget.isSelected ? 1.4 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5C37C5).withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: widget.onTapCard,
              borderRadius: BorderRadius.circular(10),
              child: Row(
                children: [
                  _PassengerAvatar(
                    name: widget.passenger.passengerName,
                    avatarUrl: widget.passenger.passengerAvatar,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.passenger.passengerName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.passenger.bookingCode.isNotEmpty
                              ? 'Passenger • ${widget.passenger.bookingCode}'
                              : 'Passenger',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF6B7280),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    widget.isSelected
                        ? Icons.check_circle_rounded
                        : Icons.chevron_right_rounded,
                    color: widget.isSelected
                        ? const Color(0xFF5C37C5)
                        : const Color(0xFF6B7280),
                    size: 22,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0xFFECE8F6)),
            const SizedBox(height: 12),
            _ReviewFormFields(
              rateTitle: 'Rate ${_firstName(widget.passenger.passengerName)}',
              feedbackTitle: 'What did you like?',
              rating: _rating,
              availableTags: widget.tags,
              selectedTags: _selectedTags.toList(),
              commentController: _commentController,
              isSubmitting: widget.isSubmitting,
              isAnySubmitting: widget.isAnySubmitting,
              isReviewed: widget.isReviewed,
              onRatingChanged: (r) => setState(() => _rating = r),
              onTagToggled: (tag) {
                setState(() {
                  if (_selectedTags.contains(tag)) {
                    _selectedTags.remove(tag);
                  } else {
                    _selectedTags.add(tag);
                  }
                });
              },
              onCommentChanged: (_) {},
              onSubmit: () => widget.onSubmit(
                _rating,
                _selectedTags.toList(),
                _commentController.text.trim(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewFormFields extends StatelessWidget {
  final String rateTitle;
  final String feedbackTitle;
  final int rating;
  final List<String> availableTags;
  final List<String> selectedTags;
  final TextEditingController commentController;
  final bool isSubmitting;
  final bool isAnySubmitting;
  final bool isReviewed;
  final ValueChanged<int> onRatingChanged;
  final ValueChanged<String> onTagToggled;
  final ValueChanged<String> onCommentChanged;
  final VoidCallback onSubmit;

  const _ReviewFormFields({
    required this.rateTitle,
    required this.feedbackTitle,
    required this.rating,
    required this.availableTags,
    required this.selectedTags,
    required this.commentController,
    required this.isSubmitting,
    required this.isAnySubmitting,
    required this.isReviewed,
    required this.onRatingChanged,
    required this.onTagToggled,
    required this.onCommentChanged,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rateTitle,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: Color(0xFF111827),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            ...List.generate(5, (index) {
              final filled = index < rating;
              return GestureDetector(
                onTap: () => onRatingChanged(index + 1),
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Icon(
                    filled ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 32,
                    color: filled
                        ? const Color(0xFFFBBF24)
                        : const Color(0xFFA799D4),
                  ),
                ),
              );
            }),
            const SizedBox(width: 8),
            Text(
              '$rating.0 out of 5',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1F2937),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          feedbackTitle,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: availableTags.map((tag) {
            final isSelected = selectedTags.contains(tag);
            return GestureDetector(
              onTap: () => onTagToggled(tag),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFFE9E3FA) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFFD6CCF5)
                        : const Color(0xFFE2DFEC),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSelected) ...[
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: Color(0xFF5C37C5),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      tag,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? const Color(0xFF1E1B4B)
                            : const Color(0xFF1F2937),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        const Text(
          'Add a comment (optional)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: commentController,
          maxLines: 2,
          onChanged: onCommentChanged,
          decoration: InputDecoration(
            hintText: 'Share your experience...',
            hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
            filled: true,
            fillColor: const Color(0xFFF1EFF9),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFD8D2EC)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF5C37C5),
                width: 1.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: (isAnySubmitting || isReviewed) ? null : onSubmit,
            style: ElevatedButton.styleFrom(
              backgroundColor: isReviewed
                  ? const Color(0xFF10B981)
                  : const Color(0xFF5C37C5),
              disabledBackgroundColor: isReviewed
                  ? const Color(0xFF10B981)
                  : const Color(0xFF5C37C5).withOpacity(0.6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              elevation: 0,
            ),
            child: isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : isReviewed
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Review Submitted',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      )
                    : const Text(
                        'Submit Review',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
          ),
        ),
      ],
    );
  }
}
