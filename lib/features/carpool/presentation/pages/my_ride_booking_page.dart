import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/carpool_formatters.dart';
import '../../../../core/utils/carpool_status.dart';
import '../../data/repositories/my_ride_booking_repository_impl.dart';
import '../../domain/entities/rider_booking_entity.dart';
import '../../domain/usecases/cancel_my_ride_booking_usecase.dart';
import '../../domain/usecases/get_my_ride_bookings_usecase.dart';
import '../../domain/usecases/rate_ride_usecase.dart';
import '../../data/datasources/carpool_settings_local_data_source.dart';
import '../../domain/entities/carpool_entities.dart';
import '../../domain/entities/carpool_settings_entity.dart';
import '../bloc/carpool_settings_bloc.dart';
import '../bloc/my_ride_booking_bloc.dart';
import '../widgets/carpool_chat_detail_page.dart';
import 'search_booking_rider_page.dart';

class MyRideBookingPage extends StatelessWidget {
  const MyRideBookingPage({super.key});

  static Future<void> show(BuildContext context) {
    return Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const MyRideBookingPage()));
  }

  @override
  Widget build(BuildContext context) {
    final repo = MyRideBookingRepositoryImpl();
    return BlocProvider<MyRideBookingBloc>(
      create: (_) => MyRideBookingBloc(
        getMyBookings: GetMyRideBookingsUseCase(repo),
        cancelBooking: CancelMyRideBookingUseCase(repo),
        rateRide: RateRideUseCase(repo),
      )..add(const MyRideBookingStarted()),
      child: const _MyRideBookingView(),
    );
  }
}

class _MyRideBookingView extends StatefulWidget {
  const _MyRideBookingView();

  @override
  State<_MyRideBookingView> createState() => _MyRideBookingViewState();
}

