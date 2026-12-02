import 'package:equatable/equatable.dart';

/// Ride & driver/rider metadata shown on Ride Completed & Review Ride screens.
/// All values are supplied dynamically by the caller (no hardcoded static defaults).
class CarpoolRideReviewInfoEntity extends Equatable {
  final String rideId;
  final String bookingId;
  final String fromAddress;
  final String toAddress;
  final String rideDate;
  final String rideTime;
  final String personName;
  final String personRole;
  final double personRating;
  final String? personAvatar;
  final bool isVerified;

  const CarpoolRideReviewInfoEntity({
    required this.rideId,
    this.bookingId = '',
    required this.fromAddress,
    required this.toAddress,
    required this.rideDate,
    required this.rideTime,
    required this.personName,
    this.personRole = '',
    this.personRating = 0.0,
    this.personAvatar,
    this.isVerified = false,
  });

  static const CarpoolRideReviewInfoEntity empty = CarpoolRideReviewInfoEntity(
    rideId: '',
    fromAddress: '',
    toAddress: '',
    rideDate: '',
    rideTime: '',
    personName: '',
  );

  @override
  List<Object?> get props => [
        rideId,
        bookingId,
        fromAddress,
        toAddress,
        rideDate,
        rideTime,
        personName,
        personRole,
        personRating,
        personAvatar,
        isVerified,
      ];
}

/// Payload submitted when the user taps Submit Review.
class CarpoolRideReviewSubmissionEntity extends Equatable {
  final String rideId;
  final String bookingId;
  final int rating;
  final String comment;
  final List<String> tags;

  const CarpoolRideReviewSubmissionEntity({
    required this.rideId,
    required this.bookingId,
    required this.rating,
    this.comment = '',
    this.tags = const [],
  });

  @override
  List<Object?> get props => [rideId, bookingId, rating, comment, tags];
}
