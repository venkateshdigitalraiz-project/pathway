import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/carpool_status.dart';
import '../../data/repositories/my_ride_booking_repository_impl.dart';
import '../../domain/entities/rider_booking_entity.dart';
import '../../domain/usecases/cancel_my_ride_booking_usecase.dart';
import '../../domain/usecases/get_my_ride_bookings_usecase.dart';
import '../../domain/usecases/rate_ride_usecase.dart';

// ── Events ─────────────────────────────────────────────────────────────
abstract class MyRideBookingEvent extends Equatable {
  const MyRideBookingEvent();
  @override
  List<Object?> get props => [];
}

class MyRideBookingStarted extends MyRideBookingEvent {
  const MyRideBookingStarted();
}

class MyRideBookingTabChanged extends MyRideBookingEvent {
  final int index;
  const MyRideBookingTabChanged(this.index);
  @override
  List<Object?> get props => [index];
}

class MyRideBookingSearchQueryChanged extends MyRideBookingEvent {
  final String query;
  const MyRideBookingSearchQueryChanged(this.query);
  @override
  List<Object?> get props => [query];
}

class MyRideBookingCancelRequested extends MyRideBookingEvent {
  final String bookingId;
  final String? reason;
  const MyRideBookingCancelRequested(this.bookingId, {this.reason});
  @override
  List<Object?> get props => [bookingId, reason];
}

class MyRideBookingRefreshed extends MyRideBookingEvent {
  const MyRideBookingRefreshed();
}

class MyRideBookingRateRequested extends MyRideBookingEvent {
  final String rideId;
  final String bookingId;
  final int score;
  final String review;

  const MyRideBookingRateRequested({
    required this.rideId,
    required this.bookingId,
    required this.score,
    required this.review,
  });

  @override
  List<Object?> get props => [rideId, bookingId, score, review];
}

// ── State ──────────────────────────────────────────────────────────────
class MyRideBookingState extends Equatable {
  final CarpoolStatus status;
  final int tabIndex; // 0: All, 1: Active, 2: Completed, 3: Cancelled
  final String searchQuery;
  final List<RiderBookingEntity> bookings;
  final String? cancellingBookingId;
  final String? ratingBookingId;
  final List<String> ratedBookingIds;
  final String? message;
  final bool isError;

  const MyRideBookingState({
    this.status = CarpoolStatus.initial,
    this.tabIndex = 0,
    this.searchQuery = '',
    this.bookings = const [],
    this.cancellingBookingId,
    this.ratingBookingId,
    this.ratedBookingIds = const [],
    this.message,
    this.isError = false,
  });

  List<RiderBookingEntity> get activeBookings =>
      bookings.where((b) => b.isActive).toList();

  List<RiderBookingEntity> get completedBookings =>
      bookings.where((b) => b.status == RiderBookingStatus.completed).toList();

  List<RiderBookingEntity> get cancelledBookings =>
      bookings.where((b) => b.status == RiderBookingStatus.cancelled).toList();

  int get activeCount => activeBookings.length;
  int get completedCount => completedBookings.length;
  int get cancelledCount => cancelledBookings.length;
  int get totalCount => bookings.length;

  int get totalFareSpent => bookings
      .where((b) => b.status != RiderBookingStatus.cancelled)
      .fold<int>(0, (sum, b) => sum + b.totalAmount);

  List<RiderBookingEntity> get filteredBookings {
    List<RiderBookingEntity> list;
    switch (tabIndex) {
      case 1:
        list = activeBookings;
        break;
      case 2:
        list = completedBookings;
        break;
      case 3:
        list = cancelledBookings;
        break;
      case 0:
      default:
        list = bookings;
        break;
    }

    if (searchQuery.trim().isEmpty) return list;

    final q = searchQuery.toLowerCase().trim();
    return list.where((b) {
      return b.from.toLowerCase().contains(q) ||
          b.to.toLowerCase().contains(q) ||
          b.driverName.toLowerCase().contains(q) ||
          b.vehicle.toLowerCase().contains(q);
    }).toList();
  }

  MyRideBookingState copyWith({
    CarpoolStatus? status,
    int? tabIndex,
    String? searchQuery,
    List<RiderBookingEntity>? bookings,
    String? cancellingBookingId,
    bool clearCancelling = false,
    String? ratingBookingId,
    bool clearRating = false,
    List<String>? ratedBookingIds,
    String? message,
    bool? isError,
  }) {
    return MyRideBookingState(
      status: status ?? this.status,
      tabIndex: tabIndex ?? this.tabIndex,
      searchQuery: searchQuery ?? this.searchQuery,
      bookings: bookings ?? this.bookings,
      cancellingBookingId: clearCancelling
          ? null
          : (cancellingBookingId ?? this.cancellingBookingId),
      ratingBookingId: clearRating
          ? null
          : (ratingBookingId ?? this.ratingBookingId),
      ratedBookingIds: ratedBookingIds ?? this.ratedBookingIds,
      message: message,
      isError: isError ?? this.isError,
    );
  }