class _MyRideBookingViewState extends State<_MyRideBookingView> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _snack(BuildContext context, String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError
            ? const Color(0xFFEF4444)
            : const Color(0xFF5D24F7),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _confirmCancel(BuildContext context, RiderBookingEntity booking) async {
    final bloc = context.read<MyRideBookingBloc>();
    final reasonCtrl = TextEditingController();

    // Clean Architecture with BLoC: Retrieve settings from CarpoolSettingsBloc with fallback
    CarpoolSettingsEntity settings = CarpoolSettingsStorage.current;
    try {
      final blocState = context.read<CarpoolSettingsBloc>().state;
      if (blocState.settings.cancellationPolicy.isNotEmpty ||
          blocState.settings.pricePerKm > 0) {
        settings = blocState.settings;
      }
    } catch (_) {}

    // Check cancellationPolicy from API response ("tiered" vs "flexible")
    final String policy = settings.cancellationPolicy.trim().toLowerCase();
    final bool isFlexible = policy == 'flexible';
    final String policyTitle = isFlexible
        ? 'Flexible'
        : (policy.isNotEmpty
              ? '${policy[0].toUpperCase()}${policy.substring(1)}'
              : 'Tiered');

    final int freeHours = settings.passengerCancelFreeHours;
    final int midHours = settings.passengerCancelMidHours;
    final int midRefundPercent = settings.passengerCancelMidRefundPercent;
    final int lastMinuteRefundPercent =
        settings.passengerCancelLastMinuteRefundPercent;

    final double hoursUntilDeparture =
        booking.departure.difference(DateTime.now()).inMinutes / 60.0;

    // Follow refund condition strictly from response based on cancellationPolicy
    final int refundPercent;
    final String alertDescription;

    if (isFlexible) {
      // In "flexible" cancellation policy:
      // Passenger receives 100% full refund before ride departure (or >= midHours)
      if (hoursUntilDeparture >= midHours || hoursUntilDeparture > 0) {
        refundPercent = 100;
        alertDescription =
            'Under the Flexible cancellation policy, you are eligible for a 100% full refund before departure.';
      } else {
        refundPercent = lastMinuteRefundPercent;
        alertDescription =
            'Under the Flexible cancellation policy, last-minute cancellation is subject to a $lastMinuteRefundPercent% refund.';
      }
    } else {
      // In "tiered" cancellation policy:
      // - >= freeHours (e.g. 24h): 100% refund
      // - >= midHours (e.g. 2h): midRefundPercent (e.g. 10%)
      // - < midHours (e.g. < 2h): lastMinuteRefundPercent (e.g. 0%)
      if (hoursUntilDeparture >= freeHours) {
        refundPercent = 100;
        alertDescription =
            'Cancelling more than $freeHours hours before departure qualifies for a 100% full refund (Free Cancellation).';
      } else if (hoursUntilDeparture >= midHours) {
        refundPercent = midRefundPercent;
        alertDescription =
            'Cancelling between $midHours and $freeHours hours before departure qualifies for a $midRefundPercent% refund (${100 - midRefundPercent}% cancellation fee).';
      } else {
        refundPercent = lastMinuteRefundPercent;
        alertDescription =
            'Cancelling less than $midHours hours before departure qualifies for a $lastMinuteRefundPercent% refund (${100 - lastMinuteRefundPercent}% cancellation fee).';
      }
    }

    final int totalFare = booking.totalAmount;
    final int refundAmount = (totalFare * (refundPercent / 100.0)).round();
    final int returnCharge = totalFare - refundAmount;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 440),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF140D43).withOpacity(0.14),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Row with Icon, Title, and Dismiss Button
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: refundPercent == 100
                                ? const Color(0xFFDCFCE7)
                                : const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            refundPercent == 100
                                ? Icons.verified_user_outlined
                                : Icons.warning_amber_rounded,
                            color: refundPercent == 100
                                ? const Color(0xFF15803D)
                                : const Color(0xFFDC2626),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Cancel Ride Booking',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF140D43),
                                  fontSize: 18,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$policyTitle Policy • ${booking.driverName}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF6B658C),
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Color(0xFF8B85A8),
                            size: 20,
                          ),
                          onPressed: () => Navigator.pop(ctx, false),
                          visualDensity: VisualDensity.compact,
                          splashRadius: 18,
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Mini Trip Route Summary Box
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9F8FE),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFEDE8FF)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.route_rounded,
                            size: 15,
                            color: Color(0xFF5D24F7),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${booking.from} → ${booking.to}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF140D43),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEDE8FF),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${booking.seatsBooked} Seat(s)',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF5D24F7),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Policy Guarantee Card (Identical layout to attached design)
                    CarpoolCancellationGuaranteeCard(
                      title: isFlexible
                          ? 'Flexible Cancellation Guarantee'
                          : 'Tiered Cancellation Policy',
                      subtitle: alertDescription,
                      badgeText: '$refundPercent% Refund',
                      refundPercent: refundPercent,
                      icon: Icons.privacy_tip_outlined,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Dynamic Fare & Refund Breakdown Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF9FE),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFEDE8FF)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Original Booking Fare',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF6B658C),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                '₹$totalFare',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF140D43),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Cancellation Fee (${100 - refundPercent}%)',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF6B658C),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                returnCharge > 0
                                    ? '-₹$returnCharge'
                                    : '₹0 (Free)',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: returnCharge > 0
                                      ? const Color(0xFFDC2626)
                                      : const Color(0xFF15803D),
                                ),
                              ),
                            ],
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(
                              height: 1,
                              thickness: 1,
                              color: Color(0xFFEDE8FF),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: refundPercent == 100
                                  ? const Color(0xFFDCFCE7).withOpacity(0.4)
                                  : (refundPercent > 0
                                        ? const Color(
                                            0xFFFEF3C7,
                                          ).withOpacity(0.4)
                                        : const Color(
                                            0xFFFEE2E2,
                                          ).withOpacity(0.4)),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Refundable Amount',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF140D43),
                                      ),
                                    ),
                                    Text(
                                      '$refundPercent% of total fare',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        color: Color(0xFF6B658C),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '₹$refundAmount',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: refundPercent == 100
                                        ? const Color(0xFF15803D)
                                        : (refundPercent > 0
                                              ? const Color(0xFFB45309)
                                              : const Color(0xFFDC2626)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Optional Cancellation Reason Field
                    TextField(
                      controller: reasonCtrl,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.edit_note_rounded,
                          color: Color(0xFF8B85A8),
                          size: 20,
                        ),
                        hintText: 'Reason for cancellation (optional)',
                        hintStyle: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF9E98BD),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF9F8FE),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0xFFEDE8FF),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0xFFEDE8FF),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0xFF5D24F7),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Modern Side-by-Side Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFFDDD6FE)),
                              backgroundColor: const Color(0xFFF9F8FE),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                            ),
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text(
                              'Keep Booking',
                              style: TextStyle(
                                color: Color(0xFF5D24F7),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFDC2626),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              elevation: 0,
                            ),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text(
                              'Yes, Cancel',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (ok == true && mounted) {
      final reason = reasonCtrl.text.trim();
      bloc.add(
        MyRideBookingCancelRequested(
          booking.id,
          reason: reason.isNotEmpty ? reason : 'Travel plans changed',
        ),
      );
    }
  }

  void _showBookingDetailsSheet(
    BuildContext context,
    RiderBookingEntity booking,
  ) {
    CarpoolSettingsEntity settings = CarpoolSettingsStorage.current;
    try {
      final blocState = context.read<CarpoolSettingsBloc>().state;
      if (blocState.settings.cancellationPolicy.isNotEmpty ||
          blocState.settings.driverCancelRefundPercent > 0) {
        settings = blocState.settings;
      }
    } catch (_) {}
    final int driverRefund = settings.driverCancelRefundPercent > 0
        ? settings.driverCancelRefundPercent
        : 100;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDDD6FE),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Booking Details',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF140D43),
                    ),
                  ),
                  _buildStatusChip(booking.status),
                ],
              ),
              const SizedBox(height: 16),

              // Route Box
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9F8FE),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFEDE8FF)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.trip_origin_rounded,
                          size: 15,
                          color: Color(0xFF10B981),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            booking.from,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF140D43),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 7,
                        top: 3,
                        bottom: 3,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 1.5,
                          height: 16,
                          color: const Color(0xFFDDD6FE),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          size: 15,
                          color: Color(0xFF5D24F7),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            booking.to,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF140D43),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if ((booking.distanceKm != null &&
                            booking.distanceKm! > 0) ||
                        (booking.rideDuration != null &&
                            booking.rideDuration!.isNotEmpty) ||
                        (booking.rideStatus?.toLowerCase() ==
                            'in_progress')) ...[
                      const SizedBox(height: 10),
                      const Divider(height: 1, color: Color(0xFFEDE8FF)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if ((booking.distanceKm != null &&
                                  booking.distanceKm! > 0) ||
                              (booking.rideDuration != null &&
                                  booking.rideDuration!.isNotEmpty)) ...[
                            const Icon(
                              Icons.route_rounded,
                              size: 14,
                              color: Color(0xFF6B658C),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              [
                                if (booking.distanceKm != null &&
                                    booking.distanceKm! > 0)
                                  '${booking.distanceKm!.toStringAsFixed(0)} km',
                                if (booking.rideDuration != null &&
                                    booking.rideDuration!.isNotEmpty)
                                  booking.rideDuration!,
                              ].join(' • '),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF6B658C),
                              ),
                            ),
                          ],
                          const Spacer(),
                          if (booking.rideStatus?.toLowerCase() ==
                              'in_progress')
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEDE8FF),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Ride In Progress',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF5D24F7),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Driver Card
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F5FE),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: const Color(
                        0xFF5D24F7,
                      ).withOpacity(0.12),
                      child: Text(
                        booking.driverName.isNotEmpty
                            ? booking.driverName[0].toUpperCase()
                            : 'D',
                        style: const TextStyle(
                          color: Color(0xFF5D24F7),
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                booking.driverName,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF140D43),
                                ),
                              ),
                              if (booking.driverRating > 0) ...[
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.star_rounded,
                                  size: 14,
                                  color: Color(0xFFF59E0B),
                                ),
                                Text(
                                  '${booking.driverRating}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF92400E),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (booking.driverPhone.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              booking.driverPhone,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF6B658C),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                          if (booking.displayVehicleModel.isNotEmpty ||
                              booking.displayVehicleNumber.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                const Icon(
                                  Icons.directions_car_rounded,
                                  size: 13,
                                  color: Color(0xFF5D24F7),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  booking.displayVehicleModel.isNotEmpty
                                      ? booking.displayVehicleModel
                                      : 'Car',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF140D43),
                                  ),
                                ),
                                if (booking
                                    .displayVehicleNumber
                                    .isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEDE8FF),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      booking.displayVehicleNumber,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF5D24F7),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ] else if (booking.vehicle.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              booking.vehicleNumber != null &&
                                      booking.vehicleNumber!.isNotEmpty
                                  ? '${booking.vehicle} • ${booking.vehicleNumber}'
                                  : booking.vehicle,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF6B658C),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (booking.driverPhone.isNotEmpty)
                      IconButton(
                        icon: const Icon(
                          Icons.phone_rounded,
                          color: Color(0xFF5D24F7),
                        ),
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: booking.driverPhone),
                          );
                          _snack(
                            context,
                            'Driver phone copied: ${booking.driverPhone}',
                          );
                        },
                      ),
                    const SizedBox(width: 4),
                    Material(
                      color: const Color(0xFFEDE8FF),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          Navigator.pop(ctx);
                          final chatMessage = CarpoolMessageEntity(
                            id: 'booking_${booking.id}',
                            senderName: booking.driverName.isNotEmpty
                                ? booking.driverName
                                : 'Driver',
                            preview:
                                '${booking.from} → ${booking.to} • ${booking.seatsBooked} seat(s)',
                            timeAgo: 'Now',
                            unreadCount: 0,
                            category: CarpoolMessageCategory.rides,
                            isOnline: true,
                            subtitleStatus: booking.driverPhone.isNotEmpty
                                ? '${booking.driverPhone} • online'
                                : 'online',
                            rideRoute: '${booking.from} → ${booking.to}',
                            participantRole: 'Driver',
                          );
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => CarpoolChatDetailPage(
                                message: chatMessage,
                                bookingId: booking.id,
                              ),
                            ),
                          );
                        },
                        child: const Padding(
                          padding: EdgeInsets.all(9),
                          child: Icon(
                            Icons.chat_bubble_rounded,
                            color: Color(0xFF5D24F7),
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Specs Grid (2 cards per row, preserving field order)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _buildDetailTile(
                        'Booking ID',
                        booking.displayBookingId,
                        Icons.tag_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildDetailTile(
                        'Seats Booked',
                        '${booking.seatsBooked} Seat(s)',
                        Icons.airline_seat_recline_normal_rounded,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _buildDetailTile(
                        'Departure Date & Time',
                        CarpoolFormatters.shortDateTime(booking.departure),
                        Icons.access_time_rounded,
                      ),
                    ),

                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildDetailTile(
                        'Total Fare',
                        CarpoolFormatters.rupee(booking.totalAmount),
                        Icons.payments_rounded,
                        valueColor: const Color(0xFF5D24F7),
                      ),
                    ),
                  ],
                ),
              ),

              if (booking.displayVehicleModel.isNotEmpty ||
                  booking.displayVehicleNumber.isNotEmpty) ...[
                const SizedBox(height: 10),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (booking.displayVehicleModel.isNotEmpty)
                        Expanded(
                          child: _buildDetailTile(
                            'Vehicle Model',
                            booking.displayVehicleModel,
                            Icons.directions_car_rounded,
                          ),
                        ),
                      if (booking.displayVehicleModel.isNotEmpty &&
                          booking.displayVehicleNumber.isNotEmpty)
                        const SizedBox(width: 10),
                      if (booking.displayVehicleNumber.isNotEmpty)
                        Expanded(
                          child: _buildDetailTile(
                            'Vehicle Number',
                            booking.displayVehicleNumber,
                            Icons.pin_rounded,
                            valueColor: const Color(0xFF5D24F7),
                          ),
                        ),
                      if (booking.displayVehicleModel.isEmpty ||
                          booking.displayVehicleNumber.isEmpty) ...[
                        const SizedBox(width: 10),
                        const Expanded(child: SizedBox.shrink()),
                      ],
                    ],
                  ),
                ),
              ],

              if (booking.passengerNotes != null &&
                  booking.passengerNotes!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F3FF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFEDE8FF)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.edit_note_rounded,
                        size: 18,
                        color: Color(0xFF5D24F7),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Passenger Note: "${booking.passengerNotes}"',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontStyle: FontStyle.italic,
                            color: Color(0xFF4C1CDD),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (booking.displayOtp != null &&
                  (booking.status == RiderBookingStatus.accepted ||
                      booking.status == RiderBookingStatus.confirmed)) ...[
                const SizedBox(height: 14),
                Builder(
                  builder: (_) {
                    final isVerified =
                        booking.otpVerified || booking.boardedAt != null;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isVerified
                            ? const Color(0xFFECFDF5)
                            : const Color(0xFFEDE8FF),
                        borderRadius: BorderRadius.circular(12),
                        border: isVerified
                            ? Border.all(color: const Color(0xFFA7F3D0))
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (isVerified) ...[
                                    const Icon(
                                      Icons.verified_rounded,
                                      size: 14,
                                      color: Color(0xFF059669),
                                    ),
                                    const SizedBox(width: 5),
                                  ],
                                  Text(
                                    isVerified
                                        ? 'Pickup OTP Verified'
                                        : 'Start Trip OTP Code',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: isVerified
                                          ? const Color(0xFF059669)
                                          : const Color(0xFF5D24F7),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                isVerified
                                    ? 'Passenger boarded'
                                    : 'Share with driver at boarding',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: isVerified
                                      ? const Color(0xFF047857)
                                      : const Color(0xFF6B658C),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            booking.displayOtp!,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                              color: isVerified
                                  ? const Color(0xFF065F46)
                                  : const Color(0xFF140D43),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],

              if (booking.status == RiderBookingStatus.cancelled &&
                  ((booking.cancellationReason != null &&
                          booking.cancellationReason!.isNotEmpty) ||
                      booking.refundAmount > 0)) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Text(
                    [
                      if (booking.cancellationReason != null &&
                          booking.cancellationReason!.isNotEmpty)
                        'Reason: ${booking.cancellationReason}',
                      if (booking.refundAmount > 0)
                        'Refund: ${CarpoolFormatters.rupee(booking.refundAmount)} (${booking.refundPercentage}%)',
                    ].join(' • '),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFB91C1C),
                    ),
                  ),
                ),
              ],

              // Driver-Fault Cancellation Guarantee Card (Identical to design in attached image)
              const SizedBox(height: 14),

              CarpoolCancellationGuaranteeCard(
                title: 'Driver-Fault Cancellation Guarantee',
                subtitle:
                    'When a driver cancels, passenger gets $driverRefund% full refund automatically.',
                badgeText: '$driverRefund% Refund',
                refundPercent: driverRefund,
                icon: Icons.privacy_tip_outlined,
              ),

              const SizedBox(height: 20),
              if (booking.isActive) ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFFCA5A5)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _confirmCancel(context, booking);
                        },
                        child: const Text(
                          'Cancel Booking',
                          style: TextStyle(
                            color: Color(0xFFDC2626),
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5D24F7),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                        ),
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text(
                          'Done',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5D24F7),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                    ),
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text(
                      'Done',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailTile(
    String label,
    String value,
    IconData icon, {
    Color? valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF9F8FE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEDE8FF)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF6B658C)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF8B85A8),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: valueColor ?? const Color(0xFF140D43),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(RiderBookingStatus status) {
    Color bg;
    Color fg;
    String label;
    IconData icon;

    switch (status) {
      case RiderBookingStatus.pending:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFD97706);
        label = 'Pending';
        icon = Icons.hourglass_top_rounded;
        break;
      case RiderBookingStatus.accepted:
        bg = const Color(0xFFEFF6FF);
        fg = const Color(0xFF1D4ED8);
        label = 'Accepted';
        icon = Icons.verified_outlined;
        break;
      case RiderBookingStatus.confirmed:
        bg = const Color(0xFFECFDF5);
        fg = const Color(0xFF059669);
        label = 'Confirmed';
        icon = Icons.check_circle_rounded;
        break;
      case RiderBookingStatus.completed:
        bg = const Color(0xFFEFF6FF);
        fg = const Color(0xFF2563EB);
        label = 'Completed';
        icon = Icons.task_alt_rounded;
        break;
      case RiderBookingStatus.cancelled:
        bg = const Color(0xFFFEF2F2);
        fg = const Color(0xFFDC2626);
        label = 'Cancelled';
        icon = Icons.cancel_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFEDE8FF),
              Color(0xFFF7F5FE),
              Color(0xFFFAFAFF),
              Colors.white,
            ],
            stops: [0.0, 0.25, 0.65, 1.0],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: BlocConsumer<MyRideBookingBloc, MyRideBookingState>(
            listenWhen: (p, c) =>
                c.message != null &&
                (p.message != c.message ||
                    p.cancellingBookingId != c.cancellingBookingId ||
                    p.ratingBookingId != c.ratingBookingId),
            listener: (context, s) {
              if (s.message != null && s.message!.isNotEmpty) {
                _snack(context, s.message!, isError: s.isError);
              }
            },
            builder: (context, s) {
              return Column(
                children: [
                  // Top Navigation Bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: Color(0xFF140D43),
                            size: 20,
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'My Ride Booking',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF140D43),
                                  letterSpacing: -0.3,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Track and manage your reserved carpool rides',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF6B658C),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.refresh_rounded,
                            color: Color(0xFF5D24F7),
                          ),
                          onPressed: () => context
                              .read<MyRideBookingBloc>()
                              .add(const MyRideBookingRefreshed()),
                        ),
                      ],
                    ),
                  ),

                  // Metrics Summary Carousel
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildMetricCard(
                            title: 'Active',
                            count: '${s.activeCount}',
                            icon: Icons.directions_car_rounded,
                            color: const Color(0xFF10B981),
                            bgGradient: const [
                              Color(0xFFE8FDF3),
                              Color(0xFFF3FEF8),
                            ],
                            onTap: () => context.read<MyRideBookingBloc>().add(
                              const MyRideBookingTabChanged(1),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildMetricCard(
                            title: 'Completed',
                            count: '${s.completedCount}',
                            icon: Icons.verified_rounded,
                            color: const Color(0xFF5D24F7),
                            bgGradient: const [
                              Color(0xFFEDE8FF),
                              Color(0xFFF7F5FE),
                            ],
                            onTap: () => context.read<MyRideBookingBloc>().add(
                              const MyRideBookingTabChanged(2),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildMetricCard(
                            title: 'Cancelled',
                            count: '${s.cancelledCount}',
                            icon: Icons.cancel_rounded,
                            color: const Color(0xFFEF4444),
                            bgGradient: const [
                              Color(0xFFFEF2F2),
                              Color(0xFFFFF5F5),
                            ],
                            onTap: () => context.read<MyRideBookingBloc>().add(
                              const MyRideBookingTabChanged(3),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildMetricCard(
                            title: 'Total Spent',
                            count: CarpoolFormatters.rupee(s.totalFareSpent),
                            icon: Icons.payments_rounded,
                            color: const Color(0xFF0284C7),
                            bgGradient: const [
                              Color(0xFFE0F2FE),
                              Color(0xFFF0F9FF),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Search input
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFEDE8FF)),
                      ),
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (val) => context
                            .read<MyRideBookingBloc>()
                            .add(MyRideBookingSearchQueryChanged(val)),
                        style: const TextStyle(fontSize: 13.5),
                        decoration: InputDecoration(
                          hintText: 'Search by city, dropoff, or driver...',
                          hintStyle: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF9E98BD),
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: Color(0xFF5D24F7),
                            size: 19,
                          ),
                          suffixIcon: _searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.clear_rounded,
                                    size: 16,
                                  ),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    context.read<MyRideBookingBloc>().add(
                                      const MyRideBookingSearchQueryChanged(''),
                                    );
                                  },
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Segmented Filter Pills (All, Active, Completed, Cancelled)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterPill(
                            label: 'All (${s.totalCount})',
                            isSelected: s.tabIndex == 0,
                            onTap: () => context.read<MyRideBookingBloc>().add(
                              const MyRideBookingTabChanged(0),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildFilterPill(
                            label: 'Active (${s.activeCount})',
                            isSelected: s.tabIndex == 1,
                            onTap: () => context.read<MyRideBookingBloc>().add(
                              const MyRideBookingTabChanged(1),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildFilterPill(
                            label: 'Completed (${s.completedCount})',
                            isSelected: s.tabIndex == 2,
                            onTap: () => context.read<MyRideBookingBloc>().add(
                              const MyRideBookingTabChanged(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildFilterPill(
                            label: 'Cancelled (${s.cancelledCount})',
                            isSelected: s.tabIndex == 3,
                            onTap: () => context.read<MyRideBookingBloc>().add(
                              const MyRideBookingTabChanged(3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Main List
                  Expanded(
                    child:
                        s.status == CarpoolStatus.loading && s.bookings.isEmpty
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFF5D24F7),
                            ),
                          )
                        : RefreshIndicator(
                            color: const Color(0xFF5D24F7),
                            onRefresh: () async {
                              context.read<MyRideBookingBloc>().add(
                                const MyRideBookingRefreshed(),
                              );
                            },
                            child: s.filteredBookings.isEmpty
                                ? _buildEmptyState(context, s.tabIndex)
                                : ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                      20,
                                      6,
                                      20,
                                      32,
                                    ),
                                    itemCount: s.filteredBookings.length,
                                    itemBuilder: (context, idx) {
                                      final item = s.filteredBookings[idx];
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 14,
                                        ),
                                        child: _MyRideBookingItemCard(
                                          booking: item,
                                          isCancelling:
                                              s.cancellingBookingId == item.id,
                                          isRating:
                                              s.ratingBookingId == item.id,
                                          isAnyRating:
                                              s.ratingBookingId != null,
                                          isRated:
                                              item.hasRated ||
                                              s.ratedBookingIds.contains(
                                                item.id,
                                              ),
                                          onRate: (score, review) {
                                            context
                                                .read<MyRideBookingBloc>()
                                                .add(
                                                  MyRideBookingRateRequested(
                                                    rideId: item.rideId,
                                                    bookingId: item.id,
                                                    score: score,
                                                    review: review,
                                                  ),
                                                );
                                          },
                                          onCancel: () =>
                                              _confirmCancel(context, item),
                                          onTap: () => _showBookingDetailsSheet(
                                            context,
                                            item,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String count,
    required IconData icon,
    required Color color,
    required List<Color> bgGradient,
    VoidCallback? onTap,
  }) {
    final card = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: bgGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF6B658C),
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Icon(icon, size: 13, color: color),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              count,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: card,
      );
    }
    return card;
  }

  Widget _buildFilterPill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF5D24F7) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF5D24F7)
                : const Color(0xFFEDE8FF),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF5D24F7).withOpacity(0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF6B658C),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, int tabIndex) {
    String message = 'You have no bookings under this filter.';
    if (tabIndex == 1) message = 'No active or upcoming bookings found.';
    if (tabIndex == 2) message = 'No completed trip history yet.';
    if (tabIndex == 3) message = 'No cancelled bookings.';

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      children: [
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFEDE8FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.directions_car_filled_rounded,
              color: Color(0xFF5D24F7),
              size: 36,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Center(
          child: Text(
            'No Ride Bookings',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF140D43),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Center(
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF6B658C),
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5D24F7),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              elevation: 0,
            ),
            icon: const Icon(
              Icons.search_rounded,
              color: Colors.white,
              size: 18,
            ),
            label: const Text(
              'Search & Book Rides',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            onPressed: () => SearchBookingRiderPage.show(context),
          ),
        ),
      ],
    );
  }
}

