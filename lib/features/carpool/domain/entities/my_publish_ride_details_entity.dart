import 'package:equatable/equatable.dart';

import 'carpool_stopover_entity.dart';

/// Entity representing a passenger booking on this published ride
class MyPublishRidePassengerEntity extends Equatable {
  final String id;
  final String rideId;
  final String bookingCode;
  final String passengerId;
  final String passengerName;
  final String passengerPhone;
  final String? passengerEmail;
  final String? passengerAvatar;
  final int seatsBooked;
  final int totalAmount;
  final String paymentStatus;
  final int refundAmount;
  final int refundPercentage;
  final String? cancelledBy;
  final String? cancellationReason;
  final DateTime? refundedAt;
  final String bookingStatus;
  final bool otpVerified;
  final DateTime? boardedAt;
  final String fromAddress;
  final String toAddress;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool hasRated;
  final int? myRatingScore;
  final String? myRatingReview;

  const MyPublishRidePassengerEntity({
    required this.id,
    this.rideId = '',
    required this.bookingCode,
    required this.passengerId,
    required this.passengerName,
    required this.passengerPhone,
    this.passengerEmail,
    this.passengerAvatar,
    required this.seatsBooked,
    required this.totalAmount,
    required this.paymentStatus,
    this.refundAmount = 0,
    this.refundPercentage = 0,
    this.cancelledBy,
    this.cancellationReason,
    this.refundedAt,
    required this.bookingStatus,
    this.otpVerified = false,
    this.boardedAt,
    required this.fromAddress,
    required this.toAddress,
    required this.createdAt,
    this.updatedAt,
    this.hasRated = false,
    this.myRatingScore,
    this.myRatingReview,
  });

  bool get isCancelled {
    final s = bookingStatus.trim().toLowerCase();
    return s == 'cancelled' || s == 'rejected' || s == 'declined';
  }

  bool get isConfirmed {
    if (isCancelled) return false;
    final s = bookingStatus.trim().toLowerCase();
    return s == 'confirmed' ||
        s == 'accepted' ||
        s == 'booking confirmed' ||
        s.contains('confirm');
  }

  MyPublishRidePassengerEntity copyWith({
    String? id,
    String? rideId,
    String? bookingCode,
    String? passengerId,
    String? passengerName,
    String? passengerPhone,
    String? passengerEmail,
    String? passengerAvatar,
    int? seatsBooked,
    int? totalAmount,
    String? paymentStatus,
    int? refundAmount,
    int? refundPercentage,
    String? cancelledBy,
    String? cancellationReason,
    DateTime? refundedAt,
    String? bookingStatus,
    bool? otpVerified,
    DateTime? boardedAt,
    String? fromAddress,
    String? toAddress,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? hasRated,
    int? myRatingScore,
    String? myRatingReview,
  }) {
    return MyPublishRidePassengerEntity(
      id: id ?? this.id,
      rideId: rideId ?? this.rideId,
      bookingCode: bookingCode ?? this.bookingCode,
      passengerId: passengerId ?? this.passengerId,
      passengerName: passengerName ?? this.passengerName,
      passengerPhone: passengerPhone ?? this.passengerPhone,
      passengerEmail: passengerEmail ?? this.passengerEmail,
      passengerAvatar: passengerAvatar ?? this.passengerAvatar,
      seatsBooked: seatsBooked ?? this.seatsBooked,
      totalAmount: totalAmount ?? this.totalAmount,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      refundAmount: refundAmount ?? this.refundAmount,
      refundPercentage: refundPercentage ?? this.refundPercentage,
      cancelledBy: cancelledBy ?? this.cancelledBy,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      refundedAt: refundedAt ?? this.refundedAt,
      bookingStatus: bookingStatus ?? this.bookingStatus,
      otpVerified: otpVerified ?? this.otpVerified,
      boardedAt: boardedAt ?? this.boardedAt,
      fromAddress: fromAddress ?? this.fromAddress,
      toAddress: toAddress ?? this.toAddress,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      hasRated: hasRated ?? this.hasRated,
      myRatingScore: myRatingScore ?? this.myRatingScore,
      myRatingReview: myRatingReview ?? this.myRatingReview,
    );
  }

  @override
  List<Object?> get props => [
        id,
        rideId,
        bookingCode,
        passengerId,
        passengerName,
        passengerPhone,
        passengerEmail,
        passengerAvatar,
        seatsBooked,
        totalAmount,
        paymentStatus,
        refundAmount,
        refundPercentage,
        cancelledBy,
        cancellationReason,
        refundedAt,
        bookingStatus,
        otpVerified,
        boardedAt,
        fromAddress,
        toAddress,
        createdAt,
        updatedAt,
        hasRated,
        myRatingScore,
        myRatingReview,
      ];
}

/// Entity representing full published ride details for the driver
class MyPublishRideDetailsEntity extends Equatable {
  final String id;
  final String rideCode;
  final String publisherId;
  final String publisherName;
  final String publisherPhone;
  final String? publisherAvatar;
  final String originAddress;
  final String originCity;
  final String? originState;
  final String? originLocality;
  final double? originLat;
  final double? originLng;
  final String destinationAddress;
  final String destinationCity;
  final String? destinationState;
  final String? destinationLocality;
  final double? destinationLat;
  final double? destinationLng;
  final DateTime departureTime;
  final int availableSeats;
  final int totalSeats;
  final int totalSeatsOccupied;
  final int totalPassengers;
  final int pricePerSeat;
  final String vehicleModel;
  final String vehicleNumber;
  final String notes;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<MyPublishRidePassengerEntity> bookings;
  final List<CarpoolStopoverEntity> stopovers;
  final double? totalDistance;
  final bool? hasToll;
  final String? tollType;
  final String? tollDuration;

