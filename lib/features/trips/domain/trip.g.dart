// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'trip.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TripDraft _$TripDraftFromJson(Map<String, dynamic> json) => TripDraft(
  origin: json['origin'] as String,
  destination: json['destination'] as String,
  departure: DateTime.parse(json['departure'] as String),
  arrival: DateTime.parse(json['arrival'] as String),
  seats: (json['seats'] as num).toInt(),
  price: (json['price'] as num).toInt(),
  meeting: json['meeting'] as String,
  type: $enumDecode(_$RideTypeEnumMap, json['type']),
  phone: json['phone'] as String,
  latitude: (json['latitude'] as num?)?.toDouble(),
  longitude: (json['longitude'] as num?)?.toDouble(),
  departurePlace: json['departurePlace'] == null
      ? null
      : RoutePlace.fromJson(json['departurePlace'] as Map<String, dynamic>),
  arrivalPlace: json['arrivalPlace'] == null
      ? null
      : RoutePlace.fromJson(json['arrivalPlace'] as Map<String, dynamic>),
  vehiclePreference:
      $enumDecodeNullable(
        _$VehiclePreferenceEnumMap,
        json['vehiclePreference'],
      ) ??
      VehiclePreference.mixed,
);

Map<String, dynamic> _$TripDraftToJson(TripDraft instance) => <String, dynamic>{
  'origin': instance.origin,
  'destination': instance.destination,
  'meeting': instance.meeting,
  'phone': instance.phone,
  'departure': instance.departure.toIso8601String(),
  'arrival': instance.arrival.toIso8601String(),
  'seats': instance.seats,
  'price': instance.price,
  'type': _$RideTypeEnumMap[instance.type]!,
  'latitude': instance.latitude,
  'longitude': instance.longitude,
  'departurePlace': instance.departurePlace?.toJson(),
  'arrivalPlace': instance.arrivalPlace?.toJson(),
  'vehiclePreference': _$VehiclePreferenceEnumMap[instance.vehiclePreference]!,
};

const _$RideTypeEnumMap = {RideType.carpool: 'carpool', RideType.taxi: 'taxi'};

const _$VehiclePreferenceEnumMap = {
  VehiclePreference.mixed: 'mixed',
  VehiclePreference.womenOnly: 'womenOnly',
  VehiclePreference.menOnly: 'menOnly',
};