class _MyRideBookingItemCard extends StatelessWidget {
  final RiderBookingEntity booking;
  final bool isCancelling;
  final bool isRating;
  final bool isAnyRating;
  final bool isRated;
  final void Function(int score, String review) onRate;
  final VoidCallback onCancel;
  final VoidCallback onTap;

  const _MyRideBookingItemCard({
    required this.booking,
    required this.isCancelling,
    required this.isRating,
    required this.isAnyRating,
    required this.isRated,
    required this.onRate,
    required this.onCancel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isConfirmed = booking.isActive;
    final displayModel = booking.displayVehicleModel;
    final displayNumber = booking.displayVehicleNumber;
    final hasVehicle = displayModel.isNotEmpty || displayNumber.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEDE8FF), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4C1CDD).withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Driver & Status
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: const Color(0xFFEDE8FF),
                      child: Text(
                        booking.driverName.isNotEmpty
                            ? booking.driverName[0].toUpperCase()
                            : 'D',
                        style: const TextStyle(
                          color: Color(0xFF5D24F7),
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  booking.driverName.isNotEmpty
                                      ? booking.driverName
                                      : 'Driver',
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF140D43),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (booking.driverRating > 0) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.star_rounded,
                                  size: 14,
                                  color: Color(0xFFFFB800),
                                ),
                                Text(
                                  '${booking.driverRating}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF140D43),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 1),
                          if (booking.driverPhone.isNotEmpty)
                            Text(
                              booking.driverPhone,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF6B658C),
                              ),
                            )
                          else if (displayModel.isNotEmpty)
                            Text(
                              displayNumber.isNotEmpty
                                  ? '$displayModel • $displayNumber'
                                  : displayModel,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF6B658C),
                              ),
                            )
                          else
                            const Text(
                              'Verified Pathway Ride',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF8B85A8),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _buildStatusChip(booking.status),
                        const SizedBox(height: 4),
                        Text(
                          CarpoolFormatters.rupee(booking.totalAmount),
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF5D24F7),
                          ),
                        ),
                        Text(
                          '${booking.seatsBooked} seat(s)',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF8B85A8),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // Vehicle Information Strip (Vehicle Model & Vehicle Registration Number)
                if (hasVehicle) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF6F3FF), Color(0xFFFAF9FE)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFEDE8FF)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF5D24F7).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.directions_car_rounded,
                            size: 14,
                            color: Color(0xFF5D24F7),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (displayModel.isNotEmpty) ...[
                          Text(
                            displayModel,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF140D43),
                            ),
                          ),
                        ],
                        if (displayNumber.isNotEmpty) ...[
                          if (displayModel.isNotEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: Text(
                                '•',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF8B85A8),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: const Color(0xFFDDD6FE),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF5D24F7,
                                  ).withOpacity(0.04),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.tag_rounded,
                                  size: 11,
                                  color: Color(0xFF5D24F7),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  displayNumber,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                    color: Color(0xFF5D24F7),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE8FF),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Vehicle',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF5D24F7),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 10),

                // Route summary box
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9F8FE),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFEDE8FF)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.trip_origin_rounded,
                        size: 13,
                        color: Color(0xFF10B981),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${booking.from} → ${booking.to}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF140D43),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Date & Time + Action Buttons
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7F5FE),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            size: 13,
                            color: Color(0xFF5D24F7),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            CarpoolFormatters.shortDateTime(booking.departure),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF140D43),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (!booking.otpVerified &&
                        booking.otpCode != null &&
                        booking.otpCode!.isNotEmpty &&
                        isConfirmed)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDE8FF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'OTP: ${booking.otpCode}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF5D24F7),
                          ),
                        ),
                      ),
                    const Spacer(),
                    if (booking.driverPhone.isNotEmpty) ...[
                      InkWell(
                        onTap: () {
                          Clipboard.setData(
                            ClipboardData(text: booking.driverPhone),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Driver phone copied: ${booking.driverPhone}',
                              ),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE8FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.phone_rounded,
                                size: 12,
                                color: Color(0xFF5D24F7),
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Call',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF5D24F7),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (isConfirmed && !booking.otpVerified)
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFFCA5A5)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                        onPressed: isCancelling ? null : onCancel,
                        child: isCancelling
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFFDC2626),
                                ),
                              )
                            : const Text(
                                'Cancel',
                                style: TextStyle(
                                  color: Color(0xFFDC2626),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                      )
                    else if (!isConfirmed)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: booking.status == RiderBookingStatus.completed
                              ? const Color(0xFFEFF6FF)
                              : const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              booking.status == RiderBookingStatus.completed
                                  ? Icons.task_alt_rounded
                                  : Icons.cancel_rounded,
                              size: 11,
                              color:
                                  booking.status == RiderBookingStatus.completed
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFFDC2626),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              booking.status == RiderBookingStatus.completed
                                  ? 'Completed'
                                  : 'Cancelled',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color:
                                    booking.status ==
                                        RiderBookingStatus.completed
                                    ? const Color(0xFF2563EB)
                                    : const Color(0xFFDC2626),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                if (booking.status == RiderBookingStatus.completed ||
                    booking.rideStatus?.toLowerCase() == 'completed') ...[
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: Color(0xFFEDE8FF)),
                  const SizedBox(height: 12),
                  _InlineCompletedReviewSection(
                    key: ValueKey('completed_review_${booking.id}'),
                    booking: booking,
                    isSubmitting: isRating,
                    isAnySubmitting: isAnyRating,
                    isRated: isRated,
                    onSubmit: onRate,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(RiderBookingStatus status) {
    Color bg;
    Color fg;
    String label;
    IconData icon;

    switch (status) {
      case RiderBookingStatus.pending:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFD97706);
        label = 'Pending';
        icon = Icons.hourglass_top_rounded;
        break;
      case RiderBookingStatus.accepted:
        bg = const Color(0xFFEFF6FF);
        fg = const Color(0xFF1D4ED8);
        label = 'Accepted';
        icon = Icons.verified_outlined;
        break;
      case RiderBookingStatus.confirmed:
        bg = const Color(0xFFECFDF5);
        fg = const Color(0xFF059669);
        label = 'Confirmed';
        icon = Icons.check_circle_rounded;
        break;
      case RiderBookingStatus.completed:
        bg = const Color(0xFFEFF6FF);
        fg = const Color(0xFF2563EB);
        label = 'Completed';
        icon = Icons.task_alt_rounded;
        break;
      case RiderBookingStatus.cancelled:
        bg = const Color(0xFFFEF2F2);
        fg = const Color(0xFFDC2626);
        label = 'Cancelled';
        icon = Icons.cancel_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: fg),
          const SizedBox(width: 3.5),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Dynamic Cancellation Guarantee Card matching attached visual design
class CarpoolCancellationGuaranteeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String badgeText;
  final IconData icon;
  final EdgeInsetsGeometry? padding;
  final int? refundPercent;

  const CarpoolCancellationGuaranteeCard({
    super.key,
    this.title = 'Driver-Fault Cancellation Guarantee',
    this.subtitle =
        'When a driver cancels, passenger gets 100% full refund automatically.',
    this.badgeText = '100% Refund',
    this.icon = Icons.privacy_tip_outlined,
    this.padding,
    this.refundPercent,
  });

  @override
  Widget build(BuildContext context) {
    final int percent =
        refundPercent ??
        int.tryParse(badgeText.replaceAll(RegExp(r'[^0-9]'), '')) ??
        100;

    final bool isFull = percent >= 100;
    final bool isZero = percent == 0;

    final Color badgeBg = isZero
        ? const Color(0xFFFEF2F2)
        : (isFull ? Colors.white : const Color(0xFFFFFBEB));
    final Color badgeBorder = isZero
        ? const Color(0xFFFECACA)
        : (isFull ? const Color(0xFFDDD6FE) : const Color(0xFFFDE68A));
    final Color badgeFg = isZero
        ? const Color(0xFFDC2626)
        : (isFull ? const Color(0xFF6D28D9) : const Color(0xFFD97706));

    return Container(
      width: double.infinity,
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F0FE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECE7FE), width: 1.0),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Left: Shield Icon directly matching attached image
          Icon(icon, color: const Color(0xFF7C3AED), size: 24),
          const SizedBox(width: 12),

          // Center: Title & Subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.2,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF64748B),
                      height: 1.25,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Right: Pill Badge with clean white background and rounded border
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7.5),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: badgeBorder, width: 1.2),
            ),
            child: Text(
              badgeText,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: badgeFg,
                letterSpacing: -0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Inline review widget shown inside [_MyRideBookingItemCard] when the ride/booking
/// status is `completed`, matching the attached review card UI design.
class _InlineCompletedReviewSection extends StatefulWidget {
  final RiderBookingEntity booking;
  final bool isSubmitting;
  final bool isAnySubmitting;
  final bool isRated;
  final void Function(int score, String review) onSubmit;

  const _InlineCompletedReviewSection({
    super.key,
    required this.booking,
    required this.isSubmitting,
    required this.isAnySubmitting,
    required this.isRated,
    required this.onSubmit,
  });

  @override
  State<_InlineCompletedReviewSection> createState() =>
      _InlineCompletedReviewSectionState();
}

class _InlineCompletedReviewSectionState
    extends State<_InlineCompletedReviewSection> {
  static const List<String> _likeTags = [
    'Safe driving',
    'Friendly',
    'On time',
    'Clean car',
  ];

  final TextEditingController _controller = TextEditingController();
  final Set<String> _selectedTags = <String>{};
  int _rating = 5;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    FocusScope.of(context).unfocus();
    widget.onSubmit(_rating, _controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isRated ||
        (widget.booking.hasRated && widget.booking.myRating != null)) {
      final int displayScore = (widget.booking.myRating?.score ?? 0) > 0
          ? widget.booking.myRating!.score
          : _rating;
      final String displayReview =
          (widget.booking.myRating?.review != null &&
              widget.booking.myRating!.review!.trim().isNotEmpty)
          ? widget.booking.myRating!.review!.trim()
          : _controller.text.trim();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Container(
          //   width: double.infinity,
          //   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          //   decoration: BoxDecoration(
          //     color: const Color(0xFFECFDF5),
          //     borderRadius: BorderRadius.circular(12),
          //     border: Border.all(color: const Color(0xFFA7F3D0)),
          //   ),
          //   child: Row(
          //     children: [
          //       const Icon(
          //         Icons.check_circle_rounded,
          //         size: 18,
          //         color: Color(0xFF059669),
          //       ),
          //       const SizedBox(width: 8),
          //       Expanded(
          //         child: Text(
          //           displayReview.isNotEmpty
          //               ? 'Reviewed ($displayScore/5) • "$displayReview"'
          //               : 'Review submitted • Rating: $displayScore/5',
          //           style: const TextStyle(
          //             fontSize: 12.5,
          //             fontWeight: FontWeight.w700,
          //             color: Color(0xFF065F46),
          //           ),
          //           maxLines: 2,
          //           overflow: TextOverflow.ellipsis,
          //         ),
          //       ),
          //     ],
          //   ),
          // ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9F8FE),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFEDE8FF)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Your Rating',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1F1644),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Text(
                        '$displayScore/5',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFD97706),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: List.generate(5, (index) {
                    final filled = index < displayScore;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Icon(
                        filled
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 26,
                        color: filled
                            ? const Color(0xFFFBBF24)
                            : const Color(0xFFC4B5FD),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9F8FE),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEDE8FF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Header + Rating Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Rate your ride',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF140D43),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 13,
                      color: Color(0xFFF59E0B),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '$_rating/5',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // 2. Interactive 5-Star Rating Row
          Row(
            children: List.generate(5, (index) {
              final filled = index < _rating;
              return GestureDetector(
                onTap: () => setState(() => _rating = index + 1),
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Icon(
                    filled ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 28,
                    color: filled
                        ? const Color(0xFFFBBF24)
                        : const Color(0xFFC4B5FD),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 10),

          // 3. What did you like? (Multi-select per card)
          const Text(
            'What did you like?',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF140D43),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _likeTags.map((tag) {
              final isSelected = _selectedTags.contains(tag);
              return GestureDetector(
                onTap: widget.isAnySubmitting
                    ? null
                    : () {
                        setState(() {
                          if (isSelected) {
                            _selectedTags.remove(tag);
                          } else {
                            _selectedTags.add(tag);
                          }
                        });
                      },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFEDE8FF) : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF5D24F7)
                          : const Color(0xFFDDD6FE),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isSelected) ...[
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 14,
                          color: Color(0xFF5D24F7),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        tag,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? const Color(0xFF4C1CDD)
                              : const Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),

          // 3. Single-Line Review Input + Submit Button
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: TextField(
                    controller: _controller,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF140D43),
                    ),
                    decoration: InputDecoration(
                      hintText: 'Write your review here...',
                      hintStyle: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF8B85A8),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: Color(0xFFDDD6FE),
                          width: 1.1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: Color(0xFF5D24F7),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 42,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF5D24F7), Color(0xFF7C3AED)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF5D24F7).withOpacity(0.24),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: widget.isAnySubmitting ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    disabledBackgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: widget.isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Submit',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
