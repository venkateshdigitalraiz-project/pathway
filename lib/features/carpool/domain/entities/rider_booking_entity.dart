import 'package:equatable/equatable.dart';

enum RiderBookingStatus { pending, accepted, confirmed, completed, cancelled }

/// Rating details submitted by the passenger for a completed booking (`myRating`).
class RiderBookingRatingEntity extends Equatable {
  final String id;
  final int score;
  final String? review;
  final int cleanliness;
  final int punctuality;
  final int driving;
  final String ratingType;
  final DateTime? createdAt;

  const RiderBookingRatingEntity({
    this.id = '',
    required this.score,
    this.review,
    this.cleanliness = 0,
    this.punctuality = 0,
    this.driving = 0,
    this.ratingType = 'passenger_to_driver',
    this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        score,
        review,
        cleanliness,
        punctuality,
        driving,
        ratingType,
        createdAt,
      ];
}

/// Entity representing a booking made by a rider/passenger.
class RiderBookingEntity extends Equatable {
  const RiderBookingEntity({
    required this.id,
    required this.rideId,
    required this.driverName,
    required this.driverPhone,
    required this.driverRating,
    required this.vehicle,
    required this.from,
    required this.to,
    required this.departure,
    required this.seatsBooked,
    required this.pricePerSeat,
    required this.totalAmount,
    required this.status,
    required this.bookingDate,
    this.vehicleNumber,
    this.vehicleModel,
    this.otpCode,
    this.pickupOtp,
    this.bookingCode,
    this.passengerNotes,
    this.paymentStatus = '',
    this.otpVerified = false,
    this.boardedAt,
    this.rideStatus,
    this.rideDuration,
    this.distanceKm,
    this.refundAmount = 0,
    this.refundPercentage = 0,
    this.cancellationReason,
    this.hasRated = false,
    this.myRating,
    this.driverRatedMe = false,
  });

  final String id;
  final String rideId;
  final String driverName;
  final String driverPhone;
  final double driverRating;
  final String vehicle;
  final String from;
  final String to;
  final DateTime departure;
  final int seatsBooked;
  final int pricePerSeat;
  final int totalAmount;
  final RiderBookingStatus status;
  final DateTime bookingDate;
  final String? vehicleNumber;
  final String? vehicleModel;
  final String? otpCode;
  final String? pickupOtp;
  final String? bookingCode;
  final String? passengerNotes;
  final String paymentStatus;
  final bool otpVerified;
  final DateTime? boardedAt;
  final String? rideStatus;
  final String? rideDuration;
  final double? distanceKm;
  final int refundAmount;
  final int refundPercentage;
  final String? cancellationReason;
  final bool hasRated;
  final RiderBookingRatingEntity? myRating;
  final bool driverRatedMe;

  /// Returns `bookingCode` (e.g. "BK-2026-2917") when present, else `#id`
  String get displayBookingId {
    if (bookingCode != null && bookingCode!.trim().isNotEmpty) {
      return bookingCode!.trim();
    }
    return '#$id';
  }

  /// Returns `pickupOtp` (e.g. "7202") or `otpCode` when present
  String? get displayOtp {
    if (pickupOtp != null && pickupOtp!.trim().isNotEmpty) {
      return pickupOtp!.trim();
    }
    if (otpCode != null && otpCode!.trim().isNotEmpty) {
      return otpCode!.trim();
    }
    return null;
  }

  /// True while booking is active/upcoming (pending, accepted, or confirmed)
  bool get isActive =>
      status == RiderBookingStatus.pending ||
      status == RiderBookingStatus.accepted ||
      status == RiderBookingStatus.confirmed;

  /// Alias for totalAmount
  int get totalPrice => totalAmount;

  /// Returns the clean vehicle model name (e.g. "Hgigih", "Maruti")
  String get displayVehicleModel {
    if (vehicleModel != null && vehicleModel!.trim().isNotEmpty) {
      return vehicleModel!.trim();
    }
    if (vehicle.isNotEmpty) {
      final parts = vehicle.split('•');
      final first = parts.first.trim();
      if (first.isNotEmpty) return first;
    }
    return '';
  }

  /// Returns the vehicle registration number (e.g. "GVJVHCY", "TS45 AK6535")
  String get displayVehicleNumber {
    if (vehicleNumber != null && vehicleNumber!.trim().isNotEmpty) {
      return vehicleNumber!.trim();
    }
    if (vehicle.contains('•')) {
      final parts = vehicle.split('•');
      if (parts.length > 1) {
        return parts.last.trim();
      }
    }
    return '';
  }

  RiderBookingEntity copyWith({
    RiderBookingStatus? status,
    String? passengerNotes,
    String? vehicleModel,
    String? vehicleNumber,
    bool? hasRated,
    RiderBookingRatingEntity? myRating,
    bool? driverRatedMe,
  }) {
    return RiderBookingEntity(
      id: id,
      rideId: rideId,
      driverName: driverName,
      driverPhone: driverPhone,
      driverRating: driverRating,
      vehicle: vehicle,
      from: from,
      to: to,
      departure: departure,
      seatsBooked: seatsBooked,
      pricePerSeat: pricePerSeat,
      totalAmount: totalAmount,
      status: status ?? this.status,
      bookingDate: bookingDate,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      vehicleModel: vehicleModel ?? this.vehicleModel,
      otpCode: otpCode,
      pickupOtp: pickupOtp,
      bookingCode: bookingCode,
      passengerNotes: passengerNotes ?? this.passengerNotes,
      paymentStatus: paymentStatus,
      otpVerified: otpVerified,
      boardedAt: boardedAt,
      rideStatus: rideStatus,
      rideDuration: rideDuration,
      distanceKm: distanceKm,
      refundAmount: refundAmount,
      refundPercentage: refundPercentage,
      cancellationReason: cancellationReason,
      hasRated: hasRated ?? this.hasRated,
      myRating: myRating ?? this.myRating,
      driverRatedMe: driverRatedMe ?? this.driverRatedMe,
    );
  }

  @override
  List<Object?> get props => [
        id,
        rideId,
        driverName,
        driverPhone,
        driverRating,
        vehicle,
        from,
        to,
        departure,
        seatsBooked,
        pricePerSeat,
        totalAmount,
        status,
        bookingDate,
        vehicleNumber,
        vehicleModel,
        otpCode,
        pickupOtp,
        bookingCode,
        passengerNotes,
        paymentStatus,
        otpVerified,
        boardedAt,
        rideStatus,
        rideDuration,
        distanceKm,
        refundAmount,
        refundPercentage,
        cancellationReason,
        hasRated,
        myRating,
        driverRatedMe,
      ];
}

