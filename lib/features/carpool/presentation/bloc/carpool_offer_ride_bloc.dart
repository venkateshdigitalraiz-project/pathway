// ignore_for_file: dead_null_aware_expression, dead_code, unnecessary_null_comparison

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/carpool_distance_calculator.dart';
import '../../../../core/utils/carpool_formatters.dart';
import '../../../../core/utils/carpool_status.dart';
import '../../data/datasources/carpool_mock_data_source.dart';
import '../../data/datasources/carpool_routes_remote_data_source.dart';
import '../../data/repositories/carpool_repository_impl.dart';
import '../../data/repositories/carpool_routes_repository_impl.dart';
import '../../domain/entities/carpool_entities.dart';
import '../../domain/entities/carpool_place_entity.dart';
import '../../domain/entities/carpool_pricing_entity.dart';
import '../../domain/entities/carpool_route_option_entity.dart';
import '../../domain/entities/carpool_stopover_entity.dart';
import '../../domain/entities/carpool_temporary_ride_data.dart';
import '../../domain/usecases/carpool_calculate_pricing_usecase.dart';
import '../../domain/usecases/carpool_usecases.dart';
import '../../domain/usecases/get_carpool_route_options_usecase.dart';
import '../../data/datasources/carpool_settings_local_data_source.dart';

enum CarpoolTollFilter { all, toll, noToll }

abstract class CarpoolOfferRideEvent extends Equatable {
  const CarpoolOfferRideEvent();
  @override
  List<Object?> get props => [];
}

class CarpoolOfferFromChanged extends CarpoolOfferRideEvent {
  const CarpoolOfferFromChanged(this.value, {this.lat, this.lng});
  final String value;
  final double? lat;
  final double? lng;

  @override
  List<Object?> get props => [value, lat, lng];
}

class CarpoolOfferToChanged extends CarpoolOfferRideEvent {
  const CarpoolOfferToChanged(this.value, {this.lat, this.lng});
  final String value;
  final double? lat;
  final double? lng;

  @override
  List<Object?> get props => [value, lat, lng];
}

class CarpoolOfferSwapPressed extends CarpoolOfferRideEvent {
  const CarpoolOfferSwapPressed();
}

class CarpoolOfferClearRoute extends CarpoolOfferRideEvent {
  const CarpoolOfferClearRoute();
}

class CarpoolOfferCalculatePricing extends CarpoolOfferRideEvent {
  final double? originLat;
  final double? originLng;
  final double? destinationLat;
  final double? destinationLng;
  final double? selectedDistanceKm;
  final String? selectedDurationText;

  const CarpoolOfferCalculatePricing({
    this.originLat,
    this.originLng,
    this.destinationLat,
    this.destinationLng,
    this.selectedDistanceKm,
    this.selectedDurationText,
  });

  @override
  List<Object?> get props => [
    originLat,
    originLng,
    destinationLat,
    destinationLng,
    selectedDistanceKm,
    selectedDurationText,
  ];
}

class CarpoolOfferDateChanged extends CarpoolOfferRideEvent {
  const CarpoolOfferDateChanged(this.date);
  final DateTime date;
  @override
  List<Object?> get props => [date];
}

class CarpoolOfferTimeChanged extends CarpoolOfferRideEvent {
  const CarpoolOfferTimeChanged(this.hour, this.minute);
  final int hour;
  final int minute;
  @override
  List<Object?> get props => [hour, minute];
}

class CarpoolOfferSeatsChanged extends CarpoolOfferRideEvent {
  const CarpoolOfferSeatsChanged(this.delta);
  final int delta;
  @override
  List<Object?> get props => [delta];
}

class CarpoolOfferPriceChanged extends CarpoolOfferRideEvent {
  const CarpoolOfferPriceChanged(this.delta, {this.currentBasePrice});
  final int delta;
  final int? currentBasePrice;

  @override
  List<Object?> get props => [delta, currentBasePrice];
}

class CarpoolOfferPricePerSeatSet extends CarpoolOfferRideEvent {
  const CarpoolOfferPricePerSeatSet(this.price);
  final int price;

  @override
  List<Object?> get props => [price];
}

class CarpoolOfferRideTypeChanged extends CarpoolOfferRideEvent {
  const CarpoolOfferRideTypeChanged(this.type);
  final CarpoolRideType type;
  @override
  List<Object?> get props => [type];
}

class CarpoolOfferPublishPressed extends CarpoolOfferRideEvent {
  final List<CarpoolStopoverEntity>? stopovers;
  final double? totalDistance;
  final String? durationText;
  final bool? hasToll;
  final String? tollType;
  final Map<String, dynamic>? tollRoute;

  const CarpoolOfferPublishPressed({
    this.stopovers,
    this.totalDistance,
    this.durationText,
    this.hasToll,
    this.tollType,
    this.tollRoute,
  });

  @override
  List<Object?> get props => [
    stopovers,
    totalDistance,
    durationText,
    hasToll,
    tollType,
    tollRoute,
  ];
}

class CarpoolOfferVehicleChanged extends CarpoolOfferRideEvent {
  final String model;
  final String number;

  const CarpoolOfferVehicleChanged({required this.model, required this.number});

  @override
  List<Object?> get props => [model, number];
}

class CarpoolOfferStopoverToggled extends CarpoolOfferRideEvent {
  const CarpoolOfferStopoverToggled(this.stopover, {this.stopoverObject});
  final String stopover;
  final CarpoolStopoverEntity? stopoverObject;

  @override
  List<Object?> get props => [stopover, stopoverObject];
}

class CarpoolOfferStopoverAdded extends CarpoolOfferRideEvent {
  const CarpoolOfferStopoverAdded(this.stopover, {this.stopoverObject});
  final String stopover;
  final CarpoolStopoverEntity? stopoverObject;

  @override
  List<Object?> get props => [stopover, stopoverObject];
}

class CarpoolOfferStopoverObjectsUpdated extends CarpoolOfferRideEvent {
  const CarpoolOfferStopoverObjectsUpdated(this.stopovers);
  final List<CarpoolStopoverEntity> stopovers;

  @override
  List<Object?> get props => [stopovers];
}

class CarpoolOfferStopoverRemoved extends CarpoolOfferRideEvent {
  const CarpoolOfferStopoverRemoved(this.stopover);
  final String stopover;

  @override
  List<Object?> get props => [stopover];
}

class CarpoolOfferStopoversReordered extends CarpoolOfferRideEvent {
  const CarpoolOfferStopoversReordered(this.oldIndex, this.newIndex);
  final int oldIndex;
  final int newIndex;