  const MyPublishRideDetailsEntity({
    required this.id,
    required this.rideCode,
    required this.publisherId,
    required this.publisherName,
    required this.publisherPhone,
    this.publisherAvatar,
    required this.originAddress,
    required this.originCity,
    this.originState,
    this.originLocality,
    this.originLat,
    this.originLng,
    required this.destinationAddress,
    required this.destinationCity,
    this.destinationState,
    this.destinationLocality,
    this.destinationLat,
    this.destinationLng,
    required this.departureTime,
    required this.availableSeats,
    required this.totalSeats,
    required this.totalSeatsOccupied,
    required this.totalPassengers,
    required this.pricePerSeat,
    required this.vehicleModel,
    required this.vehicleNumber,
    required this.notes,
    required this.status,
    this.createdAt,
    this.updatedAt,
    this.bookings = const [],
    this.stopovers = const [],
    this.totalDistance,
    this.hasToll,
    this.tollType,
    this.tollDuration,
  });

  /// Total potential earnings if all seats were booked
  int get potentialEarnings => pricePerSeat * totalSeats;

  /// Number of non-cancelled confirmed/accepted bookings
  int get confirmedBookingsCount =>
      bookings.where((b) => b.isConfirmed).length;

  /// Current confirmed earnings from non-cancelled booked seats
  int get currentEarnings {
    int total = 0;
    for (final b in bookings) {
      if (!b.isCancelled) {
        total += b.totalAmount;
      }
    }
    if (total == 0 && totalSeatsOccupied > 0) {
      total = totalSeatsOccupied * pricePerSeat;
    }
    return total;
  }

  MyPublishRideDetailsEntity copyWith({
    String? id,
    String? rideCode,
    String? publisherId,
    String? publisherName,
    String? publisherPhone,
    String? publisherAvatar,
    String? originAddress,
    String? originCity,
    String? originState,
    String? originLocality,
    double? originLat,
    double? originLng,
    String? destinationAddress,
    String? destinationCity,
    String? destinationState,
    String? destinationLocality,
    double? destinationLat,
    double? destinationLng,
    DateTime? departureTime,
    int? availableSeats,
    int? totalSeats,
    int? totalSeatsOccupied,
    int? totalPassengers,
    int? pricePerSeat,
    String? vehicleModel,
    String? vehicleNumber,
    String? notes,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<MyPublishRidePassengerEntity>? bookings,
    List<CarpoolStopoverEntity>? stopovers,
    double? totalDistance,
    bool? hasToll,
    String? tollType,
    String? tollDuration,
  }) {
    return MyPublishRideDetailsEntity(
      id: id ?? this.id,
      rideCode: rideCode ?? this.rideCode,
      publisherId: publisherId ?? this.publisherId,
      publisherName: publisherName ?? this.publisherName,
      publisherPhone: publisherPhone ?? this.publisherPhone,
      publisherAvatar: publisherAvatar ?? this.publisherAvatar,
      originAddress: originAddress ?? this.originAddress,
      originCity: originCity ?? this.originCity,
      originState: originState ?? this.originState,
      originLocality: originLocality ?? this.originLocality,
      originLat: originLat ?? this.originLat,
      originLng: originLng ?? this.originLng,
      destinationAddress: destinationAddress ?? this.destinationAddress,
      destinationCity: destinationCity ?? this.destinationCity,
      destinationState: destinationState ?? this.destinationState,
      destinationLocality: destinationLocality ?? this.destinationLocality,
      destinationLat: destinationLat ?? this.destinationLat,
      destinationLng: destinationLng ?? this.destinationLng,
      departureTime: departureTime ?? this.departureTime,
      availableSeats: availableSeats ?? this.availableSeats,
      totalSeats: totalSeats ?? this.totalSeats,
      totalSeatsOccupied: totalSeatsOccupied ?? this.totalSeatsOccupied,
      totalPassengers: totalPassengers ?? this.totalPassengers,
      pricePerSeat: pricePerSeat ?? this.pricePerSeat,
      vehicleModel: vehicleModel ?? this.vehicleModel,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      bookings: bookings ?? this.bookings,
      stopovers: stopovers ?? this.stopovers,
      totalDistance: totalDistance ?? this.totalDistance,
      hasToll: hasToll ?? this.hasToll,
      tollType: tollType ?? this.tollType,
      tollDuration: tollDuration ?? this.tollDuration,
    );
  }

  @override
  List<Object?> get props => [
        id,
        rideCode,
        publisherId,
        publisherName,
        publisherPhone,
        publisherAvatar,
        originAddress,
        originCity,
        originState,
        originLocality,
        originLat,
        originLng,
        destinationAddress,
        destinationCity,
        destinationState,
        destinationLocality,
        destinationLat,
        destinationLng,
        departureTime,
        availableSeats,
        totalSeats,
        totalSeatsOccupied,
        totalPassengers,
        pricePerSeat,
        vehicleModel,
        vehicleNumber,
        notes,
        status,
        createdAt,
        updatedAt,
        bookings,
        stopovers,
        totalDistance,
        hasToll,
        tollType,
        tollDuration,
      ];
}
