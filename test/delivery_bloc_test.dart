import 'package:final_pro/blocs/delivery_bloc.dart';
import 'package:final_pro/blocs/delivery_event.dart';
import 'package:final_pro/models/customer.dart';
import 'package:final_pro/models/delivery_job.dart';
import 'package:final_pro/models/delivery_order.dart';
import 'package:final_pro/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

DeliveryOrder order(int id, {double total = 10}) => DeliveryOrder(
      id: id,
      items: const [],
      total: total,
      customer: const Customer(
        id: 1,
        name: 'Test',
        phone: '',
        address: 'Almaty',
        latitude: 43.2,
        longitude: 76.9,
      ),
    );

Future<void> pump() => Future<void>.delayed(Duration.zero);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('accepted orders get #1, #2 ... and #5 is free', () async {
    final bloc = DeliveryBloc(await StorageService.init());
    for (var id = 101; id <= 106; id++) {
      bloc.add(AcceptOrder(order(id)));
    }
    await pump();

    final s = bloc.state;
    expect(s.orderCounter, 6);
    expect(s.jobFor(101)!.number, 1);
    expect(s.jobFor(105)!.number, 5);
    expect(s.jobFor(105)!.isFree, isTrue);
    expect(s.jobFor(105)!.cashToCollect, 0);
    expect(s.jobFor(104)!.isFree, isFalse);
    expect(s.nextFreeNumber, 15);
    await bloc.close();
  });

  test('accepting the same order twice does nothing', () async {
    final bloc = DeliveryBloc(await StorageService.init());
    bloc
      ..add(AcceptOrder(order(1)))
      ..add(AcceptOrder(order(1)));
    await pump();
    expect(bloc.state.orderCounter, 1);
    await bloc.close();
  });

  test('Accept -> Pick up -> Deliver, then stats', () async {
    var now = DateTime(2026, 12, 12, 12);
    final bloc = DeliveryBloc(await StorageService.init(), clock: () => now);

    bloc.add(AcceptOrder(order(7, total: 20)));
    await pump();
    now = now.add(const Duration(minutes: 10));
    bloc.add(const PickUpOrder(7));
    await pump();
    expect(bloc.state.jobFor(7)!.status, JobStatus.pickedUp);

    now = now.add(const Duration(minutes: 20));
    bloc.add(const CompleteDelivery(7, photoPath: '/p.jpg', latitude: 43.2));
    await pump();

    final job = bloc.state.jobFor(7)!;
    expect(job.isDelivered, isTrue);
    expect(bloc.state.active, isEmpty);

    final today = bloc.state.today(now);
    expect(today.delivered, 1);
    expect(today.cashCollected, closeTo(20 + DeliveryOrder.deliveryFee, 1e-9));
    expect(today.averageMinutes, 30);
    await bloc.close();
  });

  test('jobs and counter survive a restart (kill app & reopen)', () async {
    final first = DeliveryBloc(await StorageService.init());
    first.add(AcceptOrder(order(42)));
    await pump();
    await first.close();

    final second = DeliveryBloc(await StorageService.init());
    expect(second.state.orderCounter, 1);
    expect(second.state.jobFor(42)?.status, JobStatus.accepted);
    await second.close();
  });
}