  @override
  List<Object?> get props => [oldIndex, newIndex];
}

class CarpoolOfferRouteSuggestionsLoaded extends CarpoolOfferRideEvent {
  const CarpoolOfferRouteSuggestionsLoaded(this.suggestedStopovers);
  final List<String> suggestedStopovers;

  @override
  List<Object?> get props => [suggestedStopovers];
}

class CarpoolOfferResetStatus extends CarpoolOfferRideEvent {
  const CarpoolOfferResetStatus();
}

class CarpoolOfferRoutesInitialized extends CarpoolOfferRideEvent {
  final List<CarpoolRouteOptionEntity> routes;
  final CarpoolRouteOptionEntity? selectedRoute;

  const CarpoolOfferRoutesInitialized({
    required this.routes,
    this.selectedRoute,
  });

  @override
  List<Object?> get props => [routes, selectedRoute];
}

class CarpoolOfferFetchRoutes extends CarpoolOfferRideEvent {
  final bool forceRefresh;
  const CarpoolOfferFetchRoutes({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class CarpoolOfferTollFilterChanged extends CarpoolOfferRideEvent {
  final CarpoolTollFilter filter;
  const CarpoolOfferTollFilterChanged(this.filter);

  @override
  List<Object?> get props => [filter];
}

class CarpoolOfferRouteSelected extends CarpoolOfferRideEvent {
  final CarpoolRouteOptionEntity route;
  const CarpoolOfferRouteSelected(this.route);

  @override
  List<Object?> get props => [route];
}

class CarpoolOfferNegotiationToggled extends CarpoolOfferRideEvent {
  final bool value;
  const CarpoolOfferNegotiationToggled(this.value);
  @override
  List<Object?> get props => [value];
}

class CarpoolOfferMaxTwoInRearToggled extends CarpoolOfferRideEvent {
  final bool value;
  const CarpoolOfferMaxTwoInRearToggled(this.value);
  @override
  List<Object?> get props => [value];
}

class CarpoolOfferLadiesOnlyToggled extends CarpoolOfferRideEvent {
  final bool value;
  const CarpoolOfferLadiesOnlyToggled(this.value);
  @override
  List<Object?> get props => [value];
}

class CarpoolOfferInstantBookingToggled extends CarpoolOfferRideEvent {
  final bool value;
  const CarpoolOfferInstantBookingToggled(this.value);
  @override
  List<Object?> get props => [value];
}

class CarpoolOfferRideState extends Equatable {
  const CarpoolOfferRideState({
    required this.from,
    required this.to,
    required this.departure,
    this.fromLat = 0.0,
    this.fromLng = 0.0,
    this.toLat = 0.0,
    this.toLng = 0.0,
    this.seats = 3,
    this.pricePerSeat,
    this.rideType = CarpoolRideType.normal,
    this.status = CarpoolStatus.initial,
    this.publishedRide,
    this.error,
    this.stopovers = const [],
    this.selectedStopovers = const {},
    this.stopoverObjects = const [],
    this.pricingCalculation,
    this.isPricingLoading = false,
    this.vehicleModel = '',
    this.vehicleNumber = '',
    this.availableRoutes = const [],
    this.selectedRouteOption,
    this.tollFilter = CarpoolTollFilter.all,
    this.routeCities = const [],
    this.isRoutesLoading = false,
    this.routesError,
    this.enableNegotiation = false,
    this.maxTwoInRear = false,
    this.ladiesOnlyFilter = false,
    this.instantBookingDefault = false,
  });

  factory CarpoolOfferRideState.initial() {
    final n = DateTime.now();
    return CarpoolOfferRideState(
      from: '',
      fromLat: 0.0,
      fromLng: 0.0,
      to: '',
      toLat: 0.0,
      toLng: 0.0,
      departure: DateTime(n.year, n.month, n.day, 9),
      stopovers: const [],
      selectedStopovers: const {},
      stopoverObjects: const [],
      pricePerSeat: null,
      vehicleModel: '',
      vehicleNumber: '',
      availableRoutes: const [],
      selectedRouteOption: null,
      tollFilter: CarpoolTollFilter.all,
      routeCities: const [],
      isRoutesLoading: false,
      routesError: null,
      enableNegotiation: CarpoolSettingsStorage.current.enableNegotiation,
      maxTwoInRear: CarpoolSettingsStorage.current.maxTwoInRear,
      ladiesOnlyFilter: CarpoolSettingsStorage.current.ladiesOnlyFilter,
      instantBookingDefault:
          CarpoolSettingsStorage.current.instantBookingDefault,
    );
  }

  final String from;
  final String to;
  final double fromLat;
  final double fromLng;
  final double toLat;
  final double toLng;
  final DateTime departure;
  final int seats;
  final int? pricePerSeat;
  final CarpoolRideType rideType;
  final CarpoolStatus status;
  final CarpoolRideEntity? publishedRide;
  final String? error;
  final List<String> stopovers;
  final Set<String> selectedStopovers;
  final List<CarpoolStopoverEntity> stopoverObjects;
  final CarpoolPricingEntity? pricingCalculation;
  final bool isPricingLoading;
  final String vehicleModel;
  final String vehicleNumber;
  final List<CarpoolRouteOptionEntity> availableRoutes;
  final CarpoolRouteOptionEntity? selectedRouteOption;
  final CarpoolTollFilter tollFilter;
  final List<CarpoolStopoverCityEntity> routeCities;
  final bool isRoutesLoading;
  final String? routesError;
  final bool enableNegotiation;
  final bool maxTwoInRear;
  final bool ladiesOnlyFilter;
  final bool instantBookingDefault;

  bool get isValid =>
      from.trim().isNotEmpty &&
      to.trim().isNotEmpty &&
      from.trim().toLowerCase() != to.trim().toLowerCase() &&
      seats > 0;

  CarpoolOfferRideState copyWith({
    String? from,
    String? to,
    double? fromLat,
    double? fromLng,
    double? toLat,
    double? toLng,
    DateTime? departure,
    int? seats,
    int? pricePerSeat,
    bool clearPrice = false,
    CarpoolRideType? rideType,
    CarpoolStatus? status,
    CarpoolRideEntity? publishedRide,
    String? error,
    List<String>? stopovers,
    Set<String>? selectedStopovers,
    List<CarpoolStopoverEntity>? stopoverObjects,
    CarpoolPricingEntity? pricingCalculation,
    bool clearPricing = false,
    bool? isPricingLoading,
    String? vehicleModel,
    String? vehicleNumber,
    List<CarpoolRouteOptionEntity>? availableRoutes,
    CarpoolRouteOptionEntity? selectedRouteOption,
    bool clearSelectedRoute = false,
    CarpoolTollFilter? tollFilter,
    List<CarpoolStopoverCityEntity>? routeCities,
    bool? isRoutesLoading,
    String? routesError,
    bool clearRoutesError = false,
    bool? enableNegotiation,
    bool? maxTwoInRear,
    bool? ladiesOnlyFilter,
    bool? instantBookingDefault,
  }) => CarpoolOfferRideState(
    from: from ?? this.from,
    to: to ?? this.to,
    fromLat: fromLat ?? this.fromLat,
    fromLng: fromLng ?? this.fromLng,
    toLat: toLat ?? this.toLat,
    toLng: toLng ?? this.toLng,
    departure: departure ?? this.departure,
    seats: seats ?? this.seats,
    pricePerSeat: clearPrice ? null : (pricePerSeat ?? this.pricePerSeat),
    rideType: rideType ?? this.rideType,
    status: status ?? this.status,
    publishedRide: publishedRide ?? this.publishedRide,
    error: error,
    stopovers: stopovers ?? this.stopovers,
    selectedStopovers: selectedStopovers ?? this.selectedStopovers,
    stopoverObjects: stopoverObjects ?? this.stopoverObjects,
    pricingCalculation: clearPricing
        ? null
        : (pricingCalculation ?? this.pricingCalculation),
    isPricingLoading: isPricingLoading ?? this.isPricingLoading,
    vehicleModel: vehicleModel ?? this.vehicleModel,
    vehicleNumber: vehicleNumber ?? this.vehicleNumber,
    availableRoutes: availableRoutes ?? this.availableRoutes,
    selectedRouteOption: clearSelectedRoute
        ? null
        : (selectedRouteOption ?? this.selectedRouteOption),
    tollFilter: tollFilter ?? this.tollFilter,
    routeCities: routeCities ?? this.routeCities,
    isRoutesLoading: isRoutesLoading ?? this.isRoutesLoading,
    routesError: clearRoutesError ? null : (routesError ?? this.routesError),
    enableNegotiation: enableNegotiation ?? this.enableNegotiation,
    maxTwoInRear: maxTwoInRear ?? this.maxTwoInRear,
    ladiesOnlyFilter: ladiesOnlyFilter ?? this.ladiesOnlyFilter,
    instantBookingDefault: instantBookingDefault ?? this.instantBookingDefault,
  );

  @override
  List<Object?> get props => [
    from,
    to,
    fromLat,
    fromLng,
    toLat,
    toLng,
    departure,
    seats,
    pricePerSeat,
    rideType,
    status,
    publishedRide,
    error,
    stopovers,
    selectedStopovers,
    stopoverObjects,
    pricingCalculation,
    isPricingLoading,
    vehicleModel,
    vehicleNumber,
    availableRoutes,
    selectedRouteOption,
    tollFilter,
    routeCities,
    isRoutesLoading,
    routesError,
    enableNegotiation,
    maxTwoInRear,
    ladiesOnlyFilter,
    instantBookingDefault,
  ];
}

class CarpoolOfferRideBloc
    extends Bloc<CarpoolOfferRideEvent, CarpoolOfferRideState> {
  CarpoolOfferRideBloc({
    required CarpoolPublishRideUseCase publishRide,
    CarpoolCalculatePricingUseCase? calculatePricing,
    GetCarpoolRouteOptionsUseCase? getRouteOptionsUseCase,
  }) : _publishRide = publishRide,
       _calculatePricing =
           calculatePricing ??
           CarpoolCalculatePricingUseCase(
             CarpoolRepositoryImpl(CarpoolMockDataSource()),
           ),
       _getRouteOptionsUseCase =
           getRouteOptionsUseCase ??
           GetCarpoolRouteOptionsUseCase(
             CarpoolRoutesRepositoryImpl(
               remoteDataSource: CarpoolRoutesRemoteDataSourceImpl(),
             ),
           ),
       super(CarpoolOfferRideState.initial()) {
    on<CarpoolOfferFromChanged>(_onFromChanged);
    on<CarpoolOfferToChanged>(_onToChanged);
    on<CarpoolOfferSwapPressed>(_onSwapPressed);
    on<CarpoolOfferClearRoute>(
      (e, emit) => emit(
        state.copyWith(
          from: '',
          to: '',
          fromLat: 0.0,
          fromLng: 0.0,
          toLat: 0.0,
          toLng: 0.0,
          stopovers: const [],
          selectedStopovers: const {},
          stopoverObjects: const [],
          clearPrice: true,
          clearPricing: true,
          availableRoutes: const [],
          clearSelectedRoute: true,
          routeCities: const [],
          clearRoutesError: true,
        ),
      ),
    );
    on<CarpoolOfferCalculatePricing>(_onCalculatePricing);
    on<CarpoolOfferResetStatus>(
      (e, emit) =>
          emit(state.copyWith(status: CarpoolStatus.initial, error: null)),
    );
    on<CarpoolOfferDateChanged>((e, emit) {
      final d = state.departure;
      emit(
        state.copyWith(
          departure: DateTime(
            e.date.year,
            e.date.month,
            e.date.day,
            d.hour,
            d.minute,
          ),
        ),
      );
    });
    on<CarpoolOfferTimeChanged>((e, emit) {
      final d = state.departure;
      emit(
        state.copyWith(
          departure: DateTime(d.year, d.month, d.day, e.hour, e.minute),
        ),
      );
    });
    on<CarpoolOfferSeatsChanged>((e, emit) {
      final maxSeats = CarpoolSettingsStorage.current.maxSeatsPerRide > 0
          ? CarpoolSettingsStorage.current.maxSeatsPerRide
          : 4;
      emit(state.copyWith(seats: (state.seats + e.delta).clamp(1, maxSeats)));
    });
    on<CarpoolOfferPriceChanged>((e, emit) {
      final base = state.pricePerSeat ?? e.currentBasePrice ?? 100;
      final updated = (base + e.delta).clamp(10, 15000);
      emit(state.copyWith(pricePerSeat: updated));
    });
    on<CarpoolOfferPricePerSeatSet>((e, emit) {
      emit(state.copyWith(pricePerSeat: e.price.clamp(10, 15000)));
    });
    on<CarpoolOfferRideTypeChanged>(
      (e, emit) => emit(state.copyWith(rideType: e.type)),
    );
    on<CarpoolOfferVehicleChanged>((e, emit) {
      emit(state.copyWith(vehicleModel: e.model, vehicleNumber: e.number));
    });
    on<CarpoolOfferNegotiationToggled>((e, emit) {
      emit(state.copyWith(enableNegotiation: e.value));
    });
    on<CarpoolOfferMaxTwoInRearToggled>((e, emit) {
      emit(state.copyWith(maxTwoInRear: e.value));
    });
    on<CarpoolOfferLadiesOnlyToggled>((e, emit) {
      emit(state.copyWith(ladiesOnlyFilter: e.value));
    });
    on<CarpoolOfferInstantBookingToggled>((e, emit) {
      emit(state.copyWith(instantBookingDefault: e.value));
    });
    on<CarpoolOfferPublishPressed>(_onPublish);
    on<CarpoolOfferStopoverToggled>((e, emit) {
      final candidateName = e.stopover.trim();
      final updatedSelected = Set<String>.from(state.selectedStopovers);
      final currentObjects = List<CarpoolStopoverEntity>.from(
        state.stopoverObjects,
      );

      if (updatedSelected.contains(candidateName)) {
        updatedSelected.remove(candidateName);
        currentObjects.removeWhere(
          (o) =>
              o.city.trim().toLowerCase() == candidateName.toLowerCase() ||
              o.name.trim().toLowerCase() == candidateName.toLowerCase(),
        );
        final updatedNames = currentObjects.map((o) => o.name).toList();
        emit(
          state.copyWith(
            stopovers: updatedNames,
            selectedStopovers: updatedSelected,
            stopoverObjects: currentObjects,
            clearRoutesError: true,
          ),
        );
      } else {
        // Enforce 10 KM validation against selected route
        List<({double lat, double lng})>? polyline;
        if (state.selectedRouteOption != null &&
            state.selectedRouteOption!.waypoints.isNotEmpty) {
          polyline = state.selectedRouteOption!.waypoints
              .map((w) => (lat: w.lat, lng: w.lng))
              .toList();
        }

        double candidateLat = 0.0;
        double candidateLng = 0.0;
        String candidateAddress = candidateName;
        String candidateState = '';

        if (e.stopoverObject != null) {
          candidateLat = e.stopoverObject!.latitude;
          candidateLng = e.stopoverObject!.longitude;
          candidateAddress = e.stopoverObject!.address;
          candidateState = e.stopoverObject!.state;
        } else {
          final coords = CarpoolDistanceCalculator.resolveCoordinates(
            candidateName,
          );
          candidateLat = coords.lat;
          candidateLng = coords.lng;
          final geo = CarpoolDistanceCalculator.findGeo(candidateName);
          if (geo != null) {
            candidateState = geo.state;
            candidateAddress = '${geo.name}, ${geo.district}, ${geo.state}';
          }
        }

        final adj = CarpoolDistanceCalculator.validateLocationOnRoute(
          start: state.from,
          destination: state.to,
          candidateName: candidateName,
          candidateLat: candidateLat != 0.0 ? candidateLat : null,
          candidateLng: candidateLng != 0.0 ? candidateLng : null,
          startLat: state.fromLat,
          startLng: state.fromLng,
          destLat: state.toLat,
          destLng: state.toLng,
          currentStopovers: state.selectedStopovers.toList(),
          routePolyline: polyline,
          corridorText: state.selectedRouteOption?.corridorText,
          routeName:
              state.selectedRouteOption?.highwayName ??
              state.selectedRouteOption?.title,
          maxDistanceToRouteKm: 10.0,
        );
        if (!adj.isOnRoute) {
          emit(
            state.copyWith(
              routesError:
                  'This city is not on your selected route. Please select a city within 10 KM of your route.',
            ),
          );
          return;
        }

        // Prevent duplicate stopovers
        final isDuplicate = currentObjects.any(
          (o) =>
              o.city.trim().toLowerCase() == candidateName.toLowerCase() ||
              (candidateLat != 0.0 &&
                  (o.latitude - candidateLat).abs() < 0.015 &&
                  (o.longitude - candidateLng).abs() < 0.015),
        );

        if (!isDuplicate) {
          final newObj =
              e.stopoverObject ??
              CarpoolStopoverEntity(
                latitude: candidateLat,
                longitude: candidateLng,
                address: candidateAddress,
                state: candidateState.isNotEmpty ? candidateState : 'India',
                city: candidateName,
              );
          currentObjects.add(newObj);
        }

        // Reorder automatically in the route order
        final orderedObjects = CarpoolDistanceCalculator.orderStopoverEntities(
          start: state.from,
          destination: state.to,
          stopovers: currentObjects,
          startLat: state.fromLat,
          startLng: state.fromLng,
          destLat: state.toLat,
          destLng: state.toLng,
          routePolyline: polyline,
        );

        final orderedNames = orderedObjects.map((o) => o.name).toList();
        final finalSelected = Set<String>.from(orderedNames);

        emit(
          state.copyWith(
            stopovers: orderedNames,
            selectedStopovers: finalSelected,
            stopoverObjects: orderedObjects,
            clearRoutesError: true,
          ),
        );
      }
    });

    on<CarpoolOfferStopoverAdded>((e, emit) {
      final candidateName = e.stopover.trim();
      if (candidateName.isEmpty) return;

      List<({double lat, double lng})>? polyline;
      if (state.selectedRouteOption != null &&
          state.selectedRouteOption!.waypoints.isNotEmpty) {
        polyline = state.selectedRouteOption!.waypoints
            .map((w) => (lat: w.lat, lng: w.lng))
            .toList();
      }

      double candidateLat = 0.0;
      double candidateLng = 0.0;
      String candidateAddress = candidateName;
      String candidateState = '';

      if (e.stopoverObject != null) {
        candidateLat = e.stopoverObject!.latitude;
        candidateLng = e.stopoverObject!.longitude;
        candidateAddress = e.stopoverObject!.address;
        candidateState = e.stopoverObject!.state;
      } else {
        final coords = CarpoolDistanceCalculator.resolveCoordinates(
          candidateName,
        );
        candidateLat = coords.lat;
        candidateLng = coords.lng;
        final geo = CarpoolDistanceCalculator.findGeo(candidateName);
        if (geo != null) {
          candidateState = geo.state;
          candidateAddress = '${geo.name}, ${geo.district}, ${geo.state}';
        }
      }

      final adj = CarpoolDistanceCalculator.validateLocationOnRoute(
        start: state.from,
        destination: state.to,
        candidateName: candidateName,
        candidateLat: candidateLat != 0.0 ? candidateLat : null,
        candidateLng: candidateLng != 0.0 ? candidateLng : null,
        startLat: state.fromLat,
        startLng: state.fromLng,
        destLat: state.toLat,
        destLng: state.toLng,
        currentStopovers: state.selectedStopovers.toList(),
        routePolyline: polyline,
        corridorText: state.selectedRouteOption?.corridorText,
        routeName:
            state.selectedRouteOption?.highwayName ??
            state.selectedRouteOption?.title,
        maxDistanceToRouteKm: 10.0,
      );
      if (!adj.isOnRoute) {
        emit(
          state.copyWith(
            routesError:
                'This city is not on your selected route. Please select a city within 10 KM of your route.',
          ),
        );
        return;
      }

      final currentObjects = List<CarpoolStopoverEntity>.from(
        state.stopoverObjects,
      );

      // Prevent duplicate stopovers
      final isDuplicate = currentObjects.any(
        (o) =>
            o.city.trim().toLowerCase() == candidateName.toLowerCase() ||
            (candidateLat != 0.0 &&
                (o.latitude - candidateLat).abs() < 0.015 &&
                (o.longitude - candidateLng).abs() < 0.015),
      );

      if (!isDuplicate) {
        final newObj =
            e.stopoverObject ??
            CarpoolStopoverEntity(
              latitude: candidateLat,
              longitude: candidateLng,
              address: candidateAddress,
              state: candidateState.isNotEmpty ? candidateState : 'India',
              city: candidateName,
            );
        currentObjects.add(newObj);
      }

      // Reorder automatically in the route order
      final orderedObjects = CarpoolDistanceCalculator.orderStopoverEntities(
        start: state.from,
        destination: state.to,
        stopovers: currentObjects,
        startLat: state.fromLat,
        startLng: state.fromLng,
        destLat: state.toLat,
        destLng: state.toLng,
        routePolyline: polyline,
      );

      final orderedNames = orderedObjects.map((o) => o.name).toList();
      final updatedSelected = Set<String>.from(state.selectedStopovers)
        ..addAll(orderedNames);

      emit(
        state.copyWith(
          stopovers: orderedNames,
          selectedStopovers: updatedSelected,
          stopoverObjects: orderedObjects,
          clearRoutesError: true,
        ),
      );
    });

    on<CarpoolOfferStopoverRemoved>((e, emit) {
      final name = e.stopover.trim().toLowerCase();
      final updatedObjects =
          List<CarpoolStopoverEntity>.from(state.stopoverObjects)..removeWhere(
            (o) =>
                o.city.trim().toLowerCase() == name ||
                o.name.trim().toLowerCase() == name,
          );
      final updatedList = updatedObjects.map((o) => o.name).toList();
      final updatedSelected = Set<String>.from(state.selectedStopovers)
        ..removeWhere((s) => s.trim().toLowerCase() == name);

      emit(
        state.copyWith(
          stopovers: updatedList,
          selectedStopovers: updatedSelected,
          stopoverObjects: updatedObjects,
        ),
      );
    });

    on<CarpoolOfferStopoverObjectsUpdated>((e, emit) {
      List<({double lat, double lng})>? polyline;
      if (state.selectedRouteOption != null &&
          state.selectedRouteOption!.waypoints.isNotEmpty) {
        polyline = state.selectedRouteOption!.waypoints
            .map((w) => (lat: w.lat, lng: w.lng))
            .toList();
      }
      final ordered = CarpoolDistanceCalculator.orderStopoverEntities(
        start: state.from,
        destination: state.to,
        stopovers: e.stopovers,
        startLat: state.fromLat,
        startLng: state.fromLng,
        destLat: state.toLat,
        destLng: state.toLng,
        routePolyline: polyline,
      );
      final names = ordered.map((o) => o.name).toList();
      emit(
        state.copyWith(
          stopovers: names,
          selectedStopovers: Set<String>.from(names),
          stopoverObjects: ordered,
        ),
      );
    });
    on<CarpoolOfferStopoversReordered>((e, emit) {
      final updatedList = List<String>.from(state.stopovers);
      var newIdx = e.newIndex;
      if (e.oldIndex < newIdx) {
        newIdx -= 1;
      }
      if (e.oldIndex < 0 ||
          e.oldIndex >= updatedList.length ||
          newIdx < 0 ||
          newIdx >= updatedList.length) {
        return;
      }
      final item = updatedList.removeAt(e.oldIndex);
      updatedList.insert(newIdx, item);
      emit(state.copyWith(stopovers: updatedList));
    });
    on<CarpoolOfferRouteSuggestionsLoaded>((e, emit) {
      final validSelected = state.selectedStopovers
          .where((s) => e.suggestedStopovers.contains(s))
          .toSet();

      emit(
        state.copyWith(
          stopovers: e.suggestedStopovers,
          selectedStopovers: validSelected,
        ),
      );
    });
    on<CarpoolOfferRoutesInitialized>(_onRoutesInitialized);
    on<CarpoolOfferFetchRoutes>(_onFetchRoutes);
    on<CarpoolOfferTollFilterChanged>(_onTollFilterChanged);
    on<CarpoolOfferRouteSelected>(_onRouteSelected);
  }

  final CarpoolPublishRideUseCase _publishRide;
  final CarpoolCalculatePricingUseCase _calculatePricing;
  final GetCarpoolRouteOptionsUseCase _getRouteOptionsUseCase;

  void _onRoutesInitialized(
    CarpoolOfferRoutesInitialized event,
    Emitter<CarpoolOfferRideState> emit,
  ) {
    final routes = event.routes;
    final selected =
        event.selectedRoute ?? (routes.isNotEmpty ? routes.first : null);

    List<CarpoolStopoverCityEntity> cities = const [];
    if (selected != null) {
      cities = _extractRouteCities(selected);
    }

    final tollFilter = selected != null
        ? (selected.hasTolls
              ? CarpoolTollFilter.toll
              : CarpoolTollFilter.noToll)
        : CarpoolTollFilter.all;

    emit(
      state.copyWith(
        availableRoutes: routes,
        selectedRouteOption: selected,
        tollFilter: tollFilter,
        routeCities: cities,
        stopovers: cities.map((c) => c.name).toList(),
        isRoutesLoading: false,
        clearRoutesError: true,
      ),
    );
  }

  List<CarpoolStopoverCityEntity> _extractRouteCities(
    CarpoolRouteOptionEntity route,
  ) {
    List<CarpoolStopoverCityEntity> cities =
        CarpoolDistanceCalculator.extractCitiesAlongPolyline(
          originName: state.from,
          destinationName: state.to,
          polyline: route.waypoints
              .map((w) => (lat: w.lat, lng: w.lng))
              .toList(),
          hasTolls: route.hasTolls,
          totalDistanceKm: route.distanceKm,
        );

    // Merge any intermediate towns from the route's corridorText
    if (route.corridorText.isNotEmpty) {
      final corridorTowns = route.corridorText
          .split(RegExp(r'\s*(?:→|->)\s*'))
          .map((s) => s.trim())
          .where(
            (s) =>
                s.isNotEmpty &&
                s.toLowerCase() != state.from.toLowerCase() &&
                s.toLowerCase() != state.to.toLowerCase(),
          )
          .toList();

      final existingNamesLower = cities
          .map((c) => c.name.toLowerCase())
          .toSet();
      final additionalCities = <CarpoolStopoverCityEntity>[];

      final polyline = route.waypoints
          .map((w) => (lat: w.lat, lng: w.lng))
          .toList();
      for (int i = 0; i < corridorTowns.length; i++) {
        final town = corridorTowns[i];
        if (!existingNamesLower.contains(town.toLowerCase())) {
          existingNamesLower.add(town.toLowerCase());
          final coords = CarpoolDistanceCalculator.resolveCoordinates(town);
          double dToPoly = 9999.0;
          if (coords.lat != null && coords.lng != null && polyline.isNotEmpty) {
            dToPoly = CarpoolDistanceCalculator.distanceToPolyline(
              coords.lat,
              coords.lng,
              polyline,
            );
          }
          // Accept only if within 10 KM of the selected route
          if (dToPoly <= 10.0) {
            final approxDist = route.distanceKm > 0
                ? ((i + 1) * route.distanceKm / (corridorTowns.length + 1))
                      .round()
                : 0;
            additionalCities.add(
              CarpoolStopoverCityEntity(
                name: town,
                distanceKm: approxDist,
                hasTolls: route.hasTolls,
                isOnRoute: true,
                detourKm: 0,
                lat: coords.lat ?? 0.0,
                lng: coords.lng ?? 0.0,
              ),
            );
          }
        }
      }
      if (additionalCities.isNotEmpty) {
        cities = [...cities, ...additionalCities];
      }
    }

    return cities;
  }

  Future<void> _onFetchRoutes(
    CarpoolOfferFetchRoutes event,
    Emitter<CarpoolOfferRideState> emit,
  ) async {
    if (state.from.trim().isEmpty || state.to.trim().isEmpty) return;
    if (!event.forceRefresh && state.availableRoutes.isNotEmpty) return;

    emit(state.copyWith(isRoutesLoading: true, clearRoutesError: true));

    try {
      final sCoords = CarpoolDistanceCalculator.resolveCoordinates(
        state.from,
        preferredLat: state.fromLat != 0.0 ? state.fromLat : null,
        preferredLng: state.fromLng != 0.0 ? state.fromLng : null,
      );
      final dCoords = CarpoolDistanceCalculator.resolveCoordinates(
        state.to,
        preferredLat: state.toLat != 0.0 ? state.toLat : null,
        preferredLng: state.toLng != 0.0 ? state.toLng : null,
      );

      final routes = await _getRouteOptionsUseCase(
        origin: CarpoolPlaceEntity(
          id: 'origin',
          name: state.from,
          formattedAddress: state.from,
          type: CarpoolPlaceType.city,
          lat: sCoords.lat,
          lng: sCoords.lng,
        ),
        destination: CarpoolPlaceEntity(
          id: 'dest',
          name: state.to,
          formattedAddress: state.to,
          type: CarpoolPlaceType.city,
          lat: dCoords.lat,
          lng: dCoords.lng,
        ),
      );

      if (routes.isEmpty) {
        emit(
          state.copyWith(
            isRoutesLoading: false,
            availableRoutes: const [],
            clearSelectedRoute: true,
            routeCities: const [],
            routesError:
                'No driving route found between ${state.from} and ${state.to}',
          ),
        );
        return;
      }

      final initialRoute = routes.first;
      final cities = CarpoolDistanceCalculator.extractCitiesAlongPolyline(
        originName: state.from,
        destinationName: state.to,
        polyline: initialRoute.waypoints
            .map((w) => (lat: w.lat, lng: w.lng))
            .toList(),
        hasTolls: initialRoute.hasTolls,
        totalDistanceKm: initialRoute.distanceKm,
      );

      emit(
        state.copyWith(
          isRoutesLoading: false,
          availableRoutes: routes,
          selectedRouteOption: initialRoute,
          tollFilter: CarpoolTollFilter.all,
          routeCities: cities,
          stopovers: cities.map((c) => c.name).toList(),
          clearRoutesError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isRoutesLoading: false,
          routesError: 'Unable to load routes from Google Maps: $e',
        ),
      );
    }
  }

  void _onTollFilterChanged(
    CarpoolOfferTollFilterChanged event,
    Emitter<CarpoolOfferRideState> emit,
  ) {
    final filter = event.filter;
    List<CarpoolRouteOptionEntity> filteredRoutes = state.availableRoutes;

    if (filter == CarpoolTollFilter.toll) {
      filteredRoutes = state.availableRoutes.where((r) => r.hasTolls).toList();
    } else if (filter == CarpoolTollFilter.noToll) {
      filteredRoutes = state.availableRoutes.where((r) => !r.hasTolls).toList();
    }

    if (filteredRoutes.isEmpty) {
      final msg = filter == CarpoolTollFilter.noToll
          ? 'No toll-free route alternative available from Google Maps for this corridor.'
          : 'No toll route alternative found from Google Maps for this corridor.';
      emit(
        state.copyWith(
          tollFilter: filter,
          clearSelectedRoute: true,
          routeCities: const [],
          routesError: msg,
        ),
      );
      return;
    }

    CarpoolRouteOptionEntity chosenRoute = filteredRoutes.first;
    if (state.selectedRouteOption != null &&
        filteredRoutes.any((r) => r.id == state.selectedRouteOption!.id)) {
      chosenRoute = state.selectedRouteOption!;
    }

    final cities = CarpoolDistanceCalculator.extractCitiesAlongPolyline(
      originName: state.from,
      destinationName: state.to,
      polyline: chosenRoute.waypoints
          .map((w) => (lat: w.lat, lng: w.lng))
          .toList(),
      hasTolls: chosenRoute.hasTolls,
      totalDistanceKm: chosenRoute.distanceKm,
    );

    emit(
      state.copyWith(
        tollFilter: filter,
        selectedRouteOption: chosenRoute,
        routeCities: cities,
        stopovers: cities.map((c) => c.name).toList(),
        clearRoutesError: true,
      ),
    );
  }

  void _onRouteSelected(
    CarpoolOfferRouteSelected event,
    Emitter<CarpoolOfferRideState> emit,
  ) {
    final route = event.route;
    final cities = _extractRouteCities(route);

    emit(
      state.copyWith(
        selectedRouteOption: route,
        tollFilter: route.hasTolls
            ? CarpoolTollFilter.toll
            : CarpoolTollFilter.noToll,
        routeCities: cities,
        stopovers: cities.map((c) => c.name).toList(),
        clearRoutesError: true,
      ),
    );
  }

  Future<void> _onCalculatePricing(
    CarpoolOfferCalculatePricing event,
    Emitter<CarpoolOfferRideState> emit,
  ) async {
    emit(state.copyWith(isPricingLoading: true));

    final originCoords = CarpoolDistanceCalculator.resolveCoordinates(
      state.from,
      preferredLat:
          event.originLat ?? (state.fromLat != 0.0 ? state.fromLat : null),
      preferredLng:
          event.originLng ?? (state.fromLng != 0.0 ? state.fromLng : null),
      defaultLat: state.fromLat,
      defaultLng: state.fromLng,
    );
    final destCoords = CarpoolDistanceCalculator.resolveCoordinates(
      state.to,
      preferredLat:
          event.destinationLat ?? (state.toLat != 0.0 ? state.toLat : null),
      preferredLng:
          event.destinationLng ?? (state.toLng != 0.0 ? state.toLng : null),
      defaultLat: state.toLat,
      defaultLng: state.toLng,
    );

    final oLat = originCoords.lat;
    final oLng = originCoords.lng;
    final dLat = destCoords.lat;
    final dLng = destCoords.lng;

    try {
      final result = await _calculatePricing(
        CarpoolCalculatePricingParams(
          originLat: oLat,
          originLng: oLng,
          destinationLat: dLat,
          destinationLng: dLng,
        ),
      );

      // Strictly preserve distance and duration from user-selected route option
      final double? explicitDist =
          event.selectedDistanceKm ??
          CarpoolTemporaryRideData.instance.totalDistance ??
          state.selectedRouteOption?.distanceKm.toDouble();

      final safeDistance = (explicitDist != null && explicitDist > 0)
          ? explicitDist
          : ((result.distanceKm > 0 && result.distanceKm <= 3800)
                ? result.distanceKm
                : CarpoolDistanceCalculator.calculateDistanceKm(
                    state.from,
                    state.to,
                    fromLat: oLat,
                    fromLng: oLng,
                    toLat: dLat,
                    toLng: dLng,
                  ).toDouble());

      final adjustedResult = CarpoolPricingEntity(
        distanceKm: safeDistance,
        effectiveDistanceKm: safeDistance,
        durationMinutes: ((safeDistance / 58.0) * 60).round(),
        provider: result.provider,
        ratePerKm: result.ratePerKm,
        suggestedPrice: (safeDistance * result.ratePerKm).round(),
        allowedPriceRange: result.allowedPriceRange,
        platformCharge: result.platformCharge,
        riderBookingFee: result.riderBookingFee,
        driverCommissionType: result.driverCommissionType,
        driverCommissionValue: result.driverCommissionValue,
        enableNegotiation: result.enableNegotiation,
      );

      emit(
        state.copyWith(
          pricingCalculation: adjustedResult,
          isPricingLoading: false,
          fromLat: oLat,
          fromLng: oLng,
          toLat: dLat,
          toLng: dLng,
          pricePerSeat: adjustedResult.suggestedPrice,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isPricingLoading: false, error: e.toString()));
    }
  }

  Future<void> _onFromChanged(
    CarpoolOfferFromChanged event,
    Emitter<CarpoolOfferRideState> emit,
  ) async {
    var lat = event.lat;
    var lng = event.lng;
    if ((lat == null || lng == null || (lat == 0.0 && lng == 0.0)) &&
        event.value.trim().isNotEmpty) {
      final fetched = await CarpoolDistanceCalculator.fetchGeocodeCoordinates(
        event.value,
      );
      if (fetched != null) {
        lat = fetched.lat;
        lng = fetched.lng;
      }
    }

    final coords = CarpoolDistanceCalculator.resolveCoordinates(
      event.value,
      preferredLat: lat,
      preferredLng: lng,
    );

    emit(
      state.copyWith(
        from: event.value,
        fromLat: coords.lat,
        fromLng: coords.lng,
        stopovers: const [],
        selectedStopovers: const {},
        status: CarpoolStatus.initial,
        error: null,
      ),
    );
  }

  Future<void> _onToChanged(
    CarpoolOfferToChanged event,
    Emitter<CarpoolOfferRideState> emit,
  ) async {
    var lat = event.lat;
    var lng = event.lng;
    if ((lat == null || lng == null || (lat == 0.0 && lng == 0.0)) &&
        event.value.trim().isNotEmpty) {
      final fetched = await CarpoolDistanceCalculator.fetchGeocodeCoordinates(
        event.value,
      );
      if (fetched != null) {
        lat = fetched.lat;
        lng = fetched.lng;
      }
    }

    final coords = CarpoolDistanceCalculator.resolveCoordinates(
      event.value,
      preferredLat: lat,
      preferredLng: lng,
    );

    emit(
      state.copyWith(
        to: event.value,
        toLat: coords.lat,
        toLng: coords.lng,
        stopovers: const [],
        selectedStopovers: const {},
        status: CarpoolStatus.initial,
        error: null,
      ),
    );
  }

  void _onSwapPressed(
    CarpoolOfferSwapPressed event,
    Emitter<CarpoolOfferRideState> emit,
  ) {
    emit(
      state.copyWith(
        from: state.to,
        to: state.from,
        fromLat: state.toLat,
        fromLng: state.toLng,
        toLat: state.fromLat,
        toLng: state.fromLng,
        stopovers: const [],
        selectedStopovers: const {},
        status: CarpoolStatus.initial,
        error: null,
      ),
    );
  }

  static String _extractCity(String location) {
    var raw = location.trim();
    if (raw.isEmpty) return '';
    raw = raw
        .replaceAll(
          RegExp(
            r',?\s*(?:lat|lng|latitude|longitude)\s*[:=][^,}]+',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(r'^(?:address|place|name)\s*[:=]\s*', caseSensitive: false),
          '',
        )
        .replaceAll(RegExp(r'''[{}"]'''), '')
        .trim();
    if (raw.contains(',')) {
      final parts = raw
          .split(',')
          .map((p) => p.trim())
          .where((p) => p.isNotEmpty)
          .toList();
      if (parts.isNotEmpty) {
        return parts.first;
      }
    }
    return raw;
  }

  Future<void> _onPublish(
    CarpoolOfferPublishPressed event,
    Emitter<CarpoolOfferRideState> emit,
  ) async {
    emit(state.copyWith(status: CarpoolStatus.loading));
    try {
      final originCoords = CarpoolDistanceCalculator.resolveCoordinates(
        state.from,
        preferredLat: state.fromLat != 0.0 ? state.fromLat : null,
        preferredLng: state.fromLng != 0.0 ? state.fromLng : null,
        defaultLat: state.fromLat,
        defaultLng: state.fromLng,
      );
      final destCoords = CarpoolDistanceCalculator.resolveCoordinates(
        state.to,
        preferredLat: state.toLat != 0.0 ? state.toLat : null,
        preferredLng: state.toLng != 0.0 ? state.toLng : null,
        defaultLat: state.toLat,
        defaultLng: state.toLng,
      );

      final oLat = originCoords.lat;
      final oLng = originCoords.lng;
      final dLat = destCoords.lat;
      final dLng = destCoords.lng;

      final vehicleStr = [
        if (state.vehicleModel.trim().isNotEmpty) state.vehicleModel.trim(),
        if (state.vehicleNumber.trim().isNotEmpty) state.vehicleNumber.trim(),
      ].join(' • ');

      final double totalDist =
          event.totalDistance ??
          (state.selectedRouteOption != null
              ? state.selectedRouteOption!.distanceKm.toDouble()
              : CarpoolDistanceCalculator.calculateDistanceKm(
                  state.from,
                  state.to,
                  fromLat: oLat,
                  fromLng: oLng,
                  toLat: dLat,
                  toLng: dLng,
                ).toDouble());

      final bool effectiveHasToll =
          event.hasToll ?? (state.selectedRouteOption?.hasTolls ?? false);
      final String effectiveTollType =
          event.tollType ?? (effectiveHasToll ? 'toll' : 'no_toll');
      final String effectiveDuration =
          event.durationText ??
          state.selectedRouteOption?.durationText ??
          '1 hour 15 mins';

      final Map<String, dynamic> effectiveTollRoute =
          event.tollRoute ??
          {
            'type': effectiveTollType,
            'duration': effectiveDuration,
            'distance': totalDist,
          };

      final temp = CarpoolTemporaryRideData.instance;
      final List<CarpoolStopoverEntity> rawStops =
          (event.stopovers != null && event.stopovers!.isNotEmpty)
          ? event.stopovers!
          : (temp.stopoverHalts.isNotEmpty
                ? temp.stopoverHalts
                : (state.stopoverObjects.isNotEmpty
                      ? state.stopoverObjects
                      : (state.selectedStopovers.isNotEmpty ||
                                state.stopovers.isNotEmpty
                            ? (state.selectedStopovers.isNotEmpty
                                      ? state.selectedStopovers
                                      : state.stopovers)
                                  .map((name) {
                                    final coords =
                                        CarpoolDistanceCalculator.resolveCoordinates(
                                          name,
                                        );
                                    final geo =
                                        CarpoolDistanceCalculator.findGeo(name);
                                    return CarpoolStopoverEntity(
                                      latitude: coords.lat,
                                      longitude: coords.lng,
                                      address: geo != null
                                          ? '${geo.name}, ${geo.district}, ${geo.state}'
                                          : name,
                                      state: geo?.state ?? 'India',
                                      city: name.split(',').first.trim(),
                                    );
                                  })
                                  .toList()
                            : const <CarpoolStopoverEntity>[])));

      final orderedStops = CarpoolDistanceCalculator.orderStopoverEntities(
        start: state.from,
        destination: state.to,
        stopovers: rawStops,
        startLat: oLat,
        startLng: oLng,
        destLat: dLat,
        destLng: dLng,
        routePolyline: state.selectedRouteOption?.waypoints
            .map((w) => (lat: w.lat, lng: w.lng))
            .toList(),
      );

      final List<Map<String, dynamic>> serializedStopovers = orderedStops
          .asMap()
          .entries
          .map((entry) {
            final order = entry.key + 1;
            final stop = entry.value;
            return {
              'order': order,
              'city': stop.city.isNotEmpty
                  ? stop.city
                  : _extractCity(stop.address),
              'address': stop.address.isNotEmpty ? stop.address : stop.city,
              'state': stop.state.isNotEmpty ? stop.state : 'India',
              'latitude': stop.latitude,
              'longitude': stop.longitude,
            };
          })
          .toList();

      final ride = await _publishRide(
        CarpoolPublishRideParams(
          from: state.from,
          to: state.to,
          departure: state.departure,
          seats: state.seats,
          rideType: state.rideType,
          pricePerSeat:
              state.pricePerSeat ??
              (state.pricingCalculation?.suggestedPrice ?? 750),
          vehicle: vehicleStr.isNotEmpty ? vehicleStr : 'Honda City',
          origin: state.from,
          originLat: oLat,
          originLng: oLng,
          originCity: _extractCity(state.from),
          destination: state.to,
          destinationLat: dLat,
          destinationLng: dLng,
          destinationCity: _extractCity(state.to),
          departureTime: CarpoolFormatters.toUtcIso(state.departure),
          availableSeats: state.seats,
          vehicleModel: state.vehicleModel.isNotEmpty
              ? state.vehicleModel
              : 'Honda City',
          vehicleNumber: state.vehicleNumber.isNotEmpty
              ? state.vehicleNumber
              : 'DL 01 AB 1234',
          notes: 'Direct highway drive, air-conditioned.',
          totalDistance: totalDist,
          distanceKm: totalDist,
          hasToll: effectiveHasToll,
          tollType: effectiveTollType,
          stopover: serializedStopovers,
          tollRoute: effectiveTollRoute,
          enableNegotiation: state.enableNegotiation,
          maxTwoInRear: state.maxTwoInRear,
          ladiesOnly: state.ladiesOnlyFilter,
          instantBooking: state.instantBookingDefault,
        ),
      );
      // Clear temporary saved data after running publish API
      CarpoolTemporaryRideData.instance.clear();

      emit(
        state.copyWith(
          status: CarpoolStatus.success,
          publishedRide: ride,
          stopovers: const [],
          selectedStopovers: const {},
          stopoverObjects: const [],
          clearSelectedRoute: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(status: CarpoolStatus.failure, error: '$e'));
    }
  }
}