  @override
  List<Object?> get props => [
        status,
        tabIndex,
        searchQuery,
        bookings,
        cancellingBookingId,
        ratingBookingId,
        ratedBookingIds,
        message,
        isError,
      ];
}

// ── BLoC ───────────────────────────────────────────────────────────────
class MyRideBookingBloc
    extends Bloc<MyRideBookingEvent, MyRideBookingState> {
  final GetMyRideBookingsUseCase getMyBookings;
  final CancelMyRideBookingUseCase cancelBooking;
  final RateRideUseCase? rateRide;

  MyRideBookingBloc({
    required this.getMyBookings,
    required this.cancelBooking,
    this.rateRide,
  }) : super(const MyRideBookingState()) {
    on<MyRideBookingStarted>(_onStarted);
    on<MyRideBookingTabChanged>(_onTabChanged);
    on<MyRideBookingSearchQueryChanged>(_onSearchQueryChanged);
    on<MyRideBookingCancelRequested>(_onCancelBooking);
    on<MyRideBookingRefreshed>(_onRefreshed);
    on<MyRideBookingRateRequested>(_onRateRide);
  }

  Future<void> _onStarted(
    MyRideBookingStarted event,
    Emitter<MyRideBookingState> emit,
  ) async {
    emit(state.copyWith(status: CarpoolStatus.loading));
    try {
      final list = await getMyBookings();
      emit(
        state.copyWith(
          status: CarpoolStatus.success,
          bookings: list,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: CarpoolStatus.failure,
          message: 'Failed to load bookings: $e',
        ),
      );
    }
  }

  void _onTabChanged(
    MyRideBookingTabChanged event,
    Emitter<MyRideBookingState> emit,
  ) {
    emit(state.copyWith(tabIndex: event.index));
  }

  void _onSearchQueryChanged(
    MyRideBookingSearchQueryChanged event,
    Emitter<MyRideBookingState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
  }

  Future<void> _onCancelBooking(
    MyRideBookingCancelRequested event,
    Emitter<MyRideBookingState> emit,
  ) async {
    emit(state.copyWith(
      cancellingBookingId: event.bookingId,
      message: null,
      isError: false,
    ));
    try {
      final successMsg =
          await cancelBooking(event.bookingId, reason: event.reason);
      final list = await getMyBookings();
      emit(
        state.copyWith(
          clearCancelling: true,
          bookings: list,
          message: successMsg ?? 'Booking cancelled successfully',
          isError: false,
        ),
      );
    } catch (e) {
      final friendlyMsg =
          e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      emit(
        state.copyWith(
          clearCancelling: true,
          message: friendlyMsg.isNotEmpty
              ? friendlyMsg
              : 'Failed to cancel booking. Please try again.',
          isError: true,
        ),
      );
    }
  }

  Future<void> _onRefreshed(
    MyRideBookingRefreshed event,
    Emitter<MyRideBookingState> emit,
  ) async {
    try {
      final list = await getMyBookings();
      emit(
        state.copyWith(
          status: CarpoolStatus.success,
          bookings: list,
        ),
      );
    } catch (_) {}
  }

  Future<void> _onRateRide(
    MyRideBookingRateRequested event,
    Emitter<MyRideBookingState> emit,
  ) async {
    if (state.ratingBookingId != null) return;
    emit(
      state.copyWith(
        ratingBookingId: event.bookingId,
        message: null,
        isError: false,
      ),
    );
    try {
      final useCase =
          rateRide ?? RateRideUseCase(MyRideBookingRepositoryImpl());
      final successMsg = await useCase(
        rideId: event.rideId,
        bookingId: event.bookingId,
        score: event.score,
        review: event.review,
      );
      final updatedRated = List<String>.from(state.ratedBookingIds);
      if (!updatedRated.contains(event.bookingId)) {
        updatedRated.add(event.bookingId);
      }
      List<RiderBookingEntity> refreshedBookings;
      try {
        refreshedBookings = await getMyBookings();
      } catch (_) {
        refreshedBookings = state.bookings.map((b) {
          if (b.id == event.bookingId) {
            return b.copyWith(
              hasRated: true,
              myRating: RiderBookingRatingEntity(
                score: event.score,
                review: event.review.trim().isNotEmpty
                    ? event.review.trim()
                    : null,
                cleanliness: event.score,
                punctuality: event.score,
                driving: event.score,
              ),
            );
          }
          return b;
        }).toList();
      }
      emit(
        state.copyWith(
          status: CarpoolStatus.success,
          clearRating: true,
          bookings: refreshedBookings,
          ratedBookingIds: updatedRated,
          message: successMsg,
          isError: false,
        ),
      );
    } catch (e) {
      final friendlyMsg =
          e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      emit(
        state.copyWith(
          clearRating: true,
          message: friendlyMsg.isNotEmpty
              ? friendlyMsg
              : 'Failed to submit review. Please try again.',
          isError: true,
        ),
      );
    }
  }
}
