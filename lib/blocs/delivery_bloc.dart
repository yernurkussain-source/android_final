import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/delivery_job.dart';
import '../models/free_order_rule.dart';
import '../services/storage_service.dart';
import 'delivery_event.dart';
import 'delivery_state.dart';

/// The courier's work: Accept -> Pick up -> Deliver (photo + GPS).
///
/// UI --event--> DeliveryBloc --> new DeliveryState --> BlocBuilder (badges,
///                    \--> StorageService (disk)        lists, map, stats)
class DeliveryBloc extends Bloc<DeliveryEvent, DeliveryState> {
  DeliveryBloc(this._storage, {DateTime Function()? clock})
      : _now = clock ?? DateTime.now,
        super(DeliveryState(
          // Read from disk: "kill app & restart" keeps every job.
          jobs: {for (final j in _storage.loadJobs()) j.order.id: j},
          orderCounter: _storage.orderCounter,
        )) {
    on<AcceptOrder>(_onAccept);
    on<PickUpOrder>(_onPickUp);
    on<CompleteDelivery>(_onComplete);
  }

  final StorageService _storage;
  final DateTime Function() _now;

  void _onAccept(AcceptOrder event, Emitter<DeliveryState> emit) {
    if (state.isTaken(event.order.id)) return; // tapped twice
    final number = state.orderCounter + 1;
    final job = DeliveryJob(
      number: number,
      order: event.order,
      status: JobStatus.accepted,
      // THE FEATURE: #5, #15, #25 ... cost the customer $0.
      isFree: FreeOrderRule.isFree(number),
      acceptedAt: _now(),
    );
    _save(emit, {...state.jobs, event.order.id: job}, counter: number);
  }

  void _onPickUp(PickUpOrder event, Emitter<DeliveryState> emit) {
    final job = state.jobFor(event.orderId);
    if (job == null || job.status != JobStatus.accepted) return;
    _save(emit, {
      ...state.jobs,
      event.orderId: job.copyWith(status: JobStatus.pickedUp, pickedUpAt: _now()),
    });
  }

  void _onComplete(CompleteDelivery event, Emitter<DeliveryState> emit) {
    final job = state.jobFor(event.orderId);
    if (job == null || job.isDelivered) return;
    _save(emit, {
      ...state.jobs,
      event.orderId: job.copyWith(
        status: JobStatus.delivered,
        pickedUpAt: job.pickedUpAt ?? _now(),
        deliveredAt: _now(),
        photoPath: event.photoPath,
        latitude: event.latitude,
        longitude: event.longitude,
      ),
    });
  }

  void _save(
    Emitter<DeliveryState> emit,
    Map<int, DeliveryJob> jobs, {
    int? counter,
  }) {
    final next = DeliveryState(
      jobs: Map.unmodifiable(jobs),
      orderCounter: counter ?? state.orderCounter,
    );
    emit(next);
    _storage.saveJobs(next.jobs.values);
    if (counter != null) _storage.saveOrderCounter(counter);
  }
}
