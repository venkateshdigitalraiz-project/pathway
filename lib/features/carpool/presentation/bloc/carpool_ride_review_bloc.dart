import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/carpool_status.dart';
import '../../domain/entities/carpool_ride_review_entity.dart';
import '../../domain/usecases/submit_ride_review_usecase.dart';

// ── EVENTS ───────────────────────────────────────────────────────────────────

abstract class CarpoolRideReviewEvent extends Equatable {
  const CarpoolRideReviewEvent();

  @override
  List<Object?> get props => [];
}

class CarpoolRideReviewInitialized extends CarpoolRideReviewEvent {
  final CarpoolRideReviewInfoEntity rideInfo;

  const CarpoolRideReviewInitialized(this.rideInfo);

  @override
  List<Object?> get props => [rideInfo];
}

class CarpoolRideReviewRatingChanged extends CarpoolRideReviewEvent {
  final int rating;

  const CarpoolRideReviewRatingChanged(this.rating);

  @override
  List<Object?> get props => [rating];
}

class CarpoolRideReviewCommentChanged extends CarpoolRideReviewEvent {
  final String comment;

  const CarpoolRideReviewCommentChanged(this.comment);

  @override
  List<Object?> get props => [comment];
}

class CarpoolRideReviewTagToggled extends CarpoolRideReviewEvent {
  final String tag;

  const CarpoolRideReviewTagToggled(this.tag);

  @override
  List<Object?> get props => [tag];
}

class CarpoolRideReviewTagsSet extends CarpoolRideReviewEvent {
  final List<String> tags;

  const CarpoolRideReviewTagsSet(this.tags);

  @override
  List<Object?> get props => [tags];
}

class CarpoolRideReviewSubmitted extends CarpoolRideReviewEvent {
  const CarpoolRideReviewSubmitted();
}

// ── STATE ────────────────────────────────────────────────────────────────────

class CarpoolRideReviewState extends Equatable {
  final CarpoolStatus status;
  final CarpoolRideReviewInfoEntity rideInfo;
  final int rating;
  final String comment;
  final List<String> selectedTags;
  final String? submittingBookingId;
  final List<String> reviewedBookingIds;
  final String? errorMessage;

  const CarpoolRideReviewState({
    this.status = CarpoolStatus.initial,
    this.rideInfo = CarpoolRideReviewInfoEntity.empty,
    this.rating = 4,
    this.comment = '',
    this.selectedTags = const [],
    this.submittingBookingId,
    this.reviewedBookingIds = const [],
    this.errorMessage,
  });

  CarpoolRideReviewState copyWith({
    CarpoolStatus? status,
    CarpoolRideReviewInfoEntity? rideInfo,
    int? rating,
    String? comment,
    List<String>? selectedTags,
    String? submittingBookingId,
    bool clearSubmitting = false,
    List<String>? reviewedBookingIds,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CarpoolRideReviewState(
      status: status ?? this.status,
      rideInfo: rideInfo ?? this.rideInfo,
      rating: rating ?? this.rating,
      comment: comment ?? this.comment,
      selectedTags: selectedTags ?? this.selectedTags,
      submittingBookingId: clearSubmitting
          ? null
          : (submittingBookingId ?? this.submittingBookingId),
      reviewedBookingIds: reviewedBookingIds ?? this.reviewedBookingIds,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        rideInfo,
        rating,
        comment,
        selectedTags,
        submittingBookingId,
        reviewedBookingIds,
        errorMessage,
      ];
}

// ── BLOC ─────────────────────────────────────────────────────────────────────

class CarpoolRideReviewBloc
    extends Bloc<CarpoolRideReviewEvent, CarpoolRideReviewState> {
  final SubmitRideReviewUseCase submitReview;

  CarpoolRideReviewBloc({
    required this.submitReview,
    CarpoolRideReviewInfoEntity? initialRideInfo,
  }) : super(
          CarpoolRideReviewState(
            rideInfo: initialRideInfo ?? CarpoolRideReviewInfoEntity.empty,
          ),
        ) {
    on<CarpoolRideReviewInitialized>(
      (e, emit) => emit(state.copyWith(rideInfo: e.rideInfo)),
    );
    on<CarpoolRideReviewRatingChanged>(
      (e, emit) => emit(state.copyWith(rating: e.rating, clearError: true)),
    );
    on<CarpoolRideReviewCommentChanged>(
      (e, emit) => emit(state.copyWith(comment: e.comment)),
    );
    on<CarpoolRideReviewTagToggled>(_onTagToggled);
    on<CarpoolRideReviewTagsSet>(
      (e, emit) => emit(state.copyWith(selectedTags: List<String>.from(e.tags))),
    );
    on<CarpoolRideReviewSubmitted>(_onSubmitted);
  }

  void _onTagToggled(
    CarpoolRideReviewTagToggled event,
    Emitter<CarpoolRideReviewState> emit,
  ) {
    final current = [...state.selectedTags];
    if (current.contains(event.tag)) {
      current.remove(event.tag);
    } else {
      current.add(event.tag);
    }
    emit(state.copyWith(selectedTags: current));
  }

  Future<void> _onSubmitted(
    CarpoolRideReviewSubmitted event,
    Emitter<CarpoolRideReviewState> emit,
  ) async {
    if (state.status == CarpoolStatus.loading) return;
    final targetBookingId = state.rideInfo.bookingId;
    emit(
      state.copyWith(
        status: CarpoolStatus.loading,
        submittingBookingId: targetBookingId,
        clearError: true,
      ),
    );
    try {
      await submitReview(
        CarpoolRideReviewSubmissionEntity(
          rideId: state.rideInfo.rideId,
          bookingId: targetBookingId,
          rating: state.rating,
          comment: state.comment.trim(),
          tags: state.selectedTags,
        ),
      );
      final updatedReviewed = List<String>.from(state.reviewedBookingIds);
      if (targetBookingId.isNotEmpty &&
          !updatedReviewed.contains(targetBookingId)) {
        updatedReviewed.add(targetBookingId);
      }
      emit(
        state.copyWith(
          status: CarpoolStatus.success,
          clearSubmitting: true,
          reviewedBookingIds: updatedReviewed,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: CarpoolStatus.failure,
          clearSubmitting: true,
          errorMessage: e
              .toString()
              .replaceFirst('Exception: ', '')
              .replaceFirst('ArgumentError: ', ''),
        ),
      );
    }
  }
}
